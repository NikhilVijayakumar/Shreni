# Build Standards

## Purpose

This document defines the build strategy and requirements for compiling Shreni's compiler and runtime.

Our "Deterministic by Default" engineering principle requires that builds are highly reproducible and explicitly configured.

---

## Toolchain Requirements

* **Language Edition:** Rust 2021 Edition.
* **Toolchain Version:** A specific stable Rust toolchain version (e.g., `1.75.0`) must be defined in a `rust-toolchain.toml` file to guarantee reproducibility across all developer and CI environments.
* **Cargo Make / Just:** Optional build orchestration scripts to standardise common tasks (e.g., `build`, `lint`, `test`).

---

## Build Profiles

Shreni utilizes explicitly defined Cargo build profiles.

### Development Profile (`dev`)
Optimized for rapid compilation times. Debug assertions are enabled to support the "Fail Fast" principle during development. Unoptimized execution speed is acceptable.

### Release Profile (`release`)
Optimized for execution performance and binary size. Debug assertions are disabled. LTO (Link Time Optimization) is enabled to produce the fastest possible MCP Runtime and Organization Compiler.

---

## Determinism

The build process must be deterministic. The same source code must produce an identical binary regardless of the environment.
* Do not rely on environment variables to change compilation paths dynamically.
* All configuration must reside in tracked files.

---

## Offline First

The build process must not require an active internet connection after dependencies have been fetched. All necessary crates must be available in the local cargo cache.

---

## Traceability

This document derives from:
* Engineering Principles
* Repository Structure
