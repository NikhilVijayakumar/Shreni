# Vault Schema Validation — Feature Technical Design

## Purpose

This document describes the architectural realization of the Vault Schema Validation feature.

Vault Schema Validation represents the first stage of the Shreni compiler pipeline. It applies architectural principles (Compiler First, Fail Fast) to structurally validate input Vaults using deterministic parsing components.

---

## Feature Specification

* **Feature:** docs/raw/feature/vault-schema-validation.md
* **Architecture:** docs/raw/architecture/compilation-pipeline.md, docs/raw/architecture/component-model.md

---

## Participating Components

### Compiler Pipeline Orchestrator
Coordinates the sequence of compilation stages. It invokes the Schema Validator as the first action and halts the pipeline if validation fails.

### Schema Validator
A dedicated component responsible for reading raw file bytes and converting them into strongly-typed domain models. It is the only component in the platform permitted to interact with untrusted, unparsed Vault inputs.

### Domain Schemas
Architectural data structures defining the exact required shape of Personas, Skills, Workflows, etc.

---

## Component Interactions

```text
Raw Vault Files
      │
      ▼
Compiler Orchestrator
      │
      ▼
Schema Validator ───▶ Domain Schemas (Type Checking)
      │
      ▼
Validated Domain Objects (Passed to Reference Validator)
```

---

## Runtime Constraints
* Validation must be purely deterministic and offline.
* The validator must read files entirely into memory or stream them cleanly without mutating them.

## Security Considerations
* **Path Traversal:** The Schema Validator must sanitize all file paths originating from the raw Vault to ensure it does not read outside the expected directory boundaries.
* **Denial of Service (DoS):** Size limits must be enforced during deserialization to prevent malicious Vaults from exhausting memory.

## Failure Handling
* Any structural error (missing fields, wrong types) results in immediate pipeline termination.
* Errors are wrapped with precise file, line, and column context and returned to the user.
