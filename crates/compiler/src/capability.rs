use crate::domain::{CapabilityEdge, CapabilityGraph, DomainRegistry};

pub fn extract_capabilities(registry: &DomainRegistry) -> CapabilityGraph {
    let mut persona_skills = std::collections::HashMap::new();
    let mut persona_workflows = std::collections::HashMap::new();
    let mut workflow_skills = std::collections::HashMap::new();
    let mut persona_protocols = std::collections::HashMap::new();
    let mut edges = Vec::new();

    for (pid, persona) in &registry.personas {
        persona_skills.insert(pid.clone(), persona.required_skills.clone());
        persona_workflows.insert(pid.clone(), persona.workflows.clone());

        for skill_id in &persona.required_skills {
            edges.push(CapabilityEdge {
                source: pid.clone(),
                target: skill_id.clone(),
                edge_type: "persona_requires_skill".into(),
            });
        }

        for wf_id in &persona.workflows {
            edges.push(CapabilityEdge {
                source: pid.clone(),
                target: wf_id.clone(),
                edge_type: "persona_uses_workflow".into(),
            });

            if let Some(workflow) = registry.workflows.get(wf_id) {
                let skills: Vec<String> = workflow
                    .steps
                    .iter()
                    .filter(|s| registry.skills.contains_key(*s))
                    .cloned()
                    .collect();
                workflow_skills.insert(wf_id.clone(), skills.clone());

                for skill_id in &skills {
                    edges.push(CapabilityEdge {
                        source: wf_id.clone(),
                        target: skill_id.clone(),
                        edge_type: "workflow_uses_skill".into(),
                    });
                }
            }
        }
    }

    for protocol in registry.protocols.values() {
        if protocol.scope == "Team" {
            for (pid, _) in &registry.personas {
                persona_protocols
                    .entry(pid.clone())
                    .or_insert_with(Vec::new)
                    .push(protocol.id.clone());

                edges.push(CapabilityEdge {
                    source: pid.clone(),
                    target: protocol.id.clone(),
                    edge_type: "persona_follows_protocol".into(),
                });
            }
        }
    }

    for (wf_id, workflow) in &registry.workflows {
        for step in &workflow.steps {
            if registry.personas.contains_key(step) {
                edges.push(CapabilityEdge {
                    source: wf_id.clone(),
                    target: step.clone(),
                    edge_type: "workflow_delegates_to_persona".into(),
                });
            }
        }
    }

    CapabilityGraph {
        persona_skills,
        persona_workflows,
        workflow_skills,
        persona_protocols,
        edges,
    }
}
