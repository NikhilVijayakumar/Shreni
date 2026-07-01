pub mod config;
pub mod embedding;
pub mod error;

pub use config::Config;
pub use embedding::{EmbeddingProvider, HashEmbeddingProvider, OllamaEmbeddingProvider, OpenAiEmbeddingProvider};
pub use error::{Result, VaultError};
