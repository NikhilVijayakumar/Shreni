# Feature: Team Protocol Generation

## Purpose

Team Protocol Generation creates the temporary governance rules and communication boundaries required for a specific assembled team to operate.

## Functional Requirements

1. **Rule Generation:** The system must generate temporary rules governing the team's interaction based on the organization's global Policies.
2. **Approval Chains:** The system must define required approval steps between Personas (e.g., QA must approve Developer output).
3. **Boundary Definition:** The system must explicitly outline what actions are forbidden during this team's execution (e.g., "Developer cannot modify architecture").

## Acceptance Criteria

* The system generates a protocol requiring an explicit "Review" action from the Architect before the workflow completes.
* Generated protocols do not contradict the organization's global Policies.

## Traceability

* Traces to: Vision (Governance and Collaboration Patterns)
