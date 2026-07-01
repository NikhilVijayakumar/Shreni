use crate::error::IntelligenceError;
use std::collections::{HashMap, HashSet, VecDeque};

/// A directed graph representing dependencies between Vault entities.
#[derive(Debug, Default)]
pub struct DependencyGraph {
    /// Maps a node ID to a list of node IDs it depends on.
    pub adj_list: HashMap<String, Vec<String>>,
    /// Tracks all unique node IDs in the graph.
    pub nodes: HashSet<String>,
}

impl DependencyGraph {
    pub fn new() -> Self {
        Self::default()
    }

    /// Adds an entity node to the graph.
    pub fn add_node(&mut self, id: &str) {
        self.nodes.insert(id.to_string());
        self.adj_list.entry(id.to_string()).or_insert_with(Vec::new);
    }

    /// Adds a dependency edge: `source` depends on `target`.
    pub fn add_dependency(&mut self, source: &str, target: &str) {
        self.add_node(source);
        self.add_node(target);
        self.adj_list.get_mut(source).unwrap().push(target.to_string());
    }

    /// Performs a topological sort using Kahn's algorithm.
    /// Returns the sorted node IDs or a CycleDetected error.
    pub fn topological_sort(&self) -> Result<Vec<String>, IntelligenceError> {
        let mut in_degree: HashMap<String, usize> = HashMap::new();
        
        // Initialize in-degrees
        for node in &self.nodes {
            in_degree.insert(node.clone(), 0);
        }

        // Calculate in-degrees
        for (_, edges) in &self.adj_list {
            for target in edges {
                *in_degree.get_mut(target).unwrap() += 1;
            }
        }

        let mut queue: VecDeque<String> = VecDeque::new();
        
        // Find nodes with 0 in-degree (no dependents)
        // Wait, if A depends on B, the edge is A -> B. 
        // We want to process B before A. So B has in-degree 0 in the reversed graph.
        // Let's compute dependents (incoming edges to process first).
        
        // Reversed adj list: who depends on me?
        let mut dependents: HashMap<String, Vec<String>> = HashMap::new();
        let mut unresolved_deps: HashMap<String, usize> = HashMap::new();

        for node in &self.nodes {
            dependents.insert(node.clone(), Vec::new());
            unresolved_deps.insert(node.clone(), 0);
        }

        for (source, edges) in &self.adj_list {
            unresolved_deps.insert(source.clone(), edges.len());
            for target in edges {
                dependents.get_mut(target).unwrap().push(source.clone());
            }
        }

        for (node, count) in &unresolved_deps {
            if *count == 0 {
                queue.push_back(node.clone());
            }
        }

        let mut sorted = Vec::new();

        while let Some(node) = queue.pop_front() {
            sorted.push(node.clone());
            
            if let Some(deps) = dependents.get(&node) {
                for dep in deps {
                    let count = unresolved_deps.get_mut(dep).unwrap();
                    *count -= 1;
                    if *count == 0 {
                        queue.push_back(dep.clone());
                    }
                }
            }
        }

        if sorted.len() != self.nodes.len() {
            // Find nodes involved in cycle
            let mut cycle_nodes = Vec::new();
            for (node, count) in &unresolved_deps {
                if *count > 0 {
                    cycle_nodes.push(node.clone());
                }
            }
            cycle_nodes.sort();
            return Err(IntelligenceError::CycleDetected(format!("{:?}", cycle_nodes)));
        }

        Ok(sorted)
    }
}
