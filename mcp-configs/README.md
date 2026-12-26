# MCP Client Setup (30-Second Guide)

Connect **Claude Desktop**, **Cursor**, or **Windsurf** directly to the Apify hosted MCP server (`https://mcp.apify.com`) pre-scoped to all 5 live `zclxsss/*` B2B & AI compliance Actors.

Preloaded Actors in both configs:
- `zclxsss/eu-trade-kyb-verifier`
- `zclxsss/api-mcp-breaking-change-monitor`
- `zclxsss/ai-geo-mcp-readiness-auditor`
- `zclxsss/eu-eprel-merchant-compliance-enricher`
- `zclxsss/medtech-pharma-regulatory-monitor`

---

## Option A: Claude Desktop

### Method 1 — Local `claude_desktop_config.json` (OAuth via `mcp-remote`, Zero Hardcoded Tokens)

1. Open your Claude Desktop config file:
   - **macOS:** `~/Library/Application Support/Claude/claude_desktop_config.json`
   - **Windows:** `%APPDATA%\Claude\claude_desktop_config.json`
2. Paste the contents of [`claude_desktop_config.json`](./claude_desktop_config.json) (or merge `apify-b2b-ai-suite` into your existing `mcpServers` block).
3. Restart Claude Desktop. On first tool call, `mcp-remote` opens your browser for Apify OAuth sign-in.

### Method 2 — Claude Desktop Built-in Custom Connector (No Node.js Required)

In Claude Desktop **Settings -> Connectors -> Add custom connector**, paste the scoped remote MCP URL directly:

```text
https://mcp.apify.com/?tools=zclxsss/eu-trade-kyb-verifier,zclxsss/api-mcp-breaking-change-monitor,zclxsss/ai-geo-mcp-readiness-auditor,zclxsss/eu-eprel-merchant-compliance-enricher,zclxsss/medtech-pharma-regulatory-monitor
```

---

## Option B: Cursor & Windsurf

1. Export your Apify API token as an environment variable before launching your IDE:

   ```bash
   # macOS / Linux (add to ~/.zshrc or ~/.bashrc)
   export APIFY_TOKEN="apify_api_xxxxxxxxxxxxxxxxxxxxxxxxxxxx"
   ```

   ```powershell
   # Windows PowerShell (persist for current user)
   [Environment]::SetEnvironmentVariable("APIFY_TOKEN", "apify_api_xxxxxxxxxxxxxxxxxxxxxxxxxxxx", "User")
   ```

2. Copy [`cursor-mcp.json`](./cursor-mcp.json) to:
   - **Cursor (Project):** `.cursor/mcp.json`
   - **Cursor (Global):** `~/.cursor/mcp.json`
   - **Windsurf:** `~/.codeium/windsurf/mcp_config.json`
3. Reload MCP servers in your IDE settings. Verify that `apify-b2b-ai-suite` shows green with 5 Actor tools available.

---

## Copy-Paste Agent Prompts (One for Each Actor)

### 1. EU/UK Trade & Customs KYB Verifier
> "Use `zclxsss/eu-trade-kyb-verifier` to verify SAP SE (`DE143454214`, LEI `529900D6BF99LW9R2E68`) and Siemens AG (`DE129274202`, LEI `W38RGI023J3WT1HWRP32`) with OFAC sanctions screening enabled. Summarize each entity's `kybVerdict`, `riskScore`, `vatStatus`, `leiStatus`, and any compliance flags in a table."

### 2. API & MCP Breaking-Change Monitor
> "Run `zclxsss/api-mcp-breaking-change-monitor` against `https://petstore3.swagger.io/api/v3/openapi.json` (type `openapi`, id `petstore-openapi`) using snapshot store `api-mcp-monitor-snapshots`. Report the status, breaking change count, security alerts, and schema fingerprint."

### 3. AI-Agent Readiness, GEO & MCP/A2A Security Auditor
> "Audit `stripe.com` and `anthropic.com` with `zclxsss/ai-geo-mcp-readiness-auditor` (`checkLlmsFull: true`). Compare their `overallScore`, `grade`, sub-scores (`crawlerAccessScore`, `llmsTxtScore`, `structuredEntityScore`, `agentProtocolScore`), and top 3 remediation items."

### 4. EU EPREL + Google Merchant Compliance Enricher
> "Validate EPREL ID `1375639` (declared energy class `A`, SKU `TYRE-MICHELIN-1375639`) and certification `EC:EPREL:1849302` (SKU `TYRE-LANDSAIL-1849302`) using `zclxsss/eu-eprel-merchant-compliance-enricher` with `ficheLanguage: "EN"`. Return `complianceStatus`, `complianceIssues`, official `energyClass`, `gmcCertificationCsv`, and the official SVG label URL."

### 5. Global MedTech & Pharma Regulatory Monitor
> "Run `zclxsss/medtech-pharma-regulatory-monitor` with `enableUkMhra: true`, `enableHealthCanadaRecalls: true`, `onlyNewSinceLastRun: false`, and `maxRecordsPerSource: 10`. Group the returned records by `severity` (`CRITICAL`, `HIGH`, `MEDIUM`, `INFO`) and list title, jurisdiction, published date, and source URL."
