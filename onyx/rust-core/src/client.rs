use std::time::Duration;

use anyhow::{Context, Result};
use serde_json::{json, Value};
use tokio::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use tokio::net::UnixStream;
use tokio::time::timeout;

use crate::config::{self, Settings};

pub async fn send_raw(raw: &str) -> Result<Value> {
    let settings = Settings::load(&config::config_dir());
    let socket = config::socket_path(&settings);
    let mut stream = UnixStream::connect(&socket)
        .await
        .with_context(|| format!("connecting to {} (is onyx-core running?)", socket.display()))?;
    stream.write_all(raw.as_bytes()).await?;
    stream.write_all(b"\n").await?;
    stream.flush().await?;
    let mut lines = BufReader::new(stream).lines();
    // The server sends a snapshot as soon as a client connects. A one-shot CLI
    // request must skip it and return the event produced by this request.
    let request = serde_json::from_str::<Value>(raw).ok();
    let request_type = request
        .as_ref()
        .and_then(|value| value.get("type"))
        .and_then(Value::as_str)
        .unwrap_or_default();
    let action_name = request
        .as_ref()
        .and_then(|value| value.get("action"))
        .and_then(Value::as_str)
        .unwrap_or_default();
    let wait_secs = match action_name {
        "update-install" => 1920,
        "update-check" => 90,
        "wallpaper" => 45,
        _ if action_name.starts_with("grub-") => 130,
        _ if request_type == "action" => 15,
        _ => 3,
    };
    for _ in 0..32 {
        let line = timeout(Duration::from_secs(wait_secs), lines.next_line())
            .await
            .context("onyx-core did not answer in time")?
            .context("reading onyx-core response")?
            .context("onyx-core closed the connection")?;
        let value: Value = serde_json::from_str(&line).context("invalid onyx-core response")?;
        let kind = value
            .get("type")
            .and_then(Value::as_str)
            .unwrap_or_default();
        let wanted = match request_type {
            "subscribe" => true,
            "action" | "dispatch" => kind == "action" || kind == "error",
            "ping" => kind == "pong" || kind == "error",
            "get" => kind != "snapshot" || raw.contains("\"snapshot\""),
            _ => kind != "snapshot",
        };
        if wanted {
            return Ok(value);
        }
    }
    anyhow::bail!("onyx-core did not return a matching response")
}

pub async fn request(value: Value) -> Result<Value> {
    send_raw(&value.to_string()).await
}

pub async fn action(
    action: &str,
    path: Option<&str>,
    value: Option<&str>,
    name: Option<&str>,
) -> Result<Value> {
    request(json!({
        "type": "action",
        "action": action,
        "path": path,
        "value": value,
        "name": name,
        "confirm": false,
    }))
    .await
}

pub async fn action_confirmed(
    action: &str,
    path: Option<&str>,
    value: Option<&str>,
    name: Option<&str>,
    confirm: bool,
) -> Result<Value> {
    request(json!({
        "type": "action",
        "action": action,
        "path": path,
        "value": value,
        "name": name,
        "confirm": confirm,
    }))
    .await
}

pub async fn dispatch(command: &str) -> Result<Value> {
    request(json!({"type": "dispatch", "command": command})).await
}

pub async fn get(target: &str) -> Result<Value> {
    request(json!({"type": "get", "target": target})).await
}
