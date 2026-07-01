use crate::domain::{Diagnostics, DomainRegistry};

pub fn validate_organizational(registry: &DomainRegistry) -> Diagnostics {
    let mut warnings = Vec::new();

    let all_domains: Vec<&str> = registry
        .personas
        .values()
        .filter_map(|p| {
            p.role
                .split_whitespace()
                .next()
        })
        .collect();

    let required_domains = ["Security", "QA", "Engineering", "Documentation"];
    for domain in &required_domains {
        if !all_domains
            .iter()
            .any(|d| d.contains(domain))
        {
            warnings.push(format!(
                "Missing domain: No persona covers the '{}' functional area",
                domain
            ));
        }
    }

    let mut role_counts: std::collections::HashMap<&str, usize> = std::collections::HashMap::new();
    for persona in registry.personas.values() {
        *role_counts.entry(persona.role.as_str()).or_default() += 1;
    }
    for (role, count) in &role_counts {
        if *count == 1 {
            warnings.push(format!(
                "Single point of failure: Role '{}' has only one persona assigned",
                role
            ));
        }
    }

    let mut workflow_owners: std::collections::HashMap<String, Vec<String>> =
        std::collections::HashMap::new();
    for (pid, persona) in &registry.personas {
        for wf_id in &persona.workflows {
            workflow_owners
                .entry(wf_id.clone())
                .or_default()
                .push(pid.clone());
        }
    }
    for (wf_id, owners) in &workflow_owners {
        if owners.len() > 1 {
            warnings.push(format!(
                "Redundancy: Workflow '{}' is owned by multiple personas: {}",
                wf_id,
                owners.join(", ")
            ));
        }
    }

    let max_workflows = registry.personas.values().map(|p| p.workflows.len()).max().unwrap_or(0);
    let min_workflows = registry.personas.values().map(|p| p.workflows.len()).min().unwrap_or(0);
    if max_workflows > 0 && min_workflows == 0 {
        let idle: Vec<&str> = registry
            .personas
            .iter()
            .filter(|(_, p)| p.workflows.is_empty())
            .map(|(id, _)| id.as_str())
            .collect();
        if idle.len() <= registry.personas.len() / 2 {
            warnings.push(format!(
                "Specialization imbalance: {} persona(s) have no assigned workflows while others have up to {}: {}",
                idle.len(),
                max_workflows,
                idle.join(", ")
            ));
        }
    }

    let avg_skills: f64 = registry.personas.values().map(|p| p.required_skills.len() as f64).sum::<f64>()
        / registry.personas.len().max(1) as f64;
    for (pid, persona) in &registry.personas {
        if persona.required_skills.len() as f64 > avg_skills * 1.5 && avg_skills > 1.0 {
            warnings.push(format!(
                "Over-specialization: Persona '{}' requires {} skills (avg is {:.1})",
                pid,
                persona.required_skills.len(),
                avg_skills
            ));
        }
        if persona.required_skills.is_empty() && !persona.workflows.is_empty() {
            warnings.push(format!(
                "Under-specialization: Persona '{}' has {} workflows but zero required skills",
                pid,
                persona.workflows.len()
            ));
        }
    }

    Diagnostics { warnings }
}
