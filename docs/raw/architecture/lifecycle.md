# Lifecycle

## Purpose

This document describes the end-to-end lifecycle of an AI organization from creation through execution.

The lifecycle spans systems outside Shreni (Vault Management, External Orchestration) and within Shreni (Compiler, Platform Intelligence, MCP Runtime).

---

## Lifecycle Stages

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

## Stage Details

### 1. Create Organization
The organization is authored outside Shreni using a Vault Management System. Personas, Skills, Workflows, Protocols, Policies, and Templates are defined and version-controlled.

### 2. Approve Vault
Human approval gate. The Vault is reviewed and approved before it enters the Shreni compiler.

### 3. Compile Organization
Shreni compiles the approved Vault through its pipeline: schema validation, reference validation, semantic validation, organizational validation, dependency resolution, capability extraction, embedding generation, and optimization.

### 4. Generate Organization Report
The compiler produces a diagnostic report describing organizational health, role coverage, and capability gaps.

### 5. Publish MCP Server
The compiled build is loaded into a stateless MCP Runtime, making the organization's capabilities available via the Model Context Protocol.

### 6. Receive Project Task
An external orchestrator submits a project task description to the platform.

### 7. Assess Organization
The platform evaluates whether the compiled organization has the required capabilities to accomplish the task.

### 8. Suggest Team
The platform searches the Semantic Index and suggests an optimal subset of Personas for the task.

### 9. Human Review
The suggested team is presented for human approval before execution proceeds.

### 10. Generate Team Workflow
A project-specific collaboration workflow (DAG) is synthesized for the approved team.

### 11. Generate Team Protocols
Temporary governance rules and collaboration boundaries are generated based on global Policies.

### 12. Compile Team
The team roster, workflow, protocols, and shared context are packaged into an executable Team Package.

### 13. Execute
The Team Package is executed via the MCP Runtime. The external orchestrator manages sessions, memory, and state.

---

## Boundary Summary

| Stage | Owner | Responsibility |
|-------|-------|----------------|
| Create Organization | Vault Management System | Authoring and version control |
| Approve Vault | Vault Management System | Human approval |
| Compile through Execute | Shreni | Compilation, intelligence, and stateless runtime |
| Sessions and State | External Orchestration | Memory, context, user interaction |

---

## Traceability

This document derives from:
- System Overview
- Component Model
- Runtime Boundary
