# ScaleCost

**Zero-maintenance, 100% client-side System Design & Cloud/LLM Cost Estimator** — plus the downloadable **Pro Architecture Kit** bundle.

No backend. No database. No API keys. No build step.

---

## Folder Structure

```text
scalecost/
├── index.html                        # Main interactive ScaleCost web tool
├── pricing.json                      # Decoupled 2026 LLM API rates (per 1M tokens)
├── README.md                         # Setup, deploy, and pricing-update guide
├── .gitignore
├── scripts/
│   └── package-pro-kit.sh            # Zips pro-kit/ into dist/scalecost-pro-kit-v1.0.zip
└── pro-kit/
    ├── 01-system-design-rfc-template.md
    ├── 02-capacity-estimation-cheatsheet.md
    ├── 03-llm-cost-reduction-checklist.md
    ├── 04-cost-estimator-model.csv   # Spreadsheet-ready version matching index.html formulas
    └── README-PRO-KIT.md             # Buyer guide + changelog (v1.0)
```

---

## Quick Start (Local)

- **Instant mode (no server):** Double-click `index.html` or drag it into any browser. An inline fallback table mirrors `pricing.json` so it works seamlessly over `file://`.
- **Full mode (loads `pricing.json` live):**
  ```bash
  python3 -m http.server 8080
  # Open http://localhost:8080
  ```

---

## Deploy in 60 Seconds (Zero Build Step)

### Vercel
1. Push this repo to GitHub.
2. Import the repo at [vercel.com/new](https://vercel.com/new).
3. Leave **Framework Preset** as `Other`, **Build Command** empty, and **Output Directory** as `.`.
4. Click **Deploy**.

### Netlify
1. Drag and drop the `scalecost/` folder onto [app.netlify.com/drop](https://app.netlify.com/drop) (or connect the Git repo).
2. Leave **Build command** empty and **Publish directory** as `.`.
3. Click **Deploy site**.

### GitHub Pages
1. Push this repo to GitHub.
2. Go to **Settings → Pages**.
3. Under **Build and deployment**, select **Deploy from a branch**, pick `main` / `/ (root)`, and click **Save**.

---

## Updating LLM Pricing (10 Seconds)

All model rates live in **`pricing.json`** (USD per 1M tokens):

```json
{
  "id": "gemini-3.1-flash-lite",
  "name": "Gemini 3.1 Flash-Lite",
  "provider": "Google",
  "tier": "Budget",
  "contextWindow": "1M",
  "inputPer1M": 0.25,
  "cachedInputPer1M": 0.025,
  "outputPer1M": 1.50,
  "batchDiscount": 0.50,
  "note": "Fast, high-volume default for extraction, routing, and summarization."
}
```

1. Edit `pricing.json` and update `"updated"` plus the affected model rates.
2. Redeploy (or push to `main`). No UI changes needed.
3. *(Optional)* Mirror the same numbers into `FALLBACK_PRICING` inside `index.html` so direct `file://` opens stay in sync too.

---

## Packaging the Pro Architecture Kit

Run the included helper script to build a clean buyer zip archive:

```bash
./scripts/package-pro-kit.sh
```

Output:

```text
dist/scalecost-pro-kit-v1.0.zip
```

Upload this archive to your checkout provider (Lemon Squeezy, Gumroad, Polar, Stripe Payment Link, etc.), then replace `https://YOUR_CHECKOUT_URL` in `index.html` with your live checkout link.

---

## Cost Model Formulas

All formulas are identical in `index.html` and `pro-kit/04-cost-estimator-model.csv`:

- **Month:** 30 days (`86,400` sec/day, `2,592,000` sec/mo)
- **Avg RPS:** `Requests/Day ÷ 86,400` · **Peak RPS:** `Avg RPS × 3`
- **Compute & DB:** `$25.00 base + ($4.50 × Peak RPS)`
- **Storage:** `Storage Added (GB) × $0.023/GB-mo` *(12-mo cumulative run-rate shown alongside)*
- **Egress:** `max(0, Monthly Egress GiB − 100) × $0.09/GB` *(where `1 GiB = 1,048,576 KB`)*
- **LLM API:** `((Uncached In × R_in) + (Cached In × R_cache) + (Out × R_out)) ÷ 1M × (Batch ? 0.5 : 1)`

---

## Launch Checklist

1. Replace `https://YOUR_CHECKOUT_URL` in `index.html` with your checkout link (and update the footer feedback `mailto:` address if desired).
2. Deploy `scalecost/` to Vercel, Netlify, or GitHub Pages.

---

## Privacy

ScaleCost runs **100% client-side**. No inputs, estimates, or analytics are sent to any server.
