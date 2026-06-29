# Security Standards

## Purpose

This document defines the security architecture and standards for the Shreni platform.

Security is an architectural property, not a bolt-on feature. Shreni prioritizes "Secure by Default" and "Stateless Runtime" to minimize the attack surface.

---

## Threat Model

### Malicious Vaults
A Vault is authored by humans, but could be manipulated to include malicious payloads (e.g., path traversal attacks in file references, massive cyclic dependencies causing denial-of-service, or prompt injection strings in Persona backstories).

### Orchestrator Exploitation
A compromised external AI orchestrator could attempt to use the MCP Runtime to execute unauthorized actions on the host machine.

---

## Architectural Mitigations

### 1. Isolated Compilation
* The compiler must sanitize all file paths within a Vault. It must never allow references to files outside the Vault directory (`../` traversal blocks).
* The compiler must enforce recursion limits during Dependency Resolution to prevent stack overflow or CPU exhaustion (DoS).

### 2. Runtime Statelessness
* The MCP runtime does not execute arbitrary code. It only executes capabilities defined in the Compiled Build.
* The MCP runtime holds no persistent memory or session state, meaning a session hijacking attack yields no historical context.

### 3. Read-Only State
* The compiled semantic build is loaded into memory as Read-Only. The runtime has no capability to modify or rewrite the organization rules at runtime.

---

## Dependency Auditing

* `cargo audit` must be run continuously in CI to detect known CVEs in the dependency supply chain.
* Vulnerable dependencies must be updated or replaced immediately.

---

## Traceability

This document derives from:
* Architecture: Runtime Boundary
* Engineering Principles
