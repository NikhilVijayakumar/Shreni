use std::path::PathBuf;

#[derive(thiserror::Error, Debug)]
pub enum VaultError {
    #[error("Schema validation error at {path}:{line}:{column} — {message}")]
    SchemaValidation {
        path: PathBuf,
        line: usize,
        column: usize,
        message: String,
    },

    #[error("Reference validation error: {message}")]
    ReferenceValidation {
        entity_id: String,
        message: String,
    },

    #[error("Semantic validation error: {message}")]
    SemanticValidation { message: String },

    #[error("Dependency error: {message}")]
    DependencyResolution { message: String },

    #[error("Cycle detected: {cycle}")]
    CycleDetected { cycle: String },

    #[error("IO error: {0}")]
    Io(#[from] std::io::Error),

    #[error("Serialization error: {0}")]
    Serialization(#[from] serde_json::Error),

    #[error("Configuration error: {0}")]
    Configuration(String),

    #[error("Embedding error: {message}")]
    Embedding { message: String },
}

pub type Result<T> = std::result::Result<T, VaultError>;
