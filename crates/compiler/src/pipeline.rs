use std::path::Path;

use common::config::EmbeddingProviderConfig;
use common::embedding::{EmbeddingProvider, HashEmbeddingProvider, OllamaEmbeddingProvider, OpenAiEmbeddingProvider};
use common::Config;
use common::{Result, VaultError};

use crate::cache;
use crate::capability;
use crate::dependency;
use crate::domain::{CompiledBuild, Diagnostics, OrganizationMetadata};
use crate::embedding;
use crate::optimize;
use crate::organizational;
use crate::reference;
use crate::schema;
use crate::semantic;

fn build_embedding_provider(config: &Config) -> Box<dyn EmbeddingProvider> {
    match &config.embedding_provider {
        EmbeddingProviderConfig::Hash => Box::new(HashEmbeddingProvider),
        EmbeddingProviderConfig::Ollama { base_url, model } => {
            Box::new(OllamaEmbeddingProvider::new(base_url, model))
        }
        EmbeddingProviderConfig::OpenAI { api_key, model, base_url } => {
            Box::new(OpenAiEmbeddingProvider::new(api_key, model, base_url))
        }
    }
}

pub fn compile(vault_path: &Path, config: &Config) -> Result<CompiledBuild> {
    if let Some(cached) = cache::load_cache(vault_path)? {
        if !cache::needs_recompile(vault_path, &cached)? {
            return Err(VaultError::Configuration(
                "Cached build is up-to-date; no recompilation needed".into(),
            ));
        }
    }

    let registry = schema::validate_schema(vault_path)?;

    reference::validate_references(&registry)?;

    semantic::validate_semantic(&registry)?;

    let diagnostics: Diagnostics = organizational::validate_organizational(&registry);

    let dependency_graph = dependency::resolve_dependencies(&registry)?;

    let capability_graph = capability::extract_capabilities(&registry);

    let embedding_provider = build_embedding_provider(config);
    let semantic_index = embedding::generate_embeddings(&registry, embedding_provider.as_ref())?;

    let metadata = OrganizationMetadata::new(&vault_path.to_string_lossy(), &registry);

    let build = CompiledBuild {
        metadata,
        registry,
        capability_graph,
        dependency_graph,
        semantic_index,
        diagnostics,
        content_hash: String::new(),
    };

    let build = optimize::optimize(build)?;

    let _ = cache::check_or_update(vault_path, &build);

    Ok(build)
}
