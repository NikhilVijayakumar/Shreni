# Engineering Principles

## Purpose

This document defines the engineering principles that govern the implementation of the Shreni platform.

Engineering principles shape every technical decision, including code organization, testing, and operational practices. They ensure that Shreni remains a robust, predictable, and scalable compiler-first platform.

---

## Principles

### Compiler First

Validation must happen at build time, not run time. All organizational structures (Personas, Skills, Workflows) must be explicitly validated during compilation. The runtime must never consume raw Vault files directly. This guarantees that if an organization can be executed, it is structurally and semantically correct.

### Stateless Runtime

The MCP Runtime must remain completely stateless. It must not manage memory, conversation history, project state, user interfaces, or artifact storage. These responsibilities belong exclusively to the external AI orchestrator. The runtime exists only to expose capabilities and enforce predefined protocols.

### Deterministic by Default

The platform's compilation behavior must be perfectly deterministic. Given the same input Vault, the compiler must always produce the identical semantic build. Randomness or hidden state in the compilation pipeline is prohibited.

### Separation of Responsibilities

Every component in the system and every artifact in the Vault must have exactly one responsibility. Personas define identity, Skills define capabilities, and Workflows define processes. Code modules should mirror this strict separation of concerns.

### Fail Fast

Errors should be detected and reported as early as possible. Schema, reference, and semantic errors during compilation must fail the build with precise, actionable diagnostic messages. Silent failures or "best-effort" compilation is not permitted.

### Explicit Validation

All inputs, references, semantics, and organizational constraints must be explicitly validated during the compilation phase. Implicit behavior or assumptions during compilation are prohibited.

### Minimal Dependencies

Every external dependency carries a maintenance and security cost. Dependencies must be justified by clear engineering value. Where reasonable, prefer standard libraries and well-established packages over niche alternatives.

### Repository Isolation

Engineering knowledge is isolated. One Vault defines exactly one organization, which compiles to one build. Organizations are never merged dynamically at runtime.

---

## Traceability

This document derives from:
* Vision
* Architecture: System Overview

Engineering Principles provide the foundation for:
* Technology Selection
* Repository Structure
* Build Standards
* Testing Standards
