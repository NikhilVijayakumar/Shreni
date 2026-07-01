use std::collections::{HashSet, VecDeque};

use common::embedding::EmbeddingProvider;
use common::Result;
use compiler::domain::CompiledBuild;

use crate::domain::TeamRoster;
use crate::similarity::find_top_k;

pub fn suggest<P: EmbeddingProvider + ?Sized>(
    task: &str,
    build: &CompiledBuild,
    provider: &P,
) -> Result<TeamRoster> {
    let semantic_index = match &build.semantic_index {
        Some(idx) => idx,
        None => {
            let persona_ids: Vec<String> = build.registry.personas.keys().cloned().collect();
            return Ok(TeamRoster {
                persona_ids,
                rationale: "No semantic index available; all personas suggested as fallback.".into(),
                pending_approval: true,
            });
        }
    };

    let task_embedding = provider.embed(&[task])?;
    let task_vec = &task_embedding[0];

    let persona_embeddings: std::collections::HashMap<String, Vec<f32>> = semantic_index
        .embeddings
        .iter()
        .filter(|(id, _)| build.registry.personas.contains_key(*id))
        .map(|(id, vec)| (id.clone(), vec.clone()))
        .collect();

    let top_k = 5.min(persona_embeddings.len().max(1));
    let scored = find_top_k(task_vec, &persona_embeddings, top_k);

    let mut selected: VecDeque<String> = scored.into_iter().map(|m| m.entity_id).collect();
    let mut seen = HashSet::new();

    for pid in &selected {
        seen.insert(pid.clone());
    }

    let mut i = 0;
    while i < selected.len() {
        if let Some(persona) = build.registry.personas.get(&selected[i]) {
            for wf_id in &persona.workflows {
                if let Some(workflow) = build.registry.workflows.get(wf_id) {
                    for step in &workflow.steps {
                        if build.registry.personas.contains_key(step) && !seen.contains(step.as_str()) {
                            seen.insert(step.clone());
                            selected.push_back(step.clone());
                        }
                    }
                }
            }
        }
        i += 1;
    }

    let persona_ids: Vec<String> = selected.into_iter().collect();
    let rationale = format!(
        "Found {} persona(s) matching the task '{}'. Team includes direct matches and required dependencies.",
        persona_ids.len(),
        task
    );

    Ok(TeamRoster {
        persona_ids,
        rationale,
        pending_approval: true,
    })
}
