# Technology Selection

## Purpose

This document explains the rationale behind the technology choices for the Shreni platform.

Technology selection is driven by our core engineering principles: Compiler First, Stateless Runtime, Determinism, and Minimal Dependencies.

No internally-managed shared libraries exist yet, so no External Context documents are referenced. If shared engineering dependencies arise in the future, they will be documented under `docs/raw/external-context/`.

---

## Programming Language: Rust

### Rationale
Rust has been selected as the primary implementation language for the Shreni compiler and runtime for the following reasons:

* **Memory Safety without GC:** As a compiler, Shreni processes complex dependency graphs and semantic structures. Predictable memory behavior and the absence of garbage collection pauses are essential for fast, deterministic compilation.
* **Expressive Type System:** The domain modeling of Personas, Skills, and Workflows benefits heavily from Rust's enums, traits, and strict typing.
* **Single Executable:** Rust produces statically linked binaries with no runtime dependencies, making the compiler and the MCP runtime trivial to distribute and deploy.

### Alternatives Considered
* **Go:** Has fast compilation but the type system is less expressive for complex domain modeling of organizational rules and graphs.
* **Python:** Rejected due to runtime dependency management issues and slower execution speed for complex compilation and validation tasks.

---

## Runtime Protocol: Model Context Protocol (MCP)

### Rationale
Shreni exposes compiled organizations through stateless services using the Model Context Protocol (MCP).

* **Standardization:** MCP provides a standardized, interoperable protocol for connecting AI models to external tools and contexts.
* **Portability:** By using MCP, Shreni organizations can be consumed by any MCP-compatible LLM or orchestration platform natively, without requiring custom integrations.
* **Stateless Alignment:** MCP naturally supports our "Stateless Runtime" principle, passing context and tool execution strictly per request.

---

## Serialization and Parsing: Serde

### Rationale
* **Serde** is the de facto standard serialization framework in Rust. It provides zero-cost abstractions for parsing JSON/YAML Vault definitions into strongly typed Rust structs.
* It is critical for the "Fail Fast" principle, immediately rejecting malformed Vault inputs during the Schema Validation stage.

---

## Content Hashing: SHA-256

### Rationale
SHA-256 is used to generate deterministic hashes for Compiled Builds to ensure versioning and integrity. It is fast, secure, and easily implemented via standard Rust crates without external dependencies.

---

## Traceability

This document derives from:
* Architecture: System Overview
* Engineering Principles

Technology Selection provides context for:
* Repository Structure
* Build Standards
