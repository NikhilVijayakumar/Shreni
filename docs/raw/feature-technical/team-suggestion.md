# Team Suggestion — Feature Technical Design

## Purpose

This document describes the architectural realization of the Team Suggestion feature.

Team Suggestion dynamically identifies an optimal subset of Personas from the Compiled Build for a given task using semantic search.

---

## Feature Specification

* **Feature:** docs/raw/feature/team-suggestion.md
* **Architecture:** docs/raw/architecture/component-model.md

---

## Participating Components

### Suggestion Engine
The core algorithm that iterates over task requirements and attempts to map them to available Personas.

### Semantic Searcher
Queries the Semantic Index to find Personas based on vector similarity.

### Dependency Resolver
Ensures that if Persona A is selected and their Workflow requires Persona B, Persona B is also suggested.

---

## Component Interactions

```text
Task Definition
      │
      ▼
Suggestion Engine ───▶ Semantic Searcher (Find best matching Personas)
      │
      ▼
Dependency Resolver (Expand team based on required dependencies)
      │
      ▼
Suggested Team Roster
```

---

## Runtime Constraints
* The algorithm must deterministically resolve dependencies to prevent infinite loops (e.g., if Persona A requires B, and B requires A).
* Suggestion must halt and require human approval before passing the roster to workflow generation.

## Security Considerations
* Suggestion logic cannot bypass the read-only nature of the Compiled Build. It only selects from existing, validated capabilities.
