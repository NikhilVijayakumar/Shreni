# Team Workflow Generation — Feature Technical Design

## Purpose

This document describes the architectural realization of the Team Workflow Generation feature.

It takes a human-approved team roster and synthesizes a specific collaboration workflow, defining handoffs and order of operations.

---

## Feature Specification

* **Feature:** docs/raw/feature/team-workflow-generation.md
* **Architecture:** docs/raw/architecture/component-model.md

---

## Participating Components

### Workflow Synthesizer
Analyzes the responsibilities of the selected Personas and generates a Directed Acyclic Graph (DAG) representing the sequence of work.

### Handoff Definer
Creates explicit boundaries between steps (e.g., defining that the output of Step 1 is the input of Step 2).

---

## Component Interactions

```text
Approved Team Roster
      │
      ▼
Workflow Synthesizer (Build Execution DAG)
      │
      ▼
Handoff Definer (Define I/O contracts between nodes)
      │
      ▼
Generated Team Workflow
```

---

## Runtime Constraints
* The generated workflow must be a strict Directed Acyclic Graph (DAG) to guarantee termination during execution.
* Must validate that all required inputs for a step are produced by preceding steps.

## Failure Handling
* If the Synthesizer detects unresolvable circular dependencies among the selected team, it aborts generation and requests human intervention.
