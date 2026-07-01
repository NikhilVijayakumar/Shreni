use std::collections::{BTreeMap, HashMap, HashSet};
use std::time::SystemTime;

use schemas::{Persona, Policy, Protocol, Skill, Template, Workflow};

pub type EdgeType = String;

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct DomainRegistry {
    pub personas: HashMap<String, Persona>,
    pub skills: HashMap<String, Skill>,
    pub workflows: HashMap<String, Workflow>,
    pub protocols: HashMap<String, Protocol>,
    pub policies: HashMap<String, Policy>,
    pub templates: HashMap<String, Template>,
}

impl DomainRegistry {
    pub fn new() -> Self {
        Self {
            personas: HashMap::new(),
            skills: HashMap::new(),
            workflows: HashMap::new(),
            protocols: HashMap::new(),
            policies: HashMap::new(),
            templates: HashMap::new(),
        }
    }

    pub fn all_entity_ids(&self) -> HashSet<&str> {
        let mut ids = HashSet::new();
        for id in self.personas.keys() {
            ids.insert(id.as_str());
        }
        for id in self.skills.keys() {
            ids.insert(id.as_str());
        }
        for id in self.workflows.keys() {
            ids.insert(id.as_str());
        }
        for id in self.protocols.keys() {
            ids.insert(id.as_str());
        }
        for id in self.policies.keys() {
            ids.insert(id.as_str());
        }
        for id in self.templates.keys() {
            ids.insert(id.as_str());
        }
        ids
    }

    pub fn entity_counts(&self) -> BTreeMap<String, usize> {
        let mut counts = BTreeMap::new();
        counts.insert("personas".into(), self.personas.len());
        counts.insert("skills".into(), self.skills.len());
        counts.insert("workflows".into(), self.workflows.len());
        counts.insert("protocols".into(), self.protocols.len());
        counts.insert("policies".into(), self.policies.len());
        counts.insert("templates".into(), self.templates.len());
        counts
    }

    pub fn total_entities(&self) -> usize {
        self.personas.len()
            + self.skills.len()
            + self.workflows.len()
            + self.protocols.len()
            + self.policies.len()
            + self.templates.len()
    }
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct OrganizationMetadata {
    pub version: String,
    pub compiled_at: String,
    pub vault_path: String,
    pub entity_counts: BTreeMap<String, usize>,
    pub total_entities: usize,
}

impl OrganizationMetadata {
    pub fn new(vault_path: &str, registry: &DomainRegistry) -> Self {
        let compiled_at = SystemTime::now()
            .duration_since(SystemTime::UNIX_EPOCH)
            .map(|d| d.as_secs().to_string())
            .unwrap_or_else(|_| "unknown".into());

        Self {
            version: "0.1.0".into(),
            compiled_at,
            vault_path: vault_path.into(),
            entity_counts: registry.entity_counts(),
            total_entities: registry.total_entities(),
        }
    }
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct CapabilityEdge {
    pub source: String,
    pub target: String,
    pub edge_type: String,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct CapabilityGraph {
    pub persona_skills: HashMap<String, Vec<String>>,
    pub persona_workflows: HashMap<String, Vec<String>>,
    pub workflow_skills: HashMap<String, Vec<String>>,
    pub persona_protocols: HashMap<String, Vec<String>>,
    pub edges: Vec<CapabilityEdge>,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct DependencyGraph {
    pub adjacency: HashMap<String, Vec<String>>,
    pub topological_order: Vec<String>,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct SemanticIndex {
    pub embeddings: HashMap<String, Vec<f32>>,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct Diagnostics {
    pub warnings: Vec<String>,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct CompiledBuild {
    pub metadata: OrganizationMetadata,
    pub registry: DomainRegistry,
    pub capability_graph: CapabilityGraph,
    pub dependency_graph: DependencyGraph,
    pub semantic_index: Option<SemanticIndex>,
    pub diagnostics: Diagnostics,
    pub content_hash: String,
}
