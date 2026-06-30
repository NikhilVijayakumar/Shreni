use std::io::{self, BufRead, Write};

use serde::Deserialize;
use serde::Serialize;
use serde_json::Value;

#[derive(Deserialize)]
#[allow(dead_code)]
struct Request {
    jsonrpc: String,
    id: Option<Value>,
    method: String,
    #[serde(default)]
    params: Option<Value>,
}

#[derive(Serialize)]
struct Response {
    jsonrpc: String,
    id: Value,
    #[serde(skip_serializing_if = "Option::is_none")]
    result: Option<Value>,
    #[serde(skip_serializing_if = "Option::is_none")]
    error: Option<ErrorObj>,
}

#[derive(Serialize)]
struct ErrorObj {
    code: i32,
    message: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    data: Option<Value>,
}

fn main() -> anyhow::Result<()> {
    let stdin = io::stdin();
    let stdout = io::stdout();

    for line in stdin.lock().lines() {
        let line = line?;
        let line = line.trim().to_owned();
        if line.is_empty() {
            continue;
        }

        let req: Request = match serde_json::from_str(&line) {
            Ok(r) => r,
            Err(e) => {
                eprintln!("[mcp_runtime] failed to parse request: {e}");
                continue;
            }
        };

        let response = handle_request(&req);

        if let Some(resp) = response {
            let json = serde_json::to_string(&resp)?;
            let mut out = stdout.lock();
            writeln!(out, "{json}")?;
            out.flush()?;
        }
    }

    Ok(())
}

fn handle_request(req: &Request) -> Option<Response> {
    let id = match &req.id {
        Some(id) => id.clone(),
        None => return None,
    };

    match req.method.as_str() {
        "initialize" => Some(handle_initialize(id)),
        "tools/list" => Some(handle_tools_list(id)),
        "tools/call" => Some(handle_tools_call(id)),
        _ => Some(Response {
            jsonrpc: "2.0".into(),
            id,
            result: None,
            error: Some(ErrorObj {
                code: -32601,
                message: "Method not found".into(),
                data: None,
            }),
        }),
    }
}

fn handle_initialize(id: Value) -> Response {
    let result = serde_json::json!({
        "protocolVersion": "2024-11-05",
        "capabilities": {
            "tools": {}
        },
        "serverInfo": {
            "name": "mcp_runtime",
            "version": "0.1.0"
        }
    });
    Response {
        jsonrpc: "2.0".into(),
        id,
        result: Some(result),
        error: None,
    }
}

fn handle_tools_list(id: Value) -> Response {
    let result = serde_json::json!({
        "tools": []
    });
    Response {
        jsonrpc: "2.0".into(),
        id,
        result: Some(result),
        error: None,
    }
}

fn handle_tools_call(id: Value) -> Response {
    let result = serde_json::json!({
        "content": [
            {
                "type": "text",
                "text": "Not implemented yet"
            }
        ]
    });
    Response {
        jsonrpc: "2.0".into(),
        id,
        result: Some(result),
        error: None,
    }
}
