use common::Result;
use sha2::{Digest, Sha256};
use serde::Serialize;

use crate::domain::CompiledBuild;

#[derive(Serialize)]
struct HashPayload<'a> {
    metadata: &'a str,
    registry: &'a str,
    capability_graph: &'a str,
    dependency_graph: &'a str,
    diagnostics: &'a str,
}

pub fn optimize(build: CompiledBuild) -> Result<CompiledBuild> {
    let payload = HashPayload {
        metadata: &build.metadata.compiled_at,
        registry: &serde_json::to_string(&build.registry)?,
        capability_graph: &serde_json::to_string(&build.capability_graph)?,
        dependency_graph: &serde_json::to_string(&build.dependency_graph)?,
        diagnostics: &serde_json::to_string(&build.diagnostics)?,
    };

    let serialized = serde_json::to_string(&payload)?;
    let mut hasher = Sha256::new();
    hasher.update(serialized.as_bytes());
    let hash = format!("{:x}", hasher.finalize());

    Ok(CompiledBuild {
        content_hash: hash,
        ..build
    })
}
