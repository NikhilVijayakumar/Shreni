use anyhow::Result;
use serde_json::{json, Value};
use std::io::{self, BufRead, Write};
use tracing::{info, Level};

/// Shreni MCP Runtime
/// 
/// A stateless Model Context Protocol (MCP) server that exposes compiled capabilities 
/// over JSON-RPC via stdio.
fn main() -> Result<()> {
    // Set up tracing to write to stderr so it doesn't corrupt stdout JSON-RPC
    tracing_subscriber::fmt()
        .with_writer(io::stderr)
        .with_max_level(Level::INFO)
        .init();

    info!("Shreni MCP Runtime Starting...");

    let stdin = io::stdin();
    let mut stdout = io::stdout();

    for line in stdin.lock().lines() {
        let line = match line {
            Ok(l) => l,
            Err(_) => break, // Exit on EOF or error
        };

        if line.trim().is_empty() {
            continue;
        }

        let request: Value = match serde_json::from_str(&line) {
            Ok(v) => v,
            Err(e) => {
                let error_resp = json!({
                    "jsonrpc": "2.0",
                    "error": { "code": -32700, "message": format!("Parse error: {}", e) },
                    "id": null
                });
                writeln!(stdout, "{}", error_resp)?;
                stdout.flush()?;
                continue;
            }
        };

        // Handle basic JSON-RPC fields
        let id = request.get("id");
        let method = request.get("method").and_then(Value::as_str).unwrap_or("");

        let response = match method {
            "initialize" => {
                json!({
                    "jsonrpc": "2.0",
                    "id": id,
                    "result": {
                        "protocolVersion": "2024-11-05",
                        "capabilities": {
                            "tools": { "listChanged": false }
                        },
                        "serverInfo": {
                            "name": "ShreniMCP",
                            "version": "0.1.0"
                        }
                    }
                })
            }
            "tools/list" => {
                // In a real execution, read from the compiled capability graph
                json!({
                    "jsonrpc": "2.0",
                    "id": id,
                    "result": {
                        "tools": [
                            {
                                "name": "organization_assessment",
                                "description": "Assess if the org can handle a task",
                                "inputSchema": {
                                    "type": "object",
                                    "properties": {
                                        "task": { "type": "string" }
                                    },
                                    "required": ["task"]
                                }
                            }
                        ]
                    }
                })
            }
            "tools/call" => {
                // In a real execution, dynamically invoke the Persona's workflow/skill
                json!({
                    "jsonrpc": "2.0",
                    "id": id,
                    "result": {
                        "content": [
                            {
                                "type": "text",
                                "text": "Execution successful (Simulated)"
                            }
                        ]
                    }
                })
            }
            _ => {
                json!({
                    "jsonrpc": "2.0",
                    "id": id,
                    "error": { "code": -32601, "message": "Method not found" }
                })
            }
        };

        writeln!(stdout, "{}", response)?;
        stdout.flush()?;
    }

    info!("Shreni MCP Runtime Shutting Down.");
    Ok(())
}
