use std::collections::{HashMap, HashSet};

/// Capability Graph represents the mapping between Personas and Skills.
#[derive(Debug, Default)]
pub struct CapabilityGraph {
    /// Maps a Persona ID to the set of Skill IDs it possesses or can execute.
    pub persona_skills: HashMap<String, HashSet<String>>,
}

impl CapabilityGraph {
    pub fn new() -> Self {
        Self::default()
    }

    /// Assigns a Skill to a Persona.
    pub fn assign_skill(&mut self, persona_id: &str, skill_id: &str) {
        self.persona_skills
            .entry(persona_id.to_string())
            .or_insert_with(HashSet::new)
            .insert(skill_id.to_string());
    }

    /// Queries the skills available to a specific Persona.
    pub fn get_skills_for_persona(&self, persona_id: &str) -> Option<&HashSet<String>> {
        self.persona_skills.get(persona_id)
    }
}
