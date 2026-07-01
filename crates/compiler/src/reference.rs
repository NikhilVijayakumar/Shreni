use std::collections::HashSet;

use common::{Result, VaultError};

use crate::domain::DomainRegistry;

pub fn validate_references(registry: &DomainRegistry) -> Result<()> {
    let valid_ids = registry.all_entity_ids();

    for (pid, persona) in &registry.personas {
        for skill_id in &persona.required_skills {
            if !valid_ids.contains(skill_id.as_str()) {
                return Err(VaultError::ReferenceValidation {
                    entity_id: pid.clone(),
                    message: format!("Persona '{pid}' requires unknown Skill '{skill_id}'"),
                });
            }
        }
        for wf_id in &persona.workflows {
            if !registry.workflows.contains_key(wf_id) {
                return Err(VaultError::ReferenceValidation {
                    entity_id: pid.clone(),
                    message: format!("Persona '{pid}' references unknown Workflow '{wf_id}'"),
                });
            }
        }
    }

    for (wf_id, workflow) in &registry.workflows {
        for step in &workflow.steps {
            if !registry.skills.contains_key(step) && !registry.personas.contains_key(step) {
                return Err(VaultError::ReferenceValidation {
                    entity_id: wf_id.clone(),
                    message: format!("Workflow '{wf_id}' references unknown entity '{step}'"),
                });
            }
        }
    }

    for (pr_id, protocol) in &registry.protocols {
        for rule in &protocol.rules {
            for word in rule.split_whitespace() {
                let clean = word.trim_matches(|c: char| !c.is_alphanumeric() && c != '_');
                if clean.starts_with("policy:") {
                    let policy_id = &clean[7..];
                    if !registry.policies.contains_key(policy_id) {
                        return Err(VaultError::ReferenceValidation {
                            entity_id: pr_id.clone(),
                            message: format!("Protocol '{pr_id}' references unknown Policy '{policy_id}'"),
                        });
                    }
                }
            }
        }
    }

    let referenced_skills: HashSet<&str> = registry
        .personas
        .values()
        .flat_map(|p| p.required_skills.iter().map(|s| s.as_str()))
        .chain(
            registry.workflows.values().flat_map(|w| w.steps.iter().map(|s| s.as_str())),
        )
        .collect();

    for (sid, _) in &registry.skills {
        if !referenced_skills.contains(sid.as_str()) {
            return Err(VaultError::ReferenceValidation {
                entity_id: sid.clone(),
                message: format!("Skill '{sid}' is defined but never referenced"),
            });
        }
    }

    let referenced_workflows: HashSet<&str> = registry
        .personas
        .values()
        .flat_map(|p| p.workflows.iter().map(|w| w.as_str()))
        .collect();

    for (wid, _) in &registry.workflows {
        if !referenced_workflows.contains(wid.as_str()) {
            return Err(VaultError::ReferenceValidation {
                entity_id: wid.clone(),
                message: format!("Workflow '{wid}' is defined but never referenced by any persona"),
            });
        }
    }

    Ok(())
}
