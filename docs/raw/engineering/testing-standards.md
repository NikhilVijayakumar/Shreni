# Testing Standards

## Purpose

This document defines the testing strategy for the Shreni platform to ensure the compiler and runtime function perfectly under all conditions.

Testing validates our engineering principles, particularly "Fail Fast" and "Deterministic by Default".

---

## Testing Pyramid

Shreni utilizes a strict testing pyramid.

### 1. Unit Tests
* **Scope:** Individual functions, parser components, and specific validation rules within the `compiler` and `schemas` crates.
* **Goal:** Verify logic at the lowest level. Ensures that individual schema validation rules correctly accept or reject specific fields.
* **Location:** Written in the same file as the source code (idiomatic Rust).

### 2. Integration Tests
* **Scope:** Testing across crate boundaries. Specifically, testing the entire compiler pipeline from raw Vault to Compiled Build.
* **Goal:** Ensure that the sequence of validation, dependency resolution, and extraction produces the correct Semantic Index and Capability Graph.
* **Location:** Located in the `/tests/` directory at the root of the workspace.

### 3. E2E (End-to-End) Tests
* **Scope:** Testing the MCP Runtime server.
* **Goal:** Verify that a compiled organization can be loaded and successfully queried via MCP requests from a simulated client.

---

## Test Data

* Test data (mock Vaults) must be checked into the repository under `/tests/fixtures/`.
* Test Vaults must cover both "happy paths" (valid organizations) and explicitly defined "failure paths" (e.g., Vaults missing a specific protocol).

---

## Code Coverage

While strict code coverage percentages are not mandated, all critical validation logic and the entire compilation pipeline must have comprehensive coverage. Untested validation logic is a critical risk.

---

## Traceability

This document derives from:
* Engineering Principles
* Repository Structure
