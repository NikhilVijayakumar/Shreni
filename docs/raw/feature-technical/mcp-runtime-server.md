# MCP Runtime Server — Feature Technical Design

## Purpose

This document describes the architectural realization of the MCP Runtime Server.

The MCP Runtime Server exposes the capabilities of a Compiled Build (or Team Package) to external orchestrators via a stateless Model Context Protocol interface. It enforces the "Stateless Runtime" architectural principle.

---

## Feature Specification

* **Feature:** docs/raw/feature/mcp-runtime-server.md
* **Architecture:** docs/raw/architecture/runtime-boundary.md

---

## Participating Components

### MCP Protocol Adapter
Handles the standard MCP JSON-RPC transport (stdio or HTTP/SSE). Parses incoming requests and formats responses.

### Request Router
Routes incoming MCP method calls (e.g., `tools/list`, `tools/call`) to the appropriate execution handler based on the loaded Compiled Build.

### Stateless Executor
Executes the requested Skill or Workflow. It relies entirely on arguments passed in the request and reads from the Compiled Build. It maintains no internal state.

---

## Component Interactions

```text
External Orchestrator
      │ (JSON-RPC)
      ▼
MCP Protocol Adapter
      │
      ▼
Request Router ───▶ Read-Only Compiled Build (Fetch tool definitions)
      │
      ▼
Stateless Executor ───▶ Read-Only Compiled Build (Fetch Skill execution logic)
      │
      ▼
(Return Result up the chain)
```

---

## Runtime Constraints
* **Total Statelessness:** The server must not store session tokens, memory buffers, or conversation history. All context must be provided in the request payload.
* **Deterministic Execution:** Given the same request arguments and the same Compiled Build, the Executor must behave identically.

## Security Considerations
* The server must not execute arbitrary binaries or shell commands unless explicitly defined as an authorized, sandboxed Skill in the Vault.
* Input validation must be performed on all JSON-RPC payloads before routing to prevent injection attacks.

## Failure Handling
* Any execution failure (e.g., invalid tool arguments, missing protocol approval) results in a structured MCP Error Response, not a server crash.
