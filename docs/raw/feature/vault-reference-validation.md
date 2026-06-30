# Feature: Vault Reference Validation

## Purpose

Vault Reference Validation ensures that all internal entity references within a Shreni Vault successfully resolve to existing artifacts.

## Functional Requirements

1. **Entity Linking Verification:** The system must verify that any Persona referencing a Workflow points to an existing, valid Workflow.
2. **Skill Reference Verification:** The system must verify that any Workflow referencing a Skill points to an existing, valid Skill.
3. **Protocol and Policy Verification:** The system must ensure that Protocols mapped to Personas or Teams exist in the Vault.
4. **Orphan Detection:** The system must detect and optionally report artifacts that are defined but never referenced.

## Acceptance Criteria

* Given a Workflow that references a non-existent Skill, the system emits a reference error.
* Given a Persona that references a non-existent Protocol, the system halts compilation.
* Given a Vault where all references resolve, the system proceeds to the next compilation stage.

## Traceability

* Traces to: Vision (Compiler First)
