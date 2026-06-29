# Component Model

## Purpose

This document defines the logical component model of the Shreni platform.

The Component Model identifies the major architectural components, their responsibilities, ownership boundaries, dependencies, and interaction contracts. Components represent logical responsibilities within the platform rather than implementation details.

---

## System Overview

Shreni follows a pipeline architecture consisting of Vault Management, Organization Compiler, and MCP Runtime. See [System Overview](system-overview.md) for the complete architecture description.

---

# Component Overview

The platform consists of the following logical components:

```text
                     Vault Management System
                               │
                               ▼
                        Approved Vault
                               │
                ┌──────────────┴──────────────┐
                ▼                             ▼
       Organization Compiler          Platform Intelligence
                │                             │
                └──────────────┬──────────────┘
                               │
                        Compiled Build
                               │
                               ▼
                          MCP Runtime
                               │
                               ▼
                     External Orchestration
```

Each component has one primary architectural responsibility.

---

# Components

## Vault Management System (External)

The Vault Management System represents external tools used to author and approve the organization structure.

### Responsibilities
* Creating personas, skills, workflows, protocols, policies, templates
* Editing organizations
* Version control
* Human approval of Vaults

### Dependencies
None. (This exists outside of Shreni's execution context).

---

## Organization Compiler

The compiler is the heart of the Shreni platform, transforming raw vaults into optimized semantic builds.

### Responsibilities
* Schema and Reference Validation
* Semantic and Organizational Validation
* Dependency Resolution
* Capability Extraction
* Semantic Indexing and Embedding Generation
* Producing the compiled organization package

### Dependencies
* Vault Management System (Provides the Approved Vault)

---

## Platform Intelligence

Platform Intelligence represents built-in services that help analyze and assess compiled organizations.

### Responsibilities
* Organization Assessment (evaluating capability coverage for tasks)
* Team Planning (suggesting and compiling dynamic teams)
* Skill Gap Analysis

### Dependencies
* Organization Compiler (Requires a compiled organization to assess)

---

## MCP Runtime

The MCP Runtime executes the compiled organization as a stateless service.

### Responsibilities
* Serve the stateless Model Context Protocol (MCP) server
* Execute Persona Workflows
* Enforce Protocol rules

### Dependencies
* Organization Compiler (Consumes the Compiled Build)

---

## External Orchestration (External)

External orchestration platforms manage the long-running execution of agents using Shreni's MCP server.

### Responsibilities
* Sessions and Context windows
* Persistent memory and Project state
* Human approvals during execution
* Artifact storage

### Dependencies
* MCP Runtime

---

# Component Relationships

Component dependencies flow in one direction:
Vault Management -> Organization Compiler -> MCP Runtime -> External Orchestration.

Circular dependencies are prohibited.

---

# Interaction Contracts

Components interact through documented contracts.

| Provider                 | Consumer                | Purpose                         |
|--------------------------|-------------------------|---------------------------------|
| Vault Management System  | Organization Compiler   | Provides Approved Vault         |
| Organization Compiler    | MCP Runtime             | Provides Compiled Build         |
| Organization Compiler    | Platform Intelligence   | Provides Compiled Build         |
| MCP Runtime              | External Orchestration  | Exposes capabilities via MCP    |

---

# Traceability

This document derives from:
* System Overview

This document provides context for:
* Compilation Pipeline
* Runtime Boundary
