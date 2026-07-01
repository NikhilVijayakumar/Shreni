pub mod assessment;
pub mod domain;
pub mod protocol_gen;
pub mod similarity;
pub mod suggestion;
pub mod team_compile;
pub mod workflow_gen;

pub use assessment::assess;
pub use domain::{
    ApprovalChain, AssessmentReport, Gap, Handoff, MatchScore, TeamPackage, TeamProtocol,
    TeamRoster, TeamWorkflow, WorkflowStep,
};
pub use protocol_gen::generate_protocols;
pub use suggestion::suggest;
pub use team_compile::compile_team;
pub use workflow_gen::generate_workflow;
