import { createClient } from "npm:@supabase/supabase-js@2";
import {
  generateAiAnswer,
  getFreeModelUsage,
  ROUTER_MODEL,
} from "./provider.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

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
    return jsonResponse({ error: "Sign in to use KlikMeja AI." }, 401);
  }

  let action: string;
  let prompt: string;
  try {
    const body = await request.json();
    if (typeof body !== "object" || body === null || Array.isArray(body)) {
      return jsonResponse({ error: "Request body must be an object." }, 400);
    }
    action = typeof body.action === "string" ? body.action : "chat";
    prompt = typeof body.prompt === "string" ? body.prompt.trim() : "";
  } catch {
    return jsonResponse({ error: "Request body must be valid JSON." }, 400);
  }
  if (action !== "chat" && action !== "status") {
    return jsonResponse({ error: "Unsupported AI action." }, 400);
  }
  if (action === "chat" && (prompt.length === 0 || prompt.length > 500)) {
    return jsonResponse({ error: "Prompt must contain between 1 and 500 characters." }, 400);
  }

  const openRouterKey = Deno.env.get("OPENROUTER_API_KEY");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
  if (!openRouterKey || !supabaseUrl || !supabaseAnonKey) {
    console.error("Required Edge Function secrets are missing.");
    return jsonResponse({ error: "KlikMeja AI belum dikonfigurasi." }, 503);
  }

  const supabase = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: `Bearer ${bearerToken}` } },
    auth: { autoRefreshToken: false, persistSession: false },
  });

  const { data: userData, error: authError } = await supabase.auth.getUser(bearerToken);
  if (authError || !userData.user) {
    return jsonResponse({ error: "Your session is invalid. Sign in again." }, 401);
  }

  if (action === "status") {
    return jsonResponse({
      model: ROUTER_MODEL,
      usage: await getFreeModelUsage(openRouterKey),
    });
  }

  const since = new Date();
  since.setDate(since.getDate() - 30);
  const { data: report, error: reportError } = await supabase.rpc(
    "restaurant_report",
    { p_since: since.toISOString() },
  );
  if (reportError || !report) {
    console.error("Could not load restaurant report:", reportError?.message);
    return jsonResponse({
      error: "Laporan restoran belum dapat dibaca. Periksa akses Owner dan migrasi data.",
    }, 403);
  }

  const result = await generateAiAnswer(openRouterKey, prompt, report);
  if (!result.ok) {
    return jsonResponse(
      { error: result.message, ...(result.usage ? { usage: result.usage } : {}) },
      result.status,
    );
  }

  return jsonResponse({
    answer: result.answer,
    model: result.model,
    ...(result.usage ? { usage: result.usage } : {}),
  });
});
