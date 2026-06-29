# Dependency Standards

## Purpose

This document defines the rules for including external libraries in the Shreni platform.

Dependencies introduce maintenance overhead and security risks. We adhere strictly to the "Minimal Dependencies" engineering principle.

---

## Dependency Evaluation Criteria

Before adding a new crate to `Cargo.toml`, it must be evaluated against the following criteria:

1. **Necessity:** Can this be trivially implemented in the standard library? If it takes fewer than 100 lines of straightforward code to implement, write it internally instead of importing a crate.
2. **Maintenance:** Is the crate actively maintained? Look at issue resolution rates, recent commits, and community adoption.
3. **Bloat:** Does the crate pull in an excessive dependency tree? Use `cargo tree` to evaluate transitive dependencies.
4. **License:** Is the license compatible with Shreni? (e.g., MIT, Apache 2.0).

---

## Approved Dependencies

A small subset of foundational crates are pre-approved for use across the workspace:
* `serde` / `serde_json` - For serialization.
* `anyhow` / `thiserror` - For unified error handling.
* `clap` - For CLI operations.
* `tracing` - For structured logging.

---

## Version Pinning

* External dependencies should be specified using semantic versioning in `Cargo.toml`.
* The `Cargo.lock` file must be committed to version control to guarantee that all environments build with the exact same dependency tree.

---

## Traceability

This document derives from:
* Engineering Principles
* Technology Selection
