#!/usr/bin/env bash
# Copy-paste cURL examples for all 5 live zclxsss Apify Actors.
#
# Usage:
#   export APIFY_TOKEN="apify_api_xxxxxxxxxxxxxxxxxxxxxxxxxxxx"
#   bash examples/curl/examples.sh kyb
#   bash examples/curl/examples.sh monitor
#   bash examples/curl/examples.sh geo
#   bash examples/curl/examples.sh eprel
#   bash examples/curl/examples.sh medtech
#   bash examples/curl/examples.sh all

set -euo pipefail

if [[ -z "${APIFY_TOKEN:-}" ]]; then
  echo "Error: APIFY_TOKEN environment variable is required." >&2
  echo "Export it first: export APIFY_TOKEN=\"apify_api_...\"" >&2
  exit 1
fi

run_kyb() {
  echo "=== 1. EU/UK Trade & Customs KYB Verifier ==="
  curl -sS -X POST \
    "https://api.apify.com/v2/acts/zclxsss~eu-trade-kyb-verifier/run-sync-get-dataset-items?timeout=120" \
    -H "Authorization: Bearer ${APIFY_TOKEN}" \
    -H "Content-Type: application/json" \
    -d '{
      "entities": [
        {
          "referenceId": "SUP-001",
          "companyName": "SAP SE",
          "countryCode": "DE",
          "vatNumber": "DE143454214",
          "lei": "529900D6BF99LW9R2E68"
        }
      ],
      "enableSanctionsCheck": true,
      "maxConcurrency": 2
    }'
  echo ""
}

run_monitor() {
  echo "=== 2. API & MCP Breaking-Change Monitor ==="
  curl -sS -X POST \
    "https://api.apify.com/v2/acts/zclxsss~api-mcp-breaking-change-monitor/run-sync-get-dataset-items?timeout=120" \
    -H "Authorization: Bearer ${APIFY_TOKEN}" \
    -H "Content-Type: application/json" \
    -d '{
      "targets": [
        {
          "id": "petstore-openapi",
          "name": "Swagger Petstore OpenAPI 3.0",
          "type": "openapi",
          "url": "https://petstore3.swagger.io/api/v3/openapi.json"
        }
      ],
      "snapshotStoreName": "api-mcp-monitor-snapshots",
      "updateBaseline": true,
      "notifyOn": "BREAKING_ONLY"
    }'
  echo ""
}

run_geo() {
  echo "=== 3. AI-Agent Readiness, GEO & MCP/A2A Security Auditor ==="
  curl -sS -X POST \
    "https://api.apify.com/v2/acts/zclxsss~ai-geo-mcp-readiness-auditor/run-sync-get-dataset-items?timeout=120" \
    -H "Authorization: Bearer ${APIFY_TOKEN}" \
    -H "Content-Type: application/json" \
    -d '{
      "domains": ["stripe.com", "anthropic.com"],
      "checkLlmsFull": true,
      "maxConcurrency": 2,
      "requestTimeoutSecs": 12
    }'
  echo ""
}

run_eprel() {
  echo "=== 4. EU EPREL + Google Merchant Compliance Enricher ==="
  curl -sS -X POST \
    "https://api.apify.com/v2/acts/zclxsss~eu-eprel-merchant-compliance-enricher/run-sync-get-dataset-items?timeout=120" \
    -H "Authorization: Bearer ${APIFY_TOKEN}" \
    -H "Content-Type: application/json" \
    -d '{
      "products": [
        {
          "sku": "TYRE-MICHELIN-1375639",
          "eprelId": "1375639",
          "declaredEnergyClass": "A",
          "title": "MICHELIN E PRIMACY AC 245/45R19 102Y XL",
          "price": "199.00 EUR"
        },
        {
          "sku": "TYRE-LANDSAIL-1849302",
          "certification": "EC:EPREL:1849302",
          "title": "Landsail RapidDragon SUV 235/50 R19 99V",
          "price": "115.00 EUR"
        }
      ],
      "ficheLanguage": "EN",
      "requireRepairabilityForMobile": true
    }'
  echo ""
}

run_medtech() {
  echo "=== 5. Global MedTech & Pharma Regulatory Monitor ==="
  curl -sS -X POST \
    "https://api.apify.com/v2/acts/zclxsss~medtech-pharma-regulatory-monitor/run-sync-get-dataset-items?timeout=120" \
    -H "Authorization: Bearer ${APIFY_TOKEN}" \
    -H "Content-Type: application/json" \
    -d '{
      "enableUkMhra": true,
      "mhraDocumentTypes": ["medical_safety_alert", "drug_safety_update"],
      "enableHealthCanadaRecalls": true,
      "enableEuEudamed": false,
      "maxRecordsPerSource": 5,
      "onlyNewSinceLastRun": false
    }'
  echo ""
}

MODE="${1:-kyb}"
case "${MODE}" in
  kyb) run_kyb ;;
  monitor) run_monitor ;;
  geo) run_geo ;;
  eprel) run_eprel ;;
  medtech) run_medtech ;;
  all)
    run_kyb
    run_monitor
    run_geo
    run_eprel
    run_medtech
    ;;
  *)
    echo "Unknown mode '${MODE}'. Use: kyb | monitor | geo | eprel | medtech | all" >&2
    exit 1
    ;;
esac
