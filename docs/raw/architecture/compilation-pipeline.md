# Compilation Pipeline

## Purpose

This document outlines the architecture of Shreni's Compilation Pipeline.

Because Shreni is a compiler-first platform, the process of turning a raw Vault into an executable semantic build is the most complex architectural component. This document breaks down the compilation stages.

---

# Pipeline Overview

The compiler executes a deterministic sequence of stages.

```text
Approved Vault
      │
      ▼
Schema Validation
      │
      ▼
Reference Validation
      │
      ▼
Semantic Validation
      │
      ▼
Organizational Validation
      │
      ▼
Dependency Resolution
      │
      ▼
Capability Extraction
      │
      ▼
Embedding Generation
      │
      ▼
Optimization
      │
      ▼
Compiled Organization
```

---

# Compilation Stages

## Schema Validation
**Responsibility:** Check structural correctness.
**Checks:** Required fields, data types, version compatibility.

## Reference Validation
**Responsibility:** Ensure all entity references resolve.
**Checks:** Missing skills, missing workflows, broken links between personas and capabilities.

## Semantic Validation
**Responsibility:** Validate organizational consistency.
**Checks:** Ensures workflows do not require unavailable skills, or personas do not reference missing protocols.

## Organizational Validation
**Responsibility:** Assess the systemic health of the organization.
**Outputs Diagnostics for:** Missing domains, weak role coverage, duplicate responsibilities, unbalanced specialization.

## Dependency Resolution
**Responsibility:** Map out and resolve the dependency graph of organizational assets to ensure a valid execution order.

## Capability Extraction
**Responsibility:** Extract and index the capabilities provided by the organization into a capability graph.

## Embedding Generation
**Responsibility:** Generate semantic embeddings and indexes for rapid retrieval during runtime team planning or capability querying.

## Optimization
**Responsibility:** Pack the data structures for optimized execution in the stateless runtime.

---

# Compiler Outputs

The final output is a single cohesive package containing:
* Organization Metadata
* Entity Registries (Persona, Skill, Workflow, Protocol, Policy, Template)
* Capability Graph
* Dependency Graph
* Semantic Index & Embeddings
* Diagnostics

---

# Traceability

This document derives from:
* System Overview
* Component Model
