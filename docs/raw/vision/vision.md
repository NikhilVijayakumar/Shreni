# Shreni Vision

## Purpose

Shreni is a compiler-first platform for building, validating, and serving reusable AI organizations.

Rather than treating AI agents as isolated prompts embedded inside individual applications, Shreni treats AI organizations as structured, compilable assets. 

Its objective is to ensure that AI organizations—comprising experienced professionals, organizational standards, reusable workflows, governance, and collaboration patterns—are authored once, compiled once, and reused across many projects.

---

# Vision

Every AI application should be able to instantly integrate with a compiled, reusable AI organization.

An organization should communicate:

* Professional expertise and identities
* Organizational standards and governance
* Reusable workflows and protocols
* Expected collaboration patterns
* Team structures and dynamics

without requiring developers to manually engineer prompts or orchestration logic for every new project.

Organizations are compiled.

Runtimes are stateless.

Expertise is distributed as a service.

---

# Problem

Modern agent frameworks focus almost entirely on individual agents and manual prompt engineering.

Critical organizational knowledge is frequently:

* tightly coupled to specific application logic
* manually recreated for every new project
* inconsistent across different systems
* difficult to validate before execution
* lacking in governance and standards

Developers are forced to build and manage state, memory, conversation history, and project state within the agent logic itself.

The result is:

* fragmented agent definitions
* lack of organizational governance
* repeated context reconstruction
* reduced reusability across projects
* unpredictable runtime behavior

This approach does not scale to complex, multi-agent enterprise structures.

---

# Solution

Shreni transforms human-approved AI organizations (Vaults) into compiled, optimized semantic builds exposed via a stateless runtime.

```text
                    Vault Management System
                            │
                     Approved Vault
                            │
                            ▼
                  ┌───────────────────┐
                  │      Shreni       │
                  ├───────────────────┤
                  │ Organization      │
                  │ Compiler          │
                  │                   │
                  │ Validation        │
                  │ Semantic Analysis │
                  │ Capability Index  │
                  │ Organization      │
                  │ Assessment        │
                  └───────────────────┘
                            │
                     Compiled Build
                            │
                            ▼
                     Stateless MCP
                            │
                            ▼
                     MCP Compatible LLM
```

Every stage has one responsibility.

Vault Management handles authoring and approval.

Shreni handles compilation and stateless execution.

External platforms handle orchestration, memory, and state.

---

# Platform Pillars

Shreni is built upon five foundational pillars.

## Organizations Instead of Agents

Modern agent frameworks focus on individual agents. Shreni focuses on organizations.
The organization becomes a reusable asset containing experienced professionals, organizational standards, reusable workflows, governance, and collaboration patterns.

## Compiler First

Organizations are compiled before execution.
Compilation performs schema, reference, semantic, and organizational validation, alongside dependency resolution and embedding generation. The runtime never consumes raw Vault files, ensuring that errors are caught at build-time rather than run-time.

## Stateless Runtime

Shreni owns no persistent state.
It intentionally does not manage memory, conversation history, project state, user interfaces, or artifact storage. Those responsibilities are delegated entirely to external orchestration platforms.

## Human Approved Organizations

Organizations are created and approved outside Shreni.
Shreni only accepts approved Vaults. It acts as a compiler and runtime, not as an authoring tool.

## Separation of Responsibilities

Every artifact has exactly one responsibility:
* **Persona:** Defines professional identity
* **Skill:** Defines reusable capability
* **Workflow:** Defines how a persona performs work
* **Protocol:** Defines behavioral rules
* **Policy:** Defines organizational governance
* **Template:** Defines standardized outputs

---

# Guiding Principles

* Organizations instead of isolated agents.
* Compile-time validation over runtime errors.
* Stateless execution by default.
* Explicit separation of responsibilities.
* Separation of authoring from execution.
* Reusability and portability across projects.
* Deterministic compilation of AI organizations.
* Integration via standardized protocols (MCP).

---

## Target Audience

Shreni is designed for organizations building advanced, multi-agent AI systems.

Typical users include:

* AI Application Developers
* Enterprise AI Teams
* Organization Designers
* Platform Engineers
* AI Orchestration Platforms

---

# Long-Term Vision

AI organizations become reusable, portable, and interoperable assets.

Instead of distributing prompts, organizations distribute professional expertise.

Instead of manually constructing agents, organizations are compiled and validated.

Instead of embedding organizational knowledge into every project, organizations expose their capabilities through stateless MCP services.

The compiled AI organization becomes a versioned, auditable, and deterministic asset that integrates seamlessly into any AI ecosystem.

---

# Success Criteria

Shreni succeeds when:

* AI organizations can be reused across different projects without modification.
* The compiler detects organizational inconsistencies and semantic errors before runtime execution.
* Stateless MCP services expose organizational capabilities efficiently to external orchestrators.
* New projects can instantly leverage existing compiled organizations.
* Organizational knowledge remains independent of the specific application using it.
* The separation between authoring, compilation, and orchestration is strictly maintained.

---

# Non-Goals

Shreni intentionally does not provide:

* Vault editing
* Persona authoring
* Workflow authoring
* Protocol authoring
* Policy authoring
* Organization approval
* Project management
* Persistent memory
* Conversation history
* User interface
* Long-term state management

These responsibilities belong to external systems.

---

# Summary

Shreni is a compiler-first platform for AI organizations.

It transforms static Vaults of organizational knowledge into validated, optimized, and executable semantic builds. By embracing a stateless runtime and exposing capabilities through the Model Context Protocol (MCP), Shreni allows complex AI organizations to be reused across any number of projects and orchestrators. 

Rather than treating agents as disjointed scripts, Shreni elevates them into structured, governable, and professional organizational constructs that drive scalable AI ecosystems.
