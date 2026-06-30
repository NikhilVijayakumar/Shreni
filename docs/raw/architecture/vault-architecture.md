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

Example:

```text
Name: Senior Software Architect
Role: Architecture Leadership
Goal: Design scalable enterprise systems.
Responsibilities:
  - Architecture Review
  - Technical Leadership
  - Design Decisions
Backstory: 15 years of experience in distributed systems and enterprise architecture.
```

Shreni models experienced professionals rather than junior roles. Typical personas span Engineering, Business, Quality, Security, Operations, and Documentation domains.

## Skill
**Responsibility:** Defines reusable capabilities.
**Attributes:** Capability definition, execution parameters.
*Skills are decoupled from personas and shared across multiple personas.*

Example:

```text
Name: API Design
Description: Design and specify RESTful or GraphQL APIs.
Input Parameters:
  - domain: string (the business domain)
  - constraints: string (performance, security, etc.)
```

Skills are reusable across personas. Common examples include Requirement Analysis, Repository Analysis, System Design, Risk Assessment, Technical Writing, Code Review, and Test Strategy.

## Workflow
**Responsibility:** Defines how work is executed.
**Scope:** 
- *Persona Workflows:* How an individual executes their specific responsibility.
- *Team Workflows:* How collaboration occurs (dynamically generated during Team Planning).

Example — Persona Workflow:

```text
Software Architect — Architecture Review

Analyze Requirements
       ↓
Review Existing Architecture
       ↓
Identify Risks
       ↓
Produce Recommendations
```

Example — Team Workflow:

```text
Architect → Technical Lead → Backend Engineer → QA Lead → Technical Writer
(Architecture Review → Implementation Planning → Implementation → Validation → Documentation)
```

## Protocol
**Responsibility:** Defines behavioral rules.
**Scope:**
- *Persona Protocols:* Rules governing individual behavior (e.g., "always justify decisions").
- *Team Protocols:* Rules governing collaboration (e.g., "required approvals", "handoff rules").

Example — Persona Protocol:

```text
Software Architect

Always:
  - Consider scalability
  - Consider maintainability
  - Justify decisions

Never:
  - Ignore security
  - Invent requirements
```

## Policy
**Responsibility:** Defines organization-wide governance.
**Scope:** Organization-wide rules (e.g., compliance requirements, global quality standards).

Examples:
- Approval requirements
- Ownership rules
- Compliance requirements
- Quality standards

## Template
**Responsibility:** Defines standardized outputs.
**Scope:** Standardized structural formats for artifacts (e.g., ADRs, Review Reports).

Examples:
- ADR (Architecture Decision Record)
- Review Report
- Audit Report
- Risk Assessment
- Technical Specification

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
