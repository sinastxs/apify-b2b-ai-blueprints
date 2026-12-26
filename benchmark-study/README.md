# Top 50 SaaS & Developer-Tool AI-Readiness Benchmark Study Kit

A reproducible quarterly research kit that audits 50 high-profile B2B SaaS, Developer Tool, and AI domains (`top50-saas-domains.json`) in a single Apify run (~**$0.30** at `$0.006/domain`, covered 16x over by Apify's **$5/month free tier**) and compiles a publish-ready Markdown leaderboard (`benchmark-leaderboard.md`) for Show HN, Dev.to, LinkedIn, and GitHub.

---

## What It Measures

Every domain is audited live via [`zclxsss/ai-geo-mcp-readiness-auditor`](https://apify.com/zclxsss/ai-geo-mcp-readiness-auditor) across four machine-readable layers:

1. **AI Crawler Governance (`/robots.txt`):** Evaluates 12 AI crawlers (`GPTBot`, `OAI-SearchBot`, `ChatGPT-User`, `ClaudeBot`, `Claude-Web`, `anthropic-ai`, `PerplexityBot`, `Google-Extended`, `Applebot-Extended`, `CCBot`, `Bytespider`, `Amazonbot`) using RFC 9309 specificity rules.
2. **`/llms.txt` & `/llms-full.txt` Spec Validity:** Checks `llmstxt.org` structure (H1, summary blockquote, H2 sections, links, token estimate) and explicitly flags **SPA `HTTP 200 OK` HTML fallback traps**.
3. **Structured Entity Metadata:** Extracts homepage Schema.org JSON-LD (`@graph`), authoritative `sameAs` links, canonical URL, and OpenGraph completeness.
4. **2026 Agent & Legal Discovery Manifests:** Checks Google A2A (`/.well-known/agent-card.json` & `/.well-known/agent.json`), EU AI Act Art. 53 / W3C TDM Reservation (`/.well-known/tdmrep.json`), RFC 9728 OAuth (`/.well-known/oauth-protected-resource`), and `/.well-known/mcp.json`.

---

## Files in This Kit

- [`top50-saas-domains.json`](./top50-saas-domains.json) — Curated list of 50 public SaaS, DevTool, and AI domains.
- [`../../scripts/run-top50-geo-benchmark.ps1`](../../scripts/run-top50-geo-benchmark.ps1) — Windows PowerShell 5.1 runner that invokes Apify REST API v2, polls completion, saves `benchmark-results.json`, and generates `benchmark-leaderboard.md`.
- `benchmark-results.json` *(generated on run)* — Full raw JSON dataset returned by the Actor for open reproducibility.
- `benchmark-leaderboard.md` *(generated on run)* — Publish-ready Markdown report with aggregate metrics, Top 10 / Bottom 10 tables, and the full 50-domain table.

---

## How to Run

### Prerequisites
- Windows PowerShell 5.1 (built into Windows 10/11).
- Free Apify API Token (from **Apify Console -> Settings -> API & Integrations**).

### Run Live Against All 50 Domains (~45–90 seconds, ~$0.30 free credit)

```powershell
$env:APIFY_TOKEN = "apify_api_YOUR_TOKEN_HERE"
powershell -ExecutionPolicy Bypass -File .\scripts\run-top50-geo-benchmark.ps1
```

Or pass the token directly via parameter:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\run-top50-geo-benchmark.ps1 -ApifyToken "apify_api_YOUR_TOKEN_HERE"
```

### Re-Generate the Markdown Report Locally (Zero API Credits)

If you want to tweak formatting or re-render `benchmark-leaderboard.md` from an existing `benchmark-results.json`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\run-top50-geo-benchmark.ps1 -SkipRun
```

---

## Quarterly Publishing Playbook

Original empirical datasets outperform promotional blog posts on developer channels. Run this benchmark once per quarter (e.g., Q1, Q2, Q3, Q4) and compare quarter-over-quarter deltas:

1. **Commit Raw Data + Report to GitHub:** Publish `benchmark-results.json` and `benchmark-leaderboard.md` in `apify-b2b-ai-blueprints` (or a dedicated public benchmark repo) so any engineer can verify every single row.
2. **Pull 3 Non-Obvious Findings:** Look at the real numbers in `benchmark-leaderboard.md`—for example, how many domains block `GPTBot` while allowing `OAI-SearchBot`, how many famous SaaS sites fall into the `/llms.txt` SPA `200 OK` HTML fallback trap, and real adoption rates of `agent-card.json` and `tdmrep.json`.
3. **Publish Across 4 Channels (Zero Ad Spend):**
   - **Dev.to / Hashnode:** Pair the live table with Pillar Article #3 (`../pillar-articles/03-geo-ai-agent-readiness-llms-txt-a2a-tdmrep-2026.md`).
   - **Show HN:** Submit the public GitHub report URL using Maker Comment Template B in [`../ZERO_BUDGET_PROMO_PLAYBOOK.md`](../ZERO_BUDGET_PROMO_PLAYBOOK.md).
   - **LinkedIn:** Post a clean screenshot of the Key Statistics + Top 10 table with a 5-bullet engineering takeaway (put the GitHub + Apify links in the first comment or cleanly at the end).
   - **`r/TechSEO` / `r/SEO`:** Post the full Top 10 + aggregate stats inline as a text post and invite domain owners to inspect their own sites free using `AI-Readiness X-Ray` or `ai-readiness-kit`.

---

## Ethical & Data Integrity Rules

- **Never fabricate or extrapolate numbers.** Publish only metrics emitted directly from a real `benchmark-results.json` run with its exact UTC date and Apify Run ID.
- **Public discovery files only.** The auditor reads standard public web manifests (`/robots.txt`, `/llms.txt`, `/.well-known/*`, homepage HTML) using a transparent User-Agent and low concurrency (`5` by default).
