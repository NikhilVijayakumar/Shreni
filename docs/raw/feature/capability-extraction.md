# Feature: Capability Extraction

## Purpose

Capability Extraction is responsible for reading a validated Shreni Vault and mapping out the specific capabilities provided by the organization into a consumable Capability Graph.

## Functional Requirements

1. **Skill Discovery:** The system must identify every unique Skill defined within the organization.
2. **Workflow Mapping:** The system must map Skills to the Workflows that utilize them.
3. **Persona Mapping:** The system must map Workflows to the Personas responsible for executing them.
4. **Graph Generation:** The system must generate a unified Capability Graph representing the complete set of capabilities offered by the compiled organization.

## Acceptance Criteria

* Given a Vault with 3 Personas and 5 distinct Skills, the generated Capability Graph accurately reflects the relationship between them.
* The capability graph includes all necessary metadata for execution.

## Traceability

* Traces to: Vision (Reusable AI Organizations)
