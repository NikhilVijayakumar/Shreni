use std::collections::HashMap;

use crate::domain::MatchScore;

pub fn cosine_similarity(a: &[f32], b: &[f32]) -> f32 {
    let dot: f32 = a.iter().zip(b.iter()).map(|(x, y)| x * y).sum();
    let norm_a: f32 = a.iter().map(|x| x * x).sum::<f32>().sqrt();
    let norm_b: f32 = b.iter().map(|x| x * x).sum::<f32>().sqrt();
    if norm_a == 0.0 || norm_b == 0.0 {
        return 0.0;
    }
    dot / (norm_a * norm_b)
}

pub fn find_top_k(
    query_embedding: &[f32],
    embeddings: &HashMap<String, Vec<f32>>,
    k: usize,
) -> Vec<MatchScore> {
    let mut scored: Vec<MatchScore> = embeddings
        .iter()
        .map(|(id, vec)| MatchScore {
            entity_id: id.clone(),
            score: cosine_similarity(query_embedding, vec),
        })
        .collect();

    scored.sort_by(|a, b| b.score.partial_cmp(&a.score).unwrap_or(std::cmp::Ordering::Equal));
    scored.truncate(k);
    scored
}
