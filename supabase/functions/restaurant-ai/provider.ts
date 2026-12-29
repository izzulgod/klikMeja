export const ROUTER_MODEL = "openrouter/free";

export type FreeModelUsage = {
  used: number;
  limit: number;
  remaining: number;
};

export type ProviderResult =
  | {
      ok: true;
      answer: string;
      model: string;
      usage: FreeModelUsage | null;
    }
  | {
      ok: false;
      kind: "rate_limit" | "provider_error" | "empty";
      status: number;
      message: string;
      usage: FreeModelUsage | null;
      diagnostics?: Record<string, unknown>;
    };

export function asRecord(
  value: unknown,
): Record<string, unknown> | null {
  return typeof value === "object" && value !== null && !Array.isArray(value)
    ? value as Record<string, unknown>
    : null;
}

function readFreeModelUsage(body: unknown): FreeModelUsage | null {
  const root = asRecord(body);
  const data = asRecord(root?.data);
  const usage = asRecord(data?.free_model_daily_requests);
  if (
    typeof usage?.used !== "number" ||
    typeof usage.limit !== "number" ||
    typeof usage.remaining !== "number"
  ) {
    return null;
  }
  return {
    used: usage.used,
    limit: usage.limit,
    remaining: usage.remaining,
  };
}

export async function getFreeModelUsage(
  apiKey: string,
): Promise<FreeModelUsage | null> {
  try {
    const response = await fetch("https://openrouter.ai/api/v1/key", {
      headers: { Authorization: `Bearer ${apiKey}` },
      signal: AbortSignal.timeout(5000),
    });
    if (!response.ok) return null;
    return readFreeModelUsage(await response.json());
  } catch (error) {
    console.warn("Could not read free-model usage:", error);
    return null;
  }
}

/**
 * Returns visible answer text only. Hidden reasoning is never treated as an
 * answer, and HTTP 200 bodies carrying an embedded provider error are rejected.
 */
export function extractAnswer(completion: unknown): string {
  const root = asRecord(completion);
  if (!root || asRecord(root.error)) return "";

  const choices = Array.isArray(root.choices) ? root.choices : [];
  const choice = asRecord(choices[0]);
  if (!choice || choice.finish_reason === "error" || asRecord(choice.error)) {
    return "";
  }

  const content = asRecord(choice.message)?.content;
  if (typeof content === "string") return content.trim();
  if (Array.isArray(content)) {
    return content
      .map((part) => {
        const record = asRecord(part);
        if (!record) return null;
        if (
          record.type !== undefined &&
          record.type !== "text" &&
          record.type !== "output_text"
        ) {
          return null;
        }
        return typeof record.text === "string" ? record.text.trim() : null;
      })
      .filter((text): text is string => Boolean(text))
      .join("\n")
      .trim();
  }
  return "";
}

function inspectCompletion(completion: unknown): Record<string, unknown> {
  const root = asRecord(completion);
  const choice = asRecord((Array.isArray(root?.choices) ? root.choices : [])[0]);
  const usage = asRecord(root?.usage);
  const details = asRecord(usage?.completion_tokens_details);
  const bodyError = asRecord(root?.error);
  const choiceError = asRecord(choice?.error);

  return {
    model: typeof root?.model === "string" ? root.model : null,
    finishReason: choice?.finish_reason ?? null,
    completionTokens: usage?.completion_tokens ?? null,
    reasoningTokens: details?.reasoning_tokens ?? null,
    bodyError: bodyError?.message ?? choiceError?.message ?? null,
  };
}

const SYSTEM_PROMPT = [
  "Kamu adalah KlikMeja AI, asisten operasional restoran yang menjawab dalam Bahasa Indonesia.",
  "Gunakan hanya angka dan fakta yang tersedia pada data laporan 30 hari terakhir.",
  "Jangan mengarang tren, jam ramai, rating, ulasan, pelanggan, atau perbandingan periode yang tidak disediakan.",
  "Jika pertanyaan meminta data yang tidak tersedia, jelaskan keterbatasannya lalu berikan saran umum yang jelas ditandai sebagai saran.",
  "Jawab dalam Bahasa Indonesia dengan format Markdown sederhana yang mudah dibaca. Gunakan judul atau daftar hanya bila membantu.",
  "Berikan jawaban praktis dan ringkas; jangan mengklaim telah mengubah data atau melakukan tindakan.",
].join(" ");

/**
 * Free models routed by openrouter/free often reason before answering. Reasoning
 * tokens consume the same max_tokens budget, so a small cap (e.g. 800) produces
 * HTTP 200 with finish_reason "length" and empty content. Escalate both the
 * output budget and the reasoning cap instead of repeating the same failing call.
 */
const ATTEMPTS = [
  { maxTokens: 2400, reasoningEffort: "minimal" as const },
  { maxTokens: 4096, reasoningEffort: "low" as const },
  { maxTokens: 4096, reasoningEffort: null },
];

function createChatBody(
  prompt: string,
  report: unknown,
  maxTokens: number,
  reasoningEffort: string | null,
): Record<string, unknown> {
  return {
    model: ROUTER_MODEL,
    messages: [
      { role: "system", content: SYSTEM_PROMPT },
      {
        role: "user",
        content: `Pertanyaan: ${prompt}\n\nData laporan 30 hari: ${JSON.stringify(report)}`,
      },
    ],
    temperature: 0.4,
    max_tokens: maxTokens,
    ...(reasoningEffort ? { reasoning: { effort: reasoningEffort } } : {}),
  };
}

function rateLimitMessage(
  errorBody: unknown,
  usage: FreeModelUsage | null,
  retryAfter: string | null,
): string {
  const providerError = asRecord(asRecord(errorBody)?.error);
  const metadata = asRecord(providerError?.metadata);
  const limitSource = metadata?.limit_source;

  if (usage?.remaining === 0) {
    return `Kuota harian layanan AI habis (${usage.used}/${usage.limit}). Kuota direset setiap hari UTC.`;
  }
  if (limitSource === "openrouter_new_account") {
    return "Layanan AI sedang membatasi permintaan akun baru. Coba lagi setelah batas berakhir.";
  }
  if (retryAfter) {
    return `Layanan AI meminta jeda ${retryAfter} detik sebelum mencoba lagi.`;
  }
  return "Layanan AI sedang membatasi permintaan. Tunggu sebentar lalu coba lagi.";
}

export async function generateAiAnswer(
  apiKey: string,
  prompt: string,
  report: unknown,
): Promise<ProviderResult> {
  let lastDiagnostics: Record<string, unknown> = {};
  let lastStatus = 502;
  let retryWithoutReasoning = false;
  const usage = await getFreeModelUsage(apiKey);

  for (let attempt = 0; attempt < ATTEMPTS.length; attempt++) {
    const config = ATTEMPTS[attempt];
    const reasoningEffort =
      retryWithoutReasoning ? null : config.reasoningEffort;
    let providerResponse: Response;
    try {
      providerResponse = await fetch(
        "https://openrouter.ai/api/v1/chat/completions",
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${apiKey}`,
            "Content-Type": "application/json",
            "HTTP-Referer": "https://klikmeja.app",
            "X-Title": "KlikMeja",
          },
          body: JSON.stringify(
            createChatBody(prompt, report, config.maxTokens, reasoningEffort),
          ),
          signal: AbortSignal.timeout(18000),
        },
      );
    } catch (error) {
      const isTimeout =
        error instanceof Error &&
        (error.name === "TimeoutError" || error.name === "AbortError");
      console.error("AI provider connection failed:", error);
      return {
        ok: false,
        kind: "provider_error",
        status: isTimeout ? 504 : 502,
        message: isTimeout
          ? "Layanan AI terlalu lama merespons. Coba lagi sebentar."
          : "Layanan AI sedang tidak dapat dihubungi. Coba lagi sebentar.",
        usage,
      };
    }

    if (providerResponse.status === 429) {
      const errorBody = await providerResponse.json().catch(() => null);
      const latestUsage = await getFreeModelUsage(apiKey) ?? usage;
      return {
        ok: false,
        kind: "rate_limit",
        status: 429,
        message: rateLimitMessage(
          errorBody,
          latestUsage,
          providerResponse.headers.get("Retry-After"),
        ),
        usage: latestUsage,
        diagnostics: {
          limitSource:
            asRecord(asRecord(asRecord(errorBody)?.error)?.metadata)
              ?.limit_source ?? null,
          providerMessage:
            asRecord(asRecord(errorBody)?.error)?.message ?? null,
        },
      };
    }

    if (providerResponse.status === 400 && reasoningEffort && attempt === 0) {
      const errorBody = await providerResponse.json().catch(() => null);
      const message = asRecord(asRecord(errorBody)?.error)?.message;
      if (
        typeof message === "string" &&
        message.toLowerCase().includes("reasoning")
      ) {
        lastDiagnostics = { status: 400, providerMessage: message };
        retryWithoutReasoning = true;
        continue;
      }
    }

    if (!providerResponse.ok) {
      lastStatus = providerResponse.status;
      const errorBody = await providerResponse.json().catch(() => null);
      lastDiagnostics = {
        status: providerResponse.status,
        providerMessage: asRecord(asRecord(errorBody)?.error)?.message ?? null,
      };
      console.error("AI provider returned status:", lastDiagnostics);
      return {
        ok: false,
        kind: "provider_error",
        status: providerResponse.status >= 500 ? 502 : providerResponse.status,
        message: "Layanan AI gagal menghasilkan jawaban. Coba lagi sebentar.",
        usage,
        diagnostics: lastDiagnostics,
      };
    }

    const completion = await providerResponse.json().catch(() => null);
    const answer = extractAnswer(completion);
    if (answer.length > 0) {
      return {
        ok: true,
        answer,
        model: typeof asRecord(completion)?.model === "string"
          ? asRecord(completion)!.model as string
          : ROUTER_MODEL,
        usage: await getFreeModelUsage(apiKey),
      };
    }

    for (const [key, value] of Object.entries(inspectCompletion(completion))) {
      if (value !== null) lastDiagnostics[key] = value;
    }
    lastDiagnostics.status = providerResponse.status;
    lastDiagnostics.maxTokens = config.maxTokens;
    lastDiagnostics.reasoningEffort = reasoningEffort;
    console.warn("AI provider returned no visible answer:", lastDiagnostics);
  }

  return {
    ok: false,
    kind: "empty",
    status: lastStatus,
    message: "Model AI belum mengirim jawaban. Coba kirim lagi.",
    usage,
    diagnostics: lastDiagnostics,
  };
}
