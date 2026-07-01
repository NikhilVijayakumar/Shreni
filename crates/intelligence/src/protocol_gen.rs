use std::collections::HashSet;

use compiler::domain::CompiledBuild;

use crate::domain::{ApprovalChain, TeamProtocol, TeamRoster, TeamWorkflow};

pub fn generate_protocols(
    roster: &TeamRoster,
    workflow: &TeamWorkflow,
    build: &CompiledBuild,
) -> Vec<TeamProtocol> {
    let mut protocols = Vec::new();

    for policy in build.registry.policies.values() {
        let lower = policy.name.to_lowercase();
        let mut rules = Vec::new();
        let mut boundaries = Vec::new();

        if lower.contains("review") || lower.contains("approve") {
            for handoff in &workflow.handoffs {
                let from_pid = &workflow.steps[handoff.from_step].persona_id;
                let to_pid = &workflow.steps[handoff.to_step].persona_id;
                rules.push(format!(
                    "{} must review output before handing off to {}",
                    from_pid, to_pid
                ));
            }
        }

        if lower.contains("security") || lower.contains("confidential") {
            boundaries.push(format!(
                "Team members must not share artifacts outside the team: {}",
                roster.persona_ids.join(", ")
            ));
        }

        if lower.contains("quality") || lower.contains("qa") {
            for step in &workflow.steps {
                if step.action.to_lowercase().contains("test")
                    || step.action.to_lowercase().contains("qa")
                {
                    boundaries.push(format!(
                        "{} output must pass validation before proceeding",
                        step.persona_id
                    ));
                }
            }
        }

        if !rules.is_empty() || !boundaries.is_empty() {
            protocols.push(TeamProtocol {
                name: format!("protocol_{}", policy.id),
                rules,
                approval_chains: Vec::new(),
                boundaries,
            });
        }
    }

    let persona_set: HashSet<&str> = roster.persona_ids.iter().map(|s| s.as_str()).collect();
    for protocol in build.registry.protocols.values() {
        if protocol.scope == "Team" || protocol.scope == "Global" {
            let applicable_rules: Vec<String> = protocol
                .rules
                .iter()
                .filter(|rule| {
                    let lower = rule.to_lowercase();
                    persona_set
                        .iter()
                        .any(|pid| lower.contains(&pid.to_lowercase()))
                })
                .cloned()
                .collect();

            if !applicable_rules.is_empty() {
                protocols.push(TeamProtocol {
                    name: format!("protocol_{}", protocol.id),
                    rules: applicable_rules,
                    approval_chains: Vec::new(),
                    boundaries: Vec::new(),
                });
            }
        }
    }

    let approval_chains = generate_approval_chains(roster, workflow, &build.registry.policies);

    if !approval_chains.is_empty() {
        protocols.push(TeamProtocol {
            name: "approval_protocols".into(),
            rules: vec!["All handoffs require explicit approval from the receiving persona".into()],
            approval_chains,
            boundaries: vec!["No persona may skip an approval step".into()],
        });
    }

    protocols
}

fn generate_approval_chains(
    roster: &TeamRoster,
    workflow: &TeamWorkflow,
    policies: &std::collections::HashMap<String, schemas::Policy>,
) -> Vec<ApprovalChain> {
    let mut chains = Vec::new();

    for handoff in &workflow.handoffs {
        let from_pid = &workflow.steps[handoff.from_step].persona_id;
        let to_pid = &workflow.steps[handoff.to_step].persona_id;

        let in_roster = |pid: &str| roster.persona_ids.iter().any(|r| r == pid);

        if !in_roster(from_pid) || !in_roster(to_pid) {
            continue;
        }

        let requires_approval = policies.values().any(|p| {
            let lower = p.name.to_lowercase();
            lower.contains("review") || lower.contains("approve") || lower.contains("gate")
        });

        if requires_approval {
            chains.push(ApprovalChain {
                from_persona: from_pid.clone(),
                to_persona: to_pid.clone(),
                required_action: format!(
                    "Approve handoff of {} from {} to {}",
                    handoff.output_artifact, from_pid, to_pid
                ),
            });
        }
    }

    chains
}
