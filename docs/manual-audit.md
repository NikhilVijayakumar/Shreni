# Shreni — Audit & Verification Guide

> Run from project root: `~/PycharmProjects/Shreni` (Ubuntu) or `E:\Python\Shreni` (Windows)
>
> All CLI commands: `cargo run --bin cli -- <subcommand>` (virtual workspace)

---

## 1. Automated Test Runner

The testing suite automatically audits multiple phases of the Shreni platform in a single execution. It replaces the need to run commands individually and provides comprehensive file-based reporting.

### Windows (PowerShell)

Script: `scripts/run-tests.ps1`

```powershell
# Full test suite (Phase 1 & 2)
.\scripts\run-tests.ps1

# Skip build step (already built)
.\scripts\run-tests.ps1 -SkipBuild
```

### Ubuntu (Bash)

Script: `scripts/run-tests.sh`

```bash
# Full test suite (Phase 1 & 2)
./scripts/run-tests.sh

# Skip build step (already built)
./scripts/run-tests.sh --skip-build
```

### Generated Reports

A markdown report is saved automatically after every run with detailed metrics and phase-by-phase breakdowns. Multiple reports are generated in a single execution.

Reports are saved to:
```
docs/report/tests/latest/00-summary.md
docs/report/tests/latest/01-phase1.md
docs/report/tests/latest/02-phase2.md
```
Previous runs are automatically archived in `docs/report/tests/archive/`.

The reports contain a failure summary table, test metrics, trend tracking, and captured output for each failing test. Feed the report directly to Claude Code to debug failures:

**Windows (PowerShell):**
```powershell
# Example: hand latest report to Claude Code
claude "here are the failing tests: $(Get-Content docs\report\tests\latest\00-summary.md)"
```

**Ubuntu (Bash):**
```bash
# Example: hand latest report to Claude Code
claude "here are the failing tests: $(cat docs/report/tests/latest/00-summary.md)"
```

---

## 2. What the Automated Suite Tests

The `run-tests` script executes the following phases automatically. 

### Phase 1 — Compiler Pipeline & Platform Intelligence
*Handled automatically by the test scripts (`invoke_phase1`).*

Goal: Validate the compilation pipeline and organizational validation rules. No MCP, no AI.

1. **Compile Valid Vault**: Ensures a valid Vault compiles fully into a Read-Only Artifact (`cargo run --bin cli -- compile <path>`).
2. **Organizational Validation**: Runs diagnostic checks on a successfully compiled Vault to ensure no warnings like "Missing Security Domain" or "Duplicate Capability" prevent operation (`cargo run --bin cli -- validate <path>`).
3. **Organization Assessment**: Simulates asking the organization if it can complete a task to verify semantic search and gap analysis logic (`cargo run --bin cli -- assess "<task>"`).

### Phase 2 — MCP Runtime Protocol
*Handled automatically by the test scripts (`invoke_phase2`).*

Goal: Validate the stateless MCP server protocol compliance via standard JSON-RPC over stdin.

1. **Initialize**: Verifies server info is returned on `initialize`.
2. **Tools List**: Verifies compiled Skills and Workflows are exposed correctly via `tools/list`.
3. **Tools Call**: Verifies tools execute statelessly and return expected results.
4. **Edge Cases**: Validates server resilience against malformed JSON, unknown methods, missing tool names, and rapid concurrent calls.

---

## 3. Manual Functional Testing

While the automated suite tests the protocol and compiler, you may want to manually inspect the MCP tools using visual interfaces.

### Prerequisites

The MCP server is a binary entry point at `crates/mcp_runtime/src/main.rs`.

Build:
```bash
cargo build --bin mcp_runtime
```

### 3.1 — MCP Inspector (Web UI)

Official visual testing tool: https://github.com/modelcontextprotocol/inspector

```bash
npx @modelcontextprotocol/inspector cargo run --bin mcp_runtime
```
Starts proxy server on `localhost:6277` and opens web UI at `http://localhost:6274`.
Docs: https://modelcontextprotocol.io/docs/tools/inspector

### 3.2 — AI Integration

Only when automated tests pass successfully.

#### Claude Code

Configure MCP server in Claude Code's `mcp.json`:

```json
{
  "mcpServers": {
    "shreni": {
      "command": "cargo",
      "args": ["run", "--bin", "mcp_runtime"]
    }
  }
}
```

Test prompts:
- "Assess if this organization can handle a database migration."
- "What Personas are available in the organization?"
- "Execute the Architecture Review workflow."

#### OpenCode
Configure MCP server in OpenCode's settings. Verify capability retrieval works.

---

## 4. CLI Reference

If you need to run individual commands for manual debugging, use the virtual workspace CLI:

| Action | Command |
|---|---|
| Compile | `cargo run --bin cli -- compile <path>` |
| Validate | `cargo run --bin cli -- validate <path>` |
| Assess | `cargo run --bin cli -- assess "<task>"` |
| Build MCP | `cargo build --bin mcp_runtime` |
| Run MCP | `cargo run --bin mcp_runtime` |
| MCP Inspector | `npx @modelcontextprotocol/inspector cargo run --bin mcp_runtime` |

---

## 5. Architecture Invariants

1. **Compilation** → Validation must happen at build time, never at runtime.
2. **Stateless Runtime** → MCP Runtime relies entirely on the Compiled Artifact. It maintains no internal state.
3. **Data Ownership** → Personas own identity, Skills own capabilities, Workflows own process execution.
