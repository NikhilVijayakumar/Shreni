use std::collections::HashSet;

use common::Result;
use compiler::domain::CompiledBuild;

use crate::domain::{TeamPackage, TeamProtocol, TeamRoster, TeamWorkflow};

pub fn compile_team(
    roster: TeamRoster,
    workflow: TeamWorkflow,
    protocols: Vec<TeamProtocol>,
    build: &CompiledBuild,
) -> Result<TeamPackage> {
    let mut required_skills: Vec<String> = Vec::new();
    let mut seen = HashSet::new();

    for pid in &roster.persona_ids {
        if let Some(persona) = build.registry.personas.get(pid) {
            for skill_id in &persona.required_skills {
                if seen.insert(skill_id.clone()) {
                    required_skills.push(skill_id.clone());
                }
            }

            for wf_id in &persona.workflows {
                if let Some(wf) = build.registry.workflows.get(wf_id) {
                    for step in &wf.steps {
                        if build.registry.skills.contains_key(step) && seen.insert(step.clone()) {
                            required_skills.push(step.clone());
                        }
                    }
                }
            }
        }
    }

    let hash_input = format!(
        "{:?}{:?}{:?}{:?}",
        roster.persona_ids,
        workflow.steps,
        protocols.iter().map(|p| &p.name).collect::<Vec<_>>(),
        required_skills
    );
    let content_hash = format!("{:x}", {
        let mut hasher = sha2::Sha256::new();
        use sha2::Digest;
        hasher.update(hash_input.as_bytes());
        hasher.finalize()
    });

    Ok(TeamPackage {
        roster,
        workflow,
        protocols,
        included_skills: required_skills,
        content_hash,
    })
}
