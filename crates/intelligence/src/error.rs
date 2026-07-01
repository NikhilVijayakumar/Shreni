use thiserror::Error;

#[derive(Error, Debug)]
pub enum IntelligenceError {
    #[error("Cycle detected in dependency graph: {0}")]
    CycleDetected(String),

    #[error("Node not found in graph: {0}")]
    MissingNode(String),

    #[error("Embedding generation failed: {0}")]
    EmbeddingFailed(String),

    #[error("Optimization failure: {0}")]
    OptimizationError(String),
}
