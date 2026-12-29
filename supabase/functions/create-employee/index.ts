import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const ALLOWED_ROLES = new Set(["manager", "cashier", "kitchen", "waiter"]);

function jsonResponse(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  const authorization = request.headers.get("Authorization");
  const bearerToken = authorization?.match(/^Bearer\s+(.+)$/i)?.[1];
  if (!bearerToken) {
    return jsonResponse({ error: "Silakan masuk terlebih dahulu." }, 401);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !supabaseAnonKey || !serviceRoleKey) {
    return jsonResponse({ error: "Konfigurasi server belum lengkap." }, 503);
  }

  let body: Record<string, unknown>;
  try {
    const parsed = await request.json();
    if (typeof parsed !== "object" || parsed === null || Array.isArray(parsed)) {
      return jsonResponse({ error: "Format data tidak valid." }, 400);
    }
    body = parsed as Record<string, unknown>;
  } catch {
    return jsonResponse({ error: "Format JSON tidak valid." }, 400);
  }

  const restaurantId = typeof body.restaurantId === "string"
    ? body.restaurantId.trim()
    : "";
  const email = typeof body.email === "string"
    ? body.email.trim().toLowerCase()
    : "";
  const password = typeof body.password === "string" ? body.password : "";
  const fullName = typeof body.fullName === "string"
    ? body.fullName.trim()
    : "";
  const phone = typeof body.phone === "string" ? body.phone.trim() : "";
  const jobTitle = typeof body.jobTitle === "string"
    ? body.jobTitle.trim()
    : "";
  const shift = typeof body.shift === "string" ? body.shift.trim() : "";
  const role = typeof body.role === "string" ? body.role.trim() : "cashier";

  if (!restaurantId) {
    return jsonResponse({ error: "Restoran tidak ditemukan." }, 400);
  }
  if (!fullName) {
    return jsonResponse({ error: "Nama lengkap wajib diisi." }, 400);
  }
  if (!email.includes("@") || !email.includes(".")) {
    return jsonResponse({ error: "Alamat email tidak valid." }, 400);
  }
  if (password.length < 8) {
    return jsonResponse({ error: "Kata sandi minimal 8 karakter." }, 400);
  }
  if (!ALLOWED_ROLES.has(role)) {
    return jsonResponse({ error: "Peran karyawan tidak valid." }, 400);
  }

  const userClient = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: `Bearer ${bearerToken}` } },
    auth: { autoRefreshToken: false, persistSession: false },
  });

  const { data: callerData, error: callerError } = await userClient.auth
    .getUser(bearerToken);
  if (callerError || !callerData.user) {
    return jsonResponse({ error: "Sesi tidak valid. Silakan masuk ulang." }, 401);
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  // Check caller membership using the caller's own JWT (allowed by RLS).
  const { data: callerMember, error: memberError } = await userClient
    .from("restaurant_members")
    .select("role, active")
    .eq("restaurant_id", restaurantId)
    .eq("user_id", callerData.user.id)
    .eq("active", true)
    .maybeSingle();

  if (memberError) {
    console.error("Caller membership lookup failed:", memberError.message);
    return jsonResponse(
      { error: `Gagal memeriksa akses Owner: ${memberError.message}` },
      500,
    );
  }
  if (
    !callerMember ||
    (callerMember.role !== "owner" && callerMember.role !== "manager")
  ) {
    return jsonResponse(
      { error: "Hanya Owner atau Manager yang dapat mendaftarkan karyawan." },
      403,
    );
  }
  if (role === "manager" && callerMember.role !== "owner") {
    return jsonResponse(
      { error: "Hanya Owner yang dapat menambahkan Manager." },
      403,
    );
  }

  // Step 1: Ensure an invitation exists using the caller's own Owner/Manager session.
  // invite_restaurant_employee is SECURITY DEFINER so it works without extra table grants.
  const { error: inviteError } = await userClient.rpc(
    "invite_restaurant_employee",
    {
      p_restaurant_id: restaurantId,
      p_email: email,
      p_full_name: fullName,
      p_phone: phone || null,
      p_role: role,
      p_job_title: jobTitle,
      p_shift: shift,
    },
  );
  if (inviteError) {
    console.error("Invite step failed:", inviteError);
    return jsonResponse(
      { error: `Gagal menyiapkan data karyawan: ${inviteError.message}` },
      400,
    );
  }

  // Step 2: Create the Auth user with email already confirmed so they can log in immediately.
  const { data: created, error: createUserError } = await adminClient.auth
    .admin
    .createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: { full_name: fullName },
    });

  if (createUserError || !created.user) {
    const msg = createUserError?.message ?? "Gagal membuat akun karyawan.";
    const alreadyExists = msg.toLowerCase().includes("already") ||
      msg.toLowerCase().includes("registered");
    return jsonResponse(
      {
        error: alreadyExists
          ? "Email ini sudah terdaftar di KlikMeja."
          : msg,
      },
      alreadyExists ? 409 : 400,
    );
  }

  const newUserId = created.user.id;

  // Step 3: Activate the invitation as the newly created user via SECURITY DEFINER RPC.
  const employeeClient = createClient(supabaseUrl, supabaseAnonKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data: signInData, error: signInError } = await employeeClient.auth
    .signInWithPassword({ email, password });

  if (signInError || !signInData.session) {
    await adminClient.auth.admin.deleteUser(newUserId);
    console.error("Employee session bootstrap failed:", signInError);
    return jsonResponse(
      { error: `Gagal mengaktifkan sesi karyawan: ${signInError?.message ?? "unknown"}` },
      500,
    );
  }

  const authedEmployeeClient = createClient(supabaseUrl, supabaseAnonKey, {
    global: {
      headers: { Authorization: `Bearer ${signInData.session.access_token}` },
    },
    auth: { autoRefreshToken: false, persistSession: false },
  });

  const { error: acceptError } = await authedEmployeeClient.rpc(
    "accept_restaurant_invitations",
  );
  if (acceptError) {
    await adminClient.auth.admin.deleteUser(newUserId);
    console.error("Accept invitation failed:", acceptError);
    return jsonResponse(
      { error: `Gagal menambahkan karyawan ke restoran: ${acceptError.message}` },
      500,
    );
  }

  return jsonResponse(
    {
      userId: newUserId,
      email,
      role,
    },
    201,
  );
});
