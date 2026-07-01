#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct Gap {
    pub entity_type: String,
    pub entity_id: String,
    pub reason: String,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct AssessmentReport {
    pub feasible: bool,
    pub gaps: Vec<Gap>,
    pub summary: String,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct TeamRoster {
    pub persona_ids: Vec<String>,
    pub rationale: String,
    pub pending_approval: bool,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct MatchScore {
    pub entity_id: String,
    pub score: f32,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct WorkflowStep {
    pub persona_id: String,
    pub order: usize,
    pub action: String,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct Handoff {
    pub from_step: usize,
    pub to_step: usize,
    pub output_artifact: String,
    pub input_artifact: String,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct TeamWorkflow {
    pub name: String,
    pub steps: Vec<WorkflowStep>,
    pub handoffs: Vec<Handoff>,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct ApprovalChain {
    pub from_persona: String,
    pub to_persona: String,
    pub required_action: String,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct TeamProtocol {
    pub name: String,
    pub rules: Vec<String>,
    pub approval_chains: Vec<ApprovalChain>,
    pub boundaries: Vec<String>,
}

#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct TeamPackage {
    pub roster: TeamRoster,
    pub workflow: TeamWorkflow,
    pub protocols: Vec<TeamProtocol>,
    pub included_skills: Vec<String>,
    pub content_hash: String,
}
