# Apify B2B & AI Compliance Blueprints

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)
[![Apify Store](https://img.shields.io/badge/Apify%20Store-5%20Live%20Actors-00B388)](https://apify.com/zclxsss)
[![MCP Ready](https://img.shields.io/badge/MCP-mcp.apify.com-6E56CF)](./mcp-configs/README.md)
[![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-Ready-2088FF)](./github-actions)
[![Node.js](https://img.shields.io/badge/Node.js-22%2B%20Native%20TS-339933)](./examples/typescript/kyb-and-geo.ts)

Production-ready integration blueprints, **Model Context Protocol (MCP)** client configs, **GitHub Actions** CI/CD monitors, **Clay** & **Make.com** recipes, and zero-dependency **TypeScript / Python / cURL** starters for five official-registry B2B, compliance, and AI-infrastructure Apify Actors published under [`zclxsss`](https://apify.com/zclxsss).

Every Actor queries **official public registries or live protocol endpoints directly** (zero residential proxy markup, pay-per-event pricing starting at `$0.005/event`, and compatible with Claude Desktop, Cursor, Windsurf, GitHub Actions, Clay, Make.com, and n8n).

---

## Architecture

```mermaid
flowchart LR
    subgraph Clients["Trigger & Orchestration Layer"]
        IDE["Claude Desktop / Cursor / Windsurf<br/>(MCP Client Configs)"]
        GHA["GitHub Actions<br/>(Cron & PR Checks)"]
        REV["Clay / Make.com / n8n<br/>(RevOps & E-Commerce)"]
        SDK["TypeScript / Python / cURL<br/>(Backend Services)"]
    end

    subgraph Apify["Apify Cloud Platform"]
        MCP["mcp.apify.com<br/>(Streamable HTTP / OAuth)"]
        REST["api.apify.com/v2<br/>(run-sync-get-dataset-items)"]
    end

    subgraph Actors["5 Live Pay-Per-Event Actors (zclxsss/*)"]
        A1["eu-trade-kyb-verifier<br/>$0.008 / entity"]
        A2["api-mcp-breaking-change-monitor<br/>$0.01 / spec · $0.005 / alert"]
        A3["ai-geo-mcp-readiness-auditor<br/>$0.006 / domain · $0.01 / mcp"]
        A4["eu-eprel-merchant-compliance-enricher<br/>$0.005 / product"]
        A5["medtech-pharma-regulatory-monitor<br/>$0.015 / record"]
    end

    subgraph Sources["Official Registries & Live Protocol Endpoints"]
        S1["EU VIES VAT · EU EORI · GLEIF LEI · OFAC SDN"]
        S2["OpenAPI 3.x · Swagger 2.0 · GraphQL · Remote MCP"]
        S3["robots.txt (12 AI bots) · llms.txt · JSON-LD · A2A · RFC 9728"]
        S4["EU Commission EPREL API · GMC Feeds · Shopify"]
        S5["UK MHRA · Health Canada Recalls & DPD · EU EUDAMED"]
    end

    IDE --> MCP
    GHA --> REST
    REV --> REST
    SDK --> REST

    MCP --> Actors
    REST --> Actors

    A1 --> S1
    A2 --> S2
    A3 --> S3
    A4 --> S4
    A5 --> S5
```

---

## Live Apify Actors Quick-Start Matrix

| Actor | Official Sources & Capabilities | Pay-Per-Event Pricing | Blueprints Included |
| :--- | :--- | :--- | :--- |
| [**EU/UK Cross-Border Trade & Customs KYB Verifier**](https://apify.com/zclxsss/eu-trade-kyb-verifier) | EU VIES VAT (with statutory `requestIdentifier` consultation proof), EU EORI customs validation, GLEIF LEI lookup, optional OFAC SDN sanctions screening, deterministic `kybVerdict` & `riskScore` | `$0.008` / `entity-verified` | [MCP](./mcp-configs/README.md) · [Clay](./clay-and-make/clay-eu-kyb-enrichment-config.json) · [TS](./examples/typescript/kyb-and-geo.ts) · [Python](./examples/python/run_actors.py) · [cURL](./examples/curl/examples.sh) |
| [**API & MCP Breaking-Change Monitor**](https://apify.com/zclxsss/api-mcp-breaking-change-monitor) | Stateful snapshot diffing across OpenAPI 3.0/3.1, Swagger 2.0, GraphQL, and remote MCP servers (`tools/list`), plus prompt-injection / tool-poisoning rug-pull detection (`SECURITY_ALERT`) | `$0.01` / `spec-checked`<br>`$0.005` / `alert-dispatched` | [MCP](./mcp-configs/README.md) · [GitHub Action](./github-actions/api-mcp-breaking-change-watch.yml) · [TS](./examples/typescript/kyb-and-geo.ts) · [Python](./examples/python/run_actors.py) · [cURL](./examples/curl/examples.sh) |
| [**AI-Agent Readiness, GEO & MCP/A2A Security Auditor**](https://apify.com/zclxsss/ai-geo-mcp-readiness-auditor) | Audits 12 AI crawlers in `robots.txt`, `/llms.txt` & `/llms-full.txt`, Schema.org JSON-LD, Google A2A `agent.json`, EU AI Act `tdmrep.json`, RFC 9728 OAuth, and remote MCP tool security (`overallScore`, `grade`, `salesPitchHook`) | `$0.006` / `domain-audited`<br>`$0.01` / `mcp-server-audited` | [MCP](./mcp-configs/README.md) · [GitHub Action](./github-actions/ai-geo-pr-check.yml) · [Clay](./clay-and-make/clay-geo-enrichment-config.json) · [TS](./examples/typescript/kyb-and-geo.ts) · [Python](./examples/python/run_actors.py) · [cURL](./examples/curl/examples.sh) |
| [**EU EPREL + Google Merchant Compliance Enricher**](https://apify.com/zclxsss/eu-eprel-merchant-compliance-enricher) | Validates SKUs, Google Merchant feeds (CSV/TSV/XML), and Shopify stores against the European Commission EPREL API (including EU 2023/1669 smartphone/tablet repairability & battery cycles) and generates `EC:EPREL:` supplemental feed fields & label URLs | `$0.005` / `product-validated` | [MCP](./mcp-configs/README.md) · [Make.com](./clay-and-make/make-eu-eprel-scenario-blueprint.json) · [TS](./examples/typescript/kyb-and-geo.ts) · [Python](./examples/python/run_actors.py) · [cURL](./examples/curl/examples.sh) |
| [**Global MedTech & Pharma Regulatory Monitor**](https://apify.com/zclxsss/medtech-pharma-regulatory-monitor) | Monitors UK MHRA safety alerts & drug updates, Health Canada recalls & DPD, and EU EUDAMED devices/operators with Apify Key-Value Store cursoring (`onlyNewSinceLastRun`) and severity tagging | `$0.015` / `regulatory-record` | [MCP](./mcp-configs/README.md) · [GitHub Action](./github-actions/medtech-weekly-raqa-issue.yml) · [TS](./examples/typescript/kyb-and-geo.ts) · [Python](./examples/python/run_actors.py) · [cURL](./examples/curl/examples.sh) |

---

## Repository Structure

```text
apify-b2b-ai-blueprints/
├── README.md
├── LICENSE
├── .gitignore
├── mcp-configs/
│   ├── README.md
│   ├── claude_desktop_config.json
│   └── cursor-mcp.json
├── github-actions/
│   ├── api-mcp-breaking-change-watch.yml
│   ├── medtech-weekly-raqa-issue.yml
│   └── ai-geo-pr-check.yml
├── clay-and-make/
│   ├── clay-geo-enrichment-config.json
│   ├── clay-eu-kyb-enrichment-config.json
│   └── make-eu-eprel-scenario-blueprint.json
└── examples/
    ├── typescript/
    │   └── kyb-and-geo.ts
    ├── python/
    │   └── run_actors.py
    └── curl/
        └── examples.sh
```

---

## Prerequisites

1. Create a free [Apify account](https://console.apify.com/) (includes monthly free platform usage).
2. Copy your API token from **Apify Console -> Settings -> Integrations -> API tokens**.
3. Export it in your shell (never commit tokens into git):

```bash
export APIFY_TOKEN="apify_api_xxxxxxxxxxxxxxxxxxxxxxxxxxxx"
```

On Windows PowerShell:

```powershell
$env:APIFY_TOKEN = "apify_api_xxxxxxxxxxxxxxxxxxxxxxxxxxxx"
```

---

## 1. MCP Setup (Claude Desktop, Cursor, Windsurf)

Connect your AI coding assistant or desktop agent directly to `https://mcp.apify.com` pre-scoped to all 5 `zclxsss/*` Actors.

- **Claude Desktop:** copy [`mcp-configs/claude_desktop_config.json`](./mcp-configs/claude_desktop_config.json) into your Claude Desktop config file (authenticates via Apify OAuth through `mcp-remote` with zero hardcoded secrets).
- **Cursor / Windsurf:** copy [`mcp-configs/cursor-mcp.json`](./mcp-configs/cursor-mcp.json) to `.cursor/mcp.json` and export `APIFY_TOKEN` in your environment.

See [`mcp-configs/README.md`](./mcp-configs/README.md) for OS-specific config paths and ready-to-paste agent prompts for all 5 Actors.

---

## 2. GitHub Actions Setup (CI/CD & Scheduled Monitoring)

Copy any workflow from [`github-actions/`](./github-actions/) into your repository's `.github/workflows/` directory, then add `APIFY_TOKEN` under **Settings -> Secrets and variables -> Actions -> Repository secrets**.

| Workflow | Schedule / Trigger | What It Does |
| :--- | :--- | :--- |
| [`api-mcp-breaking-change-watch.yml`](./github-actions/api-mcp-breaking-change-watch.yml) | Daily `07:00 UTC` + manual dispatch | Calls `zclxsss~api-mcp-breaking-change-monitor` and automatically opens a labeled GitHub Issue (`breaking-change` and/or `security-alert`) whenever `BREAKING_CHANGE` or `SECURITY_ALERT` is detected. |
| [`medtech-weekly-raqa-issue.yml`](./github-actions/medtech-weekly-raqa-issue.yml) | Mondays `08:00 UTC` + manual dispatch | Calls `zclxsss~medtech-pharma-regulatory-monitor` with `onlyNewSinceLastRun: true` and opens a weekly RA/QA Issue digest for newly published `CRITICAL` and `HIGH` UK MHRA & Health Canada notices. |
| [`ai-geo-pr-check.yml`](./github-actions/ai-geo-pr-check.yml) | Pull requests + weekly schedule + manual dispatch | Calls `zclxsss~ai-geo-mcp-readiness-auditor` against `vars.PRODUCTION_DOMAIN` and writes a formatted GEO score, sub-score, AI crawler, and remediation table to `$GITHUB_STEP_SUMMARY`. |

---

## 3. Clay & Make.com Recipes

Import or paste the pre-wired HTTP enrichment configurations from [`clay-and-make/`](./clay-and-make/):

- **Clay GEO Outbound Enrichment ([`clay-geo-enrichment-config.json`](./clay-and-make/clay-geo-enrichment-config.json)):** Enriches lead domains with `overallScore`, `grade`, `topIssues`, and a personalized `salesPitchHook` for AI search / GEO agency outreach.
- **Clay EU KYB Verification ([`clay-eu-kyb-enrichment-config.json`](./clay-and-make/clay-eu-kyb-enrichment-config.json)):** Enriches B2B accounts or suppliers with `kybVerdict`, `riskScore`, `viesConsultationNumber`, `vatStatus`, `eoriStatus`, `leiStatus`, and `sanctionsStatus`.
- **Make.com EU EPREL Compliance Scenario ([`make-eu-eprel-scenario-blueprint.json`](./clay-and-make/make-eu-eprel-scenario-blueprint.json)):** Import directly via Make.com **Scenarios -> Create a new scenario -> More (...) -> Import Blueprint** to validate merchant feeds or product rows against EPREL and route `ACTION_REQUIRED` / `NON_COMPLIANT` SKUs to Slack + Google Sheets.

---

## 4. n8n Setup

All five Actors work natively in **n8n** using either the official **Apify** community node or a standard **HTTP Request** node pointing at the synchronous dataset endpoint:

```text
POST https://api.apify.com/v2/acts/zclxsss~<actor-name>/run-sync-get-dataset-items
Authorization: Bearer {{ $env.APIFY_TOKEN }}
Content-Type: application/json
```

Recommended n8n patterns:
1. **Schedule Trigger -> HTTP Request (`zclxsss~api-mcp-breaking-change-monitor`) -> IF (`status` in `BREAKING_CHANGE`, `SECURITY_ALERT`) -> Slack / Linear / Jira.**
2. **Webhook (CRM / ERP New Vendor) -> HTTP Request (`zclxsss~eu-trade-kyb-verifier`) -> Switch on `kybVerdict` (`VERIFIED`, `REVIEW_REQUIRED`, `INVALID`) -> ERP Update + Compliance Audit Log.**
3. **Schedule Trigger (Weekly) -> HTTP Request (`zclxsss~medtech-pharma-regulatory-monitor`, `onlyNewSinceLastRun: true`) -> Filter `severity` in `CRITICAL`, `HIGH` -> Email / Teams RA/QA Digest.**
4. **Google Sheets / Webhook -> HTTP Request (`zclxsss~eu-eprel-merchant-compliance-enricher`) -> Write back `gmcCertificationCsv`, `energyClass`, `repairabilityClass`, and `labelSvgUrl`.**

Set HTTP Request timeout to `120000` ms (`120s`) in n8n so synchronous batch runs complete cleanly.

---

## 5. SDK & CLI Quick Start

### TypeScript (Node 22+ zero-dependency `fetch`)

```bash
export APIFY_TOKEN="apify_api_xxx"
node examples/typescript/kyb-and-geo.ts kyb
node examples/typescript/kyb-and-geo.ts geo
node examples/typescript/kyb-and-geo.ts all
```

### Python 3.10+ (Standard library, zero external packages required)

```bash
export APIFY_TOKEN="apify_api_xxx"
python examples/python/run_actors.py kyb
python examples/python/run_actors.py medtech
python examples/python/run_actors.py all
```

### cURL

```bash
export APIFY_TOKEN="apify_api_xxx"
bash examples/curl/examples.sh kyb
bash examples/curl/examples.sh geo
```

---

## Security & Secret Hygiene

- Zero tokens or credentials are hardcoded anywhere in this repository.
- MCP configs use OAuth (`mcp-remote`) or `${env:APIFY_TOKEN}` environment interpolation.
- GitHub Actions workflows read `${{ secrets.APIFY_TOKEN }}` and scope `GITHUB_TOKEN` permissions minimally (`issues: write` or `contents: read`).

---

## License

Released under the [MIT License](./LICENSE).
