import assert from "node:assert/strict";
import test from "node:test";
import {
  extractAnswer,
  generateAiAnswer,
  type ProviderResult,
} from "../supabase/functions/restaurant-ai/provider.ts";

const USAGE = {
  data: { free_model_daily_requests: { used: 3, limit: 50, remaining: 47 } },
};

function stubFetch(
  completions: Array<{ status?: number; body: unknown; headers?: Record<string, string> }>,
  chatBodies: Array<Record<string, unknown>> = [],
) {
  let call = 0;
  const original = globalThis.fetch;
  globalThis.fetch = (async (input: RequestInfo | URL, init?: RequestInit) => {
    const url = String(input);
    if (url.endsWith("/api/v1/key")) {
      return new Response(JSON.stringify(USAGE), { status: 200 });
    }
    assert.match(url, /\/api\/v1\/chat\/completions$/);
    const response = completions[call] ?? completions[completions.length - 1];
    call++;
    chatBodies.push(JSON.parse(String(init?.body)));
    return new Response(JSON.stringify(response.body), {
      status: response.status ?? 200,
      headers: response.headers,
    });
  }) as typeof fetch;
  return {
    get callCount() {
      return call;
    },
    restore: () => {
      globalThis.fetch = original;
    },
  };
}

const chatReply = (answer: string | null, extra: Record<string, unknown> = {}) => ({
  id: "gen-1",
  model: "example/free-model",
  choices: [
    {
      finish_reason: answer === null ? "length" : "stop",
      message: { role: "assistant", content: answer, reasoning: "internal thought" },
    },
  ],
  ...extra,
});

test("extractAnswer ignores hidden reasoning and HTTP 200 provider errors", () => {
  assert.equal(
    extractAnswer({
      choices: [{ finish_reason: "stop", message: { content: "Ringkasan penjualan" } }],
    }),
    "Ringkasan penjualan",
  );
  assert.equal(
    extractAnswer({
      choices: [
        {
          finish_reason: "stop",
          message: { content: null, reasoning: "jangan tampilkan ini" },
        },
      ],
    }),
    "",
  );
  assert.equal(extractAnswer({ error: { message: "upstream failed" }, choices: [] }), "");
  assert.equal(
    extractAnswer({
      choices: [
        {
          finish_reason: "error",
          message: { content: "partial" },
          error: { message: "provider error" },
        },
      ],
    }),
    "",
  );
  assert.equal(
    extractAnswer({
      choices: [
        {
          finish_reason: "stop",
          message: {
            content: [
              { type: "reasoning", text: "internal" },
              { type: "text", text: "Menu terlaris: Nasi Goreng" },
            ],
          },
        },
      ],
    }),
    "Menu terlaris: Nasi Goreng",
  );
});

test("generateAiAnswer reserves enough budget and minimal reasoning on first attempt", async () => {
  const bodies: Array<Record<string, unknown>> = [];
  const stub = stubFetch([{ body: chatReply("Omzet naik 12%.") }], bodies);
  try {
    const result = await generateAiAnswer("test-key", "Analisis penjualan", { sales: 100 });
    assert.equal(result.ok, true);
    if (result.ok) assert.equal(result.answer, "Omzet naik 12%.");
    assert.equal(stub.callCount, 1);
    assert.equal(bodies[0].max_tokens, 2400);
    assert.deepEqual(bodies[0].reasoning, { effort: "minimal" });
  } finally {
    stub.restore();
  }
});

test("generateAiAnswer recovers when reasoning consumes the entire first budget", async () => {
  const bodies: Array<Record<string, unknown>> = [];
  const empty = chatReply(null, {
    usage: {
      completion_tokens: 2400,
      completion_tokens_details: { reasoning_tokens: 2400 },
    },
  });
  const stub = stubFetch(
    [{ body: empty }, { body: chatReply("Menu terlaris: Nasi Goreng Kampung.") }],
    bodies,
  );
  try {
    const result: ProviderResult = await generateAiAnswer(
      "test-key",
      "Menu apa yang paling laris?",
      { top_items: [] },
    );
    assert.equal(result.ok, true);
    if (result.ok) assert.equal(result.answer, "Menu terlaris: Nasi Goreng Kampung.");
    assert.equal(stub.callCount, 2);
    assert.equal(bodies[0].max_tokens, 2400);
    assert.equal(bodies[1].max_tokens, 4096);
    assert.notDeepEqual(bodies[0].reasoning, bodies[1].reasoning);
  } finally {
    stub.restore();
  }
});

test("generateAiAnswer retries HTTP 200 bodies with embedded errors", async () => {
  const stub = stubFetch([
    { body: { error: { message: "upstream provider error" }, choices: [] } },
    { body: chatReply("Berikut ringkasannya.") },
  ]);
  try {
    const result = await generateAiAnswer("test-key", "Ringkasan", {});
    assert.equal(result.ok, true);
    assert.equal(stub.callCount, 2);
  } finally {
    stub.restore();
  }
});

test("generateAiAnswer drops reasoning param when rejected by the provider", async () => {
  const bodies: Array<Record<string, unknown>> = [];
  const stub = stubFetch(
    [
      {
        status: 400,
        body: { error: { message: "reasoning is not supported by this model" } },
      },
      { body: chatReply("Jawaban tanpa reasoning.") },
    ],
    bodies,
  );
  try {
    const result = await generateAiAnswer("test-key", "Ringkasan", {});
    assert.equal(result.ok, true);
    assert.equal(stub.callCount, 2);
    assert.ok(bodies[0].reasoning);
    assert.equal(bodies[1].reasoning, undefined);
  } finally {
    stub.restore();
  }
});

test("generateAiAnswer stops on rate limit with a brand-free message", async () => {
  const stub = stubFetch([
    { status: 429, body: { error: { message: "free model rate limit" } }, headers: { "Retry-After": "20" } },
  ]);
  try {
    const result = await generateAiAnswer("test-key", "Ringkasan", {});
    assert.equal(result.ok, false);
    if (!result.ok) {
      assert.equal(result.kind, "rate_limit");
      assert.match(result.message, /jeda 20 detik/);
      assert.doesNotMatch(result.message, /openrouter/i);
    }
    assert.equal(stub.callCount, 1);
  } finally {
    stub.restore();
  }
});

test("generateAiAnswer reports diagnostics after repeated empty completions", async () => {
  const stub = stubFetch([
    { body: chatReply(null, { usage: { completion_tokens: 2400, completion_tokens_details: { reasoning_tokens: 2390 } } }) },
    { body: chatReply(null, { usage: { completion_tokens: 4096, completion_tokens_details: { reasoning_tokens: 4090 } } }) },
    { body: chatReply(null) },
  ]);
  try {
    const result = await generateAiAnswer("test-key", "Ringkasan", {});
    assert.equal(result.ok, false);
    if (!result.ok) {
      assert.equal(result.kind, "empty");
      assert.doesNotMatch(result.message, /openrouter/i);
      assert.equal(result.diagnostics?.finishReason, "length");
      assert.equal(result.diagnostics?.reasoningTokens, 4090);
    }
    assert.equal(stub.callCount, 3);
  } finally {
    stub.restore();
  }
});
