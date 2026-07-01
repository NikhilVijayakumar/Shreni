use std::collections::{HashMap, HashSet, VecDeque};

use common::Result;
use compiler::domain::CompiledBuild;

use crate::domain::{Handoff, TeamRoster, TeamWorkflow, WorkflowStep};

pub fn generate_workflow(
    roster: &TeamRoster,
    build: &CompiledBuild,
) -> Result<TeamWorkflow> {
    let mut adjacency: HashMap<usize, Vec<usize>> = HashMap::new();
    let mut step_actions: Vec<(String, String)> = Vec::new();

    for (i, pid) in roster.persona_ids.iter().enumerate() {
        let action = if let Some(persona) = build.registry.personas.get(pid) {
            persona
                .responsibilities
                .first()
                .cloned()
                .unwrap_or_else(|| format!("Execute {}", persona.role))
        } else {
            format!("Execute role {pid}")
        };
        step_actions.push((pid.clone(), action));
        adjacency.entry(i).or_default();
    }

    for (i, pid) in roster.persona_ids.iter().enumerate() {
        if let Some(persona) = build.registry.personas.get(pid) {
            for wf_id in &persona.workflows {
                if let Some(workflow) = build.registry.workflows.get(wf_id) {
                    for step in &workflow.steps {
                        if build.registry.personas.contains_key(step) {
                            if let Some(j) = roster
                                .persona_ids
                                .iter()
                                .position(|id| id == step)
                            {
                                adjacency.entry(i).or_default().push(j);
                            }
                        }
                    }
                }
            }
        }
    }

    let order = topological_sort_steps(&adjacency, roster.persona_ids.len())?;

    let mut steps = Vec::new();
    for (order_idx, &original_idx) in order.iter().enumerate() {
        let (pid, action) = &step_actions[original_idx];
        steps.push(WorkflowStep {
            persona_id: pid.clone(),
            order: order_idx,
            action: action.clone(),
        });
    }

    let mut handoffs = Vec::new();
    for window in steps.windows(2) {
        if window.len() == 2 {
            handoffs.push(Handoff {
                from_step: window[0].order,
                to_step: window[1].order,
                output_artifact: format!(
                    "{}_output",
                    window[0].persona_id.replace(|c: char| !c.is_alphanumeric(), "_")
                ),
                input_artifact: format!(
                    "{}_input",
                    window[1].persona_id.replace(|c: char| !c.is_alphanumeric(), "_")
                ),
            });
        }
    }

    let name = format!(
        "team_workflow_{}",
        roster
            .persona_ids
            .iter()
            .map(|s| s.replace(|c: char| !c.is_alphanumeric(), ""))
            .collect::<Vec<_>>()
            .join("_")
    );

    Ok(TeamWorkflow {
        name,
        steps,
        handoffs,
    })
}

fn topological_sort_steps(
    adjacency: &HashMap<usize, Vec<usize>>,
    node_count: usize,
) -> Result<Vec<usize>> {
    let mut in_degree = vec![0usize; node_count];
    for deps in adjacency.values() {
        for &dep in deps {
            in_degree[dep] += 1;
        }
    }

    let mut queue: VecDeque<usize> = in_degree
        .iter()
        .enumerate()
        .filter(|(_, &deg)| deg == 0)
        .map(|(i, _)| i)
        .collect();

    let mut order = Vec::new();
    while let Some(node) = queue.pop_front() {
        order.push(node);
        if let Some(deps) = adjacency.get(&node) {
            for &dep in deps {
                in_degree[dep] = in_degree[dep].saturating_sub(1);
                if in_degree[dep] == 0 {
                    queue.push_back(dep);
                }
            }
        }
    }

    if order.len() != node_count {
        let visited: HashSet<usize> = order.iter().copied().collect();
        let cycle: Vec<String> = (0..node_count)
            .filter(|i| !visited.contains(i))
            .map(|i| format!("step_{i}"))
            .collect();
        return Err(common::VaultError::CycleDetected {
            cycle: format!("Circular dependency in team workflow: {}", cycle.join(" → ")),
        });
    }

    Ok(order)
}
