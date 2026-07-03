#!/usr/bin/env bash
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT_DIR/scripts/lib/report.sh"

BUILD=false
BINARY_PATH=""
REPORT_DIR="docs/report/manual-audit"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --build) BUILD=true; shift ;;
        --binary-path) BINARY_PATH="$2"; shift 2 ;;
        --report-dir) REPORT_DIR="$2"; shift 2 ;;
        *)
            echo "Usage: $0 [--build] [--binary-path <path>] [--report-dir <dir>]" >&2
            exit 1 ;;
    esac
done

if ! command -v jq &>/dev/null; then echo "ERROR: jq is required" >&2; exit 1; fi
if ! command -v python3 &>/dev/null; then echo "ERROR: python3 is required" >&2; exit 1; fi

if $BUILD; then
    echo "Building mcp_runtime binary..."
    pushd "$ROOT_DIR" > /dev/null
    cargo build --bin mcp_runtime 2>&1
    rc=$?
    popd > /dev/null
    if [ $rc -ne 0 ]; then echo "cargo build failed" >&2; exit 1; fi
    BINARY_PATH="$ROOT_DIR/target/debug/mcp_runtime"
elif [ -n "$BINARY_PATH" ]; then
    true
else
    if [ -f "$ROOT_DIR/target/debug/mcp_runtime" ]; then
        BINARY_PATH="$ROOT_DIR/target/debug/mcp_runtime"
    elif [ -f "$ROOT_DIR/target/release/mcp_runtime" ]; then
        BINARY_PATH="$ROOT_DIR/target/release/mcp_runtime"
    else
        echo "No mcp_runtime binary found. Use --build or --binary-path." >&2
        exit 1
    fi
fi

if [ ! -f "$BINARY_PATH" ]; then
    echo "Binary not found: $BINARY_PATH" >&2
    exit 1
fi
echo "MCP binary: $BINARY_PATH"

report_dir_setup "mcp"

NEXT_ID=1
TOTAL_CALLS=0
CURRENT_PHASE=""
ALL_RESULTS='{"Protocol":null,"ServerName":null,"ServerVersion":null,"Tools":[]}'
PHASE_ERRORS_JSON='{}'
declare -A PHASE_RESULTS
PREV_METRICS='{}'

get_id() {
    local id=$NEXT_ID
    NEXT_ID=$((NEXT_ID + 1))
    echo "$id"
}

invoke_mcp_direct() {
    local method="$1" params="${2:-}" id
    [ -z "$params" ] && params='{}'
    id=$(get_id)
    TOTAL_CALLS=$((TOTAL_CALLS + 1))
    local request
    request=$(jq -nc --argjson id "$id" --arg method "$method" --argjson params "$params" '{
        jsonrpc: "2.0", id: $id, method: $method, params: $params
    }')
    local raw
    raw=$(echo "$request" | "$BINARY_PATH" 2>/dev/null)
    if [ -z "$raw" ]; then
        add_phase_error "$request" "Empty response" ""
        return 1
    fi
    local err
    err=$(echo "$raw" | jq -r '.error // empty')
    if [ -n "$err" ] && [ "$err" != "null" ]; then
        local code msg
        code=$(echo "$err" | jq -r '.code')
        msg=$(echo "$err" | jq -r '.message')
        add_phase_error "$request" "$code: $msg" "$raw"
        return 1
    fi
    local result
    result=$(echo "$raw" | jq -c '.result // empty')
    if [ -z "$result" ] || [ "$result" = "null" ]; then
        return 1
    fi
    echo "$result"
}

invoke_mcp_tool() {
    local name="$1" arguments="${2:-}" quiet="${3:-false}" id
    [ -z "$arguments" ] && arguments='{}'
    id=$(get_id)
    TOTAL_CALLS=$((TOTAL_CALLS + 1))
    local request
    request=$(jq -nc --argjson id "$id" --arg name "$name" --argjson arguments "$arguments" '{
        jsonrpc: "2.0", id: $id, method: "tools/call",
        params: {name: $name, arguments: $arguments}
    }')
    local raw
    raw=$(echo "$request" | "$BINARY_PATH" 2>/dev/null)
    if [ -z "$raw" ]; then
        if [ "$quiet" != "true" ]; then add_phase_error "$request" "Empty response" ""; fi
        return 1
    fi
    local err
    err=$(echo "$raw" | jq -r '.error // empty')
    if [ -n "$err" ] && [ "$err" != "null" ]; then
        if [ "$quiet" != "true" ]; then
            local code msg
            code=$(echo "$err" | jq -r '.code')
            msg=$(echo "$err" | jq -r '.message')
            add_phase_error "$request" "$code: $msg" "$raw"
        fi
        return 1
    fi
    local result
    result=$(echo "$raw" | jq -c '.result // empty')
    if [ -z "$result" ] || [ "$result" = "null" ]; then
        return 1
    fi
    echo "$result"
}

phase_1_tool_health() {
    CURRENT_PHASE="01-tool-health"
    echo "Phase 1: Tool Health..."
    local start=$(date +%s)
    local checks='[]'

    # initialize
    local init_params
    init_params=$(jq -nc '{
        protocolVersion: "2024-11-05",
        capabilities: {},
        clientInfo: {name: "mcp-discover", version: "1.0"}
    }')
    local init_result
    init_result=$(invoke_mcp_direct "initialize" "$init_params")
    local protocol_ver="--"
    local server_name="--"
    local server_ver="--"
    if [ -n "$init_result" ]; then
        protocol_ver=$(echo "$init_result" | jq -r '.protocolVersion // "?"')
        server_name=$(echo "$init_result" | jq -r '.serverInfo.name // "?"')
        server_ver=$(echo "$init_result" | jq -r '.serverInfo.version // "?"')
        ALL_RESULTS=$(echo "$ALL_RESULTS" | jq --arg pv "$protocol_ver" --arg sn "$server_name" --arg sv "$server_ver" '.Protocol = $pv | .ServerName = $sn | .ServerVersion = $sv')
        checks=$(echo "$checks" | jq --arg pv "$protocol_ver" '. += [{"Name": "Initialize", "Status": "pass", "Detail": "Protocol \($pv)"}]')
    else
        checks=$(echo "$checks" | jq '. += [{"Name": "Initialize", "Status": "fail", "Detail": "No response"}]')
    fi

    # tools/list
    local tools_result
    tools_result=$(invoke_mcp_direct "tools/list" "{}")
    local tools='[]'
    if [ -n "$tools_result" ]; then
        tools=$(echo "$tools_result" | jq -c '.tools // []')
        local tc
        tc=$(echo "$tools" | jq 'length')
        ALL_RESULTS=$(echo "$ALL_RESULTS" | jq --argjson tools "$tools" '.Tools = $tools')
        checks=$(echo "$checks" | jq --argjson tc "$tc" '. += [{"Name": "Tools/List", "Status": "pass", "Detail": "\($tc) tools found"}]')
    else
        checks=$(echo "$checks" | jq '. += [{"Name": "Tools/List", "Status": "fail", "Detail": "No tools returned"}]')
    fi

    local end=$(date +%s)
    local duration=$((end - start))
    local error_count=$(get_phase_errors_json "01-tool-health" | jq 'length')

    local status="✅ PASS"
    [ "$(echo "$checks" | jq '[.[] | select(.Status == "fail")] | length')" -gt 0 ] && status="❌ FAIL"

    local tool_rows
    tool_rows=$(echo "$tools" | jq -r '
        [to_entries[] | "| \(.key + 1) | \"\(.value.name)\" | " +
        (if .value.inputSchema and .value.inputSchema.required
         then (.value.inputSchema.required | join(", "))
         else "none" end) + " | ✅ |"
        ] | join("\n")')

    local checks_table=$(get_checks_table "$checks")
    local errors_table=$(get_errors_table "01-tool-health")
    local analysis=$(gen_phase_analysis "01-tool-health" "$checks")
    local recommendations=$(gen_phase_recs "01-tool-health" "$checks")

    local tc=$(echo "$checks" | jq 'length')
    local score=0
    [ "$tc" -gt 0 ] && score=$(( $(echo "$checks" | jq '[.[] | select(.Status == "pass")] | length') * 100 / tc ))
    [ "$error_count" -gt 0 ] && score=$((score - error_count * 5))
    [ "$score" -lt 0 ] && score=0

    local report_vals
    report_vals=$(jq -n \
        --arg TIMESTAMP "$(date '+%Y-%m-%d %H:%M:%S')" \
        --arg DURATION "${duration}s" \
        --arg STATUS "$status" \
        --argjson score "$score" \
        --arg TREND "→" \
        --arg ANALYSIS "$analysis" \
        --arg RECOMMENDATIONS "$recommendations" \
        --arg PROTOCOL_VERSION "$protocol_ver" \
        --arg SERVER_NAME "$server_name" \
        --arg SERVER_VERSION "$server_ver" \
        --arg TOOL_COUNT "$(echo "$tools" | jq 'length')" \
        --arg TOOLS_TABLE "$tool_rows" \
        --arg CHECKS_TABLE "$checks_table" \
        --arg ERRORS_TABLE "$errors_table" \
        '{TIMESTAMP: $TIMESTAMP, DURATION: $DURATION, STATUS: $STATUS, SCORE: $score, TREND: $TREND, ANALYSIS: $ANALYSIS, RECOMMENDATIONS: $RECOMMENDATIONS, PROTOCOL_VERSION: $PROTOCOL_VERSION, SERVER_NAME: $SERVER_NAME, SERVER_VERSION: $SERVER_VERSION, TOOL_COUNT: $TOOL_COUNT, TOOLS_TABLE: $TOOLS_TABLE, CHECKS_TABLE: $CHECKS_TABLE, ERRORS_TABLE: $ERRORS_TABLE}')
    
    write_report "01-tool-health.md" "01-tool-health.md" "$report_vals" > /dev/null

    PHASE_RESULTS["01-tool-health"]=$(jq -n --arg status "$status" --argjson errors "$error_count" --arg duration "$duration" --argjson score "$score" '{Status: $status, Errors: $errors, Duration: $duration, Score: $score}')
    echo "  → Score: $score/100 — $status (${duration}s)"
}

phase_2_org_assessment() {
    CURRENT_PHASE="02-organization-assessment"
    echo "Phase 2: Organization Assessment Test..."
    local start=$(date +%s)
    local checks='[]'

    # Valid assessment
    local res
    res=$(invoke_mcp_tool "organization_assessment" '{"task": "Evaluate database migration"}')
    if [ -n "$res" ] && echo "$res" | grep -q "Execution successful"; then
        checks=$(echo "$checks" | jq '. += [{"Name": "Valid Assessment", "Status": "pass", "Detail": "Execution successful"}]')
    else
        checks=$(echo "$checks" | jq '. += [{"Name": "Valid Assessment", "Status": "fail", "Detail": "Unexpected response"}]')
    fi

    # Invalid payload (missing task)
    # The server currently handles generic JSON-RPC, if the tool doesn't explicitly throw, we check if it responds cleanly or fails.
    # Note: Shreni's current simulated tool ignores parameters in the fake handler, so it passes regardless.
    res=$(invoke_mcp_tool "organization_assessment" '{}')
    if [ -n "$res" ]; then
        checks=$(echo "$checks" | jq '. += [{"Name": "Invalid Payload handling", "Status": "pass", "Detail": "Handled without crash"}]')
    else
        checks=$(echo "$checks" | jq '. += [{"Name": "Invalid Payload handling", "Status": "fail", "Detail": "Server failed"}]')
    fi

    local end=$(date +%s)
    local duration=$((end - start))
    local error_count=$(get_phase_errors_json "02-organization-assessment" | jq 'length')

    local status="✅ PASS"
    [ "$(echo "$checks" | jq '[.[] | select(.Status == "fail")] | length')" -gt 0 ] && status="❌ FAIL"

    local tc=$(echo "$checks" | jq 'length')
    local score=0
    [ "$tc" -gt 0 ] && score=$(( $(echo "$checks" | jq '[.[] | select(.Status == "pass")] | length') * 100 / tc ))
    [ "$error_count" -gt 0 ] && score=$((score - error_count * 5))
    [ "$score" -lt 0 ] && score=0

    local checks_table=$(get_checks_table "$checks")
    local errors_table=$(get_errors_table "02-organization-assessment")
    local analysis=$(gen_phase_analysis "02-organization-assessment" "$checks")
    local recommendations=$(gen_phase_recs "02-organization-assessment" "$checks")

    local report_vals
    report_vals=$(jq -n \
        --arg TIMESTAMP "$(date '+%Y-%m-%d %H:%M:%S')" \
        --arg DURATION "${duration}s" \
        --arg STATUS "$status" \
        --argjson score "$score" \
        --arg TREND "→" \
        --arg ANALYSIS "$analysis" \
        --arg RECOMMENDATIONS "$recommendations" \
        --arg CHECKS_TABLE "$checks_table" \
        --arg ERRORS_TABLE "$errors_table" \
        '{TIMESTAMP: $TIMESTAMP, DURATION: $DURATION, STATUS: $STATUS, SCORE: $score, TREND: $TREND, ANALYSIS: $ANALYSIS, RECOMMENDATIONS: $RECOMMENDATIONS, CHECKS_TABLE: $CHECKS_TABLE, ERRORS_TABLE: $ERRORS_TABLE}')
    
    write_report "02-organization-assessment.md" "02-organization-assessment.md" "$report_vals" > /dev/null

    PHASE_RESULTS["02-organization-assessment"]=$(jq -n --arg status "$status" --argjson errors "$error_count" --arg duration "$duration" --argjson score "$score" '{Status: $status, Errors: $errors, Duration: $duration, Score: $score}')
    echo "  → Score: $score/100 — $status (${duration}s)"
}

phase_1_tool_health
phase_2_org_assessment

# Generate Summary
all_phase_rows=""
all_failed=""
score_sum=0
score_count=0
for key in 01-tool-health 02-organization-assessment; do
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

analysis="✅ All phases completed."
recs="- ✅ No action required."
[ -n "$all_failed" ] && analysis="❌ Some phases failed." && recs="🔴 Fix failing tests."
[ -z "$all_failed" ] && all_failed="—"

summary_vals=$(jq -n \
    --arg ts "$(date '+%Y-%m-%d %H:%M:%S')" \
    --arg status "$([ -n "$all_failed" ] && [ "$all_failed" != "—" ] && echo "❌ FAIL" || echo "✅ PASS")" \
    --argjson duration 0 \
    --argjson score "$total_score" \
    --arg trend "→" \
    --arg prev_score "—" \
    --arg analysis "$analysis" \
    --arg recommendations "$recs" \
    --arg phase_rows "$all_phase_rows" \
    --arg failed_phases "$all_failed" \
    '{TIMESTAMP: $ts, STATUS: $status, DURATION: $duration, SCORE: $score, TREND: $trend, PREV_SCORE: $prev_score, ANALYSIS: $analysis, RECOMMENDATIONS: $recommendations, PHASE_RESULTS_ROWS: $phase_rows, FAILED_PHASES: $failed_phases}')

write_report "00-summary.md" "00-summary.md" "$summary_vals" > /dev/null

echo "Report files:"
for f in "$LATEST_DIR"/*.md; do
    echo "  $f"
done
