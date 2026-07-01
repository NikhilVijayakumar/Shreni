use std::collections::HashMap;

use common::embedding::EmbeddingProvider;
use common::Result;

use crate::domain::{DomainRegistry, SemanticIndex};

pub fn generate_embeddings<P: EmbeddingProvider + ?Sized>(
    registry: &DomainRegistry,
    provider: &P,
) -> Result<Option<SemanticIndex>> {
    let mut texts = Vec::new();
    let mut keys = Vec::new();

    for (pid, persona) in &registry.personas {
        let text = format!("{} {} {}", persona.name, persona.role, persona.backstory);
        texts.push(text);
        keys.push(pid.clone());
    }

    for (sid, skill) in &registry.skills {
        let text = format!("{} {}", skill.name, skill.description);
        texts.push(text);
        keys.push(sid.clone());
    }

    if texts.is_empty() {
        return Ok(None);
    }

    let text_refs: Vec<&str> = texts.iter().map(|t| t.as_str()).collect();
    let vectors = provider.embed(&text_refs)?;

    let mut embeddings = HashMap::new();
    for (key, vec) in keys.into_iter().zip(vectors) {
        embeddings.insert(key, vec);
    }

    Ok(Some(SemanticIndex { embeddings }))
}
