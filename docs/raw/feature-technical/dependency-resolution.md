# Dependency Resolution — Feature Technical Design

## Purpose

This document describes the architectural realization of the Dependency Resolution feature.

Dependency Resolution sits between Organizational Validation and Capability Extraction in the compiler pipeline. It consumes validated domain objects and produces a deterministic dependency graph that guarantees valid execution ordering.

---

## Feature Specification

* **Feature:** docs/raw/feature/dependency-resolution.md
* **Architecture:** docs/raw/architecture/compilation-pipeline.md

---

## Participating Components

### Dependency Graph Builder
Analyzes all validated domain objects and constructs a directed graph where edges represent dependencies between entities (Persona requires Skill, Workflow requires Skill, etc.).

### Cycle Detector
Walks the graph using graph traversal with cycle detection. If a cycle is found, compilation halts and the exact cycle path is reported.

### Topological Sorter
Produces a deterministic topological ordering of all assets using stable topological sort, ensuring stable output across identical inputs.

---

## Component Interactions

```text
Validated Domain Objects
       │
       ▼
Dependency Graph Builder ───▶ Cycle Detector
       │
       ▼
Topological Sorter
       │
       ▼
Dependency Graph (Passed to Capability Extraction)
```

---

## Runtime Constraints
* The dependency graph must be built deterministically — same input always produces identical graph topology.
* Cycle detection must complete efficiently to handle large organizations.
* Topological sort must use stable ordering for nodes with equal priority to guarantee deterministic output.

## Security Considerations
* Recursion depth limits must be enforced during graph traversal to prevent stack overflow from maliciously deep dependency chains.
* The total number of nodes and edges must be bounded to prevent CPU exhaustion (DoS).

## Failure Handling
* If a cycle is detected, compilation terminates immediately with a precise error listing the entities in the cycle.
* If topological sort fails due to structural inconsistency, compilation halts and reports the unresolved nodes.
