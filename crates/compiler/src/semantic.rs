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

        for wf_id in &persona.workflows {
            if !registry.workflows.contains_key(wf_id) {
                return Err(VaultError::SemanticValidation {
                    message: format!("Persona '{}' has workflow '{}' which does not exist", pid, wf_id),
                });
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
