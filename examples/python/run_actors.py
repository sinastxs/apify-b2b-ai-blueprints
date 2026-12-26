#!/usr/bin/env python3
"""
Python 3.10+ quick-start examples for all 5 live zclxsss Apify Actors.

Uses Python's standard library (zero pip dependencies required). If you prefer
`requests`, replace `run_actor_sync()` with:

    resp = requests.post(url, headers=headers, json=payload, timeout=timeout_secs)
    resp.raise_for_status()
    return resp.json()

Usage:
    export APIFY_TOKEN="apify_api_xxxxxxxxxxxxxxxxxxxxxxxxxxxx"
    python examples/python/run_actors.py kyb
    python examples/python/run_actors.py monitor
    python examples/python/run_actors.py geo
    python examples/python/run_actors.py eprel
    python examples/python/run_actors.py medtech
    python examples/python/run_actors.py all
"""

from __future__ import annotations

import json
import os
import sys
import urllib.error
import urllib.request
from typing import Any

APIFY_API_BASE = "https://api.apify.com/v2/acts"


def get_api_token() -> str:
    token = os.environ.get("APIFY_TOKEN", "").strip()
    if not token:
        raise RuntimeError(
            "Missing APIFY_TOKEN environment variable. "
            "Get one at https://console.apify.com/settings/integrations"
        )
    return token


def run_actor_sync(
    actor_slug: str,
    payload: dict[str, Any],
    timeout_secs: int = 120,
) -> list[dict[str, Any]]:
    token = get_api_token()
    normalized_slug = actor_slug.replace("/", "~")
    url = f"{APIFY_API_BASE}/{normalized_slug}/run-sync-get-dataset-items?timeout={timeout_secs}"

    req = urllib.request.Request(
        url=url,
        data=json.dumps(payload).encode("utf-8"),
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
            "Accept": "application/json",
        },
        method="POST",
    )

    try:
        with urllib.request.urlopen(req, timeout=timeout_secs + 15) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"Apify Actor {actor_slug} failed ({exc.code}): {body}") from exc


def run_eu_kyb() -> list[dict[str, Any]]:
    """1. EU/UK Trade & Customs KYB Verifier ($0.008 / entity-verified)."""
    return run_actor_sync(
        "zclxsss/eu-trade-kyb-verifier",
        {
            "entities": [
                {
                    "referenceId": "SUP-001",
                    "companyName": "SAP SE",
                    "countryCode": "DE",
                    "vatNumber": "DE143454214",
                    "lei": "529900D6BF99LW9R2E68",
                },
                {
                    "referenceId": "SUP-002",
                    "companyName": "Siemens Aktiengesellschaft",
                    "countryCode": "DE",
                    "vatNumber": "DE129274202",
                    "lei": "W38RGI023J3WT1HWRP32",
                },
            ],
            "enableSanctionsCheck": True,
            "maxConcurrency": 2,
        },
    )


def run_api_mcp_monitor() -> list[dict[str, Any]]:
    """2. API & MCP Breaking-Change Monitor ($0.01 / spec-checked)."""
    return run_actor_sync(
        "zclxsss/api-mcp-breaking-change-monitor",
        {
            "targets": [
                {
                    "id": "petstore-openapi",
                    "name": "Swagger Petstore OpenAPI 3.0",
                    "type": "openapi",
                    "url": "https://petstore3.swagger.io/api/v3/openapi.json",
                }
            ],
            "snapshotStoreName": "api-mcp-monitor-snapshots",
            "updateBaseline": True,
            "notifyOn": "BREAKING_ONLY",
        },
    )


def run_ai_geo_auditor() -> list[dict[str, Any]]:
    """3. AI-Agent Readiness, GEO & MCP/A2A Security Auditor ($0.006 / domain)."""
    return run_actor_sync(
        "zclxsss/ai-geo-mcp-readiness-auditor",
        {
            "domains": ["stripe.com", "anthropic.com"],
            "checkLlmsFull": True,
            "maxConcurrency": 2,
            "requestTimeoutSecs": 12,
        },
    )


def run_eu_eprel_enricher() -> list[dict[str, Any]]:
    """4. EU EPREL + Google Merchant Compliance Enricher ($0.005 / product)."""
    return run_actor_sync(
        "zclxsss/eu-eprel-merchant-compliance-enricher",
        {
            "products": [
                {
                    "sku": "TYRE-MICHELIN-1375639",
                    "eprelId": "1375639",
                    "declaredEnergyClass": "A",
                    "title": "MICHELIN E PRIMACY AC 245/45R19 102Y XL",
                    "price": "199.00 EUR",
                },
                {
                    "sku": "TYRE-LANDSAIL-1849302",
                    "certification": "EC:EPREL:1849302",
                    "title": "Landsail RapidDragon SUV 235/50 R19 99V",
                    "price": "115.00 EUR",
                },
            ],
            "ficheLanguage": "EN",
            "requireRepairabilityForMobile": True,
        },
    )


def run_medtech_monitor() -> list[dict[str, Any]]:
    """5. Global MedTech & Pharma Regulatory Monitor ($0.015 / record)."""
    return run_actor_sync(
        "zclxsss/medtech-pharma-regulatory-monitor",
        {
            "enableUkMhra": True,
            "mhraDocumentTypes": ["medical_safety_alert", "drug_safety_update"],
            "enableHealthCanadaRecalls": True,
            "enableEuEudamed": False,
            "maxRecordsPerSource": 5,
            "onlyNewSinceLastRun": False,
        },
    )


def main() -> int:
    runners = {
        "kyb": run_eu_kyb,
        "monitor": run_api_mcp_monitor,
        "geo": run_ai_geo_auditor,
        "eprel": run_eu_eprel_enricher,
        "medtech": run_medtech_monitor,
    }

    mode = (sys.argv[1] if len(sys.argv) > 1 else "kyb").lower()

    if mode == "all":
        for name, fn in runners.items():
            print(f"\n=== Running {name} ===")
            print(json.dumps(fn(), indent=2, ensure_ascii=False))
        return 0

    if mode not in runners:
        print(
            f"Unknown mode '{mode}'. Choose from: kyb, monitor, geo, eprel, medtech, all",
            file=sys.stderr,
        )
        return 1

    result = runners[mode]()
    print(json.dumps(result, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
