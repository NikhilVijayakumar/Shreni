# Shreni — Manual Audit Guide

> Run from project root: `~/PycharmProjects/Shreni` (Ubuntu) or `E:\Python\Shreni` (Windows)
>
> All CLI commands: `cargo run --bin cli -- <subcommand>` (virtual workspace)

---

## Automated Test Runner

Scripts are provided for both platforms to automate these manual steps:

### Windows (PowerShell)

Script: `scripts/run-tests.ps1`

```powershell
# Quick run (Phase 1 & 2)
.\scripts\run-tests.ps1

# Full platform + MCP (requires Node.js)
.\scripts\run-tests.ps1 -WithMCP

# Skip build step (already built)
.\scripts\run-tests.ps1 -SkipBuild
```

### Ubuntu (Bash)

Script: `scripts/run-tests.sh`

```bash
# Quick run (Phase 1 & 2)
./scripts/run-tests.sh

# Full platform + MCP (requires Node.js)
./scripts/run-tests.sh --with-mcp

# Skip build step (already built)
./scripts/run-tests.sh --skip-build
```

A markdown report is saved automatically after every run to `docs/report/manual-audit/`. You can feed this report directly to Claude Code to debug failures.

---

## Prerequisites

### MCP Server Binary

The MCP server is a binary entry point at `crates/mcp_runtime/src/main.rs`.

Build:

```bash
cargo build --bin mcp_runtime
```

The binary speaks **MCP JSON-RPC 2.0 over stdio**:
- Reads JSON-RPC 2.0 requests from stdin
- Writes JSON-RPC 2.0 responses to stdout
- Logs/tracing go to stderr

### MCP Inspector

Official visual testing tool: https://github.com/modelcontextprotocol/inspector

```bash
npx @modelcontextprotocol/inspector cargo run --bin mcp_runtime
```

Starts proxy server on `localhost:6277` and opens web UI at `http://localhost:6274`.

Docs: https://modelcontextprotocol.io/docs/tools/inspector

---

## Phase 1 — Compilation Audit (CLI Only)

Goal: validate the compilation pipeline. No MCP, no AI.

### 1.1 — Schema Validation Failure
Purpose: Ensure the compiler correctly rejects malformed Vaults.

```bash
cargo run --bin cli -- compile ./tests/fixtures/bad-schema-vault/
```
**Verify:** The compiler exits with a non-zero code and a `SchemaValidationError` indicating the exact missing field or invalid type.

### 1.2 — Reference Validation Failure
Purpose: Ensure the compiler detects broken internal references.

```bash
cargo run --bin cli -- compile ./tests/fixtures/bad-reference-vault/
```
**Verify:** The compiler passes Schema Validation but fails with a `ReferenceValidationError` indicating a Persona requested a non-existent Skill or Workflow.

### 1.3 — Dependency Cycle Detection
Purpose: Ensure the intelligence compiler halts on circular dependencies.

```bash
cargo run --bin cli -- compile ./tests/fixtures/cyclic-vault/
```
**Verify:** Exits with `CycleDetected` error, listing the nodes in the cycle.

### 1.4 — Successful Compilation
Purpose: Ensure a valid Vault compiles fully into the Read-Only Artifact.

```bash
cargo run --bin cli -- compile ./tests/fixtures/valid-vault/
```
**Verify:** 
- Exits cleanly (Code 0).
- Generates optimized artifact with SHA-256 hash.

### 1.5 — Incremental Compile
Change one file in the valid vault:

```bash
cargo run --bin cli -- compile ./tests/fixtures/valid-vault/
```
**Expected:** Only the changed file rebuilt (not full recompile).

---

## Phase 2 — Platform Intelligence Audit (CLI Only)

Goal: validate organizational validation rules and team suggestion.

### 2.1 — Organizational Validation
Purpose: Run diagnostic checks on a successfully compiled Vault.

```bash
cargo run --bin cli -- validate ./tests/fixtures/valid-vault/
```
**Verify:** 
- Outputs a JSON or Markdown report of warnings (e.g., "Missing Security Domain", "Duplicate Capability").
- Exits cleanly (Code 0) since validation is diagnostic, not fatal.

### 2.2 — Organization Assessment
Purpose: Ask the organization if it can complete a task.

```bash
cargo run --bin cli -- assess "Perform a full security review of the backend"
```
**Verify:**
- Prints the required capabilities based on semantic search.
- Prints the gap analysis.
- Concludes with `Feasible: true` or `Feasible: false`.

---

## Phase 3 — MCP Binary + Inspector (Functional Audit)

Goal: validate the stateless MCP server using the official Inspector.

### 3.1 — Build MCP binary
```bash
cargo build --bin mcp_runtime
```

Verify binary accepts JSON-RPC on stdin:
```bash
echo '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}' | cargo run --bin mcp_runtime
```
**Expected:** JSON-RPC response containing `serverInfo`.

### 3.2 — Inspector UI Testing
Start the inspector:
```bash
npx @modelcontextprotocol/inspector cargo run --bin mcp_runtime
```

**Test Scenarios in UI:**

| Step | Action | Expected |
|---|---|---|
| Initialize | Auto on connect | Server info + protocol version returned |
| `tools/list` | Click | All compiled Skills and Workflows are listed as tools with schemas |
| `tools/call` | Call a basic Skill tool | Must execute statelessly and return result text |
| Invalid tool | Call `nonexistent` | Error response (-32601) |

### 3.3 — Inspector CLI mode (single-call)

```bash
npx @modelcontextprotocol/inspector --cli cargo run --bin mcp_runtime --method tools/list
```

### 3.4 — Scriptable CLI testing (stdin JSON-RPC)

For CI/automation, pipe JSON-RPC directly to the MCP binary (no Node.js or inspector needed):

```bash
# tools/list
echo '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}' | cargo run --bin mcp_runtime

# tools/call
echo '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"organization_assessment","arguments":{"task":"security review"}}}' | cargo run --bin mcp_runtime
```

---

## Phase 3.5 — Protocol Compliance (Edge Cases)

Still using the Inspector or Scriptable CLI. Test error handling and robustness:

| Test | Input | Expected |
|---|---|---|
| Malformed JSON | `not json` | Parse error (-32700) |
| Missing method | `{}` | Parse error |
| Unknown method | valid JSON, random method | Method not found (-32601) |
| Missing tool name | `tools/call` without `name` | Invalid params (-32602) |
| Rapid calls | 50 sequential calls | No memory leak, all respond |
| Shutdown | Close Inspector | Process exits cleanly |

---

## Phase 4 — AI Integration

Only when Phases 1, 2, and 3 pass.

### 4.1 — Claude Code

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

### 4.2 — OpenCode

Configure MCP server in OpenCode's settings. Verify capability retrieval works.

---

## CLI Reference

| Action | Command |
|---|---|
| Compile | `cargo run --bin cli -- compile <path>` |
| Validate | `cargo run --bin cli -- validate <path>` |
| Assess | `cargo run --bin cli -- assess "<task>"` |
| Build MCP | `cargo build --bin mcp_runtime` |
| Run MCP | `cargo run --bin mcp_runtime` |
| MCP Inspector | `npx @modelcontextprotocol/inspector cargo run --bin mcp_runtime` |

---

## Architecture Invariants

1. **Compilation** → Validation must happen at build time, never at runtime.
2. **Stateless Runtime** → MCP Runtime relies entirely on the Compiled Artifact. It maintains no internal state.
3. **Data Ownership** → Personas own identity, Skills own capabilities, Workflows own process execution.
