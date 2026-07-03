param(
    [switch]$Build,
    [string]$BinaryPath,
    [string]$ReportDir = "docs\report\manual-audit"
)

$ErrorActionPreference = "Stop"
$RootDir = Split-Path -Parent $PSScriptRoot
. "$RootDir\scripts\lib\report.ps1"

if (-not (Get-Command jq -ErrorAction SilentlyContinue)) { throw "ERROR: jq is required" }

if ($Build) {
    Write-Host "Building mcp_runtime binary..."
    Push-Location $RootDir
    & cargo build --bin mcp_runtime
    Pop-Location
    if ($LASTEXITCODE -ne 0) { throw "cargo build failed" }
    $BinaryPath = "$RootDir\target\debug\mcp_runtime.exe"
} elseif ([string]::IsNullOrEmpty($BinaryPath)) {
    if (Test-Path "$RootDir\target\debug\mcp_runtime.exe") {
        $BinaryPath = "$RootDir\target\debug\mcp_runtime.exe"
    } elseif (Test-Path "$RootDir\target\release\mcp_runtime.exe") {
        $BinaryPath = "$RootDir\target\release\mcp_runtime.exe"
    } else {
        throw "No mcp_runtime binary found. Use -Build or -BinaryPath."
    }
}

if (-not (Test-Path $BinaryPath)) { throw "Binary not found: $BinaryPath" }
Write-Host "MCP binary: $BinaryPath"

$Global:REPORT_DIR = $ReportDir
Initialize-ReportDirs "mcp"

$Script:NEXT_ID = 1
$Script:TOTAL_CALLS = 0
$Script:CURRENT_PHASE = ""
$Script:ALL_RESULTS = @{ Protocol = $null; ServerName = $null; ServerVersion = $null; Tools = @() }
$Script:PHASE_ERRORS_JSON = "{}"
$Script:PHASE_RESULTS = @{}
$Script:PREV_METRICS = "{}"

function Get-Id {
    $id = $Script:NEXT_ID
    $Script:NEXT_ID++
    return $id
}

function Invoke-McpDirect {
    param([string]$Method, [string]$Params = '{}')
    $id = Get-Id
    $Script:TOTAL_CALLS++
    $request = jq -nc --argjson id "$id" --arg method "$Method" --argjson params "$Params" '{ jsonrpc: "2.0", id: $id, method: $method, params: $params }'
    
    # Run binary and capture output
    $raw = $request | & $BinaryPath 2>&1
    $raw = $raw -join "`n"
    if ([string]::IsNullOrEmpty($raw)) {
        Add-PhaseError $request "Empty response" ""
        return $null
    }
    
    $err = $raw | jq -r '.error // empty'
    if (-not [string]::IsNullOrEmpty($err) -and $err -ne "null") {
        $code = $err | jq -r '.code'
        $msg = $err | jq -r '.message'
        Add-PhaseError $request "$code: $msg" $raw
        return $null
    }
    
    $result = $raw | jq -c '.result // empty'
    if ([string]::IsNullOrEmpty($result) -or $result -eq "null") { return $null }
    return $result
}

function Invoke-McpTool {
    param([string]$Name, [string]$Arguments = '{}')
    $id = Get-Id
    $Script:TOTAL_CALLS++
    $request = jq -nc --argjson id "$id" --arg name "$Name" --argjson arguments "$Arguments" '{ jsonrpc: "2.0", id: $id, method: "tools/call", params: {name: $name, arguments: $arguments} }'
    
    $raw = $request | & $BinaryPath 2>&1
    $raw = $raw -join "`n"
    if ([string]::IsNullOrEmpty($raw)) {
        Add-PhaseError $request "Empty response" ""
        return $null
    }
    
    $err = $raw | jq -r '.error // empty'
    if (-not [string]::IsNullOrEmpty($err) -and $err -ne "null") {
        $code = $err | jq -r '.code'
        $msg = $err | jq -r '.message'
        Add-PhaseError $request "$code: $msg" $raw
        return $null
    }
    
    $result = $raw | jq -c '.result // empty'
    if ([string]::IsNullOrEmpty($result) -or $result -eq "null") { return $null }
    return $result
}

function Invoke-Phase1ToolHealth {
    $Script:CURRENT_PHASE = "01-tool-health"
    Write-Host "Phase 1: Tool Health..."
    $start = Get-Date
    $checks = '[]'
    
    $initParams = jq -nc '{ protocolVersion: "2024-11-05", capabilities: {}, clientInfo: {name: "mcp-discover", version: "1.0"} }'
    $initResult = Invoke-McpDirect "initialize" $initParams
    $protocolVer = "--"; $serverName = "--"; $serverVer = "--"
    
    if ($initResult) {
        $protocolVer = $initResult | jq -r '.protocolVersion // "?"'
        $serverName = $initResult | jq -r '.serverInfo.name // "?"'
        $serverVer = $initResult | jq -r '.serverInfo.version // "?"'
        $checks = $checks | jq --arg pv "$protocolVer" '. += [{"Name": "Initialize", "Status": "pass", "Detail": "Protocol \($pv)"}]'
    } else {
        $checks = $checks | jq '. += [{"Name": "Initialize", "Status": "fail", "Detail": "No response"}]'
    }

    $toolsResult = Invoke-McpDirect "tools/list" "{}"
    $tools = '[]'
    if ($toolsResult) {
        $tools = $toolsResult | jq -c '.tools // []'
        $tc = $tools | jq 'length'
        $checks = $checks | jq --argjson tc "$tc" '. += [{"Name": "Tools/List", "Status": "pass", "Detail": "\($tc) tools found"}]'
    } else {
        $checks = $checks | jq '. += [{"Name": "Tools/List", "Status": "fail", "Detail": "No tools returned"}]'
    }

    $end = Get-Date
    $duration = [math]::Round(($end - $start).TotalSeconds)
    $errorCount = (Get-PhaseErrorsJson "01-tool-health") | jq 'length'
    
    $hasFail = $checks | jq '[.[] | select(.Status == "fail")] | length'
    $status = if ($hasFail -gt 0) { "❌ FAIL" } else { "✅ PASS" }
    
    $toolRows = $tools | jq -r '[to_entries[] | "| \(.key + 1) | \"\(.value.name)\" | " + (if .value.inputSchema and .value.inputSchema.required then (.value.inputSchema.required | join(", ")) else "none" end) + " | ✅ |"] | join("\n")'
    
    $checksTable = Get-ChecksTable $checks
    $errorsTable = Get-ErrorsTable "01-tool-health"
    $analysis = Gen-PhaseAnalysis "01-tool-health" $checks
    $recs = Gen-PhaseRecs "01-tool-health" $checks
    
    $tc = $checks | jq 'length'
    $score = 0
    if ($tc -gt 0) { $score = [math]::Floor(($checks | jq '[.[] | select(.Status == "pass")] | length') * 100 / $tc) }
    if ($errorCount -gt 0) { $score -= ($errorCount * 5) }
    if ($score -lt 0) { $score = 0 }
    
    $reportVals = @{
        TIMESTAMP        = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        DURATION         = "${duration}s"
        STATUS           = $status
        SCORE            = $score
        TREND            = "→"
        ANALYSIS         = $analysis
        RECOMMENDATIONS  = $recs
        PROTOCOL_VERSION = $protocolVer
        SERVER_NAME      = $serverName
        SERVER_VERSION   = $serverVer
        TOOL_COUNT       = ($tools | jq 'length')
        TOOLS_TABLE      = $toolRows
        CHECKS_TABLE     = $checksTable
        ERRORS_TABLE     = $errorsTable
    }
    Write-Report "01-tool-health.md" "01-tool-health.md" ($reportVals | ConvertTo-Json -Depth 5) | Out-Null
    
    $Script:PHASE_RESULTS["01-tool-health"] = @{ Status = $status; Errors = $errorCount; Duration = $duration; Score = $score } | ConvertTo-Json -Compress
    Write-Host "  → Score: $score/100 — $status (${duration}s)"
}

function Invoke-Phase2OrgAssessment {
    $Script:CURRENT_PHASE = "02-organization-assessment"
    Write-Host "Phase 2: Organization Assessment Test..."
    $start = Get-Date
    $checks = '[]'
    
    $res = Invoke-McpTool "organization_assessment" '{"task": "Evaluate database migration"}'
    if ($res -match "Execution successful") {
        $checks = $checks | jq '. += [{"Name": "Valid Assessment", "Status": "pass", "Detail": "Execution successful"}]'
    } else {
        $checks = $checks | jq '. += [{"Name": "Valid Assessment", "Status": "fail", "Detail": "Unexpected response"}]'
    }

    $res = Invoke-McpTool "organization_assessment" '{}'
    if ($res) {
        $checks = $checks | jq '. += [{"Name": "Invalid Payload handling", "Status": "pass", "Detail": "Handled without crash"}]'
    } else {
        $checks = $checks | jq '. += [{"Name": "Invalid Payload handling", "Status": "fail", "Detail": "Server failed"}]'
    }
    
    $end = Get-Date
    $duration = [math]::Round(($end - $start).TotalSeconds)
    $errorCount = (Get-PhaseErrorsJson "02-organization-assessment") | jq 'length'
    
    $hasFail = $checks | jq '[.[] | select(.Status == "fail")] | length'
    $status = if ($hasFail -gt 0) { "❌ FAIL" } else { "✅ PASS" }
    
    $tc = $checks | jq 'length'
    $score = 0
    if ($tc -gt 0) { $score = [math]::Floor(($checks | jq '[.[] | select(.Status == "pass")] | length') * 100 / $tc) }
    if ($errorCount -gt 0) { $score -= ($errorCount * 5) }
    if ($score -lt 0) { $score = 0 }
    
    $checksTable = Get-ChecksTable $checks
    $errorsTable = Get-ErrorsTable "02-organization-assessment"
    $analysis = Gen-PhaseAnalysis "02-organization-assessment" $checks
    $recs = Gen-PhaseRecs "02-organization-assessment" $checks
    
    $reportVals = @{
        TIMESTAMP        = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        DURATION         = "${duration}s"
        STATUS           = $status
        SCORE            = $score
        TREND            = "→"
        ANALYSIS         = $analysis
        RECOMMENDATIONS  = $recs
        CHECKS_TABLE     = $checksTable
        ERRORS_TABLE     = $errorsTable
    }
    Write-Report "02-organization-assessment.md" "02-organization-assessment.md" ($reportVals | ConvertTo-Json -Depth 5) | Out-Null
    
    $Script:PHASE_RESULTS["02-organization-assessment"] = @{ Status = $status; Errors = $errorCount; Duration = $duration; Score = $score } | ConvertTo-Json -Compress
    Write-Host "  → Score: $score/100 — $status (${duration}s)"
}

Invoke-Phase1ToolHealth
Invoke-Phase2OrgAssessment

$allPhaseRows = ""
$allFailed = ""
$scoreSum = 0; $scoreCount = 0

foreach ($key in @("01-tool-health", "02-organization-assessment")) {
    if (-not $Script:PHASE_RESULTS.ContainsKey($key)) { continue }
    $pr = $Script:PHASE_RESULTS[$key] | ConvertFrom-Json
    $allPhaseRows += "| $key | $($pr.Score)/100 | $($pr.Status) | $($pr.Errors) | $($pr.Duration)s |`n"
    $scoreSum += $pr.Score
    $scoreCount++
    if (-not ($pr.Status -match "PASS") -and $pr.Status -ne "⬜ SKIPPED") {
        $allFailed += "- **$key**: $($pr.Status) ($($pr.Errors) errors)`n"
    }
}
$totalScore = if ($scoreCount -gt 0) { [math]::Floor($scoreSum / $scoreCount) } else { 0 }

$analysis = "✅ All phases completed."
$recs = "- ✅ No action required."
if (-not [string]::IsNullOrEmpty($allFailed)) { $analysis = "❌ Some phases failed."; $recs = "🔴 Fix failing tests." } else { $allFailed = "—" }

$summaryVals = @{
    TIMESTAMP          = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    STATUS             = if ($allFailed -ne "—") { "❌ FAIL" } else { "✅ PASS" }
    DURATION           = "0s"
    SCORE              = $totalScore
    TREND              = "→"
    PREV_SCORE         = "—"
    ANALYSIS           = $analysis
    RECOMMENDATIONS    = $recs
    PHASE_RESULTS_ROWS = $allPhaseRows
    FAILED_PHASES      = $allFailed
}
Write-Report "00-summary.md" "00-summary.md" ($summaryVals | ConvertTo-Json -Depth 5) | Out-Null

Write-Host "Report files:"
foreach ($f in (Get-ChildItem "$($Script:LATEST_DIR)\*.md" | Sort-Object Name)) {
    Write-Host "  $($f.FullName)"
}
