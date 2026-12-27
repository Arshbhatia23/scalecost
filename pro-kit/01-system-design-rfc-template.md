# RFC-XXXX: [Short Descriptive Title]

| Field | Value |
| :--- | :--- |
| **Author(s)** | [Name / Handle] |
| **Status** | Draft / In Review / Approved / Superseded |
| **Reviewers** | [Tech Lead, Infra/SRE, Security, Product] |
| **Target Launch** | [YYYY-MM-DD] |
| **Last Updated** | [YYYY-MM-DD] |
| **Cost Estimate** | [$X,XXX / mo — paste ScaleCost link or table] |

> **How to use this template:** Copy into Notion, Google Docs, Confluence, or your repo under `docs/rfc/`. Keep sections tight—engineers review clarity, tradeoffs, and failure modes, not prose length.

---

## 1. Context & Problem Statement

- **Why now?** What user problem, reliability issue, or business bottleneck triggers this design?
- **Current state:** Briefly describe how the system works today and its measured pain points (latency, cost, error rate, manual toil).
- **Success metrics:** List 2–3 measurable outcomes (e.g., *p95 API latency < 250ms*, *LLM cost/ticket < $0.004*, *99.9% availability*).

## 2. Goals & Non-Goals

### Goals
- [ ] [Primary capability or constraint that MUST be satisfied]
- [ ] [Performance, security, or cost target]
- [ ] [Operational requirement, e.g., zero-downtime migration]

### Non-Goals
- [Explicitly out of scope for v1 to prevent scope creep]
- [Future optimizations deferred until traffic justifies them]

## 3. Traffic, Scale & Data Assumptions

*Paste or adapt values directly from ScaleCost ("Copy Markdown" button).*

| Dimension | Launch (M1) | Expected (M6) | Peak / Growth (M12) | Notes |
| :--- | ---: | ---: | ---: | :--- |
| Requests / Day | 10,000 | 100,000 | 1,000,000 | 30-day month |
| Avg RPS | 0.12 | 1.16 | 11.6 | `req_per_day ÷ 86,400` |
| Peak RPS (3x) | 0.35 | 3.47 | 34.7 | Burst planning baseline |
| Read : Write Ratio | 90 : 10 | 85 : 15 | 85 : 15 | Drives caching strategy |
| Avg Payload Size | 25 KB | 25 KB | 25 KB | Uncompressed JSON/HTML |
| Monthly Egress | 7.2 GB | 71.5 GB | 715.3 GB | After compression if enabled |
| Storage Added / Mo | 10 GB | 50 GB | 500 GB | Hot + archive retention |
| % Requests Calling LLM | 20% | 25% | 30% | Async vs. sync split |
| Avg Tokens (In / Out) | 1,500 / 300 | 1,500 / 300 | 2,000 / 350 | Include tool definitions |

## 4. Proposed Architecture

### High-Level Diagram Outline

```text
[Clients / Web / Mobile]
          │
          ▼
   [CDN / Edge WAF]  ────► Static Assets / Zero-Egress Object Storage
          │
          ▼
   [API Gateway / LB] ──► Rate Limiter (Per-Tenant Token Bucket)
          │
          ▼
   [Stateless App Cluster]
      ├──► [Redis Cache]        (Hot reads, idempotency keys, semantic LLM cache)
      ├──► [Primary DB + Pool]  (PgBouncer / RDS Proxy; read replica at >25 peak RPS)
      └──► [Async Queue]        (Background jobs, Batch LLM calls, retries/DLQ)
                │
                ▼
         [LLM Router Worker] ──► Budget Model (default) / Frontier Model (escalations)
```

### Key Design Decisions & Tradeoffs

| Decision | Chosen Option | Alternatives Considered | Why This Wins Here |
| :--- | :--- | :--- | :--- |
| Primary Datastore | Managed Postgres | DynamoDB / MongoDB | Relational integrity, simpler ops, JSONB flexibility |
| LLM Strategy | Tiered router + cache | Single frontier model | Cuts spend 60–85% with <1% quality delta |
| Async Processing | Queue + Batch API | Synchronous inline | Keeps p95 fast, captures 50% token discount |
| Caching Layer | Redis + Edge CDN | No cache / in-memory | Protects DB during 3x traffic bursts |

### API / Schema Sketch

```http
POST /v1/resource
Idempotency-Key: <uuid>
Content-Type: application/json

{
  "tenant_id": "org_123",
  "input": "...",
  "mode": "sync | async"
}
```

## 5. Monthly Cost Breakdown

*Paste the Markdown table directly from ScaleCost.*

| Category | Monthly (USD) | Share | Optimization Lever |
| :--- | ---: | ---: | :--- |
| Compute & DB | $40.63 | 7.3% | Autoscale on CPU/queue depth; reserve after baseline stabilizes |
| Storage | $1.15 | 0.2% | Lifecycle tiering to archive after 90 days |
| Egress (100 GB free, $0.09/GB) | $0.00 | 0.0% | Brotli compression + zero-egress object storage |
| LLM API (Gemini 3.1 Flash-Lite) | $517.50 | 92.5% | Prefix prompt caching, max_tokens cap, Batch API |
| **Total** | **$559.28** | **100.0%** | **Unit cost: $0.19 per 1K requests** |

### Budget Guardrails
- Soft alert at **80%** of monthly projected spend.
- Hard circuit-breaker or model downgrade at **120%** daily anomaly threshold.

## 6. Failure Modes, Bottlenecks & Mitigations

| Failure Mode / Bottleneck | Likelihood | Impact | Mitigation / Fallback |
| :--- | :--- | :--- | :--- |
| Upstream LLM 429 / outage | High | Medium | Exponential backoff + jitter, provider fallback, degraded non-AI mode |
| DB connection exhaustion during spike | Medium | High | PgBouncer/RDS Proxy, strict statement timeouts, read replicas |
| Runaway token usage (loop / huge prompt) | Medium | High | Per-request `max_tokens` cap, prompt truncation, per-tenant daily quota |
| Egress bill shock from large payloads | Low | Medium | Brotli compression, pagination, signed CDN/object-storage URLs |
| Cache stampede on cold start | Medium | Medium | Request coalescing (singleflight), jittered TTLs |

## 7. Security, Privacy & Compliance

- **Data classification:** Does any payload contain PII, secrets, or regulated data?
- **LLM data handling:** Confirm zero-training / enterprise retention settings with API providers.
- **AuthZ:** Tenant isolation enforced at query/RLS layer and cache key prefix (`tenant:{id}:...`).
- **Rate limiting:** Per-API-key + per-IP limits on all LLM-backed endpoints.

## 8. Rollout, Migration & Monitoring Plan

### Rollout Phases
1. **Shadow / Dark Launch (1–3 days):** Compare latency, error rate, and token cost without exposing to users.
2. **Canary (5% → 25% → 100%):** Gate each step on SLOs remaining green for 24 hours.
3. **Rollback Trigger:** Error rate > 1% for 5 min, p95 latency > 2× baseline, or hourly LLM spend > 3× forecast.

### Key Dashboards & Alerts
- **Golden Signals:** RPS, error rate (4xx/5xx), p50/p95/p99 latency, saturation (CPU/DB pool/queue lag).
- **LLM Telemetry:** Tokens in/out/cached per endpoint, cache hit rate %, cost per resolved request, 429 rate.
- **Storage & Egress:** Daily GB written, egress GB/day, top 5 endpoints by response bytes.

## 9. Open Questions

- [ ] [Question 1 — Owner — Due Date]
- [ ] [Question 2 — Owner — Due Date]

---

*Included with ScaleCost Pro Architecture Kit (v1.0).*
