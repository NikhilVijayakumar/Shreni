use std::collections::HashSet;

use common::{Result, VaultError};

use crate::domain::DomainRegistry;

pub fn validate_semantic(registry: &DomainRegistry) -> Result<()> {
    for (pid, persona) in &registry.personas {
        for skill_id in &persona.required_skills {
            if !registry.skills.contains_key(skill_id) {
                return Err(VaultError::SemanticValidation {
                    message: format!("Persona '{}' requires Skill '{}' which is not available", pid, skill_id),
                });
            }
        }

        let persona_skills: HashSet<&str> = persona.required_skills.iter().map(|s| s.as_str()).collect();

        for wf_id in &persona.workflows {
            if let Some(workflow) = registry.workflows.get(wf_id) {
                for step in &workflow.steps {
                    if registry.personas.contains_key(step) {
                        return Err(VaultError::SemanticValidation {
                            message: format!(
                                "Persona '{}' has Workflow '{}' referencing Persona '{}' as a step",
                                pid, wf_id, step
                            ),
                        });
                    }
                }

                let unowned: Vec<&str> = workflow
                    .steps
                    .iter()
                    .filter(|s| registry.skills.contains_key(*s) && !persona_skills.contains(s.as_str()))
                    .map(|s| s.as_str())
                    .collect();

                if !unowned.is_empty() {
                    return Err(VaultError::SemanticValidation {
                        message: format!(
                            "Persona '{}' has Workflow '{}' using skills {} not directly required",
                            pid, wf_id, unowned.join(", ")
                        ),
                    });
                }
            }
        }
    }

    for (pr_id, protocol) in &registry.protocols {
        for rule in &protocol.rules {
            let lower = rule.to_lowercase();
            for (_pi_id, policy) in &registry.policies {
                if lower.contains(&policy.name.to_lowercase()) || lower.contains(&policy.id.to_lowercase()) {
                    if rule.contains("approve") || rule.contains("review") {
                        for persona_id in registry.personas.keys() {
                            if lower.contains(&persona_id.to_lowercase()) {
                                if !registry.personas.contains_key(persona_id) {
                                    return Err(VaultError::SemanticValidation {
                                        message: format!(
                                            "Protocol '{}' references unknown persona '{}'",
                                            pr_id, persona_id
                                        ),
                                    });
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Ok(())
}
