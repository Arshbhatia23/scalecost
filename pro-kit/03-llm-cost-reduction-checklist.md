# LLM Cost Reduction Checklist

Work through these levers in order of **highest ROI per engineering hour**. Most production apps cut LLM spend by **50%–85%** without hurting task quality.

---

## 1. Model Routing & Tiering *(Biggest lever: 5×–20× savings)*

- [ ] **Audit default model choices:** Flag any workflow using a Frontier model (`Claude Sonnet 5.6`, `Gemini 3.1 Pro`) for classification, extraction, formatting, or simple Q&A.
- [ ] **Add a lightweight router:** Classify intent/complexity using a fast budget model (`Claude Haiku 5.5`, `Gemini 3.1 Flash-Lite`, `GPT-4o-mini`) or deterministic regex/rules first.
- [ ] **Escalate only low-confidence cases:** Route only the hardest 10%–20% of requests (or explicit user retries) to a Frontier model.
- [ ] **Benchmark before upgrading:** Run a 50–100 prompt golden eval set before moving any endpoint up a price tier.
- [ ] **Watch long-context pricing cliffs:** Keep prompts under provider cliff thresholds (e.g., **≤100K** on `Claude Haiku 5.5` to avoid 5× billing; **≤200K** on `Gemini 3.1 Pro`).

---

## 2. Prompt Caching *(40%–90% savings on input tokens)*

- [ ] **Pin static prefixes first:** Order prompts as `[System Instructions] → [Tool Schemas] → [Few-Shot Examples] → [Volatile User Input]`. Never put timestamps or request IDs at the top.
- [ ] **Enable explicit/automatic caching:** Verify cached read tokens actually appear in API usage responses (don't assume).
- [ ] **Check TTL economics:** Ensure your traffic cadence hits the cache before TTL expiry (5-min vs. 1-hr writes carry different write premiums).
- [ ] **Strip dynamic noise:** Normalize whitespace, sort JSON keys deterministically, and prune unused tool definitions per route.

---

## 3. Output Capping & Prompt Hygiene *(30%–70% savings on output tokens)*

*Output tokens typically cost **4×–6×** more than input tokens—controlling them is pure margin.*

- [ ] **Set hard `max_tokens` per endpoint:** Never leave generation uncapped on user-facing or looped endpoints.
- [ ] **Use structured outputs (JSON / enums):** Request compact JSON keys or IDs instead of conversational prose.
- [ ] **Cap thinking / reasoning effort:** Set lower effort budgets for simple extraction; remember thinking tokens bill as output tokens.
- [ ] **Trim verbose few-shot examples:** Replace 10 prose examples with 2–3 crisp, high-signal examples.
- [ ] **Compact RAG context:** Retrieve top-k chunks with re-ranking and drop irrelevant fields before stuffing JSON into prompts.

---

## 4. Batch API & Async Architecture *(Flat 50% off token rates)*

- [ ] **Separate real-time vs. async:** Move evals, nightly summaries, bulk enrichment, moderation backfills, and report generation to async queues.
- [ ] **Enable Batch APIs:** Use provider Batch endpoints (≤24h turnaround) for a flat **50% discount** on input and output tokens.
- [ ] **Deduplicate queued jobs:** Hash `(model, system_prompt, user_payload)` so retries or duplicate events never pay twice.

---

## 5. Semantic & Exact Response Caching *(100% savings on cache hits)*

- [ ] **Add exact-match caching first:** Cache deterministic, low-temperature calls in Redis using a SHA-256 hash of `(model, prompt, params)`.
- [ ] **Add semantic caching for high-repeat queries:** Embed incoming questions and return cached answers when cosine similarity exceeds a tested threshold (e.g., `≥ 0.94–0.96`).
- [ ] **Scope cache keys by tenant & permissions:** Prevent cross-tenant data leaks (`tenant:{id}:role:{role}:hash`).
- [ ] **Set smart invalidation TTLs:** Tie TTL to upstream doc/knowledge-base update timestamps.

---

## 6. Token Observability, Quotas & Guardrails

- [ ] **Log token economics per feature:** Emit `endpoint`, `tenant_id`, `model`, `input_tokens`, `cached_tokens`, `output_tokens`, and `estimated_usd` on every call.
- [ ] **Track cost per business outcome:** Measure *$/resolved ticket* or *$/active user*, not just raw monthly bill.
- [ ] **Set max-iteration caps on agents/loops:** Hard-stop tool-call loops (e.g., `max_steps = 8`) to prevent runaway retries.
- [ ] **Enforce per-tenant spend caps:** Configure soft alerts (80% budget), automatic downgrade to budget models (100%), and hard rate limits on abuse.
- [ ] **Configure provider dashboard hard caps:** Always set workspace/org billing caps in OpenAI, Anthropic, and Google AI consoles before shipping to production.

---

## Quick Impact Estimator

| Optimization Applied | Typical Spend Reduction | Engineering Effort |
| :--- | :---: | :---: |
| Switch simple routes to Budget model | 60%–85% | Low (1–2 hrs) |
| Prefix prompt caching | 30%–70% of input | Low (2–4 hrs) |
| Hard `max_tokens` + concise schema | 20%–50% of output | Low (1 hr) |
| Batch API for async jobs | 50% flat | Medium (0.5–1 day) |
| Exact + semantic caching | 15%–40% overall | Medium (1–2 days) |

---

*Included with ScaleCost Pro Architecture Kit (v1.0).*
