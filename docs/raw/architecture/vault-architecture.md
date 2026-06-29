# Vault Architecture

## Purpose

This document defines the architectural structure of a Shreni Vault.

A Vault is the atomic unit of authoring. It represents exactly one AI organization. This document outlines the separation of responsibilities within the Vault's internal assets.

---

# Vault Anatomy

A Vault is composed of distinct registries of organizational assets.

```text
Enterprise Engineering Vault
    ├── Personas
    ├── Skills
    ├── Workflows
    ├── Protocols
    ├── Policies
    └── Templates
```

Changing the Vault changes the organization. The runtime itself remains unchanged.

---

# Vault Assets

Every asset type has exactly one defined architectural responsibility.

## Persona
**Responsibility:** Defines professional identity.
**Attributes:** Name, Role, Goal, Responsibilities, Backstory (professional experience, not fiction).
*No single persona should possess every skill or perform every task.*

## Skill
**Responsibility:** Defines reusable capabilities.
**Attributes:** Capability definition, execution parameters.
*Skills are decoupled from personas and shared across multiple personas.*

## Workflow
**Responsibility:** Defines how work is executed.
**Scope:** 
- *Persona Workflows:* How an individual executes their specific responsibility.
- *Team Workflows:* How collaboration occurs (dynamically generated during Team Planning).

## Protocol
**Responsibility:** Defines behavioral rules.
**Scope:**
- *Persona Protocols:* Rules governing individual behavior (e.g., "always justify decisions").
- *Team Protocols:* Rules governing collaboration (e.g., "required approvals", "handoff rules").

## Policy
**Responsibility:** Defines organization-wide governance.
**Scope:** Organization-wide rules (e.g., compliance requirements, global quality standards).

## Template
**Responsibility:** Defines standardized outputs.
**Scope:** Standardized structural formats for artifacts (e.g., ADRs, Review Reports).

---

# Organizational Isolation

A Vault provides total organizational isolation.

```text
One Vault -> One Organization -> One Build -> One MCP Service
```

A Vault is never merged with another Vault. If an orchestrator requires access to multiple organizations (e.g., Engineering and Legal), it must connect to multiple, distinct MCP Services.

---

# Traceability

This document derives from:
* System Overview
