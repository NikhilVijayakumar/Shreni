# Team Protocol Generation — Feature Technical Design

## Purpose

This document describes the architectural realization of the Team Protocol Generation feature.

It injects global organizational policies and specific collaboration rules into the generated team environment, ensuring governance during execution.

---

## Feature Specification

* **Feature:** docs/raw/feature/team-protocol-generation.md
* **Architecture:** docs/raw/architecture/component-model.md

---

## Participating Components

### Protocol Injector
Reads global Policies from the Compiled Build and translates them into actionable Runtime Protocols for the specific Team Workflow.

### Boundary Enforcer Definition
Generates the specific constraints that the MCP Runtime will enforce (e.g., "Persona A requires approval from Persona B before committing").

---

## Component Interactions

```text
Generated Team Workflow + Global Policies (from Build)
      │
      ▼
Protocol Injector
      │
      ▼
Boundary Enforcer Definition
      │
      ▼
Generated Team Protocols
```

---

## Runtime Constraints
* Generated protocols cannot contradict the Global Policies defined in the Vault.
* Protocol logic must be serializable so it can be packaged in the Team Compilation stage.
