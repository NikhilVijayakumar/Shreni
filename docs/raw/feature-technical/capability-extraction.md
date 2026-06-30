# Capability Extraction — Feature Technical Design

## Purpose

This document describes the architectural realization of the Capability Extraction feature.

Capability Extraction transforms the validated, static definitions of Personas and Skills into an interconnected Capability Graph, enabling dynamic querying by the Platform Intelligence modules.

---

## Feature Specification

* **Feature:** docs/raw/feature/capability-extraction.md
* **Architecture:** docs/raw/architecture/compilation-pipeline.md

---

## Participating Components

### Graph Extractor
Iterates over the semantically validated objects and maps relationships (Persona -> Workflow -> Skill) into a unified, traversable graph data structure.

### Capability Graph (Memory Model)
An optimized graph representation holding nodes (Personas, Skills) and edges (ownership, requirement) used for efficient traversal during team generation.

---

## Component Interactions

```text
Semantically Validated Objects
      │
      ▼
Graph Extractor
      │
      ▼
Capability Graph (In-Memory)
```

---

## Runtime Constraints
* Must build the graph deterministically. The exact same input must always produce the exact same graph topology and node IDs.
* Graph traversal must be optimized for reads, as the structure is read-only after compilation.

## Data Ownership
* The Graph Extractor owns the creation of the graph.
* The Capability Graph becomes a read-only artifact owned by the Compiled Build.

## Failure Handling
* If cyclic dependencies are detected during graph generation that were not caught in validation, extraction fails and aborts the compilation pipeline.
