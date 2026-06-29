# Repository Structure

## Purpose

This document defines the repository organization for the Shreni platform.

The repository structure mirrors the architectural component model. Each major logical component maps to a separate module or crate with a single responsibility, ensuring independent compilation, testing, and versioning.

---

## Workspace Organization

Implementation lives under the `crates/` folder as a Rust workspace.

**Rationale:** A workspace structure isolates the compiler logic from the runtime server and shared schema definitions. This provides a clear boundary between specification, compilation, and execution.

Top-level modules:

```text
shreni/
├── Cargo.toml                  # Workspace root
│
├── crates/                     # Implementation folder
│   ├── common/                 # Shared configuration and utilities
│   │
│   ├── schemas/                # Domain types (Personas, Skills, Workflows)
│   │
│   ├── compiler/               # Knowledge Compiler (Validation, Extraction, Optimization)
│   │
│   ├── intelligence/           # Platform Intelligence (Assessment, Planning)
│   │
│   └── mcp-runtime/            # Stateless MCP Server implementation
│
├── docs/                       # Documentation (Vision, Architecture, Features, Engineering)
│
└── tests/                      # End-to-End integration tests
```

---

## Crate Responsibilities

| Crate | Architectural Component | Responsibility |
|---|---|---|
| `common` | Shared Utilities | Error handling, configuration, path utilities |
| `schemas` | Vault Definitions | Strongly typed structs for Personas, Workflows, etc. |
| `compiler` | Organization Compiler | Pipeline stages: Schema to Optimization |
| `intelligence` | Platform Intelligence | Team suggestion, organization assessment algorithms |
| `mcp-runtime` | MCP Runtime | Exposing the compiled build via the Model Context Protocol |

---

## Dependency Graph

Dependencies follow the architectural pipeline. Circular dependencies are strictly forbidden.

```text
common
  ↑
schemas (depends on common)
  ↑
compiler (depends on schemas, common)
  ↑
intelligence (depends on compiler, schemas)
  ↑
mcp-runtime (depends on compiler, schemas, common)
```

---

## File Naming Conventions

* **Source Files:** `snake_case.rs`
* **Documentation Files:** `kebab-case.md`
* **Test Files:** `*_test.rs` or `*_spec.rs`

---

## Generated Artifacts

The following generated artifacts are excluded from version control (e.g., via `.gitignore`):

| Pattern | Contents |
|---|---|
| `/target/` | Cargo build artifacts and binaries |
| `*.shreni_build` | Compiled Semantic Organization Builds |

---

## Traceability

This document derives from:
* Architecture: Component Model
* Engineering Principles
* Technology Selection

Repository Structure provides the foundation for:
* Build Standards
* Testing Standards
