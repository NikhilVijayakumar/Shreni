use crate::{Result, VaultError};

pub trait EmbeddingProvider: Send + Sync {
    fn embed(&self, texts: &[&str]) -> Result<Vec<Vec<f32>>>;
}

#[derive(Default)]
pub struct HashEmbeddingProvider;

impl EmbeddingProvider for HashEmbeddingProvider {
    fn embed(&self, texts: &[&str]) -> Result<Vec<Vec<f32>>> {
        Ok(texts.iter().map(|text| {
            let hash = simple_hash(text);
            hash_to_embedding(hash)
        }).collect())
    }
}

fn simple_hash(text: &str) -> u64 {
    let mut hash: u64 = 0;
    for (i, byte) in text.bytes().enumerate() {
        hash = hash.wrapping_mul(31).wrapping_add(byte as u64);
        if i > 100 {
            break;
        }
    }
    hash
}

fn hash_to_embedding(hash: u64) -> Vec<f32> {
    let mut vec = Vec::with_capacity(16);
    for i in 0..16 {
        let byte = ((hash >> (i * 4)) & 0xF) as f32;
        vec.push(byte / 15.0);
    }
    vec
}

pub struct OllamaEmbeddingProvider {
    base_url: String,
    model: String,
    client: reqwest::blocking::Client,
}

impl OllamaEmbeddingProvider {
    pub fn new(base_url: &str, model: &str) -> Self {
        Self {
            base_url: base_url.trim_end_matches('/').to_string(),
            model: model.to_string(),
            client: reqwest::blocking::Client::new(),
        }
    }
}

impl EmbeddingProvider for OllamaEmbeddingProvider {
    fn embed(&self, texts: &[&str]) -> Result<Vec<Vec<f32>>> {
        let mut all_embeddings = Vec::with_capacity(texts.len());

        for text in texts {
            let body = serde_json::json!({
                "model": self.model,
                "prompt": text
            });

            let resp = self
                .client
                .post(format!("{}/api/embeddings", self.base_url))
                .json(&body)
                .send()
                .map_err(|e| VaultError::Embedding {
                    message: format!("Ollama request failed: {e}"),
                })?;

            if !resp.status().is_success() {
                return Err(VaultError::Embedding {
                    message: format!("Ollama returned status {}", resp.status()),
                });
            }

            let json: serde_json::Value = resp
                .json()
                .map_err(|e| VaultError::Embedding {
                    message: format!("Ollama response parse failed: {e}"),
                })?;

            let embedding: Vec<f32> = json["embedding"]
                .as_array()
                .ok_or_else(|| VaultError::Embedding {
                    message: "Ollama response missing 'embedding' field".into(),
                })?
                .iter()
                .map(|v| v.as_f64().unwrap_or(0.0) as f32)
                .collect();

            all_embeddings.push(embedding);
        }

        Ok(all_embeddings)
    }
}

pub struct OpenAiEmbeddingProvider {
    api_key: String,
    model: String,
    base_url: String,
    client: reqwest::blocking::Client,
}

impl OpenAiEmbeddingProvider {
    pub fn new(api_key: &str, model: &str, base_url: &str) -> Self {
        Self {
            api_key: api_key.to_string(),
            model: model.to_string(),
            base_url: base_url.trim_end_matches('/').to_string(),
            client: reqwest::blocking::Client::new(),
        }
    }
}

impl EmbeddingProvider for OpenAiEmbeddingProvider {
    fn embed(&self, texts: &[&str]) -> Result<Vec<Vec<f32>>> {
        let input: Vec<String> = texts.iter().map(|t| t.to_string()).collect();

        let body = serde_json::json!({
            "model": self.model,
            "input": input
        });

        let resp = self
            .client
            .post(format!("{}/embeddings", self.base_url))
            .header("Authorization", format!("Bearer {}", self.api_key))
            .json(&body)
            .send()
            .map_err(|e| VaultError::Embedding {
                message: format!("OpenAI request failed: {e}"),
            })?;

        if !resp.status().is_success() {
            return Err(VaultError::Embedding {
                message: format!("OpenAI returned status {}", resp.status()),
            });
        }

        let json: serde_json::Value = resp
            .json()
            .map_err(|e| VaultError::Embedding {
                message: format!("OpenAI response parse failed: {e}"),
            })?;

        let data = json["data"]
            .as_array()
            .ok_or_else(|| VaultError::Embedding {
                message: "OpenAI response missing 'data' field".into(),
            })?;

        let mut sorted: Vec<_> = data
            .iter()
            .filter_map(|entry| {
                let idx = entry["index"].as_i64()? as usize;
                let vec: Vec<f32> = entry["embedding"]
                    .as_array()?
                    .iter()
                    .map(|v| v.as_f64().unwrap_or(0.0) as f32)
                    .collect();
                Some((idx, vec))
            })
            .collect();

        sorted.sort_by_key(|(idx, _)| *idx);

        Ok(sorted.into_iter().map(|(_, vec)| vec).collect())
    }
}
