use serde::{Deserialize, Serialize};

/// A Persona defines a professional identity within the organization.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct Persona {
    /// Unique identifier for the persona
    pub id: String,
    /// Human-readable name
    pub name: String,
    /// Professional role or title
    pub role: String,
    /// High-level goal of the persona
    pub goal: String,
    /// Specific responsibilities
    #[serde(default)]
    pub responsibilities: Vec<String>,
    /// Professional experience and background (not fiction)
    pub backstory: String,
    /// Required skills (IDs referencing Skill objects)
    #[serde(default)]
    pub required_skills: Vec<String>,
    /// Associated workflows (IDs referencing Workflow objects)
    #[serde(default)]
    pub workflows: Vec<String>,
}

/// A Skill defines a reusable capability.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct Skill {
    /// Unique identifier for the skill
    pub id: String,
    /// Name of the capability
    pub name: String,
    /// Description of what the skill does
    pub description: String,
    /// Expected input parameters (could be further typed in the future)
    #[serde(default)]
    pub input_parameters: std::collections::HashMap<String, String>,
}

/// A Workflow defines how work is executed.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct Workflow {
    /// Unique identifier for the workflow
    pub id: String,
    /// Descriptive name
    pub name: String,
    /// Scope of the workflow (e.g., "Persona", "Team")
    pub scope: String,
    /// Ordered sequence of steps
    pub steps: Vec<String>,
}

/// A Protocol defines behavioral rules.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct Protocol {
    /// Unique identifier
    pub id: String,
    /// Scope of the protocol (e.g., "Persona", "Team")
    pub scope: String,
    /// The specific rules to follow
    pub rules: Vec<String>,
}

/// A Policy defines organization-wide governance.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct Policy {
    /// Unique identifier
    pub id: String,
    /// Name of the policy
    pub name: String,
    /// Detailed policy description
    pub description: String,
}

/// A Template defines standardized outputs.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct Template {
    /// Unique identifier
    pub id: String,
    /// Name of the template
    pub name: String,
    /// Structural format (e.g., Markdown structure)
    pub format: String,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_persona_deserialization() {
        let json_data = r#"
        {
            "id": "person_architect",
            "name": "Alice Architect",
            "role": "Systems Architect",
            "goal": "Design scalable systems",
            "responsibilities": ["Define architecture", "Review PRs"],
            "backstory": "10 years experience in distributed systems.",
            "required_skills": ["sk_diagram", "sk_review"],
            "workflows": ["wf_design_review"]
        }
        "#;

        let persona: Persona = serde_json::from_str(json_data).unwrap();
        assert_eq!(persona.id, "person_architect");
        assert_eq!(persona.name, "Alice Architect");
        assert_eq!(persona.responsibilities.len(), 2);
        assert_eq!(persona.required_skills[0], "sk_diagram");
    }

    #[test]
    fn test_skill_deserialization() {
        let json_data = r#"
        {
            "id": "sk_python",
            "name": "Python Execution",
            "description": "Runs Python scripts",
            "input_parameters": {
                "script_path": "string",
                "timeout": "integer"
            }
        }
        "#;

        let skill: Skill = serde_json::from_str(json_data).unwrap();
        assert_eq!(skill.id, "sk_python");
        assert_eq!(skill.input_parameters.get("script_path").unwrap(), "string");
    }
}
