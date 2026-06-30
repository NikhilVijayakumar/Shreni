# Team Compilation — Feature Technical Design

## Purpose

This document describes the architectural realization of the Team Compilation feature.

It takes the suggested roster, generated workflows, and generated protocols, and packages them into a targeted, executable Team Package for the MCP Runtime.

---

## Feature Specification

* **Feature:** docs/raw/feature/team-compilation.md
* **Architecture:** docs/raw/architecture/compilation-pipeline.md

---

## Participating Components

### Sub-Build Packager
Similar to the main Build Packager, but operates on a subset of the Capability Graph specific to the Team.

### Context Serializer
Serializes the required Skills, Protocols, and Workflows into the final package format.

---

## Component Interactions

```text
Team Roster + Team Workflow + Team Protocols
      │
      ▼
Sub-Build Packager
      │
      ▼
Context Serializer
      │
      ▼
Team Execution Package (Passed to MCP Runtime)
```

---

## Runtime Constraints
* Must produce a strictly deterministic output hash for the Team Package.
* Must perfectly isolate the subset of knowledge—the package must not contain Personas or Skills not required by the team.

## Security Considerations
* The isolation constraint ensures that an external orchestrator executing this team cannot accidentally access unrelated organizational capabilities.
