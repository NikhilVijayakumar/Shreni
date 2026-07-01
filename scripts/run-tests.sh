#!/usr/bin/env bash
set -uo pipefail

FAILURES=0
PASSES=0
FAILURE_DETAILS=()
LAST_OUTPUT=""
CURRENT_PHASE=""
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TEST_TEMP=$(mktemp -d "/tmp/shreni-test-XXXXXX")

FULL=false
WITH_MCP=false
SKIP_BUILD=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --full)     FULL=true; shift ;;
        --with-mcp) WITH_MCP=true; shift ;;
        --skip-build) SKIP_BUILD=true; shift ;;
        *)          echo "Usage: $0 [--full] [--with-mcp] [--skip-build]"; exit 1 ;;
    esac
done

write_pass() { echo "  OK $*"; PASSES=$((PASSES + 1)); }
write_fail() {
    local msg="$*"
    echo "  XX $msg"
    FAILURES=$((FAILURES + 1))
    FAILURE_DETAILS+=("$CURRENT_PHASE|$msg|$(echo -e "$LAST_OUTPUT")")
}
write_step() { CURRENT_PHASE="$*"; LAST_OUTPUT=""; echo -e "\n== $CURRENT_PHASE =="; }
write_info() { echo "  .. $*"; }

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
}

invoke_phase2() {
    write_step "Phase 2 - MCP Runtime Protocol"
    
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

REPORT_DIR="$ROOT_DIR/docs/report/manual-audit"
mkdir -p "$REPORT_DIR"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
MODE_PARTS=()
$FULL && MODE_PARTS+=("full")
$WITH_MCP && MODE_PARTS+=("mcp")
MODE="${MODE_PARTS[*]:-default}"
MODE="${MODE// /-}"
REPORT_PATH="$REPORT_DIR/$TIMESTAMP-$MODE.md"

{
    echo "# Shreni Test Report"
    echo ""
    echo "**Date:** $(date '+%Y-%m-%d %H:%M:%S')"
    echo "**Mode:** $MODE"
    if [[ $FAILURES -gt 0 ]]; then RES="FAIL"; else RES="PASS"; fi
    echo "**Result:** $RES -- $PASSES passed, $FAILURES failed"
    echo "**Duration:** ${DURATION}s"
    echo ""

    if [[ ${#FAILURE_DETAILS[@]} -gt 0 ]]; then
        echo "## Failure Summary"
        echo ""
        echo "| # | Phase | Test |"
        echo "|---|-------|------|"
        for i in "${!FAILURE_DETAILS[@]}"; do
            IFS='|' read -r phase test output <<< "${FAILURE_DETAILS[$i]}"
            echo "| $((i+1)) | $phase | $test |"
        done
        echo ""
        echo "## Failure Details"
        echo ""
        for i in "${!FAILURE_DETAILS[@]}"; do
            IFS='|' read -r phase test output <<< "${FAILURE_DETAILS[$i]}"
            echo "### $((i+1)). $phase: $test"
            echo ""
            if [[ -n "$output" ]]; then
                echo '```'
                echo "$output"
                echo '```'
                echo ""
            fi
        done
    fi
} > "$REPORT_PATH"

echo "Report: $REPORT_PATH"

if [[ $FAILURES -gt 0 ]]; then exit 1; else exit 0; fi
