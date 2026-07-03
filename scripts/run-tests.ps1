param(
    [switch]$Full,
    [switch]$SkipBuild
)
$WithMCP = $true

$ErrorActionPreference = "Continue"
$Global:Failures       = 0
$Global:Passes         = 0
$Global:FailureDetails = [System.Collections.Generic.List[object]]::new()
$Global:LastOutput     = @()
$Global:CurrentPhase   = ""
$RootDir  = Split-Path -Parent $PSScriptRoot
$TestTemp = Join-Path $env:TEMP "shreni-test-$([System.IO.Path]::GetRandomFileName())"

. "$RootDir\scripts\lib\report.ps1"

$Script:PHASE_ID = ""
$Script:PHASE_DURATION = $null
$Script:PHASE_CHECKS = @{}
$Script:PHASE_RESULTS = @{}
$Script:PREV_METRICS = "{}"
$Script:PHASE_ERRORS_JSON = "{}"
$Script:TEMPLATE_DIR = ""
$Script:LATEST_DIR = ""
$Script:ARCHIVE_DIR = ""
$Global:REPORT_DIR = "docs\report"

Initialize-ReportDirs "tests"

function Write-PhaseReport {
    param([string]$PId)
    $end = Get-Date
    $duration = [math]::Round(($end - $Script:PHASE_DURATION).TotalSeconds)
    $phaseChecks = if ($Script:PHASE_CHECKS.ContainsKey($PId)) { $Script:PHASE_CHECKS[$PId] } else { '[]' }
    $checksTable = Get-ChecksTable $phaseChecks
    $errorsTable = Get-ErrorsTable $PId
    $analysis = Gen-PhaseAnalysis $PId $phaseChecks
    $recs = Gen-PhaseRecs $PId $phaseChecks
    $total = $phaseChecks | jq 'length // 0'
    $ok = $phaseChecks | jq '[.[] | select(.Status == "pass")] | length'
    $fail = $phaseChecks | jq '[.[] | select(.Status == "fail")] | length'
    $score = if ($total -gt 0) { [math]::Floor($ok * 100 / $total) } else { 0 }
    $status = if ($fail -gt 0) { "❌ FAIL" } else { "✅ PASS" }
    $prevScore = Get-PrevMetric $PId "score"
    $trend = Trend-Between $score $prevScore
    $reportVals = @{
        TIMESTAMP        = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        DURATION         = "${duration}s"
        STATUS           = $status
        SCORE            = $score
        TREND            = $trend
        PREV_SCORE       = if ([string]::IsNullOrEmpty($prevScore)) { "—" } else { $prevScore }
        ANALYSIS         = $analysis
        RECOMMENDATIONS  = $recs
        CHECKS_TABLE     = $checksTable
        ERRORS_TABLE     = $errorsTable
        PASSES           = $ok
        FAILURES         = $fail
    }
    $reportValsJson = $reportVals | ConvertTo-Json -Depth 5
    Write-Report "${PId}.md" "${PId}.md" $reportValsJson | Out-Null
    $Script:PHASE_RESULTS[$PId] = @{
        Status = $status; Score = $score; Errors = $fail; Duration = $duration
    } | ConvertTo-Json -Compress
}

function Write-Pass {
    Write-Host "  OK $($args -join ' ')" -ForegroundColor Green
    $Global:Passes++
    $msg = $args -join ' '
    $pid = $Script:PHASE_ID
    $pc = if ($Script:PHASE_CHECKS.ContainsKey($pid)) { $Script:PHASE_CHECKS[$pid] } else { '[]' }
    $Script:PHASE_CHECKS[$pid] = $pc | jq --arg n "$msg" '. += [{"Name": $n, "Status": "pass", "Detail": ""}]'
}

function Write-Fail {
    $msg = $args -join ' '
    Write-Host "  XX $msg" -ForegroundColor Red
    $Global:Failures++
    $Global:FailureDetails.Add([PSCustomObject]@{
        Phase  = $Global:CurrentPhase
        Test   = $msg
        Output = ($Global:LastOutput -join "`n").Trim()
    })
    $pid = $Script:PHASE_ID
    $pc = if ($Script:PHASE_CHECKS.ContainsKey($pid)) { $Script:PHASE_CHECKS[$pid] } else { '[]' }
    $Script:PHASE_CHECKS[$pid] = $pc | jq --arg n "$msg" '. += [{"Name": $n, "Status": "fail", "Detail": ""}]'
}

function Write-Step {
    $Global:CurrentPhase = $args -join ' '
    $Global:LastOutput   = @()
    Write-Host "`n== $Global:CurrentPhase ==" -ForegroundColor Cyan
}
function Write-Info { Write-Host "  .. $($args -join ' ')" -ForegroundColor DarkGray }

function Assert-ExitCodeZero {
    param($Message)
    $ec = $global:LASTEXITCODE
    if ($ec -ne 0) { Write-Fail "$Message (exit $ec)" } else { Write-Pass "$Message" }
}

function Assert-FileExists {
    param($Path, $Message)
    if (-not (Test-Path $Path)) { Write-Fail "$Message -- file not found: $Path" } else { Write-Pass "$Message" }
}

function Run-Cli {
    param([string[]]$CliArgs)
    $out = & cargo run --manifest-path "$RootDir\Cargo.toml" --bin cli -- @CliArgs 2>&1
    $Global:LastOutput = $out
    return $out
}

function New-TestFixture {
    param([string]$Path)
    [System.IO.Directory]::CreateDirectory($Path) | Out-Null
    [System.IO.File]::WriteAllText("$Path\dummy.json", "{}")
}

function Remove-TestFixture {
    param([string]$Path)
    if (Test-Path $Path) { Remove-Item -Recurse -Force $Path -ErrorAction SilentlyContinue }
}

function Invoke-Phase1 {
    Write-Step "Phase 1 - Compiler Pipeline"
    $Script:PHASE_ID = "01-phase1"
    $Script:PHASE_DURATION = Get-Date
    $TestDir = Join-Path $TestTemp "p1"
    New-TestFixture $TestDir
    
    Push-Location $RootDir
    
    try {
        Write-Info "1. compile valid vault"
        Run-Cli @("compile", $TestDir) | Out-Null
        Assert-ExitCodeZero "compile valid vault"
        
        Write-Info "2. validate compiled vault"
        Run-Cli @("validate", $TestDir) | Out-Null
        Assert-ExitCodeZero "validate compiled vault"
        
        Write-Info "3. assess capability"
        Run-Cli @("assess", "security review") | Out-Null
        Assert-ExitCodeZero "assess capability"
    } finally {
        Pop-Location
        Remove-TestFixture $TestDir
        Write-PhaseReport "01-phase1"
    }
}

function Invoke-Phase2 {
    Write-Step "Phase 2 - MCP Runtime Protocol"
    $Script:PHASE_ID = "02-phase2"
    $Script:PHASE_DURATION = Get-Date
    
    try {
        function RawMcp($json) {
            $out = $json | & cargo run --manifest-path "$RootDir\Cargo.toml" --bin mcp_runtime 2>&1
            $Global:LastOutput = $out
            return $out
        }

        Write-Info "initialize"
        $r = RawMcp '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}'
        if ($r -match "ShreniMCP") { Write-Pass "initialize" } else { Write-Fail "expected serverInfo" }

        Write-Info "tools/list"
        $r = RawMcp '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}'
        if ($r -match "organization_assessment") { Write-Pass "tools/list" } else { Write-Fail "tools/list" }

        Write-Info "tools/call"
        $r = RawMcp '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"organization_assessment"}}'
        if ($r -match "Execution successful") { Write-Pass "tools/call" } else { Write-Fail "tools/call" }

        Write-Info "malformed JSON"
        $r = RawMcp "not json"
        if ($r -match "-32700") { Write-Pass "parse error" } else { Write-Fail "expected parse error" }

        Write-Info "unknown method"
        $r = RawMcp '{"jsonrpc":"2.0","id":1,"method":"bogus","params":{}}'
        if ($r -match "-32601") { Write-Pass "method not found" } else { Write-Fail "expected method not found" }
    } finally {
        Write-PhaseReport "02-phase2"
    }
}

$sw = [System.Diagnostics.Stopwatch]::StartNew()
Write-Host "Shreni Test Runner" -ForegroundColor Cyan
Write-Host "Root: $RootDir" -ForegroundColor Cyan

if (-not $SkipBuild) {
    Write-Step "Building"
    Push-Location $RootDir
    $Global:LastOutput = & cargo build --bin cli 2>&1
    if ($LASTEXITCODE -ne 0) { Write-Fail "build cli"; Pop-Location; exit 1 }
    Write-Pass "cli built"
    if ($WithMCP) {
        $Global:LastOutput = & cargo build --bin mcp_runtime 2>&1
        if ($LASTEXITCODE -ne 0) { Write-Fail "build mcp_runtime"; Pop-Location; exit 1 }
        Write-Pass "mcp_runtime built"
    }
    Pop-Location
}

try {
    Invoke-Phase1
    if ($WithMCP) { Invoke-Phase2 }
} finally {
    Remove-TestFixture $TestTemp
}

$sw.Stop()
$s = "{0:F1}s" -f $sw.Elapsed.TotalSeconds
Write-Host "`nPassed: $Global:Passes  Failed: $Global:Failures  Time: $s" -ForegroundColor Cyan

# --- Summary + metrics ---
$buildChecks = if ($SkipBuild) { '[]' | jq '. += [{"Name": "Build", "Status": "skip", "Detail": "Skipped via -SkipBuild"}]' } else { '[]' | jq '. += [{"Name": "Build", "Status": "pass", "Detail": "Binaries built"}]' }
$Script:PHASE_CHECKS["00-build"] = $buildChecks

$allPhaseRows = ""
$allFailed = ""
$scoreSum = 0; $scoreCount = 0
$phaseOrder = @("00-build", "01-phase1", "02-phase2")
foreach ($key in $phaseOrder) {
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

$prevTotalScore = Get-PrevMetric "total_score" "total_score"
$totalTrend = Trend-Between $totalScore $prevTotalScore
if ([string]::IsNullOrEmpty($prevTotalScore)) { $prevTotalScore = "—" }

if ($Global:Failures -gt 0) {
    $analysis = "❌ $($Global:Failures) failures across $scoreCount phases. $($Global:Passes) total passes."
    $recs = "- 🔴 Fix $($Global:Failures) failing test(s) before next run"
} else {
    $analysis = "✅ All $scoreCount phases passed. $($Global:Passes) total passes."
    $recs = "- ✅ No action required"
}
if ([string]::IsNullOrEmpty($allFailed)) { $allFailed = "—" }

$reportVals = @{
    TIMESTAMP          = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    STATUS             = if ($Global:Failures -gt 0) { "❌ FAIL" } else { "✅ PASS" }
    DURATION           = $s
    SCORE              = $totalScore
    TREND              = $totalTrend
    PREV_SCORE         = $prevTotalScore
    ANALYSIS           = $analysis
    RECOMMENDATIONS    = $recs
    PHASE_RESULTS_ROWS = $allPhaseRows
    FAILED_PHASES      = $allFailed
    PASSES             = $Global:Passes
    FAILURES           = $Global:Failures
}
$reportValsJson = $reportVals | ConvertTo-Json -Depth 5
Write-Report "00-summary.md" "00-summary.md" $reportValsJson | Out-Null

# Metrics
$metricsPhaseOrder = @("01-phase1")
if ($WithMCP) { $metricsPhaseOrder += @("02-phase2") }
$arr = '[]'
foreach ($key in $metricsPhaseOrder) {
    if (-not $Script:PHASE_RESULTS.ContainsKey($key)) { continue }
    $pr = $Script:PHASE_RESULTS[$key] | ConvertFrom-Json
    $arr = $arr | jq -c --arg key $key --argjson score $pr.Score --arg status $pr.Status --argjson errors $pr.Errors --argjson dur $pr.Duration '. + [{phase: $key, score: $score, status: $status, errors: $errors, duration: $dur}]'
}
$metrics = $arr | jq -n --arg ts (Get-Date -Format "yyyy-MM-dd HH:mm:ss") --argjson ps ($arr) --argjson ts_score $totalScore --argjson passes $Global:Passes --argjson failures $Global:Failures --argjson duration ([math]::Round($sw.Elapsed.TotalSeconds)) '{
    timestamp: $ts, phase_scores: $ps, total_score: $ts_score,
    metrics: {passes: $passes, failures: $failures, duration: $duration}
}'
[System.IO.File]::WriteAllText((Get-MetricsJsonPath $Script:LATEST_DIR), $metrics, [System.Text.Encoding]::UTF8)

Write-Host "Report files:" -ForegroundColor Cyan
foreach ($f in (Get-ChildItem "$($Script:LATEST_DIR)\*.md" | Sort-Object Name)) {
    Write-Host "  $($f.FullName)"
}

if ($Global:Failures -gt 0) { exit 1 } else { exit 0 }
