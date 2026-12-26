use serde::{Deserialize, Serialize};

use crate::config::Settings;
use crate::grub::GrubReport;
use crate::inspect::InspectReport;
use crate::system::SystemSnapshot;
use crate::updates::UpdateReport;
use crate::weather::WeatherSnapshot;

#[derive(Debug, Clone, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum ClientRequest {
    Subscribe {
        #[serde(default)]
        events: Vec<String>,
    },
    Get {
        target: String,
    },
    Action {
        action: String,
        #[serde(default)]
        path: Option<String>,
        #[serde(default)]
        value: Option<String>,
        #[serde(default)]
        name: Option<String>,
        #[serde(default)]
        confirm: bool,
    },
    Dispatch {
        command: String,
    },
    Ping,
}

#[derive(Debug, Clone, Serialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum ServerEvent {
    Snapshot {
        data: Box<Snapshot>,
    },
    System {
        data: Box<SystemSnapshot>,
    },
    Settings {
        data: Box<Settings>,
    },
    Wallpapers {
        data: Vec<String>,
    },
    Weather {
        data: Option<WeatherSnapshot>,
    },
    Capabilities {
        data: Capabilities,
    },
    Inspect {
        data: Box<InspectReport>,
    },
    Grub {
        data: Box<GrubReport>,
    },
    Profiles {
        data: Vec<String>,
    },
    Updates {
        data: Box<UpdateReport>,
    },
    HyprlandState {
        data: HyprlandState,
    },
    Hyprland {
        event: String,
        data: String,
    },
    Action {
        action: String,
        ok: bool,
        message: String,
    },
    Error {
        message: String,
    },
    Pong,
}

#[derive(Debug, Clone, Serialize)]
pub struct Snapshot {
    pub settings: Settings,
    pub system: SystemSnapshot,
    pub hyprland: Option<HyprlandState>,
    pub wallpapers: Vec<String>,
    pub weather: Option<WeatherSnapshot>,
    pub updates: Option<UpdateReport>,
    pub version: String,
    pub capabilities: Capabilities,
}

#[derive(Debug, Clone, Serialize)]
pub struct Capabilities {
    pub hyprland: bool,
    pub hyprpaper: bool,
    pub swww: bool,
    pub awww: bool,
    pub matugen: bool,
    pub cava: bool,
    pub brightnessctl: bool,
    pub wpctl: bool,
    pub nmcli: bool,
    pub bluetoothctl: bool,
    pub cliphist: bool,
    pub wl_copy: bool,
    pub grim: bool,
    pub slurp: bool,
    pub playerctl: bool,
    pub powerprofilesctl: bool,
    pub pacman: bool,
    pub checkupdates: bool,
    pub apt_get: bool,
    pub dnf: bool,
    pub pkexec: bool,
}

impl Capabilities {
    pub fn detect() -> Self {
        Self {
            hyprland: crate::hyprland::HyprlandClient::discover().is_some(),
            hyprpaper: which("hyprpaper"),
            swww: which("swww"),
            awww: which("awww"),
            matugen: which("matugen"),
            cava: which("cava"),
            brightnessctl: which("brightnessctl"),
            wpctl: which("wpctl"),
            nmcli: which("nmcli"),
            bluetoothctl: which("bluetoothctl"),
            cliphist: which("cliphist"),
            wl_copy: which("wl-copy"),
            grim: which("grim"),
            slurp: which("slurp"),
            playerctl: which("playerctl"),
            powerprofilesctl: which("powerprofilesctl"),
            pacman: which("pacman"),
            checkupdates: which("checkupdates"),
            apt_get: which("apt-get"),
            dnf: which("dnf"),
            pkexec: which("pkexec"),
        }
    }
}

pub fn which(command: &str) -> bool {
    std::env::var_os("PATH")
        .map(|paths| {
            std::env::split_paths(&paths).any(|dir| {
                let candidate = dir.join(command);
                candidate.is_file()
            })
        })
        .unwrap_or(false)
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct HyprlandState {
    pub workspaces: serde_json::Value,
    pub monitors: serde_json::Value,
    pub active_window: serde_json::Value,
    pub active_workspace: serde_json::Value,
    pub clients: serde_json::Value,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_action_request() {
        let request: ClientRequest =
            serde_json::from_str(r#"{"type":"action","action":"wallpaper","path":"/tmp/a.png"}"#)
                .unwrap();
        match request {
            ClientRequest::Action { action, path, .. } => {
                assert_eq!(action, "wallpaper");
                assert_eq!(path.as_deref(), Some("/tmp/a.png"));
            }
            _ => panic!("wrong variant"),
        }
    }

    #[test]
    fn parses_dispatch_request() {
        let request: ClientRequest =
            serde_json::from_str(r#"{"type":"dispatch","command":"workspace 2"}"#).unwrap();
        assert!(matches!(request, ClientRequest::Dispatch { .. }));
    }

    #[test]
    fn settings_event_keeps_flat_wire_format() {
        // Settings is boxed to keep ServerEvent small; Box must not change
        // the JSON the shell parses: {"type":"settings","data":{...}}.
        let event = ServerEvent::Settings {
            data: Box::new(Settings::default()),
        };
        let value: serde_json::Value = serde_json::to_value(&event).unwrap();
        assert_eq!(value["type"], "settings");
        assert!(value["data"].is_object());
        assert_eq!(
            value["data"],
            serde_json::to_value(Settings::default()).unwrap()
        );
    }

    #[test]
    fn serializes_system_event_tag() {
        let event = ServerEvent::Pong;
        assert_eq!(serde_json::to_string(&event).unwrap(), r#"{"type":"pong"}"#);
    }
}
