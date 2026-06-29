# Shreni 

> **Compiler and Runtime for AI Organizations**

---

# Vision

Shreni is a compiler-first platform for building, validating, and serving reusable AI organizations.

Instead of defining individual AI agents inside every application, Shreni compiles complete organizational structures into optimized semantic builds that can be exposed through stateless MCP services.

The platform models experienced AI professionals, their responsibilities, organizational processes, and collaboration patterns rather than treating agents as isolated prompts.

An organization is authored once, compiled once, and reused across many projects.

---

# Core Philosophy

Shreni is based on several architectural principles.

## Organizations Instead of Agents

Modern agent frameworks focus on individual agents.

Shreni focuses on organizations.

Organizations contain:

* Experienced professionals
* Organizational standards
* Reusable workflows
* Governance
* Collaboration patterns

The organization becomes a reusable asset.

---

## Compiler First

Organizations are compiled before execution.

Compilation performs:

* Schema validation
* Reference validation
* Semantic validation
* Organizational validation
* Dependency resolution
* Capability extraction
* Semantic indexing
* Build optimization

Runtime never consumes raw Vault files.

---

## Stateless Runtime

Shreni owns no persistent state.

It does not manage:

* Memory
* Conversation history
* Project state
* User interface
* Artifact storage

Those responsibilities belong to an external orchestration platform.

---

## Human Approved Organizations

Organizations are created and approved outside Shreni.

Shreni only accepts approved Vaults.

---

## Separation of Responsibilities

Every artifact has exactly one responsibility.

| Artifact | Responsibility                      |
| -------- | ----------------------------------- |
| Persona  | Defines professional identity       |
| Skill    | Defines reusable capability         |
| Workflow | Defines how a persona performs work |
| Protocol | Defines behavioral rules            |
| Policy   | Defines organizational governance   |
| Template | Defines standardized outputs        |

---

# High-Level Architecture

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

---

# System Boundaries

Shreni intentionally separates authoring from execution.

## Vault Management System

Responsible for:

* Creating personas
* Creating skills
* Creating workflows
* Creating protocols
* Creating policies
* Editing organizations
* Version control
* Human approval

Output:

Approved Vault

---

## Shreni

Responsible for:

* Compilation
* Validation
* Semantic analysis
* Organization assessment
* Team planning
* Team compilation
* MCP runtime

Input:

Approved Vault

---

# Vault

A Vault represents exactly one AI organization.

```text
Enterprise Engineering Vault

Personas

Skills

Workflows

Protocols

Policies

Templates
```

A Vault defines:

* Organization philosophy
* Professional expertise
* Organizational standards
* Operational practices

Changing the Vault changes the organization.

The runtime remains unchanged.

---

# Organizational Isolation

One Vault always represents one organization.

```text
One Vault

↓

One Organization

↓

One Build

↓

One MCP Service
```

Organizations are never merged during compilation.

Projects may use multiple organizations simultaneously through multiple MCP servers.

Example:

```text
Engineering MCP

Legal MCP

Education MCP
```

Each organization remains completely independent.

---

# Organizational Assets

## Persona

A Persona defines who an AI professional is.

Attributes include:

* Name
* Role
* Goal
* Responsibilities
* Backstory

Backstory represents professional experience rather than fictional personality.

Example:

Senior Software Architect

Role

Architecture Leadership

Goal

Design scalable enterprise systems.

Responsibilities

* Architecture Review
* Technical Leadership
* Design Decisions

---

## AI Professionals

Shreni models experienced professionals.

Organizations are expected to contain senior decision-makers rather than junior roles.

Typical personas include:

Engineering

* Senior Backend Engineer
* Senior Frontend Engineer
* Technical Lead
* Software Architect
* Chief Architect
* Engineering Manager

Business

* Senior Business Analyst
* Product Manager
* Product Owner

Quality

* Senior QA Engineer
* QA Lead
* QA Architect

Security

* Security Architect
* Senior Security Engineer

Operations

* DevOps Architect
* Platform Engineer

Documentation

* Senior Technical Writer

Each persona owns a specific responsibility.

No single persona should perform every task.

---

## Skills

Skills define reusable capabilities.

Examples:

* Requirement Analysis
* Repository Analysis
* API Design
* System Design
* Risk Assessment
* Technical Writing
* Code Review
* Test Strategy

Skills are shared across multiple personas.

---

## Persona Workflows

Persona workflows define how an individual professional performs their own responsibilities.

Examples:

Software Architect

Architecture Review

↓

Analyze Requirements

↓

Review Existing Architecture

↓

Identify Risks

↓

Produce Recommendations

QA Lead

Test Strategy

↓

Review Requirements

↓

Identify Risk Areas

↓

Design Test Strategy

↓

Publish QA Plan

Persona workflows are reusable organizational assets.

---

## Persona Protocols

Protocols define rules for individual professionals.

Example:

Software Architect

Always

* Consider scalability
* Consider maintainability
* Justify decisions

Never

* Ignore security
* Invent requirements

Protocols govern individual behavior.

---

## Policies

Policies define organization-wide governance.

Examples:

* Approval requirements
* Ownership rules
* Compliance requirements
* Quality standards

---

## Templates

Templates define standardized outputs.

Examples:

* ADR
* Review Report
* Audit Report
* Risk Assessment
* Technical Specification

---

# Organization Compiler

The compiler transforms an approved Vault into an optimized semantic build.

Compilation stages include:

```text
Approved Vault

↓

Schema Validation

↓

Reference Validation

↓

Semantic Validation

↓

Organizational Validation

↓

Dependency Resolution

↓

Capability Extraction

↓

Embedding Generation

↓

Optimization

↓

Compiled Organization
```

---

# Validation

## Schema Validation

Checks structural correctness.

Examples:

* Required fields
* Types
* Version compatibility

---

## Reference Validation

Ensures all references exist.

Examples:

* Missing skills
* Missing workflows
* Missing protocols

---

## Semantic Validation

Validates organizational consistency.

Examples:

* Workflow requires unavailable skill
* Persona references missing workflow
* Protocol references unknown policy

---

## Organizational Validation

Analyzes the organization itself.

Examples:

* Missing domains
* Weak role coverage
* Duplicate responsibilities
* Unbalanced specialization

These produce diagnostics rather than schema failures.

---

# Compiler Output

The compiler produces an optimized build.

```text
Compiled Organization

Organization Metadata

Persona Registry

Skill Registry

Workflow Registry

Protocol Registry

Policy Registry

Template Registry

Capability Graph

Dependency Graph

Semantic Index

Embeddings

Diagnostics
```

---

# Platform Intelligence

Shreni contains a small number of built-in platform agents.

These are platform services.

They are NOT part of the compiled organization.

Examples:

* Organization Auditor
* Team Planner
* Skill Gap Analyzer
* Workflow Analyzer
* Protocol Validator
* Organization Reporter

These agents help analyze organizations.

They never become organization personas.

---

# Organization Assessment

Organization Assessment evaluates whether an organization can accomplish a specific mission.

Inputs:

* Compiled Organization
* Project Task
* Optional external project context

Outputs include:

## Persona Coverage

Are the required professional roles available?

---

## Skill Coverage

Are required skills represented?

---

## Workflow Coverage

Can required work be executed?

---

## Protocol Coverage

Are appropriate organizational rules available?

---

## Team Feasibility

Can the organization assemble a complete team?

---

## Gap Analysis

Reports:

* Missing personas
* Missing skills
* Missing workflows
* Missing protocols

---

# Team Planning

Teams are dynamic.

Teams do NOT belong in the Vault.

Teams are created for a particular task.

Process:

```text
Task

↓

Team Planner

↓

Search Compiled Organization

↓

Suggested Team

↓

Human Review

↓

Approved Team
```

---

# Team Workflow

Persona workflows define individual work.

Team workflows define collaboration.

Example:

```text
Architect

↓

Architecture Review

↓

Technical Lead

↓

Implementation Planning

↓

Backend Engineer

↓

Implementation

↓

QA Lead

↓

Validation

↓

Technical Writer

↓

Documentation
```

Team workflows are generated after the team is approved.

They are project-specific.

---

# Team Protocols

Persona protocols govern individuals.

Team protocols govern collaboration.

Examples:

* Required approvals
* Handoff rules
* Review requirements
* Communication order
* Artifact ownership
* Completion criteria

Team protocols are generated during team planning.

---

# Team Compilation

Once approved, the following are compiled together:

* Team members
* Team workflow
* Team protocols
* Shared execution context
* Dependency graph

Result:

Compiled Team Package

This package is optimized for execution.

---

# MCP Runtime

Each compiled organization is exposed through a stateless MCP server.

```text
Approved Vault

↓

Compiler

↓

Compiled Organization

↓

MCP Server

↓

LLM
```

The runtime owns:

* Persona execution
* Workflow execution
* Protocol enforcement

It owns no persistent memory.

---

# External Orchestration

Persistent execution is intentionally outside Shreni.

External platforms manage:

* Sessions
* Context windows
* Memory
* Project state
* User interaction
* Human approvals
* Artifact storage

Shreni remains stateless.

---

# Typical Lifecycle

```text
Create Organization

↓

Approve Vault

↓

Compile Organization

↓

Generate Organization Report

↓

Publish MCP Server

↓

Receive Project Task

↓

Assess Organization

↓

Suggest Team

↓

Human Review

↓

Generate Team Workflow

↓

Generate Team Protocols

↓

Compile Team

↓

Execute
```

---

# Out of Scope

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
* UI
* Long-term state management

These belong to external systems.

---

# Goals

Shreni aims to make AI organizations reusable, portable, and interoperable.

Instead of distributing prompts, organizations distribute professional expertise.

Instead of manually constructing agents, organizations are compiled.

Instead of embedding organizational knowledge into every project, organizations expose their capabilities through stateless MCP services.

The result is a versioned, auditable, compiler-validated AI organization that can be reused across projects while remaining independent, deterministic, and optimized for execution.
