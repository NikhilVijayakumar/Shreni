use std::collections::HashSet;

use common::embedding::EmbeddingProvider;
use common::Result;
use compiler::domain::CompiledBuild;

use crate::domain::{AssessmentReport, Gap};
use crate::similarity::find_top_k;

pub fn assess<P: EmbeddingProvider + ?Sized>(
    task: &str,
    build: &CompiledBuild,
    provider: &P,
) -> Result<AssessmentReport> {
    let task_embedding = provider.embed(&[task])?;
    let task_vec = &task_embedding[0];

    let mut gaps = Vec::new();

    let semantic_index = match &build.semantic_index {
        Some(idx) => idx,
        None => {
            return Ok(AssessmentReport {
                feasible: false,
                gaps: vec![Gap {
                    entity_type: "system".into(),
                    entity_id: "semantic_index".into(),
                    reason: "No semantic index available in the compiled build".into(),
                }],
                summary: "Assessment failed: compiled build lacks a semantic index.".into(),
            });
        }
    };

    let top_personas = find_top_k(task_vec, &semantic_index.embeddings, 5);
    let top_skills = find_top_k(task_vec, &semantic_index.embeddings, 10);

    let matched_persona_ids: HashSet<&str> = top_personas
        .iter()
        .filter(|m| build.registry.personas.contains_key(&m.entity_id))
        .map(|m| m.entity_id.as_str())
        .collect();

    let matched_skill_ids: HashSet<&str> = top_skills
        .iter()
        .filter(|m| build.registry.skills.contains_key(&m.entity_id))
        .map(|m| m.entity_id.as_str())
        .collect();

    let required_capabilities = extract_required_capabilities(task);

    for capability in &required_capabilities {
        let lower = capability.to_lowercase();

        let persona_match = build.registry.personas.values().any(|p| {
            p.name.to_lowercase().contains(&lower)
                || p.role.to_lowercase().contains(&lower)
                || p.responsibilities.iter().any(|r| r.to_lowercase().contains(&lower))
        });

        let skill_match = build.registry.skills.values().any(|s| {
            s.name.to_lowercase().contains(&lower)
                || s.description.to_lowercase().contains(&lower)
        });

        let workflow_match = build.registry.workflows.values().any(|w| {
            w.scope.to_lowercase().contains(&lower) || w.id.to_lowercase().contains(&lower)
        });

        if !persona_match && !skill_match && !workflow_match {
            gaps.push(Gap {
                entity_type: "capability".into(),
                entity_id: capability.clone(),
                reason: format!("No persona, skill, or workflow matches '{}'", capability),
            });
        }
    }

    let has_personas = !matched_persona_ids.is_empty();
    let has_skills = !matched_skill_ids.is_empty();

    if matched_persona_ids.is_empty() && !build.registry.personas.is_empty() {
        let best = &top_personas[0];
        gaps.push(Gap {
            entity_type: "persona".into(),
            entity_id: best.entity_id.clone(),
            reason: format!(
                "Weak match: best persona '{}' scores only {:.2}",
                best.entity_id, best.score
            ),
        });
    }

    let feasible = has_personas && has_skills && gaps.is_empty();

    let summary = if feasible {
        format!(
            "Organization can handle this task. {} persona(s) and {} skill(s) match.",
            matched_persona_ids.len(),
            matched_skill_ids.len()
        )
    } else if gaps.iter().any(|g| g.entity_type == "system") {
        format!(
            "Assessment incomplete: {} gap(s) found, including critical issues.",
            gaps.len()
        )
    } else {
        format!(
            "Organization cannot fully handle this task. {} gap(s) identified.",
            gaps.len()
        )
    };

    Ok(AssessmentReport {
        feasible,
        gaps,
        summary,
    })
}

fn extract_required_capabilities(task: &str) -> Vec<String> {
    let keywords = [
        "security", "audit", "architecture", "design", "documentation",
        "development", "testing", "qa", "deployment", "review",
        "analysis", "research", "writing", "coding", "monitoring",
        "reporting", "planning", "management", "support", "training",
    ];

    let lower = task.to_lowercase();
    keywords
        .iter()
        .filter(|kw| lower.contains(*kw))
        .map(|s| s.to_string())
        .collect()
}
