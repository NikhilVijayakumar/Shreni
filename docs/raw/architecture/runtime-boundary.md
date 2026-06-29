# Runtime Boundary

## Purpose

This document defines the runtime boundaries of the Shreni platform.

Runtime Boundaries describe how the MCP Runtime operates, how state is intentionally excluded, and how the compiled semantic build is exposed to external orchestrators.

---

## Runtime Philosophy

Shreni operates as a purely stateless runtime. 
Once compilation is complete, the runtime merely executes and exposes the compiled organization via a Model Context Protocol (MCP) server. 

The runtime intentionally refuses to hold persistent state, keeping memory management, sessions, and project logic strictly in the hands of the orchestrator.

This separation ensures:
* deterministic execution
* reproducible capabilities
* clear separation between the organization logic and the current project state

---

# Runtime Layers

The runtime consists of explicit layers:

```text
       External AI Orchestrator
                │
                ▼
           MCP Adapter
                │
                ▼
        Knowledge Runtime (Stateless)
                │
                ▼
         Compiled Build (Read-Only)
```

Source documentation (the raw Vault) never participates in runtime execution.

---

# Runtime Components

## MCP Adapter
The MCP Adapter translates external requests into runtime operations over the standard Model Context Protocol. It handles the I/O but contains no execution logic.

## Knowledge Runtime
The Knowledge Runtime executes Persona workflows and enforces Protocols. It answers queries and orchestrates capabilities based solely on the read-only Compiled Build.

---

# Runtime Boundaries

## Execution Boundary
The runtime boundary explicitly excludes state. 
The runtime does NOT track:
* Conversation history
* Project state
* Memory
* Human approval flows
* User Interfaces

All state is tracked by the External Orchestrator.

## Compilation Boundary
Compilation produces the semantic build. 
The runtime consumes the semantic build.
The two never mix. The runtime cannot modify or re-compile an organization.

## Repository Boundary
Organizations are isolated. One Vault compiles to One Build which results in One MCP Service. Organizations are never merged at runtime.

---

# Resource Ownership

| Resource                 | Owner                     | Runtime Access |
|--------------------------|---------------------------|----------------|
| Raw Vault                | Vault Management System   | None           |
| Compiled Build           | Organization Compiler     | Read-Only      |
| Runtime State            | None (Stateless)          | N/A            |
| Persistent Memory        | External Orchestrator     | None           |

---

# Traceability

This document derives from:
* System Overview
* Component Model
