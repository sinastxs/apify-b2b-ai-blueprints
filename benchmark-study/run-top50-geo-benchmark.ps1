<#
.SYNOPSIS
    Runs the Top-50 SaaS AI-Readiness & GEO Benchmark Study via Apify and generates a publish-ready Markdown leaderboard.
.DESCRIPTION
    Windows PowerShell 5.1 compatible (UTF-8 without BOM). Reads domains from top50-saas-domains.json,
    executes the Apify Actor `zclxsss~ai-geo-mcp-readiness-auditor`, saves raw JSON to benchmark-results.json,
    and compiles verified aggregate statistics, Top 10 / Bottom 10 tables, and a full 50-domain leaderboard
    into benchmark-leaderboard.md.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\run-top50-geo-benchmark.ps1 -ApifyToken "apify_api_xxx"
.EXAMPLE
    $env:APIFY_TOKEN = "apify_api_xxx"
    powershell -ExecutionPolicy Bypass -File .\scripts\run-top50-geo-benchmark.ps1
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\run-top50-geo-benchmark.ps1 -SkipRun
#>
[CmdletBinding()]
param(
    [string]$ApifyToken = $env:APIFY_TOKEN,
    [string]$ActorId = 'zclxsss~ai-geo-mcp-readiness-auditor',
    [string]$DomainsFile = '',
    [string]$OutputDir = '',
    [int]$MaxConcurrency = 5,
    [int]$RequestTimeoutSecs = 15,
    [bool]$CheckLlmsFull = $true,
    [int]$PollIntervalSecs = 5,
    [int]$MaxWaitSecs = 600,
    [switch]$SkipRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Ensure TLS 1.2 for Windows PowerShell 5.1 HTTPS calls to api.apify.com
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ScriptRoot = $PSScriptRoot
if (-not $ScriptRoot) {
    $ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $OutputDir) {
    $OutputDir = [System.IO.Path]::GetFullPath((Join-Path $ScriptRoot '..\marketing\benchmark-study'))
}
if (-not $DomainsFile) {
    $DomainsFile = Join-Path $OutputDir 'top50-saas-domains.json'
}

$ResultsJsonPath = Join-Path $OutputDir 'benchmark-results.json'
$LeaderboardMdPath = Join-Path $OutputDir 'benchmark-leaderboard.md'
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$InvariantCulture = [System.Globalization.CultureInfo]::InvariantCulture

function Write-Utf8File {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Text
    )
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    [System.IO.File]::WriteAllText($Path, $Text, $Utf8NoBom)
}

function Format-Pct {
    param(
        [int]$Count,
        [int]$Total
    )
    if ($Total -le 0) { return '0.0%' }
    $pct = ($Count * 100.0) / $Total
    return ([string]::Format($InvariantCulture, '{0:F1}%', $pct))
}

function Get-NestedProp {
    param(
        [object]$Obj,
        [string[]]$Path
    )
    $cur = $Obj
    foreach ($segment in $Path) {
        if ($null -eq $cur) { return $null }
        $prop = $cur.PSObject.Properties[$segment]
        if ($null -eq $prop) { return $null }
        $cur = $prop.Value
    }
    return $cur
}

function Get-BotStatus {
    param(
        [object]$Record,
        [string]$BotName
    )
    $status = Get-NestedProp -Obj $Record -Path @('robotsAi', 'bots', $BotName, 'status')
    if ([string]::IsNullOrWhiteSpace([string]$status)) { return 'UNKNOWN' }
    return [string]$status
}

# 1. Load & validate domain list
if (-not (Test-Path -LiteralPath $DomainsFile)) {
    throw "Domains file not found: $DomainsFile"
}
$domainsRaw = [System.IO.File]::ReadAllText($DomainsFile, $Utf8NoBom)
$parsedDomains = $domainsRaw | ConvertFrom-Json
if ($parsedDomains -is [System.Array]) {
    $Domains = @($parsedDomains | ForEach-Object { [string]$_ } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
} elseif ($null -ne $parsedDomains.PSObject.Properties['domains']) {
    $Domains = @($parsedDomains.domains | ForEach-Object { [string]$_ } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
} else {
    throw "Unsupported JSON structure in $DomainsFile. Expected a JSON array of domain strings or an object with a 'domains' array."
}

if ($Domains.Count -eq 0) {
    throw "No domains found in $DomainsFile"
}
Write-Host ("Loaded {0} domains from {1}" -f $Domains.Count, $DomainsFile) -ForegroundColor Cyan

# 2. Execute Apify Actor run (unless -SkipRun)
$RunId = 'cached-local'
$RunStartedAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', $InvariantCulture)

if (-not $SkipRun) {
    if ([string]::IsNullOrWhiteSpace($ApifyToken)) {
        throw "Missing Apify API token. Pass -ApifyToken '<token>' or set `$env:APIFY_TOKEN before running."
    }

    $Headers = @{
        'Authorization' = "Bearer $ApifyToken"
        'Accept'        = 'application/json'
    }

    $PayloadObj = [ordered]@{
        domains            = $Domains
        checkLlmsFull      = $CheckLlmsFull
        maxConcurrency     = $MaxConcurrency
        requestTimeoutSecs = $RequestTimeoutSecs
    }
    $PayloadJson = $PayloadObj | ConvertTo-Json -Depth 5 -Compress

    $StartUrl = "https://api.apify.com/v2/acts/$ActorId/runs"
    Write-Host ("Starting Apify Actor run: {0} ({1} domains, concurrency={2})..." -f $ActorId, $Domains.Count, $MaxConcurrency) -ForegroundColor Yellow

    $StartResp = Invoke-RestMethod -Method Post -Uri $StartUrl -Headers $Headers -ContentType 'application/json; charset=utf-8' -Body $PayloadJson
    $RunData = $StartResp.data
    $RunId = [string]$RunData.id
    $DatasetId = [string]$RunData.defaultDatasetId
    if ($RunData.startedAt) {
        $RunStartedAt = [string]$RunData.startedAt
    }

    Write-Host ("Run started: id={0} | dataset={1}" -f $RunId, $DatasetId) -ForegroundColor Green

    $StatusUrl = "https://api.apify.com/v2/actor-runs/$RunId"
    $Elapsed = 0
    $TerminalStatuses = @('SUCCEEDED', 'FAILED', 'ABORTED', 'TIMED-OUT')
    $RunStatus = [string]$RunData.status

    while ($TerminalStatuses -notcontains $RunStatus) {
        if ($Elapsed -ge $MaxWaitSecs) {
            throw "Timed out waiting for Apify run $RunId after $MaxWaitSecs seconds (last status: $RunStatus)."
        }
        Start-Sleep -Seconds $PollIntervalSecs
        $Elapsed += $PollIntervalSecs
        $PollResp = Invoke-RestMethod -Method Get -Uri $StatusUrl -Headers $Headers
        $RunStatus = [string]$PollResp.data.status
        if ($PollResp.data.defaultDatasetId) {
            $DatasetId = [string]$PollResp.data.defaultDatasetId
        }
        Write-Host ("  [{0}s] Run status: {1}" -f $Elapsed, $RunStatus) -ForegroundColor Gray
    }

    if ($RunStatus -ne 'SUCCEEDED') {
        throw "Apify Actor run $RunId ended with status '$RunStatus'. Check Apify Console for logs."
    }

    $ItemsUrl = "https://api.apify.com/v2/datasets/$DatasetId/items?clean=true&format=json"
    Write-Host ("Downloading dataset items from dataset {0}..." -f $DatasetId) -ForegroundColor Cyan
    $DatasetItems = Invoke-RestMethod -Method Get -Uri $ItemsUrl -Headers $Headers

    if ($null -eq $DatasetItems) {
        $DatasetItems = @()
    } elseif ($DatasetItems -isnot [System.Array]) {
        $DatasetItems = @($DatasetItems)
    }

    $RawJson = $DatasetItems | ConvertTo-Json -Depth 15
    Write-Utf8File -Path $ResultsJsonPath -Text $RawJson
    Write-Host ("Saved {0} raw records to {1}" -f $DatasetItems.Count, $ResultsJsonPath) -ForegroundColor Green
} else {
    if (-not (Test-Path -LiteralPath $ResultsJsonPath)) {
        throw "-SkipRun specified, but cached results file does not exist: $ResultsJsonPath"
    }
    Write-Host ("Loading cached results from {0}..." -f $ResultsJsonPath) -ForegroundColor Cyan
    $CachedRaw = [System.IO.File]::ReadAllText($ResultsJsonPath, $Utf8NoBom)
    $ParsedCached = $CachedRaw | ConvertFrom-Json
    if ($ParsedCached -is [System.Array]) {
        $DatasetItems = @($ParsedCached)
    } else {
        $DatasetItems = @($ParsedCached)
    }
}

# 3. Filter domain audit records and compute verified aggregate statistics
$Records = @($DatasetItems | Where-Object {
    $rt = Get-NestedProp -Obj $_ -Path @('recordType')
    ($null -eq $rt) -or ([string]$rt -eq 'domain')
})

if ($Records.Count -eq 0) {
    throw "No domain audit records found in dataset results."
}

$Audited = @($Records | Where-Object { [string](Get-NestedProp -Obj $_ -Path @('status')) -eq 'AUDITED' })
$Unreachable = @($Records | Where-Object { [string](Get-NestedProp -Obj $_ -Path @('status')) -ne 'AUDITED' })
$Denominator = $Audited.Count
if ($Denominator -eq 0) { $Denominator = $Records.Count }

# Aggregate counts across audited domains
$GptBotBlocked = 0
$GptBotPartial = 0
$ClaudeBotBlocked = 0
$OaiSearchBlocked = 0
$PerplexityBlocked = 0
$GoogleExtendedBlocked = 0

$LlmsFound = 0
$LlmsValid = 0
$LlmsHtmlFallback = 0
$LlmsFullFound = 0

$A2aFound = 0
$A2aValid = 0
$TdmRepFound = 0
$TdmRepReserved = 0
$OAuthFound = 0
$McpManifestFound = 0
$HasJsonLd = 0

$ScoreValues = New-Object System.Collections.Generic.List[double]
$GradeCounts = [ordered]@{
    'A+' = 0
    'A'  = 0
    'B'  = 0
    'C'  = 0
    'D'  = 0
    'F'  = 0
}

foreach ($r in $Audited) {
    $score = [double](Get-NestedProp -Obj $r -Path @('overallScore'))
    $ScoreValues.Add($score)

    $grade = [string](Get-NestedProp -Obj $r -Path @('grade'))
    if ($GradeCounts.Contains($grade)) {
        $GradeCounts[$grade]++
    }

    $gpt = Get-BotStatus -Record $r -BotName 'GPTBot'
    if ($gpt -eq 'DISALLOWED') { $GptBotBlocked++ }
    elseif ($gpt -eq 'PARTIAL') { $GptBotPartial++ }

    if ((Get-BotStatus -Record $r -BotName 'ClaudeBot') -eq 'DISALLOWED') { $ClaudeBotBlocked++ }
    if ((Get-BotStatus -Record $r -BotName 'OAI-SearchBot') -eq 'DISALLOWED') { $OaiSearchBlocked++ }
    if ((Get-BotStatus -Record $r -BotName 'PerplexityBot') -eq 'DISALLOWED') { $PerplexityBlocked++ }
    if ((Get-BotStatus -Record $r -BotName 'Google-Extended') -eq 'DISALLOWED') { $GoogleExtendedBlocked++ }

    if ([bool](Get-NestedProp -Obj $r -Path @('llmsTxt', 'llmsTxt', 'found'))) { $LlmsFound++ }
    if ([bool](Get-NestedProp -Obj $r -Path @('llmsTxt', 'llmsTxt', 'validSpec'))) { $LlmsValid++ }
    if ([bool](Get-NestedProp -Obj $r -Path @('llmsTxt', 'llmsTxt', 'rejectedAsHtmlFallback'))) { $LlmsHtmlFallback++ }
    if ([bool](Get-NestedProp -Obj $r -Path @('llmsTxt', 'llmsFullTxt', 'found'))) { $LlmsFullFound++ }

    if ([bool](Get-NestedProp -Obj $r -Path @('wellKnown', 'a2a', 'found'))) { $A2aFound++ }
    if ([bool](Get-NestedProp -Obj $r -Path @('wellKnown', 'a2a', 'valid'))) { $A2aValid++ }
    if ([bool](Get-NestedProp -Obj $r -Path @('wellKnown', 'tdmrep', 'found'))) { $TdmRepFound++ }
    $tdmVal = Get-NestedProp -Obj $r -Path @('wellKnown', 'tdmrep', 'tdmReservation')
    if ($null -ne $tdmVal -and [int]$tdmVal -eq 1) { $TdmRepReserved++ }
    if ([bool](Get-NestedProp -Obj $r -Path @('wellKnown', 'oauthProtectedResource', 'found'))) { $OAuthFound++ }
    if ([bool](Get-NestedProp -Obj $r -Path @('wellKnown', 'mcpManifest', 'found'))) { $McpManifestFound++ }

    $jsonLdCount = [int](Get-NestedProp -Obj $r -Path @('schemaOrg', 'jsonLdBlockCount'))
    if ($jsonLdCount -gt 0) { $HasJsonLd++ }
}

# Mean and Median score
$MeanScore = 0.0
$MedianScore = 0.0
if ($ScoreValues.Count -gt 0) {
    $sum = 0.0
    foreach ($s in $ScoreValues) { $sum += $s }
    $MeanScore = $sum / $ScoreValues.Count
    $sortedScores = @($ScoreValues | Sort-Object)
    $mid = [int][Math]::Floor($sortedScores.Count / 2)
    if (($sortedScores.Count % 2) -eq 1) {
        $MedianScore = [double]$sortedScores[$mid]
    } else {
        $MedianScore = ([double]$sortedScores[$mid - 1] + [double]$sortedScores[$mid]) / 2.0
    }
}

$Ranked = @($Audited | Sort-Object -Property @{ Expression = { [double](Get-NestedProp -Obj $_ -Path @('overallScore')) }; Descending = $true }, @{ Expression = { [string](Get-NestedProp -Obj $_ -Path @('domain')) }; Ascending = $true })
$Top10 = @($Ranked | Select-Object -First 10)
$Bottom10 = @($Ranked | Select-Object -Last 10 | Sort-Object -Property @{ Expression = { [double](Get-NestedProp -Obj $_ -Path @('overallScore')) }; Ascending = $true }, @{ Expression = { [string](Get-NestedProp -Obj $_ -Path @('domain')) }; Ascending = $true })

function Format-DomainRow {
    param(
        [int]$Rank,
        [object]$Record
    )
    $dom = [string](Get-NestedProp -Obj $Record -Path @('domain'))
    $score = [int][Math]::Round([double](Get-NestedProp -Obj $Record -Path @('overallScore')))
    $grade = [string](Get-NestedProp -Obj $Record -Path @('grade'))
    $gpt = Get-BotStatus -Record $Record -BotName 'GPTBot'
    $oai = Get-BotStatus -Record $Record -BotName 'OAI-SearchBot'

    $llmsValidFlag = [bool](Get-NestedProp -Obj $Record -Path @('llmsTxt', 'llmsTxt', 'validSpec'))
    $llmsFoundFlag = [bool](Get-NestedProp -Obj $Record -Path @('llmsTxt', 'llmsTxt', 'found'))
    $llmsSpaFlag = [bool](Get-NestedProp -Obj $Record -Path @('llmsTxt', 'llmsTxt', 'rejectedAsHtmlFallback'))
    $llmsCell = if ($llmsValidFlag) { 'Valid' } elseif ($llmsFoundFlag) { 'Partial' } elseif ($llmsSpaFlag) { 'HTML Fallback' } else { 'Missing' }

    $a2aFlag = [bool](Get-NestedProp -Obj $Record -Path @('wellKnown', 'a2a', 'found'))
    $a2aCell = if ($a2aFlag) { 'Yes' } else { 'No' }

    $tdmFlag = [bool](Get-NestedProp -Obj $Record -Path @('wellKnown', 'tdmrep', 'found'))
    $tdmCell = if ($tdmFlag) { 'Yes' } else { 'No' }

    return ('| {0} | `{1}` | **{2}** | `{3}` | {4} | {5} | {6} | {7} | {8} |' -f $Rank, $dom, $score, $grade, $llmsCell, $gpt, $oai, $a2aCell, $tdmCell)
}

# 4. Build publish-ready Markdown report
$DateUtc = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd', $InvariantCulture)
$Sb = New-Object System.Text.StringBuilder

[void]$Sb.AppendLine("# Top 50 SaaS & Developer-Tool AI-Readiness Benchmark ($DateUtc)")
[void]$Sb.AppendLine()
[void]$Sb.AppendLine(('Automated live audit of **{0} public B2B SaaS, Developer Tool, and AI domains** (`{1}` audited, `{2}` unreachable) executed with [`zclxsss/ai-geo-mcp-readiness-auditor`](https://apify.com/zclxsss/ai-geo-mcp-readiness-auditor).' -f $Records.Count, $Audited.Count, $Unreachable.Count))
[void]$Sb.AppendLine()
[void]$Sb.AppendLine(('- **Audit Date (UTC):** `{0}`' -f $DateUtc))
[void]$Sb.AppendLine(('- **Apify Run ID:** `{0}`' -f $RunId))
[void]$Sb.AppendLine(('- **Mean Score:** **{0} / 100** | **Median Score:** **{1} / 100**' -f ([string]::Format($InvariantCulture, '{0:F1}', $MeanScore)), ([string]::Format($InvariantCulture, '{0:F1}', $MedianScore))))
[void]$Sb.AppendLine(('- **Grade Distribution:** `A+`: {0} | `A`: {1} | `B`: {2} | `C`: {3} | `D`: {4} | `F`: {5}' -f $GradeCounts['A+'], $GradeCounts['A'], $GradeCounts['B'], $GradeCounts['C'], $GradeCounts['D'], $GradeCounts['F']))
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('---')
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('## Key Benchmark Statistics')
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('| Signal / Standard | Domains | Share of Audited |')
[void]$Sb.AppendLine('| :--- | :---: | :---: |')
[void]$Sb.AppendLine(('| Blocking `GPTBot` (`DISALLOWED`) | {0} / {1} | **{2}** |' -f $GptBotBlocked, $Denominator, (Format-Pct -Count $GptBotBlocked -Total $Denominator)))
[void]$Sb.AppendLine(('| Partially restricting `GPTBot` (`PARTIAL`) | {0} / {1} | {2} |' -f $GptBotPartial, $Denominator, (Format-Pct -Count $GptBotPartial -Total $Denominator)))
[void]$Sb.AppendLine(('| Blocking `ClaudeBot` (`DISALLOWED`) | {0} / {1} | **{2}** |' -f $ClaudeBotBlocked, $Denominator, (Format-Pct -Count $ClaudeBotBlocked -Total $Denominator)))
[void]$Sb.AppendLine(('| Blocking `OAI-SearchBot` (`DISALLOWED`) | {0} / {1} | **{2}** |' -f $OaiSearchBlocked, $Denominator, (Format-Pct -Count $OaiSearchBlocked -Total $Denominator)))
[void]$Sb.AppendLine(('| Blocking `PerplexityBot` (`DISALLOWED`) | {0} / {1} | {2} |' -f $PerplexityBlocked, $Denominator, (Format-Pct -Count $PerplexityBlocked -Total $Denominator)))
[void]$Sb.AppendLine(('| Blocking `Google-Extended` (`DISALLOWED`) | {0} / {1} | {2} |' -f $GoogleExtendedBlocked, $Denominator, (Format-Pct -Count $GoogleExtendedBlocked -Total $Denominator)))
[void]$Sb.AppendLine(('| Valid `/llms.txt` (`llmstxt.org` spec) | {0} / {1} | **{2}** |' -f $LlmsValid, $Denominator, (Format-Pct -Count $LlmsValid -Total $Denominator)))
[void]$Sb.AppendLine(('| Any `/llms.txt` found (valid or partial) | {0} / {1} | {2} |' -f $LlmsFound, $Denominator, (Format-Pct -Count $LlmsFound -Total $Denominator)))
[void]$Sb.AppendLine(('| `/llms.txt` SPA `200 OK` HTML fallback trap | {0} / {1} | **{2}** |' -f $LlmsHtmlFallback, $Denominator, (Format-Pct -Count $LlmsHtmlFallback -Total $Denominator)))
[void]$Sb.AppendLine(('| `/llms-full.txt` found | {0} / {1} | {2} |' -f $LlmsFullFound, $Denominator, (Format-Pct -Count $LlmsFullFound -Total $Denominator)))
[void]$Sb.AppendLine(('| Google A2A Agent Card (`/.well-known/agent-card.json` or `agent.json`) | {0} / {1} | **{2}** |' -f $A2aFound, $Denominator, (Format-Pct -Count $A2aFound -Total $Denominator)))
[void]$Sb.AppendLine(('| EU AI Act / W3C `/.well-known/tdmrep.json` | {0} / {1} | **{2}** |' -f $TdmRepFound, $Denominator, (Format-Pct -Count $TdmRepFound -Total $Denominator)))
[void]$Sb.AppendLine(('| `tdmrep.json` actively reserving TDM (`tdm-reservation: 1`) | {0} / {1} | {2} |' -f $TdmRepReserved, $Denominator, (Format-Pct -Count $TdmRepReserved -Total $Denominator)))
[void]$Sb.AppendLine(('| RFC 9728 `/.well-known/oauth-protected-resource` | {0} / {1} | {2} |' -f $OAuthFound, $Denominator, (Format-Pct -Count $OAuthFound -Total $Denominator)))
[void]$Sb.AppendLine(('| `/.well-known/mcp.json` manifest | {0} / {1} | {2} |' -f $McpManifestFound, $Denominator, (Format-Pct -Count $McpManifestFound -Total $Denominator)))
[void]$Sb.AppendLine(('| Homepage Schema.org JSON-LD present | {0} / {1} | {2} |' -f $HasJsonLd, $Denominator, (Format-Pct -Count $HasJsonLd -Total $Denominator)))
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('---')
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('## Top 10 Highest-Scoring Domains')
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('| Rank | Domain | Score | Grade | `/llms.txt` | `GPTBot` | `OAI-SearchBot` | A2A Card | `tdmrep.json` |')
[void]$Sb.AppendLine('| :---: | :--- | :---: | :---: | :--- | :--- | :--- | :---: | :---: |')
$rank = 1
foreach ($row in $Top10) {
    [void]$Sb.AppendLine((Format-DomainRow -Rank $rank -Record $row))
    $rank++
}
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('## Bottom 10 Lowest-Scoring Audited Domains')
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('| Rank | Domain | Score | Grade | `/llms.txt` | `GPTBot` | `OAI-SearchBot` | A2A Card | `tdmrep.json` |')
[void]$Sb.AppendLine('| :---: | :--- | :---: | :---: | :--- | :--- | :--- | :---: | :---: |')
$bottomStart = $Ranked.Count
foreach ($row in $Bottom10) {
    [void]$Sb.AppendLine((Format-DomainRow -Rank $bottomStart -Record $row))
    $bottomStart--
}
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('---')
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('## Complete Leaderboard (All Audited Domains)')
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('| Rank | Domain | Score | Grade | `/llms.txt` | `GPTBot` | `OAI-SearchBot` | A2A Card | `tdmrep.json` |')
[void]$Sb.AppendLine('| :---: | :--- | :---: | :---: | :--- | :--- | :--- | :---: | :---: |')
$fullRank = 1
foreach ($row in $Ranked) {
    [void]$Sb.AppendLine((Format-DomainRow -Rank $fullRank -Record $row))
    $fullRank++
}

if ($Unreachable.Count -gt 0) {
    [void]$Sb.AppendLine()
    [void]$Sb.AppendLine('### Unreachable or Timed-Out Domains')
    [void]$Sb.AppendLine()
    foreach ($u in $Unreachable) {
        $uDom = [string](Get-NestedProp -Obj $u -Path @('domain'))
        $uErr = [string](Get-NestedProp -Obj $u -Path @('error'))
        [void]$Sb.AppendLine(('- `{0}`: {1}' -f $uDom, $uErr))
    }
}

[void]$Sb.AppendLine()
[void]$Sb.AppendLine('---')
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('## Methodology & Reproducibility')
[void]$Sb.AppendLine()
[void]$Sb.AppendLine('- **Domain Sample:** `top50-saas-domains.json` (50 public B2B SaaS, developer-tool, and AI domains).')
[void]$Sb.AppendLine('- **Public Endpoints Checked:** `/robots.txt` (12 AI crawlers with RFC 9309 rule evaluation), `/llms.txt`, `/llms-full.txt` (rejecting HTTP 200 HTML SPA fallbacks), homepage Schema.org JSON-LD & OpenGraph, `/.well-known/agent-card.json` & `/.well-known/agent.json` (Google A2A), `/.well-known/tdmrep.json` (W3C / EU AI Act Art. 53), `/.well-known/oauth-protected-resource` (RFC 9728), and `/.well-known/mcp.json`.')
[void]$Sb.AppendLine('- **Re-run Yourself:** Execute `scripts/run-top50-geo-benchmark.ps1` using [`zclxsss/ai-geo-mcp-readiness-auditor`](https://apify.com/zclxsss/ai-geo-mcp-readiness-auditor) (~$0.30 at $0.006/domain, covered by Apify Free Tier monthly credits).')

Write-Utf8File -Path $LeaderboardMdPath -Text $Sb.ToString()
Write-Host ("Generated publish-ready leaderboard: {0}" -f $LeaderboardMdPath) -ForegroundColor Green
Write-Host ("Summary: {0} audited | Mean={1:F1} | GPTBot blocked={2} | Valid /llms.txt={3} | A2A={4} | tdmrep.json={5}" -f $Audited.Count, $MeanScore, (Format-Pct -Count $GptBotBlocked -Total $Denominator), (Format-Pct -Count $LlmsValid -Total $Denominator), (Format-Pct -Count $A2aFound -Total $Denominator), (Format-Pct -Count $TdmRepFound -Total $Denominator)) -ForegroundColor Cyan
exit 0
