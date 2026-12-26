/**
 * Zero-dependency Node 22+ TypeScript examples for all 5 live zclxsss Apify Actors.
 *
 * Usage:
 *   export APIFY_TOKEN="apify_api_xxxxxxxxxxxxxxxxxxxxxxxxxxxx"
 *   node examples/typescript/kyb-and-geo.ts kyb
 *   node examples/typescript/kyb-and-geo.ts monitor
 *   node examples/typescript/kyb-and-geo.ts geo
 *   node examples/typescript/kyb-and-geo.ts eprel
 *   node examples/typescript/kyb-and-geo.ts medtech
 *   node examples/typescript/kyb-and-geo.ts all
 */

const APIFY_API_BASE = 'https://api.apify.com/v2/acts';

export interface KybEntityResult {
  referenceId: string | null;
  resolvedName: string | null;
  resolvedCountry: string | null;
  kybVerdict: 'VERIFIED' | 'PARTIAL' | 'REVIEW_REQUIRED' | 'INVALID' | 'UNAVAILABLE';
  riskScore: number;
  complianceFlags: string[];
  summary: string;
  vatStatus: string;
  vatNumber: string | null;
  viesConsultationNumber: string | null;
  eoriStatus: string;
  leiStatus: string;
  sanctionsStatus: string;
}

export interface ApiMcpMonitorResult {
  targetId: string;
  targetName: string;
  targetType: 'openapi' | 'mcp' | 'graphql';
  url: string;
  status:
    | 'BASELINE_CREATED'
    | 'UNCHANGED'
    | 'NON_BREAKING_CHANGE'
    | 'BREAKING_CHANGE'
    | 'SECURITY_ALERT'
    | 'FETCH_ERROR';
  breakingCount: number;
  securityAlertCount: number;
  deprecationCount: number;
  totalChanges: number;
  summary: string;
}

export interface GeoDomainAuditResult {
  recordType: 'domain' | 'mcp-server';
  domain?: string;
  serverUrl?: string;
  status: 'AUDITED' | 'UNREACHABLE';
  overallScore: number;
  grade: 'A+' | 'A' | 'B' | 'C' | 'D' | 'F';
  topIssues: string[];
  recommendations: string[];
  salesPitchHook?: string;
}

export interface EprelComplianceResult {
  sku: string | null;
  eprelId: string | null;
  eprelLookupStatus: 'FOUND' | 'NOT_FOUND' | 'UNAVAILABLE' | 'MISSING_ID';
  complianceStatus: 'COMPLIANT' | 'ACTION_REQUIRED' | 'NON_COMPLIANT' | 'UNAVAILABLE';
  complianceIssues: string[];
  declaredEnergyClass: string | null;
  energyClass: string | null;
  repairabilityClass: string | null;
  gmcCertificationCsv: string | null;
  labelSvgUrl: string | null;
  fichePdfUrl: string | null;
  summary: string;
}

export interface MedTechRegulatoryRecord {
  recordKey: string;
  jurisdiction: 'UK_MHRA' | 'CA_HEALTH_CANADA' | 'EU_EUDAMED';
  recordType: string;
  severity: 'CRITICAL' | 'HIGH' | 'MEDIUM' | 'INFO';
  title: string;
  publishedAt: string;
  url: string;
  regulatoryCodes: string[];
}

function getApiToken(): string {
  const token = process.env.APIFY_TOKEN;
  if (!token) {
    throw new Error('Missing APIFY_TOKEN environment variable. Get one at https://console.apify.com/settings/integrations');
  }
  return token;
}

async function runActorSync<TOutput>(
  actorSlug: string,
  input: Record<string, unknown>,
  timeoutSecs = 120,
): Promise<TOutput[]> {
  const token = getApiToken();
  const normalizedSlug = actorSlug.replace('/', '~');
  const url = `${APIFY_API_BASE}/${normalizedSlug}/run-sync-get-dataset-items?timeout=${timeoutSecs}`;

  const response = await fetch(url, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(input),
  });

  if (!response.ok) {
    const errorBody = await response.text();
    throw new Error(`Apify Actor ${actorSlug} failed (${response.status}): ${errorBody}`);
  }

  return (await response.json()) as TOutput[];
}

export async function runEuKybExample(): Promise<KybEntityResult[]> {
  return runActorSync<KybEntityResult>('zclxsss/eu-trade-kyb-verifier', {
    entities: [
      {
        referenceId: 'SUP-001',
        companyName: 'SAP SE',
        countryCode: 'DE',
        vatNumber: 'DE143454214',
        lei: '529900D6BF99LW9R2E68',
      },
      {
        referenceId: 'SUP-002',
        companyName: 'Siemens Aktiengesellschaft',
        countryCode: 'DE',
        vatNumber: 'DE129274202',
        lei: 'W38RGI023J3WT1HWRP32',
      },
    ],
    enableSanctionsCheck: true,
    maxConcurrency: 2,
  });
}

export async function runApiMcpMonitorExample(): Promise<ApiMcpMonitorResult[]> {
  return runActorSync<ApiMcpMonitorResult>('zclxsss/api-mcp-breaking-change-monitor', {
    targets: [
      {
        id: 'petstore-openapi',
        name: 'Swagger Petstore OpenAPI 3.0',
        type: 'openapi',
        url: 'https://petstore3.swagger.io/api/v3/openapi.json',
      },
    ],
    snapshotStoreName: 'api-mcp-monitor-snapshots',
    updateBaseline: true,
    notifyOn: 'BREAKING_ONLY',
  });
}

export async function runAiGeoAuditExample(): Promise<GeoDomainAuditResult[]> {
  return runActorSync<GeoDomainAuditResult>('zclxsss/ai-geo-mcp-readiness-auditor', {
    domains: ['stripe.com', 'anthropic.com'],
    checkLlmsFull: true,
    maxConcurrency: 2,
    requestTimeoutSecs: 12,
  });
}

export async function runEuEprelExample(): Promise<EprelComplianceResult[]> {
  return runActorSync<EprelComplianceResult>('zclxsss/eu-eprel-merchant-compliance-enricher', {
    products: [
      {
        sku: 'TYRE-MICHELIN-1375639',
        eprelId: '1375639',
        declaredEnergyClass: 'A',
        title: 'MICHELIN E PRIMACY AC 245/45R19 102Y XL',
        price: '199.00 EUR',
      },
      {
        sku: 'TYRE-LANDSAIL-1849302',
        certification: 'EC:EPREL:1849302',
        title: 'Landsail RapidDragon SUV 235/50 R19 99V',
        price: '115.00 EUR',
      },
    ],
    ficheLanguage: 'EN',
    requireRepairabilityForMobile: true,
  });
}

export async function runMedTechRegulatoryExample(): Promise<MedTechRegulatoryRecord[]> {
  return runActorSync<MedTechRegulatoryRecord>('zclxsss/medtech-pharma-regulatory-monitor', {
    enableUkMhra: true,
    mhraDocumentTypes: ['medical_safety_alert', 'drug_safety_update'],
    enableHealthCanadaRecalls: true,
    enableEuEudamed: false,
    maxRecordsPerSource: 5,
    onlyNewSinceLastRun: false,
  });
}

async function main(): Promise<void> {
  const mode = (process.argv[2] || 'kyb').toLowerCase();

  const runners: Record<string, () => Promise<unknown>> = {
    kyb: runEuKybExample,
    monitor: runApiMcpMonitorExample,
    geo: runAiGeoAuditExample,
    eprel: runEuEprelExample,
    medtech: runMedTechRegulatoryExample,
  };

  if (mode === 'all') {
    for (const [name, runner] of Object.entries(runners)) {
      console.log(`\n=== Running ${name} ===`);
      const items = await runner();
      console.log(JSON.stringify(items, null, 2));
    }
    return;
  }

  const selected = runners[mode];
  if (!selected) {
    console.error(`Unknown mode "${mode}". Use one of: kyb, monitor, geo, eprel, medtech, all`);
    process.exitCode = 1;
    return;
  }

  const items = await selected();
  console.log(JSON.stringify(items, null, 2));
}

const isDirectRun =
  typeof process !== 'undefined' &&
  Array.isArray(process.argv) &&
  process.argv[1]?.endsWith('kyb-and-geo.ts');

if (isDirectRun) {
  main().catch((err: unknown) => {
    console.error(err instanceof Error ? err.message : String(err));
    process.exitCode = 1;
  });
}
