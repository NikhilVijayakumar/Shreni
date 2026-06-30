# Organization Assessment — Feature Technical Design

## Purpose

This document describes the architectural realization of the Organization Assessment feature.

It evaluates whether the compiled organization is capable of performing a specific, user-provided task by querying the Semantic Index and Capability Graph.

---

## Feature Specification

* **Feature:** docs/raw/feature/organization-assessment.md
* **Architecture:** docs/raw/architecture/component-model.md

---

## Participating Components

### Assessment Coordinator
Receives the task description and orchestrates the gap analysis.

### AI Provider Abstraction
Embeds the incoming task description for similarity matching.

### Semantic Searcher
Queries the Semantic Index using the task embedding to find required Capabilities.

### Gap Analyzer
Compares the required Capabilities against the available Capability Graph to produce a delta (the gap).

---

## Component Interactions

```text
Task Description
      │
      ▼
Assessment Coordinator ───▶ AI Provider (Embed Task)
      │
      ▼
Semantic Searcher (Query Semantic Index)
      │
      ▼
Gap Analyzer (Compare against Capability Graph)
      │
      ▼
Feasibility Report
```

---

## Runtime Constraints
* The Assessment operates purely in memory against the Read-Only Compiled Build.
* AI calls for task embedding must handle latency and retries.

## External Dependencies
* AI Provider for generating the task embedding.

## Failure Handling
* If the AI provider is unavailable, the assessment gracefully degrades by reporting an error rather than crashing the system.
