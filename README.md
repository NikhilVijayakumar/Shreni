# Shreni

> **Compiler and Runtime for AI Organizations**

Shreni is a compiler-first platform for building, validating, and serving reusable AI organizations. It transforms human-approved AI organization Vaults into compiled, optimized semantic builds exposed via a stateless MCP (Model Context Protocol) runtime.

Organizations — comprising personas, skills, workflows, protocols, policies, and templates — are authored once, compiled once, and reused across any number of projects.

---

## Documentation

| Category | Location | Description |
|----------|----------|-------------|
| Vision | [docs/raw/vision/](docs/raw/vision/) | Product purpose, principles, and non-goals |
| Architecture | [docs/raw/architecture/](docs/raw/architecture/) | System structure, components, boundaries, compilation pipeline, vault model, lifecycle |
| Engineering | [docs/raw/engineering/](docs/raw/engineering/) | Engineering principles, technology selection, build/test/security standards |
| Features | [docs/raw/feature/](docs/raw/feature/) | Functional specifications for each capability |
| Feature Technical | [docs/raw/feature-technical/](docs/raw/feature-technical/) | Architectural realization of each feature |
| Standards | [docs/raw/standards/](docs/raw/standards/) | Project-specific documentation standards |

---

## Repository Structure

```
shreni/
├── Cargo.toml              # Workspace root
├── crates/                 # Implementation
│   ├── common/             # Shared configuration and utilities
│   ├── schemas/            # Domain types (Personas, Skills, Workflows)
│   ├── compiler/           # Knowledge Compiler
│   ├── intelligence/       # Platform Intelligence (Assessment, Planning)
│   ├── mcp_runtime/        # Stateless MCP Server
│   └── cli/                # Command-line interface
├── docs/                   # Documentation
└── tests/                  # Integration tests
```

---

## Getting Started

### Prerequisites

- Rust toolchain (edition 2021)

### Build

```sh
cargo build --workspace
```

### Run

```sh
cargo run --bin mcp_runtime
```

### Test

```sh
cargo test --workspace
```

---

## License

MIT
