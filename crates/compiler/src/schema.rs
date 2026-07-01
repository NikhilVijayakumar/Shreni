use std::collections::HashMap;
use std::path::Path;

use common::{Result, VaultError};
use schemas::{Persona, Policy, Protocol, Skill, Template, Workflow};

use crate::domain::DomainRegistry;

pub fn validate_schema(vault_path: &Path) -> Result<DomainRegistry> {
    let vault_dir = vault_path.join("vault");

    let personas = load_and_validate::<Persona>(&vault_dir.join("personas"))?;
    let skills = load_and_validate::<Skill>(&vault_dir.join("skills"))?;
    let workflows = load_and_validate::<Workflow>(&vault_dir.join("workflows"))?;
    let protocols = load_and_validate::<Protocol>(&vault_dir.join("protocols"))?;
    let policies = load_and_validate::<Policy>(&vault_dir.join("policies"))?;
    let templates = load_and_validate::<Template>(&vault_dir.join("templates"))?;

    Ok(DomainRegistry {
        personas,
        skills,
        workflows,
        protocols,
        policies,
        templates,
    })
}

fn load_and_validate<T: serde::de::DeserializeOwned>(dir: &Path) -> Result<HashMap<String, T>> {
    let mut items = HashMap::new();
    if !dir.exists() {
        return Ok(items);
    }
    for entry in std::fs::read_dir(dir)? {
        let entry = entry?;
        let path = entry.path();
        if path.extension().map_or(true, |e| e != "json") {
            continue;
        }
        let content = std::fs::read_to_string(&path)?;
        let item: T = serde_json::from_str(&content).map_err(|e| {
            VaultError::SchemaValidation {
                path: path.clone(),
                line: e.line(),
                column: e.column(),
                message: format!("Failed to parse {}: {e}", path.display()),
            }
        })?;

        let id = path.file_stem().unwrap_or_default().to_string_lossy().to_string();
        items.insert(id, item);
    }
    Ok(items)
}
