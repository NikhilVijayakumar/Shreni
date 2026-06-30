# Shreni — Manual Audit Guide

> Run from project root: `~/PycharmProjects/Shreni`
>
> All CLI commands: `cargo run --bin cli -- <subcommand>`

---

## Prerequisites

### MCP Inspector
The official visual testing tool for MCP servers: `https://github.com/modelcontextprotocol/inspector`

```bash
npx @modelcontextprotocol/inspector cargo run --bin mcp_runtime
```

Starts proxy server on `localhost:6277` and opens web UI at `http://localhost:6274`.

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
**Verify:** The compiler passes Schema Validation but fails with a `ReferenceValidationError` indicating a Persona requested a non-existent Skill.

### 1.3 — Successful Compilation
Purpose: Ensure a valid Vault compiles fully into the Read-Only Artifact.

```bash
cargo run --bin cli -- compile ./tests/fixtures/valid-vault/
```
**Verify:** 
- Exits cleanly (Code 0).
- Generates `.shreni/compiled_organization.bin` (or equivalent compiled format).
- Generates `.shreni/manifest.json`.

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

## Phase 3 — MCP Runtime Audit (Functional)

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

**Test Scenarios:**

| Action | Expected |
|---|---|
| Initialize (Auto on connect) | Server info returned |
| `tools/list` | All compiled Skills and Workflows are listed as tools |
| `tools/call` | Call a basic Skill tool. Must execute statelessly and return result. |
| Invalid tool | Call `nonexistent`. Must return JSON-RPC Error (-32601) |

---

## CLI Reference

| Action | Command |
|---|---|
| Compile | `cargo run --bin cli -- compile <path>` |
| Validate | `cargo run --bin cli -- validate <path>` |
| Assess | `cargo run --bin cli -- assess "<task>"` |
| Run MCP | `cargo run --bin mcp_runtime` |
| MCP Inspector | `npx @modelcontextprotocol/inspector cargo run --bin mcp_runtime` |
