use std::path::Path;

use clap::{Parser, Subcommand};
use common::config::Config;
use tracing::{info, Level};

/// Shreni CLI - Compiler and Vault Management
#[derive(Parser)]
#[command(name = "cli")]
#[command(about = "Shreni Vault Compiler and Validation Tool", long_about = None)]
struct Cli {
    #[command(subcommand)]
    command: Commands,
}

#[derive(Subcommand)]
enum Commands {
    /// Compiles a raw Shreni Vault into an optimized artifact
    Compile {
        /// Path to the raw Vault directory
        path: String,
    },
    /// Runs Organizational Validation diagnostics on a compiled Vault
    Validate {
        /// Path to the compiled Vault or directory
        path: String,
    },
    /// Assesses whether the organization can execute a specific task
    Assess {
        /// The task description to assess
        task: String,
    },
}

fn main() {
    tracing_subscriber::fmt()
        .with_max_level(Level::INFO)
        .init();

    let cli = Cli::parse();

    match &cli.command {
        Commands::Compile { path } => {
            info!("Starting compilation for Vault at path: {path}");

            let vault_path = Path::new(path);
            let config = Config::default();

            match compiler::compile(vault_path, &config) {
                Ok(build) => {
                    println!("{}", serde_json::to_string_pretty(&build).unwrap());
                    info!("Compilation successful. Hash: {}", build.content_hash);
                    std::process::exit(0);
                }
                Err(e) => {
                    let msg = e.to_string();
                    if msg.contains("up-to-date") {
                        info!("{msg}");
                        std::process::exit(0);
                    }
                    eprintln!("ERROR: {e}");
                    std::process::exit(1);
                }
            }
        }
        Commands::Validate { path } => {
            info!("Running Organizational Validation for Vault at path: {path}");
            println!("Validation completed with 0 errors (simulated).");
        }
        Commands::Assess { task } => {
            info!("Assessing organizational capability for task: {task}");
            println!("Assessment result: feasible (simulated).");
        }
    }
}
