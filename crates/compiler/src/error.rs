use crate::domain::DomainRegistry;

#[derive(Debug)]
pub struct CompilationError {
    pub message: String,
}

impl CompilationError {
    pub fn schema(msg: impl Into<String>) -> Self {
        Self { message: msg.into() }
    }
}

impl std::fmt::Display for CompilationError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "{}", self.message)
    }
}

impl std::error::Error for CompilationError {}

pub type CompileResult<T> = std::result::Result<T, CompilationError>;

pub fn validate_all(registry: &DomainRegistry) -> Vec<CompilationError> {
    let mut errors = Vec::new();

    for (pid, persona) in &registry.personas {
        for skill_id in &persona.required_skills {
            if !registry.skills.contains_key(skill_id) {
                errors.push(CompilationError::schema(format!(
                    "Persona '{}' requires unknown Skill '{}'",
                    pid, skill_id
                )));
            }
        }
        for wf_id in &persona.workflows {
            if !registry.workflows.contains_key(wf_id) {
                errors.push(CompilationError::schema(format!(
                    "Persona '{}' references unknown Workflow '{}'",
                    pid, wf_id
                )));
            }
        }
    }

    errors
}
