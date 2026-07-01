param (
    [switch]$Full,
    [switch]$WithMCP,
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"

$global:Failures = 0
$global:Passes = 0
$global:FailureDetails = @()
$global:LastOutput = ""
$global:CurrentPhase = ""

$RootDir = (Get-Item $PSScriptRoot\..).FullName
$TestTemp = Join-Path $env:TEMP "shreni-test-$(Get-Random -Minimum 1000 -Maximum 9999)"
New-Item -ItemType Directory -Force -Path $TestTemp | Out-Null

function Write-Pass([string]$Message) {
    Write-Host "  OK $Message" -ForegroundColor Green
    $global:Passes++
}

function Write-Fail([string]$Message) {
    Write-Host "  XX $Message" -ForegroundColor Red
    $global:Failures++
    $global:FailureDetails += [PSCustomObject]@{
        Phase = $global:CurrentPhase
        Test = $Message
        Output = $global:LastOutput
    }
}

function Write-Step([string]$Message) {
    $global:CurrentPhase = $Message
    $global:LastOutput = ""
    Write-Host "`n== $Message ==" -ForegroundColor Cyan
}

function Write-Info([string]$Message) {
    Write-Host "  .. $Message" -ForegroundColor Gray
}

function Assert-ExitCodeZero([string]$Message, [int]$ExitCode) {
    if ($ExitCode -ne 0) {
        Write-Fail "$Message (exit $ExitCode)"
    } else {
        Write-Pass $Message
    }
}

function Run-Cli {
    $proc = Start-Process -FilePath "cargo" -ArgumentList "run --manifest-path `"$RootDir\Cargo.toml`" --bin cli -- $args" -NoNewWindow -Wait -PassThru -RedirectStandardOutput "$TestTemp\stdout.txt" -RedirectStandardError "$TestTemp\stderr.txt"
    $global:LastOutput = Get-Content "$TestTemp\stdout.txt", "$TestTemp\stderr.txt" -ErrorAction SilentlyContinue | Out-String
    Write-Host $global:LastOutput
    return $proc.ExitCode
}

function New-TestFixture([string]$Path) {
    New-Item -ItemType Directory -Force -Path $Path | Out-Null
    Set-Content -Path "$Path\dummy.json" -Value "{}"
}

function Remove-TestFixture([string]$Path) {
    if (Test-Path $Path) {
        Remove-Item -Recurse -Force $Path
    }
}

function Invoke-Phase1 {
    Write-Step "Phase 1 - Compiler Pipeline"
    $TestDir = Join-Path $TestTemp "p1"
    New-TestFixture $TestDir
    
    Push-Location $RootDir
    
    Write-Info "1. compile valid vault"
    $ec = Run-Cli "compile" $TestDir
    Assert-ExitCodeZero "compile valid vault" $ec
    
    Write-Info "2. validate compiled vault"
    $ec = Run-Cli "validate" $TestDir
    Assert-ExitCodeZero "validate compiled vault" $ec
    
    Write-Info "3. assess capability"
    $ec = Run-Cli "assess" "security review"
    Assert-ExitCodeZero "assess capability" $ec

    Pop-Location
    Remove-TestFixture $TestDir
}

function Invoke-Phase2 {
    Write-Step "Phase 2 - MCP Runtime Protocol"
    
    function Raw-Mcp([string]$InputJson) {
        $InputJson | cargo run --manifest-path "$RootDir\Cargo.toml" --bin mcp_runtime 2>&1 | Out-String
    }

    Write-Info "initialize"
    $r = Raw-Mcp '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}'
    if ($r -match "ShreniMCP") { Write-Pass "initialize" } else { Write-Fail "expected serverInfo" }

    Write-Info "tools/list"
    $r = Raw-Mcp '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}'
    if ($r -match "organization_assessment") { Write-Pass "tools/list" } else { Write-Fail "tools/list" }

    Write-Info "tools/call"
    $r = Raw-Mcp '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"organization_assessment"}}'
    if ($r -match "Execution successful") { Write-Pass "tools/call" } else { Write-Fail "tools/call" }

    Write-Info "malformed JSON"
    $r = Raw-Mcp "not json"
    if ($r -match "\-32700") { Write-Pass "parse error" } else { Write-Fail "expected parse error" }

    Write-Info "unknown method"
    $r = Raw-Mcp '{"jsonrpc":"2.0","id":4,"method":"bogus","params":{}}'
    if ($r -match "\-32601") { Write-Pass "method not found" } else { Write-Fail "expected method not found" }
}

$StartTime = Get-Date
Write-Host "Shreni Test Runner"
Write-Host "Root: $RootDir"

if (-not $SkipBuild) {
    Write-Step "Building"
    Push-Location $RootDir
    cargo build --bin cli 2>&1 | Out-String | Set-Variable -Name global:LastOutput
    if ($LASTEXITCODE -ne 0) { Write-Fail "build cli"; Pop-Location; exit 1 }
    Write-Pass "cli built"
    
    if ($WithMCP) {
        cargo build --bin mcp_runtime 2>&1 | Out-String | Set-Variable -Name global:LastOutput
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

$EndTime = Get-Date
$Duration = [math]::Round(($EndTime - $StartTime).TotalSeconds)
Write-Host "`nPassed: $global:Passes  Failed: $global:Failures  Time: ${Duration}s"

$ReportDir = Join-Path $RootDir "docs\report\manual-audit"
New-Item -ItemType Directory -Force -Path $ReportDir | Out-Null
$Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$ModeParts = @()
if ($Full) { $ModeParts += "full" }
if ($WithMCP) { $ModeParts += "mcp" }
$Mode = if ($ModeParts.Count -gt 0) { $ModeParts -join "-" } else { "default" }
$ReportPath = Join-Path $ReportDir "$Timestamp-$Mode.md"

$Report = @(
    "# Shreni Test Report"
    ""
    "**Date:** $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    "**Mode:** $Mode"
    $Res = if ($global:Failures -gt 0) { "FAIL" } else { "PASS" }
    "**Result:** $Res -- $global:Passes passed, $global:Failures failed"
    "**Duration:** ${Duration}s"
    ""
)

if ($global:FailureDetails.Count -gt 0) {
    $Report += "## Failure Summary"
    $Report += ""
    $Report += "| # | Phase | Test |"
    $Report += "|---|-------|------|"
    for ($i = 0; $i -lt $global:FailureDetails.Count; $i++) {
        $fd = $global:FailureDetails[$i]
        $Report += "| $($i+1) | $($fd.Phase) | $($fd.Test) |"
    }
    $Report += ""
    $Report += "## Failure Details"
    $Report += ""
    for ($i = 0; $i -lt $global:FailureDetails.Count; $i++) {
        $fd = $global:FailureDetails[$i]
        $Report += "### $($i+1). $($fd.Phase): $($fd.Test)"
        $Report += ""
        if (-not [string]::IsNullOrWhiteSpace($fd.Output)) {
            $Report += '```'
            $Report += $fd.Output
            $Report += '```'
            $Report += ""
        }
    }
}

Set-Content -Path $ReportPath -Value $Report
Write-Host "Report: $ReportPath"

if ($global:Failures -gt 0) { exit 1 } else { exit 0 }
