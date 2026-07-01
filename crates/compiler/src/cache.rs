use std::collections::HashMap;
use std::path::{Path, PathBuf};

use common::Result;

use crate::domain::CompiledBuild;

const CACHE_FILE: &str = ".shreni/cache.json";

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct CompileCache {
    pub file_hashes: HashMap<PathBuf, String>,
    pub output_hash: String,
}

pub fn load_cache(vault_path: &Path) -> Result<Option<CompileCache>> {
    let cache_path = vault_path.join(CACHE_FILE);
    if !cache_path.exists() {
        return Ok(None);
    }
    let content = std::fs::read_to_string(&cache_path)?;
    let cache: CompileCache = serde_json::from_str(&content)?;
    Ok(Some(cache))
}

pub fn save_cache(vault_path: &Path, cache: &CompileCache) -> Result<()> {
    let cache_path = vault_path.join(CACHE_FILE);
    if let Some(parent) = cache_path.parent() {
        std::fs::create_dir_all(parent)?;
    }
    let content = serde_json::to_string_pretty(cache)?;
    std::fs::write(&cache_path, content)?;
    Ok(())
}

pub fn compute_file_hashes(vault_path: &Path) -> Result<HashMap<PathBuf, String>> {
    let mut hashes = HashMap::new();
    let vault_dir = vault_path.join("vault");
    if !vault_dir.exists() {
        return Ok(HashMap::new());
    }
    collect_hashes(&vault_dir, &mut hashes)?;
    Ok(hashes)
}

fn collect_hashes(dir: &Path, hashes: &mut HashMap<PathBuf, String>) -> Result<()> {
    if !dir.is_dir() {
        return Ok(());
    }
    for entry in std::fs::read_dir(dir)? {
        let entry = entry?;
        let path = entry.path();
        if path.is_dir() {
            collect_hashes(&path, hashes)?;
        } else if path.extension().map_or(false, |e| e == "json") {
            let content = std::fs::read_to_string(&path)?;
            let hash = sha256(&content);
            hashes.insert(path, hash);
        }
    }
    Ok(())
}

fn sha256(content: &str) -> String {
    use sha2::{Digest, Sha256};
    let mut hasher = Sha256::new();
    hasher.update(content.as_bytes());
    format!("{:x}", hasher.finalize())
}

pub fn needs_recompile(vault_path: &Path, cache: &CompileCache) -> Result<bool> {
    let file_hashes = compute_file_hashes(vault_path)?;
    Ok(file_hashes != cache.file_hashes)
}

pub fn check_or_update(vault_path: &Path, build: &CompiledBuild) -> Result<bool> {
    if let Some(cache) = load_cache(vault_path)? {
        if !needs_recompile(vault_path, &cache)? {
            return Ok(false);
        }
    }
    let file_hashes = compute_file_hashes(vault_path)?;
    let cache = CompileCache {
        file_hashes,
        output_hash: build.content_hash.clone(),
    };
    save_cache(vault_path, &cache)?;
    Ok(true)
}
