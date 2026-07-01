use std::collections::{HashMap, HashSet, VecDeque};

use common::{Result, VaultError};

use crate::domain::{DependencyGraph, DomainRegistry};

pub fn resolve_dependencies(registry: &DomainRegistry) -> Result<DependencyGraph> {
    let mut adjacency: HashMap<String, Vec<String>> = HashMap::new();

    for (pid, persona) in &registry.personas {
        adjacency.entry(pid.clone()).or_default();
        for skill_id in &persona.required_skills {
            adjacency.entry(pid.clone()).or_default().push(skill_id.clone());
        }
        for wf_id in &persona.workflows {
            adjacency.entry(pid.clone()).or_default().push(wf_id.clone());
        }
    }

    for (sid, _skill) in &registry.skills {
        adjacency.entry(sid.clone()).or_default();
    }

    for (wf_id, workflow) in &registry.workflows {
        adjacency.entry(wf_id.clone()).or_default();
        for step in &workflow.steps {
            if registry.skills.contains_key(step) || registry.personas.contains_key(step) {
                adjacency.entry(wf_id.clone()).or_default().push(step.clone());
            }
        }
    }

    for (pr_id, protocol) in &registry.protocols {
        adjacency.entry(pr_id.clone()).or_default();
        for rule in &protocol.rules {
            let lower = rule.to_lowercase();
            for (policy_id, _) in &registry.policies {
                if lower.contains(&policy_id.to_lowercase()) || lower.contains(&policy_id.replace("_", " ")) {
                    adjacency.entry(pr_id.clone()).or_default().push(policy_id.clone());
                }
            }
        }
    }

    for (po_id, _) in &registry.policies {
        adjacency.entry(po_id.clone()).or_default();
    }

    for (t_id, _) in &registry.templates {
        adjacency.entry(t_id.clone()).or_default();
    }

    let topological_order = topological_sort(&adjacency)?;

    Ok(DependencyGraph {
        adjacency,
        topological_order,
    })
}

fn topological_sort(adjacency: &HashMap<String, Vec<String>>) -> Result<Vec<String>> {
    let mut in_degree: HashMap<String, usize> = HashMap::new();
    for node in adjacency.keys() {
        in_degree.entry(node.clone()).or_insert(0);
    }
    for deps in adjacency.values() {
        for dep in deps {
            *in_degree.entry(dep.clone()).or_insert(0) += 1;
        }
    }

    let mut queue: VecDeque<String> = VecDeque::new();
    for (node, degree) in &in_degree {
        if *degree == 0 {
            queue.push_back(node.clone());
        }
    }

    let mut order = Vec::new();
    while let Some(node) = queue.pop_front() {
        order.push(node.clone());
        if let Some(deps) = adjacency.get(&node) {
            for dep in deps {
                if let Some(degree) = in_degree.get_mut(dep) {
                    *degree -= 1;
                    if *degree == 0 {
                        queue.push_back(dep.clone());
                    }
                }
            }
        }
    }

    if order.len() != adjacency.len() {
        let visited: HashSet<&String> = order.iter().collect();
        let cycle_nodes: Vec<String> = adjacency.keys().filter(|n| !visited.contains(*n)).cloned().collect();
        return Err(VaultError::CycleDetected {
            cycle: format!("Circular dependency involving: {}", cycle_nodes.join(" → ")),
        });
    }

    Ok(order)
}
