# Capacity Estimation Cheat Sheet

A scannable back-of-the-envelope reference for system design interviews, RFCs, and production sizing.

---

## 1. Time & Traffic Conversions

| Unit | Exact Value | Quick Mental Math |
| :--- | ---: | :--- |
| Seconds / minute | `60` | 60 |
| Seconds / hour | `3,600` | 3.6K |
| Seconds / day | `86,400` | ~100K (easy upper bound) |
| Seconds / month (30d) | `2,592,000` | ~2.5M |
| Seconds / year | `31,536,000` | ~30M |

### Requests/Day → QPS (RPS)

Formula: `Avg RPS = Requests/Day ÷ 86,400` · `Peak RPS = Avg RPS × 3` *(use 5–10× for consumer spikes or flash sales)*

| Requests / Day | Requests / Month (30d) | Avg RPS | Peak RPS (3x) | Typical Tier |
| ---: | ---: | ---: | ---: | :--- |
| 1,000 | 30K | 0.01 | 0.03 | Side project / MVP |
| 10,000 | 300K | 0.12 | 0.35 | Early SaaS / internal tool |
| 100,000 | 3M | 1.16 | 3.47 | Growing startup |
| 1,000,000 | 30M | 11.6 | 34.7 | Mid-scale prod (pool + cache) |
| 5,000,000 | 150M | 57.9 | 173.6 | High-scale (replicas + CDN) |
| 100,000,000 | 3B | 1,157 | 3,472 | Sharded / multi-region |

> **One-second rule:** `1M req/day ≈ 12 RPS avg` · `10M req/day ≈ 116 RPS avg` · `100M req/day ≈ 1,157 RPS avg`.

---

## 2. Storage & Data Size Rules of Thumb

| Data Unit | Typical Size | Notes |
| :--- | ---: | :--- |
| 1 ASCII character | 1 byte | UTF-8 text averages 1–1.2 B/char |
| 1 UUID / 64-bit ID | 16–36 bytes | Binary UUID = 16 B; string = 36 B |
| 1 JSON API record (small) | 0.5–2 KB | User profile, event, ticket metadata |
| 1 Typical API response | 5–50 KB | Use Brotli to shrink 60–75% |
| 1 LLM token (English) | ~4 chars | ~0.75 words (`1,000 tokens ≈ 750 words`) |
| 1 Compressed photo | 200 KB–2 MB | Serve from CDN / zero-egress storage |
| 1 Min HD video (1080p) | 60–150 MB | Depends on bitrate (8–20 Mbps) |
| 1,536-dim float32 embedding | 6 KB | Raw vector before index overhead (~1.5–2×) |

### Storage Powers of 10 / 2

| Unit | Approx Bytes | Real-World Anchor |
| :--- | ---: | :--- |
| **1 KB** | 10³ (`1,024`) | Short JSON object |
| **1 MB** | 10⁶ (`1,024²`) | ~1,000 short records |
| **1 GB** | 10⁹ (`1,024³`) | ~1M small records |
| **1 TB** | 10¹² (`1,024⁴`) | Fits on 1 single SSD node |
| **1 PB** | 10¹⁵ (`1,024⁵`) | Object storage / distributed lake |

### Compounding Storage Cost Check
```text
Month-12 run-rate = (GB added / month) × 12 × ($/GB-month)
```
- **Object storage (S3 Standard):** ~$0.023 / GB-month *(glacier/archive: ~$0.001–$0.004)*
- **Managed DB / SSD block:** ~$0.10–$0.15 / GB-month *(plus backups & replicas!)*
- **Zero-egress object storage (e.g., R2):** ~$0.015 / GB-month, **$0 egress**

---

## 3. Bandwidth & Egress Quick Math

```text
Monthly Egress (GiB) = (Monthly Requests × Avg Payload KB) ÷ 1,048,576
Billable Egress Cost = max(0, Egress GiB − 100) × $0.09
```

| Traffic × Payload | Monthly Egress | Monthly Egress Cost | Mitigation |
| :--- | ---: | ---: | :--- |
| 100K/day × 25 KB | 71.5 GB | $0.00 | Fits in 100 GB free tier |
| 1M/day × 25 KB | 715 GB | $55.37 | Enable Brotli → ~$14/mo |
| 1M/day × 100 KB | 2,861 GB | $248.49 | Compress + paginate + CDN |
| 5M/day × 50 KB | 7,153 GB | $634.73 | Move heavy payloads to edge/R2 |

> **Rule of thumb:** 100 Mbps ≈ 32 TB/month at full utilization · 1 Gbps ≈ 324 TB/month.

---

## 4. Cache Sizing (80 / 20 Rule)

Classic working-set rule: **20% of unique keys serve ~80% of read traffic.**

```text
Daily Unique Reads   = Read Req/Day × Unique-Key %
Cache Memory Needed  = Daily Unique Reads × 0.20 × Avg Entry Size (KB)
```

**Worked Example:** 1M read req/day, 100K unique items, 5 KB JSON payload:
- Working set: `100,000 × 0.20 × 5 KB = 100 MB` → **1 GB Redis instance** gives huge headroom for metadata + eviction buffers.

**Cache Hit Ratio Reality Check:**
- 90% hit rate cuts DB read load by **10×**.
- 99% hit rate cuts DB read load by **100×**.

---

## 5. Latency Numbers Every Engineer Should Know

| Operation | Typical Latency | Scale Analogy |
| :--- | ---: | :--- |
| L1 / L2 CPU cache | 1–5 ns | 1–5 sec |
| Main memory (RAM) read | ~100 ns | ~1.5 min |
| Same-DC Redis / Memcached GET | 0.2–1 ms | Hours |
| NVMe SSD random read | 0.05–0.15 ms | ~15 min |
| Indexed Postgres query (same AZ) | 1–5 ms | Days |
| Cross-AZ DB round-trip | 1–3 ms | Days |
| Same-region HTTP microservice call | 2–10 ms | Days–weeks |
| Cross-continent RTT (US ↔ EU / Asia) | 80–250 ms | Years |
| Budget LLM time-to-first-token (TTFT) | 200–800 ms | — |
| Frontier LLM full response (300–500 tok) | 2–10 sec | — |

> **Design takeaway:** One uncached cross-region DB hop or sequential LLM call wipes out every micro-optimization you make in application code.

---

## 6. LLM Throughput & Cost Anchors (2026)

| Metric | Fast Rule of Thumb |
| :--- | :--- |
| 1,000 words | ~1,333 tokens |
| Typical support / RAG call | 1,500 in / 300 out tokens |
| Agentic tool-use turn | 4,000–12,000 in / 400–1,000 out tokens |
| Prompt caching read discount | 50%–95% cheaper input tokens |
| Batch API discount | 50% off input + output (≤24h async) |
| Output-to-input price ratio | Usually **4×–6×** more expensive to generate |

---

*Included with ScaleCost Pro Architecture Kit (v1.0).*
