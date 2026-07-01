use std::path::PathBuf;

#[derive(Debug, Clone)]
pub struct Config {
    pub vault_path: Option<PathBuf>,
    pub output_dir: PathBuf,
    pub max_recursion_depth: usize,
    pub max_nodes: usize,
    pub max_edges: usize,
    pub embedding_provider: EmbeddingProviderConfig,
}

#[derive(Debug, Clone)]
pub enum EmbeddingProviderConfig {
    Hash,
    Ollama {
        base_url: String,
        model: String,
    },
    OpenAI {
        api_key: String,
        model: String,
        base_url: String,
    },
}

impl Default for EmbeddingProviderConfig {
    fn default() -> Self {
        Self::Hash
    }
}

impl Default for Config {
    fn default() -> Self {
        Self {
            vault_path: None,
            output_dir: PathBuf::from(".shreni"),
            max_recursion_depth: 100,
            max_nodes: 10_000,
            max_edges: 100_000,
            embedding_provider: EmbeddingProviderConfig::default(),
        }
    }
}
