$ErrorActionPreference = "Continue"
$RootDir = Split-Path -Parent $PSScriptRoot
. "$RootDir\scripts\lib\report.ps1"

$Global:REPORT_DIR = "docs\report\manual-audit"
Initialize-ReportDirs "audit"

$Script:PHASE_CHECKS = '[]'
$Script:PHASE_ERRORS_JSON = "{}"
$Script:CURRENT_PHASE = "01-phase1"

Write-Host "Phase 1: Compiler Audit..."
$start = Get-Date

function Run-Cli {
    param([string]$Arg1, [string]$Arg2)
    $out = & cargo run --manifest-path "$RootDir\Cargo.toml" --bin cli -- $Arg1 $Arg2 2>&1
    $out = $out -join "`n"
    return $out
}

Write-Host "  .. testing valid-vault" -ForegroundColor DarkGray
$out = Run-Cli "compile" "$RootDir\tests\fixtures\valid-vault\"
if ($LASTEXITCODE -eq 0) {
    $Script:PHASE_CHECKS = $Script:PHASE_CHECKS | jq '. += [{"Name": "Valid Vault Compilation", "Status": "pass", "Detail": "Compiled successfully"}]'
} else {
    $Script:PHASE_CHECKS = $Script:PHASE_CHECKS | jq '. += [{"Name": "Valid Vault Compilation", "Status": "fail", "Detail": "Compilation failed"}]'
    Add-PhaseError "compile valid-vault" "exit non-zero" $out
}

Write-Host "  .. testing bad-schema-vault" -ForegroundColor DarkGray
$out = Run-Cli "compile" "$RootDir\tests\fixtures\bad-schema-vault\"
if ($LASTEXITCODE -ne 0 -and $out -match "(?i)schema") {
    $Script:PHASE_CHECKS = $Script:PHASE_CHECKS | jq '. += [{"Name": "Bad Schema Rejection", "Status": "pass", "Detail": "Correctly rejected bad schema"}]'
} else {
    $Script:PHASE_CHECKS = $Script:PHASE_CHECKS | jq '. += [{"Name": "Bad Schema Rejection", "Status": "fail", "Detail": "Did not reject bad schema properly"}]'
    Add-PhaseError "compile bad-schema-vault" "Unexpected output/exit" $out
}

Write-Host "  .. testing bad-reference-vault" -ForegroundColor DarkGray
$out = Run-Cli "compile" "$RootDir\tests\fixtures\bad-reference-vault\"
if ($LASTEXITCODE -ne 0 -and $out -match "(?i)reference") {
    $Script:PHASE_CHECKS = $Script:PHASE_CHECKS | jq '. += [{"Name": "Bad Reference Rejection", "Status": "pass", "Detail": "Correctly rejected broken references"}]'
} else {
    $Script:PHASE_CHECKS = $Script:PHASE_CHECKS | jq '. += [{"Name": "Bad Reference Rejection", "Status": "fail", "Detail": "Did not reject bad references properly"}]'
    Add-PhaseError "compile bad-reference-vault" "Unexpected output/exit" $out
}

Write-Host "  .. testing cyclic-vault" -ForegroundColor DarkGray
$out = Run-Cli "compile" "$RootDir\tests\fixtures\cyclic-vault\"
if ($LASTEXITCODE -ne 0 -and $out -match "(?i)cycle") {
    $Script:PHASE_CHECKS = $Script:PHASE_CHECKS | jq '. += [{"Name": "Dependency Cycle Rejection", "Status": "pass", "Detail": "Correctly rejected cycle"}]'
} else {
    $Script:PHASE_CHECKS = $Script:PHASE_CHECKS | jq '. += [{"Name": "Dependency Cycle Rejection", "Status": "fail", "Detail": "Did not reject cyclic vault properly"}]'
    Add-PhaseError "compile cyclic-vault" "Unexpected output/exit" $out
}

$end = Get-Date
$duration = [math]::Round(($end - $start).TotalSeconds)

$total = $Script:PHASE_CHECKS | jq 'length'
$ok = $Script:PHASE_CHECKS | jq '[.[] | select(.Status == "pass")] | length'
$fail = $Script:PHASE_CHECKS | jq '[.[] | select(.Status == "fail")] | length'

$status = if ($fail -gt 0) { "❌ FAIL" } else { "✅ PASS" }
$score = 0
if ($total -gt 0) { $score = [math]::Floor($ok * 100 / $total) }

$checksTable = Get-ChecksTable $Script:PHASE_CHECKS
$errorsTable = Get-ErrorsTable "01-phase1"
$analysis = Gen-PhaseAnalysis "01-phase1" $Script:PHASE_CHECKS
$recs = Gen-PhaseRecs "01-phase1" $Script:PHASE_CHECKS

$reportVals = @{
    TIMESTAMP       = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    DURATION        = "${duration}s"
    STATUS          = $status
    SCORE           = $score
    TREND           = "→"
    ANALYSIS        = $analysis
    RECOMMENDATIONS = $recs
    CHECKS_TABLE    = $checksTable
    ERRORS_TABLE    = $errorsTable
}
Write-Report "01-phase1.md" "01-phase1.md" ($reportVals | ConvertTo-Json -Depth 5) | Out-Null

Write-Host "  → Score: $score/100 — $status (${duration}s)"

$allPhaseRows = "| 01-phase1 | $score/100 | $status | $fail | ${duration}s |`n"
$allFailed = if ($fail -gt 0) { "- **01-phase1**: $status ($fail errors)`n" } else { "—" }

$summaryVals = @{
    TIMESTAMP          = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    STATUS             = $status
    DURATION           = "${duration}s"
    SCORE              = $score
    TREND              = "→"
    PREV_SCORE         = "—"
    ANALYSIS           = $analysis
    RECOMMENDATIONS    = $recs
    PHASE_RESULTS_ROWS = $allPhaseRows
    FAILED_PHASES      = $allFailed
}
Write-Report "00-summary.md" "00-summary.md" ($summaryVals | ConvertTo-Json -Depth 5) | Out-Null

Write-Host "`nReport files:"
foreach ($f in (Get-ChildItem "$($Script:LATEST_DIR)\*.md" | Sort-Object Name)) {
    Write-Host "  $($f.FullName)"
}
