use std::collections::BTreeSet;
use std::fs;
use std::path::Path;
use std::process::Command;

use serde::Serialize;

use crate::protocol::which;

#[derive(Debug, Clone, Serialize)]
pub struct Distro {
    pub id: String,
    pub name: String,
    pub version: String,
    pub pretty: String,
}

#[derive(Debug, Clone, Serialize)]
pub struct Cpu {
    pub model: String,
    pub logical_cores: usize,
}

#[derive(Debug, Clone, Serialize)]
pub struct Memory {
    pub total_mib: u64,
    pub available_mib: u64,
}

#[derive(Debug, Clone, Serialize)]
pub struct Storage {
    pub mount: String,
    pub total_gib: f64,
    pub free_gib: f64,
    pub filesystem: String,
}

#[derive(Debug, Clone, Serialize)]
pub struct Display {
    pub session_type: String,
    pub wayland: bool,
    pub compositor: String,
    pub display: String,
}

#[derive(Debug, Clone, Serialize)]
pub struct SystemReport {
    pub distro: Distro,
    pub kernel: String,
    pub arch: String,
    pub cpu: Cpu,
    pub memory: Memory,
    pub gpu: Vec<String>,
    pub storage: Vec<Storage>,
    pub display: Display,
    pub compatible: bool,
    pub warnings: Vec<String>,
}

#[derive(Debug, Clone, Serialize)]
pub struct Dependency {
    pub package: String,
    pub command: String,
    pub required: bool,
    pub installed: bool,
    pub purpose: String,
}

#[derive(Debug, Clone, Serialize)]
pub struct DependencyReport {
    pub package_manager: String,
    pub packages: Vec<Dependency>,
    pub missing_required: Vec<String>,
    pub missing_optional: Vec<String>,
}

#[derive(Debug, Clone, Serialize)]
pub struct InspectReport {
    pub system: SystemReport,
    pub dependencies: DependencyReport,
}

struct DependencySpec {
    package: &'static str,
    command: &'static str,
    required: bool,
    purpose: &'static str,
}

const DEPENDENCIES: &[DependencySpec] = &[
    DependencySpec {
        package: "hyprland",
        command: "Hyprland",
        required: true,
        purpose: "Wayland compositor",
    },
    DependencySpec {
        package: "quickshell-git",
        command: "qs",
        required: true,
        purpose: "Quickshell shell runtime",
    },
    DependencySpec {
        package: "greetd",
        command: "greetd",
        required: true,
        purpose: "Login and session manager",
    },
    DependencySpec {
        package: "cage",
        command: "cage",
        required: true,
        purpose: "Greeter Wayland compositor",
    },
    DependencySpec {
        package: "kitty",
        command: "kitty",
        required: true,
        purpose: "Default terminal",
    },
    DependencySpec {
        package: "thunar",
        command: "thunar",
        required: true,
        purpose: "Default file manager",
    },
    DependencySpec {
        package: "firefox",
        command: "firefox",
        required: true,
        purpose: "Default browser",
    },
    DependencySpec {
        package: "kate",
        command: "kate",
        required: true,
        purpose: "Default text editor",
    },
    DependencySpec {
        package: "rust",
        command: "cargo",
        required: true,
        purpose: "Build the onyx-core backend",
    },
    DependencySpec {
        package: "pipewire",
        command: "pipewire",
        required: true,
        purpose: "Audio server",
    },
    DependencySpec {
        package: "wireplumber",
        command: "wireplumber",
        required: true,
        purpose: "PipeWire session manager",
    },
    DependencySpec {
        package: "pipewire-pulse",
        command: "",
        required: true,
        purpose: "PulseAudio compatibility",
    },
    DependencySpec {
        package: "networkmanager",
        command: "nmcli",
        required: true,
        purpose: "Network state and Wi-Fi",
    },
    DependencySpec {
        package: "bluez",
        command: "bluetoothctl",
        required: true,
        purpose: "Bluetooth support",
    },
    DependencySpec {
        package: "bluez-utils",
        command: "bluetoothctl",
        required: true,
        purpose: "Bluetooth control tools",
    },
    DependencySpec {
        package: "upower",
        command: "upower",
        required: true,
        purpose: "Battery and power information",
    },
    DependencySpec {
        package: "power-profiles-daemon",
        command: "powerprofilesctl",
        required: true,
        purpose: "Power profile switching",
    },
    DependencySpec {
        package: "brightnessctl",
        command: "brightnessctl",
        required: true,
        purpose: "Backlight control",
    },
    DependencySpec {
        package: "playerctl",
        command: "playerctl",
        required: false,
        purpose: "Media key helper",
    },
    DependencySpec {
        package: "wl-clipboard",
        command: "wl-copy",
        required: true,
        purpose: "Wayland clipboard",
    },
    DependencySpec {
        package: "grim",
        command: "grim",
        required: true,
        purpose: "Screenshots",
    },
    DependencySpec {
        package: "slurp",
        command: "slurp",
        required: true,
        purpose: "Region selection",
    },
    DependencySpec {
        package: "swww",
        command: "swww",
        required: true,
        purpose: "Wallpaper backend",
    },
    DependencySpec {
        package: "polkit-gnome",
        command: "polkit-gnome-authentication-agent-1",
        required: true,
        purpose: "Privilege authentication prompt",
    },
    DependencySpec {
        package: "noto-fonts",
        command: "",
        required: true,
        purpose: "Interface font",
    },
    DependencySpec {
        package: "noto-fonts-emoji",
        command: "",
        required: true,
        purpose: "Emoji font",
    },
    DependencySpec {
        package: "ttf-jetbrains-mono-nerd",
        command: "",
        required: true,
        purpose: "Monospace and icon font",
    },
    DependencySpec {
        package: "adwaita-icon-theme",
        command: "",
        required: true,
        purpose: "System icons",
    },
    DependencySpec {
        package: "xdg-desktop-portal-hyprland",
        command: "",
        required: true,
        purpose: "Wayland portals",
    },
    DependencySpec {
        package: "xdg-desktop-portal-gtk",
        command: "",
        required: true,
        purpose: "GTK portal fallback",
    },
    DependencySpec {
        package: "libnotify",
        command: "notify-send",
        required: true,
        purpose: "Desktop notifications",
    },
    DependencySpec {
        package: "pavucontrol",
        command: "pavucontrol",
        required: false,
        purpose: "Audio mixer UI",
    },
    DependencySpec {
        package: "python",
        command: "python3",
        required: true,
        purpose: "Installer and helper scripts",
    },
    DependencySpec {
        package: "curl",
        command: "curl",
        required: true,
        purpose: "Weather requests",
    },
    DependencySpec {
        package: "jq",
        command: "jq",
        required: false,
        purpose: "JSON helper",
    },
    DependencySpec {
        package: "grub",
        command: "grub-mkconfig",
        required: true,
        purpose: "Bootloader integration",
    },
    DependencySpec {
        package: "cava",
        command: "cava",
        required: false,
        purpose: "Optional audio visualizer",
    },
    DependencySpec {
        package: "matugen",
        command: "matugen",
        required: false,
        purpose: "Optional palette generation",
    },
    DependencySpec {
        package: "hypridle",
        command: "hypridle",
        required: false,
        purpose: "Optional idle daemon",
    },
    DependencySpec {
        package: "fuzzel",
        command: "fuzzel",
        required: false,
        purpose: "Fallback launcher",
    },
];

pub fn inspect() -> InspectReport {
    InspectReport {
        system: system_report(),
        dependencies: dependency_report(),
    }
}

pub fn system_report() -> SystemReport {
    let distro = distro();
    let kernel = fs::read_to_string("/proc/sys/kernel/osrelease")
        .map(|value| value.trim().to_string())
        .unwrap_or_else(|_| "unknown".into());
    let arch = std::env::consts::ARCH.to_string();
    let cpu = cpu();
    let memory = memory();
    let gpu = gpu();
    let storage = storage();
    let display = display();
    let mut warnings = Vec::new();
    if distro.id != "arch" {
        warnings.push(format!(
            "ONYX targets Arch Linux; detected {}.",
            if distro.pretty.is_empty() {
                distro.id.clone()
            } else {
                distro.pretty.clone()
            }
        ));
    }
    if memory.total_mib < 7000 {
        warnings.push("Less than 8 GiB of RAM is available; the shell will still run, but heavier visual effects should stay off.".into());
    }
    if !display.wayland {
        warnings
            .push("A Wayland session was not detected. ONYX targets Hyprland on Wayland.".into());
    }
    if !which("qs") {
        warnings.push("Quickshell (qs) is missing. The ONYX shell cannot start without it.".into());
    }
    if !which("Hyprland") && !which("hyprland") {
        warnings.push("Hyprland is missing. Install it before starting the ONYX session.".into());
    }
    let compatible = distro.id == "arch" && display.wayland;
    SystemReport {
        distro,
        kernel,
        arch,
        cpu,
        memory,
        gpu,
        storage,
        display,
        compatible,
        warnings,
    }
}

pub fn dependency_report() -> DependencyReport {
    let package_manager = if which("pacman") {
        "pacman".into()
    } else {
        "unknown".into()
    };
    let installed_packages = pacman_installed();
    let mut packages = Vec::with_capacity(DEPENDENCIES.len());
    let mut missing_required = Vec::new();
    let mut missing_optional = Vec::new();
    for spec in DEPENDENCIES {
        let installed = installed_packages.contains(spec.package)
            || (!spec.command.is_empty()
                && (which(spec.command) || (spec.command == "python3" && which("python"))));
        packages.push(Dependency {
            package: spec.package.into(),
            command: spec.command.into(),
            required: spec.required,
            installed,
            purpose: spec.purpose.into(),
        });
        if !installed {
            if spec.required {
                missing_required.push(spec.package.into());
            } else {
                missing_optional.push(spec.package.into());
            }
        }
    }
    DependencyReport {
        package_manager,
        packages,
        missing_required,
        missing_optional,
    }
}

fn pacman_installed() -> BTreeSet<String> {
    let mut set = BTreeSet::new();
    let Ok(output) = Command::new("pacman").args(["-Qq"]).output() else {
        return set;
    };
    if !output.status.success() {
        return set;
    }
    for line in String::from_utf8_lossy(&output.stdout).lines() {
        set.insert(line.trim().to_string());
    }
    set
}

fn distro() -> Distro {
    let text = fs::read_to_string("/etc/os-release").unwrap_or_default();
    let mut id = String::new();
    let mut name = String::new();
    let mut version = String::new();
    let mut pretty = String::new();
    for line in text.lines() {
        let Some((key, raw)) = line.split_once('=') else {
            continue;
        };
        let value = raw.trim().trim_matches('"').to_string();
        match key {
            "ID" => id = value,
            "NAME" => name = value,
            "VERSION_ID" => version = value,
            "PRETTY_NAME" => pretty = value,
            _ => {}
        }
    }
    if id.is_empty() {
        id = "unknown".into();
    }
    if name.is_empty() {
        name = id.clone();
    }
    Distro {
        id,
        name,
        version,
        pretty,
    }
}

fn cpu() -> Cpu {
    let text = fs::read_to_string("/proc/cpuinfo").unwrap_or_default();
    let model = text
        .lines()
        .find_map(|line| {
            line.strip_prefix("model name").and_then(|rest| {
                rest.split_once(':')
                    .map(|(_, value)| value.trim().to_string())
            })
        })
        .unwrap_or_else(|| "unknown".into());
    let cores = std::thread::available_parallelism()
        .map(|value| value.get())
        .unwrap_or_else(|_| {
            text.lines()
                .filter(|line| line.starts_with("processor"))
                .count()
        });
    Cpu {
        model,
        logical_cores: cores,
    }
}

fn memory() -> Memory {
    let text = fs::read_to_string("/proc/meminfo").unwrap_or_default();
    let mut total = 0;
    let mut available = 0;
    for line in text.lines() {
        if let Some(value) = line.strip_prefix("MemTotal:") {
            total = value
                .split_whitespace()
                .next()
                .and_then(|v| v.parse::<u64>().ok())
                .unwrap_or(0);
        } else if let Some(value) = line.strip_prefix("MemAvailable:") {
            available = value
                .split_whitespace()
                .next()
                .and_then(|v| v.parse::<u64>().ok())
                .unwrap_or(0);
        }
    }
    Memory {
        total_mib: total / 1024,
        available_mib: available / 1024,
    }
}

fn gpu() -> Vec<String> {
    let mut found = BTreeSet::new();
    if which("lspci") {
        if let Ok(output) = Command::new("lspci").output() {
            for line in String::from_utf8_lossy(&output.stdout).lines() {
                let lower = line.to_lowercase();
                if lower.contains("vga compatible")
                    || lower.contains("3d controller")
                    || lower.contains("display controller")
                {
                    found.insert(
                        line.split_once(' ')
                            .map(|(_, value)| value.trim().to_string())
                            .unwrap_or_else(|| line.trim().to_string()),
                    );
                }
            }
        }
    }
    if found.is_empty() {
        if let Ok(entries) = fs::read_dir("/sys/class/drm") {
            for entry in entries.filter_map(Result::ok) {
                if !entry.file_name().to_string_lossy().starts_with("card") {
                    continue;
                }
                let uevent = entry.path().join("device/uevent");
                if let Ok(text) = fs::read_to_string(uevent) {
                    for line in text.lines() {
                        if let Some(driver) = line.strip_prefix("DRIVER=") {
                            found.insert(driver.to_string());
                        }
                    }
                }
            }
        }
    }
    if found.is_empty() {
        found.insert("unknown".into());
    }
    found.into_iter().collect()
}

fn storage() -> Vec<Storage> {
    let mut result = Vec::new();
    for mount in ["/", "/home", "/boot"] {
        let Ok(path) = std::ffi::CString::new(mount) else {
            continue;
        };
        let mut stat: libc::statvfs = unsafe { std::mem::zeroed() };
        let ok = unsafe { libc::statvfs(path.as_ptr(), &mut stat) } == 0;
        if !ok {
            continue;
        }
        let block = stat.f_frsize;
        let total = (stat.f_blocks * block) as f64;
        let free = (stat.f_bavail * block) as f64;
        result.push(Storage {
            mount: mount.into(),
            total_gib: total / 1024.0 / 1024.0 / 1024.0,
            free_gib: free / 1024.0 / 1024.0 / 1024.0,
            filesystem: if mount == "/" {
                "root".into()
            } else {
                mount.trim_start_matches('/').into()
            },
        });
    }
    result
}

fn display() -> Display {
    let session_type = std::env::var("XDG_SESSION_TYPE").unwrap_or_default();
    let wayland_display = std::env::var("WAYLAND_DISPLAY").unwrap_or_default();
    let compositor = if std::env::var("HYPRLAND_INSTANCE_SIGNATURE").is_ok() {
        "Hyprland".to_string()
    } else {
        std::env::var("XDG_CURRENT_DESKTOP")
            .or_else(|_| std::env::var("XDG_SESSION_DESKTOP"))
            .unwrap_or_default()
    };
    Display {
        session_type,
        wayland: !wayland_display.is_empty()
            || std::env::var("XDG_SESSION_TYPE")
                .map(|v| v == "wayland")
                .unwrap_or(false),
        compositor,
        display: wayland_display,
    }
}

pub fn is_arch_release() -> bool {
    Path::new("/etc/arch-release").exists()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn report_has_system_and_dependency_fields() {
        let report = inspect();
        assert!(!report.system.kernel.is_empty());
        assert!(report.system.cpu.logical_cores >= 1);
        assert!(!report.dependencies.packages.is_empty());
    }
}
