# System Overview

## Purpose

This document provides a high-level architectural overview of the Shreni platform.

Shreni is a compiler-first platform that translates approved AI organization Vaults into stateless MCP services. The system intentionally separates authoring from execution and relies on external platforms for persistent state management.

This document describes the logical organization of the platform.

Implementation details are documented separately.

---

## Component Model

The system is composed of the following primary logical components: Vault Management System (External), Organization Compiler, Platform Intelligence, and MCP Runtime. Each component has defined responsibilities and dependencies. See [Component Model](component-model.md) for a detailed breakdown.

---

# Platform Overview

Shreni is organized into a pipeline architecture.

```text
                    Vault Management System
                            │
                     Approved Vault
                            │
                            ▼
                  ┌───────────────────┐
                  │      Shreni       │
                  ├───────────────────┤
                  │   Organization    │
                  │     Compiler      │
                  └───────────────────┘
                            │
                     Compiled Build
                            │
                            ▼
                     Stateless MCP
                        Runtime
                            │
                            ▼
                     MCP Compatible
                      Orchestrators
```

Each stage in the pipeline has a single responsibility.
Together they transform static organizational knowledge into deterministic, executable MCP capabilities.

Compilation produces an optimized semantic build that serves as the execution blueprint for the MCP Runtime.

---

# Architectural Layers

## Organization Compiler

The Organization Compiler transforms an approved Vault into an optimized semantic build.

It performs:
* Schema Validation
* Reference Validation
* Semantic Validation
* Organizational Validation
* Dependency Resolution
* Capability Extraction

See [Compilation Pipeline](compilation-pipeline.md) for details.

---

## MCP Runtime

The MCP Runtime exposes compiled engineering knowledge to development tools and AI agents.

The runtime provides:
* Stateless execution of capabilities
* Persona and Workflow delegation
* Protocol enforcement

See [Runtime Boundary](runtime-boundary.md) for details on state management.

---

## Platform Intelligence

A set of optional, built-in platform services that analyze the compiled organization but do not form part of the organization itself.

Examples include:
* Organization Assessment
* Team Planning
* Skill Gap Analyzer

---

# Architectural Principles

Shreni follows these architectural principles.

### Compiler First
Organizations are compiled and validated before execution. Runtimes never operate on raw, unvalidated Vault files.

### Statelessness
Shreni and its compiled MCP services remain completely stateless. They delegate state, memory, and UI to external orchestration platforms.

### Separation of Concerns
Authoring, compilation, and orchestration are strictly separated. 
Vaults define organization structure. See [Vault Architecture](vault-architecture.md) for the internal structure.

---

# Traceability

This document derives from:

* Vision

This document provides architectural context for:

* Component Model
* Runtime Boundary
* Compilation Pipeline
* Vault Architecture
