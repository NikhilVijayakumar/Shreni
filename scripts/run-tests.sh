#!/usr/bin/env bash
set -uo pipefail

FAILURES=0
PASSES=0
FAILURE_DETAILS=()
LAST_OUTPUT=""
CURRENT_PHASE=""
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT_DIR/scripts/lib/report.sh"
TEST_TEMP=$(mktemp -d "/tmp/shreni-test-XXXXXX")

FULL=false
WITH_MCP=true
SKIP_BUILD=false
PHASE_ID=""
PHASE_DURATION=""
declare -A PHASE_CHECKS
declare -A PHASE_RESULTS
PREV_METRICS='{}'
PHASE_ERRORS_JSON='{}'
REPORT_DIR="docs/report"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --full)     FULL=true; shift ;;
        --with-mcp) WITH_MCP=true; shift ;;
        --skip-build) SKIP_BUILD=true; shift ;;
        *)          echo "Usage: $0 [--full] [--with-mcp] [--skip-build]"; exit 1 ;;
    esac
done

report_dir_setup "tests"

write_pass() { echo "  OK $*"; PASSES=$((PASSES + 1)); local pc="${PHASE_CHECKS[$PHASE_ID]:-[]}"; PHASE_CHECKS["$PHASE_ID"]=$(echo "$pc" | jq --arg n "$*" '. += [{"Name": $n, "Status": "pass", "Detail": ""}]' 2>/dev/null || echo "$pc"); }
write_fail() {
    local msg="$*"
    echo "  XX $msg"
    FAILURES=$((FAILURES + 1))
    FAILURE_DETAILS+=("$PHASE_ID|$msg|$(echo -e "$LAST_OUTPUT")")
    local pc="${PHASE_CHECKS[$PHASE_ID]:-[]}"
    PHASE_CHECKS["$PHASE_ID"]=$(echo "$pc" | jq --arg n "$*" '. += [{"Name": $n, "Status": "fail", "Detail": ""}]' 2>/dev/null || echo "$pc")
}
write_step() { CURRENT_PHASE="$*"; LAST_OUTPUT=""; echo -e "\n== $CURRENT_PHASE =="; }
write_info() { echo "  .. $*"; }

write_phase_report() {
    local pid="$1"
    local phase_checks="${PHASE_CHECKS[$pid]:-[]}"
    local end
    end=$(date +%s)
    local duration=$((end - PHASE_DURATION))
    local checks_table errors_table analysis recs
    checks_table=$(get_checks_table "$phase_checks")
    errors_table=$(get_errors_table "$pid")
    analysis=$(gen_phase_analysis "$pid" "$phase_checks")
    recs=$(gen_phase_recs "$pid" "$phase_checks")
    local score prev_score trend status
    local total ok fail
    total=$(echo "$phase_checks" | jq 'length // 0')
    ok=$(echo "$phase_checks" | jq '[.[] | select(.Status == "pass")] | length')
    fail=$(echo "$phase_checks" | jq '[.[] | select(.Status == "fail")] | length')
    if [ "$total" -eq 0 ]; then score=0; else score=$((ok * 100 / total)); fi
    [ "$fail" -gt 0 ] && status="❌ FAIL" || status="✅ PASS"
    prev_score=$(get_prev_metric ".phase_scores[] | select(.phase == \"$pid\") | .score // \"\"")
    trend=$(trend_between "$score" "$prev_score")
    local report_vals
    report_vals=$(jq -n \
        --arg ts "$(date '+%Y-%m-%d %H:%M:%S')" \
        --arg duration "${duration}s" \
        --arg status "$status" \
        --argjson score "$score" \
        --arg trend "$trend" \
        --arg prev_score "${prev_score:-—}" \
        --arg analysis "$analysis" \
        --arg recommendations "$recs" \
        --arg checks_table "$checks_table" \
        --arg errors_table "$errors_table" \
        --argjson passes "$ok" \
        --argjson failures "$fail" \
        '{TIMESTAMP: $ts, DURATION: $duration, STATUS: $status, SCORE: $score, TREND: $trend, PREV_SCORE: $prev_score, ANALYSIS: $analysis, RECOMMENDATIONS: $recommendations, CHECKS_TABLE: $checks_table, ERRORS_TABLE: $errors_table, PASSES: $passes, FAILURES: $failures}')
    write_report "$pid.md" "$pid.md" "$report_vals" > /dev/null
    PHASE_RESULTS["$pid"]=$(jq -n --arg status "$status" --argjson score "$score" --argjson errors "$fail" --argjson duration "$duration" '{Status: $status, Score: $score, Errors: $errors, Duration: $duration}')
}

assert_exit_code_zero() {
    local ec=$?
    if [[ $ec -ne 0 ]]; then write_fail "$1 (exit $ec)"; else write_pass "$1"; fi
}

run_cli() {
    LAST_OUTPUT=$(cargo run --manifest-path "$ROOT_DIR/Cargo.toml" --bin cli -- "$@" 2>&1)
    local rc=$?
    echo "$LAST_OUTPUT"
    return $rc
}

new_test_fixture() {
    local path="$1"
    mkdir -p "$path"
    
    # Just creating a dummy structure so compile won't fail due to missing path
    cat > "$path/dummy.json" << EOF
{}
EOF
}

remove_test_fixture() { rm -rf "$1"; }

invoke_phase1() {
    write_step "Phase 1 - Compiler Pipeline"
    PHASE_ID="01-phase1"
    PHASE_DURATION=$(date +%s)
    local test_dir="$TEST_TEMP/p1"
    new_test_fixture "$test_dir"
    pushd "$ROOT_DIR" > /dev/null
    
    write_info "1. compile valid vault"
    run_cli "compile" "$test_dir" > /dev/null
    assert_exit_code_zero "compile valid vault"
    
    write_info "2. validate compiled vault"
    run_cli "validate" "$test_dir" > /dev/null
    assert_exit_code_zero "validate compiled vault"
    
    write_info "3. assess capability"
    run_cli "assess" "security review" > /dev/null
    assert_exit_code_zero "assess capability"

    popd > /dev/null
    remove_test_fixture "$test_dir"
    write_phase_report "01-phase1"
}

invoke_phase2() {
    write_step "Phase 2 - MCP Runtime Protocol"
    PHASE_ID="02-phase2"
    PHASE_DURATION=$(date +%s)
    
    raw_mcp() {
        LAST_OUTPUT=$(echo "$1" | cargo run --manifest-path "$ROOT_DIR/Cargo.toml" --bin mcp_runtime 2>&1)
        echo "$LAST_OUTPUT"
    }

    write_info "initialize"
    local r
    r=$(raw_mcp '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}')
    if echo "$r" | grep -q "ShreniMCP"; then write_pass "initialize"; else write_fail "expected serverInfo"; fi

    write_info "tools/list"
    r=$(raw_mcp '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}')
    if echo "$r" | grep -q "organization_assessment"; then write_pass "tools/list"; else write_fail "tools/list"; fi

    write_info "tools/call"
    r=$(raw_mcp '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"organization_assessment"}}')
    if echo "$r" | grep -q "Execution successful"; then write_pass "tools/call"; else write_fail "tools/call"; fi

    write_info "malformed JSON"
    r=$(raw_mcp "not json")
    if echo "$r" | grep -q "\-32700"; then write_pass "parse error"; else write_fail "expected parse error"; fi

    write_info "unknown method"
    r=$(raw_mcp '{"jsonrpc":"2.0","id":4,"method":"bogus","params":{}}')
    if echo "$r" | grep -q "\-32601"; then write_pass "method not found"; else write_fail "expected method not found"; fi

    write_phase_report "02-phase2"
}

START_TIME=$(date +%s)
echo "Shreni Test Runner"
echo "Root: $ROOT_DIR"

if ! $SKIP_BUILD; then
    write_step "Building"
    pushd "$ROOT_DIR" > /dev/null
    LAST_OUTPUT=$(cargo build --bin cli 2>&1) || { write_fail "build cli"; popd > /dev/null; exit 1; }
    write_pass "cli built"
    if $WITH_MCP; then
        LAST_OUTPUT=$(cargo build --bin mcp_runtime 2>&1) || { write_fail "build mcp_runtime"; popd > /dev/null; exit 1; }
        write_pass "mcp_runtime built"
    fi
    popd > /dev/null
fi

cleanup_test() { remove_test_fixture "$TEST_TEMP"; }
trap cleanup_test EXIT

invoke_phase1
if $WITH_MCP; then invoke_phase2; fi

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))
echo -e "\nPassed: $PASSES  Failed: $FAILURES  Time: ${DURATION}s"

# Track build phase
build_checks='[]'
if $SKIP_BUILD; then
    build_checks=$(echo "$build_checks" | jq '. += [{"Name": "Build", "Status": "skip", "Detail": "Skipped via --skip-build"}]')
else
    build_checks=$(echo "$build_checks" | jq '. += [{"Name": "Build", "Status": "pass", "Detail": "Binaries built"}]')
fi
PHASE_CHECKS["00-build"]="$build_checks"

# Generate summary report
all_phase_rows=""
all_failed=""
score_sum=0
score_count=0
for key in 00-build 01-phase1 02-phase2; do
    pr="${PHASE_RESULTS[$key]:-}"
    [ -z "$pr" ] && continue
    ps=$(echo "$pr" | jq -r '.Status // "?"')
    pf=$(echo "$pr" | jq -r '.Score // 0')
    pe=$(echo "$pr" | jq -r '.Errors // 0')
    pd=$(echo "$pr" | jq -r '.Duration // 0')
    all_phase_rows+="| $key | ${pf}/100 | $ps | $pe | ${pd}s |"$'\n'
    score_sum=$((score_sum + pf))
    score_count=$((score_count + 1))
    ! echo "$ps" | grep -q "PASS" && [ "$ps" != "⬜ SKIPPED" ] && all_failed+="- **$key**: $ps ($pe errors)"$'\n'
done
total_score=0
[ "$score_count" -gt 0 ] && total_score=$((score_sum / score_count))

prev_total_score=$(get_prev_metric ".total_score // \"\"")
total_trend=$(trend_between "$total_score" "$prev_total_score")

analysis=""
recs=""
if [ "$FAILURES" -gt 0 ]; then
    analysis="❌ $FAILURES failures across $score_count phases. $PASSES total passes."
    recs="- 🔴 Fix $FAILURES failing test(s) before next run"
else
    analysis="✅ All $score_count phases passed. $PASSES total passes."
    recs="- ✅ No action required"
fi
[ -z "$all_failed" ] && all_failed="—"

report_vals=$(jq -n \
    --arg ts "$(date '+%Y-%m-%d %H:%M:%S')" \
    --arg status "$([ "$FAILURES" -gt 0 ] && echo "❌ FAIL" || echo "✅ PASS")" \
    --argjson duration "$DURATION" \
    --argjson score "$total_score" \
    --arg trend "$total_trend" \
    --arg prev_score "${prev_total_score:-—}" \
    --arg analysis "$analysis" \
    --arg recommendations "$recs" \
    --arg phase_rows "$all_phase_rows" \
    --arg failed_phases "$all_failed" \
    --argjson passes "$PASSES" \
    --argjson failures "$FAILURES" \
    '{TIMESTAMP: $ts, STATUS: $status, DURATION: $duration, SCORE: $score, TREND: $trend, PREV_SCORE: $prev_score, ANALYSIS: $analysis, RECOMMENDATIONS: $recommendations, PHASE_RESULTS_ROWS: $phase_rows, FAILED_PHASES: $failed_phases, PASSES: $passes, FAILURES: $failures}')
write_report "00-summary.md" "00-summary.md" "$report_vals" > /dev/null

# Save metrics
metrics_phase_order=(01-phase1)
$WITH_MCP && metrics_phase_order+=(02-phase2)
arr='[]'
for key in "${metrics_phase_order[@]}"; do
    pr="${PHASE_RESULTS[$key]:-}"
    [ -z "$pr" ] && continue
    arr=$(echo "$arr" | jq -c \
        --arg key "$key" \
        --argjson score "$(echo "$pr" | jq '(.Score // 0) | floor')" \
        --arg status "$(echo "$pr" | jq -r '.Status // "?"')" \
        --argjson errors "$(echo "$pr" | jq '(.Errors // 0)')" \
        --argjson dur "$(echo "$pr" | jq '(.Duration // 0)')" \
        '. + [{phase: $key, score: $score, status: $status, errors: $errors, duration: $dur}]')
done
metrics=$(jq -n \
    --arg ts "$(date '+%Y-%m-%d %H:%M:%S')" \
    --argjson ps "$arr" \
    --argjson ts_score "${total_score:-0}" \
    --argjson passes "$PASSES" \
    --argjson failures "$FAILURES" \
    --argjson duration "$DURATION" \
    '{
        timestamp: $ts,
        phase_scores: $ps,
        total_score: $ts_score,
        metrics: {
            passes: $passes, failures: $failures, duration: $duration
        }
    }')
printf '%s' "$metrics" > "$LATEST_DIR/metrics.json"

echo "Report files:"
for f in "$LATEST_DIR"/*.md; do
    echo "  $f"
done

if [[ $FAILURES -gt 0 ]]; then exit 1; else exit 0; fi
