use std::path::PathBuf;
use std::time::Duration;

use anyhow::{Context, Result};
use tokio::io::{AsyncBufReadExt, AsyncReadExt, AsyncWriteExt, BufReader};
use tokio::net::UnixStream;
use tokio::sync::broadcast;
use tokio::time::{sleep, timeout};

use crate::protocol::{HyprlandState, ServerEvent};

#[derive(Debug, Clone)]
pub struct HyprlandClient {
    pub request_path: PathBuf,
    pub event_path: PathBuf,
}

impl HyprlandClient {
    pub fn discover() -> Option<Self> {
        let runtime = std::env::var("XDG_RUNTIME_DIR").ok()?;
        let base = PathBuf::from(runtime).join("hypr");
        if let Ok(signature) = std::env::var("HYPRLAND_INSTANCE_SIGNATURE") {
            let dir = base.join(signature);
            let request = dir.join(".socket.sock");
            let event = dir.join(".socket2.sock");
            if request.exists() {
                return Some(Self {
                    request_path: request,
                    event_path: event,
                });
            }
        }
        let entries = std::fs::read_dir(&base).ok()?;
        for entry in entries.filter_map(|e| e.ok()) {
            let request = entry.path().join(".socket.sock");
            if request.exists() {
                return Some(Self {
                    request_path: request,
                    event_path: entry.path().join(".socket2.sock"),
                });
            }
        }
        None
    }

    pub async fn request(&self, command: &str) -> Result<String> {
        let mut stream = timeout(
            Duration::from_secs(2),
            UnixStream::connect(&self.request_path),
        )
        .await
        .context("hyprland request timed out")?
        .context("connecting to hyprland request socket")?;
        stream
            .write_all(command.as_bytes())
            .await
            .context("writing hyprland request")?;
        stream.shutdown().await.ok();
        let mut output = Vec::new();
        timeout(Duration::from_secs(2), stream.read_to_end(&mut output))
            .await
            .context("hyprland response timed out")?
            .context("reading hyprland response")?;
        Ok(String::from_utf8_lossy(&output).trim().to_string())
    }

    pub async fn get_json(&self, command: &str) -> Result<serde_json::Value> {
        let raw = self.request(&format!("j/{command}")).await?;
        serde_json::from_str(&raw).with_context(|| format!("invalid hyprland json for {command}"))
    }

    pub async fn dispatch(&self, command: &str) -> Result<String> {
        self.request(&format!("dispatch {command}")).await
    }

    pub async fn state(&self) -> HyprlandState {
        let workspaces = self.get_json("workspaces").await.unwrap_or_default();
        let monitors = self.get_json("monitors").await.unwrap_or_default();
        let active_window = self.get_json("activewindow").await.unwrap_or_default();
        let active_workspace = self.get_json("activeworkspace").await.unwrap_or_default();
        let clients = self.get_json("clients").await.unwrap_or_default();
        HyprlandState {
            workspaces,
            monitors,
            active_window,
            active_workspace,
            clients,
        }
    }
}

pub async fn watch_events(tx: broadcast::Sender<ServerEvent>) {
    loop {
        let Some(client) = HyprlandClient::discover() else {
            sleep(Duration::from_secs(3)).await;
            continue;
        };
        let Ok(stream) = UnixStream::connect(&client.event_path).await else {
            sleep(Duration::from_secs(2)).await;
            continue;
        };
        let mut lines = BufReader::new(stream).lines();
        loop {
            match lines.next_line().await {
                Ok(Some(line)) => {
                    let (name, data) = line.split_once(">>").unwrap_or((line.as_str(), ""));
                    let _ = tx.send(ServerEvent::Hyprland {
                        event: name.to_string(),
                        data: data.to_string(),
                    });
                }
                Ok(None) => break,
                Err(_) => break,
            }
        }
        sleep(Duration::from_secs(1)).await;
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn event_line_split() {
        let line = "workspace>>2";
        let (name, data) = line.split_once(">>").unwrap();
        assert_eq!(name, "workspace");
        assert_eq!(data, "2");
    }
}
