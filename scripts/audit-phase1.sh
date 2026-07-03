#!/usr/bin/env bash
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REPORT_DIR="docs/report/manual-audit"

source "$ROOT_DIR/scripts/lib/report.sh"

report_dir_setup "audit"

PHASE_ID="01-phase1"
PHASE_START=$(date +%s)
PHASE_CHECKS='[]'
PHASE_ERRORS_JSON='{}'
declare -A PHASE_RESULTS
CURRENT_PHASE="01-phase1"

run_cli() {
    local raw
    raw=$(cargo run --manifest-path "$ROOT_DIR/Cargo.toml" --bin cli -- "$@" 2>&1)
    local rc=$?
    echo "$raw"
    return $rc
}

echo "Phase 1: Compiler Audit..."

# Test 1: Valid Vault
echo "  .. testing valid-vault"
out=$(run_cli "compile" "$ROOT_DIR/tests/fixtures/valid-vault/")
if [ $? -eq 0 ]; then
    PHASE_CHECKS=$(echo "$PHASE_CHECKS" | jq '. += [{"Name": "Valid Vault Compilation", "Status": "pass", "Detail": "Compiled successfully"}]')
else
    PHASE_CHECKS=$(echo "$PHASE_CHECKS" | jq '. += [{"Name": "Valid Vault Compilation", "Status": "fail", "Detail": "Compilation failed"}]')
    add_phase_error "compile valid-vault" "exit non-zero" "$out"
fi

# Test 2: Bad Schema Vault
echo "  .. testing bad-schema-vault"
out=$(run_cli "compile" "$ROOT_DIR/tests/fixtures/bad-schema-vault/")
if [ $? -ne 0 ] && echo "$out" | grep -qi "schema"; then
    PHASE_CHECKS=$(echo "$PHASE_CHECKS" | jq '. += [{"Name": "Bad Schema Rejection", "Status": "pass", "Detail": "Correctly rejected bad schema"}]')
else
    PHASE_CHECKS=$(echo "$PHASE_CHECKS" | jq '. += [{"Name": "Bad Schema Rejection", "Status": "fail", "Detail": "Did not reject bad schema properly"}]')
    add_phase_error "compile bad-schema-vault" "Unexpected output/exit" "$out"
fi

# Test 3: Bad Reference Vault
echo "  .. testing bad-reference-vault"
out=$(run_cli "compile" "$ROOT_DIR/tests/fixtures/bad-reference-vault/")
if [ $? -ne 0 ] && echo "$out" | grep -qi "reference"; then
    PHASE_CHECKS=$(echo "$PHASE_CHECKS" | jq '. += [{"Name": "Bad Reference Rejection", "Status": "pass", "Detail": "Correctly rejected broken references"}]')
else
    PHASE_CHECKS=$(echo "$PHASE_CHECKS" | jq '. += [{"Name": "Bad Reference Rejection", "Status": "fail", "Detail": "Did not reject bad references properly"}]')
    add_phase_error "compile bad-reference-vault" "Unexpected output/exit" "$out"
fi

# Test 4: Cyclic Vault
echo "  .. testing cyclic-vault"
out=$(run_cli "compile" "$ROOT_DIR/tests/fixtures/cyclic-vault/")
if [ $? -ne 0 ] && echo "$out" | grep -qi "cycle"; then
    PHASE_CHECKS=$(echo "$PHASE_CHECKS" | jq '. += [{"Name": "Dependency Cycle Rejection", "Status": "pass", "Detail": "Correctly rejected cycle"}]')
else
    PHASE_CHECKS=$(echo "$PHASE_CHECKS" | jq '. += [{"Name": "Dependency Cycle Rejection", "Status": "fail", "Detail": "Did not reject cyclic vault properly"}]')
    add_phase_error "compile cyclic-vault" "Unexpected output/exit" "$out"
fi

PHASE_END=$(date +%s)
PDURATION=$((PHASE_END - PHASE_START))

TOTAL=$(echo "$PHASE_CHECKS" | jq 'length')
OK=$(echo "$PHASE_CHECKS" | jq '[.[] | select(.Status == "pass")] | length')
FAIL=$(echo "$PHASE_CHECKS" | jq '[.[] | select(.Status == "fail")] | length')

PSTATUS="✅ PASS"
[ "$FAIL" -gt 0 ] && PSTATUS="❌ FAIL"
PSCORE=0
[ "$TOTAL" -gt 0 ] && PSCORE=$((OK * 100 / TOTAL))

CHECKS_TABLE=$(get_checks_table "$PHASE_CHECKS")
ERRORS_TABLE=$(get_errors_table "01-phase1")
ANALYSIS=$(gen_phase_analysis "01-phase1" "$PHASE_CHECKS")
RECS=$(gen_phase_recs "01-phase1" "$PHASE_CHECKS")

report_vals=$(jq -n \
    --arg ts "$(date '+%Y-%m-%d %H:%M:%S')" \
    --arg duration "${PDURATION}s" \
    --arg status "$PSTATUS" \
    --argjson score "$PSCORE" \
    --arg trend "→" \
    --arg analysis "$ANALYSIS" \
    --arg recommendations "$RECS" \
    --arg checks_table "$CHECKS_TABLE" \
    --arg errors_table "$ERRORS_TABLE" \
    '{TIMESTAMP: $ts, DURATION: $duration, STATUS: $status, SCORE: $score, TREND: $trend, ANALYSIS: $analysis, RECOMMENDATIONS: $recommendations, CHECKS_TABLE: $checks_table, ERRORS_TABLE: $errors_table}')
write_report "01-phase1.md" "01-phase1.md" "$report_vals" > /dev/null

echo "  → Score: $PSCORE/100 — $PSTATUS (${PDURATION}s)"

PHASE_RESULTS["01-phase1"]=$(jq -n --arg status "$PSTATUS" --argjson errors "$FAIL" --arg duration "$PDURATION" --argjson score "$PSCORE" '{Status: $status, Errors: $errors, Duration: $duration, Score: $score}')

# Generate summary
all_phase_rows=""
all_failed=""
score_sum=$PSCORE
score_count=1
all_phase_rows="| 01-phase1 | ${PSCORE}/100 | $PSTATUS | $FAIL | ${PDURATION}s |"$'\n'
if [ "$FAIL" -gt 0 ]; then
    all_failed="- **01-phase1**: $PSTATUS ($FAIL errors)"$'\n'
else
    all_failed="—"
fi

summary_vals=$(jq -n \
    --arg ts "$(date '+%Y-%m-%d %H:%M:%S')" \
    --arg status "$PSTATUS" \
    --argjson duration "$PDURATION" \
    --argjson score "$PSCORE" \
    --arg trend "→" \
    --arg prev_score "—" \
    --arg analysis "$ANALYSIS" \
    --arg recommendations "$RECS" \
    --arg phase_rows "$all_phase_rows" \
    --arg failed_phases "$all_failed" \
    '{TIMESTAMP: $ts, STATUS: $status, DURATION: $duration, SCORE: $score, TREND: $trend, PREV_SCORE: $prev_score, ANALYSIS: $analysis, RECOMMENDATIONS: $recommendations, PHASE_RESULTS_ROWS: $phase_rows, FAILED_PHASES: $failed_phases}')

write_report "00-summary.md" "00-summary.md" "$summary_vals" > /dev/null

echo ""
echo "Report files:"
for f in "$LATEST_DIR"/*.md; do
    echo "  $f"
done
