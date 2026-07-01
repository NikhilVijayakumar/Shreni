use sha2::{Sha256, Digest};

/// Artifact optimizer and hasher.
pub struct Optimizer;

impl Optimizer {
    /// Generates a SHA-256 hash for the given byte array.
    pub fn generate_hash(data: &[u8]) -> String {
        let mut hasher = Sha256::new();
        hasher.update(data);
        let result = hasher.finalize();
        format!("{:x}", result)
    }
}
