use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

use serde::Serialize;

#[derive(Debug, Clone, Serialize)]
pub struct BootEntry {
    pub title: String,
    pub kind: String,
    pub index: usize,
}

#[derive(Debug, Clone, Serialize)]
pub struct BootPartition {
    pub device: String,
    pub name: String,
    pub fstype: String,
    pub mountpoint: String,
    pub size: String,
    pub verified: bool,
    pub role: String,
}

#[derive(Debug, Clone, Serialize)]
pub struct EfiReport {
    pub enabled: bool,
    pub current_boot: String,
    pub boot_order: String,
    pub entries: Vec<String>,
}

#[derive(Debug, Clone, Serialize)]
pub struct GrubReport {
    pub detected: bool,
    pub bootloader: String,
    pub config_path: String,
    pub default_entry: String,
    pub timeout: Option<u32>,
    pub timeout_style: String,
    pub theme: String,
    pub gfxmode: String,
    pub recovery_enabled: bool,
    pub theme_installed: bool,
    pub kernels: Vec<String>,
    pub entries: Vec<BootEntry>,
    pub partitions: Vec<BootPartition>,
    pub efi: EfiReport,
    pub backups: Vec<String>,
    pub warnings: Vec<String>,
}

const DEFAULT_GRUB: &str = "/etc/default/grub";
const GRUB_CFG: &str = "/boot/grub/grub.cfg";

pub fn inspect() -> GrubReport {
    let config_path = find_config();
    let detected = config_path.is_some() || Path::new("/boot/loader/loader.conf").exists();
    let bootloader = if config_path.is_some() {
        "grub"
    } else if Path::new("/boot/loader/loader.conf").exists() {
        "systemd-boot"
    } else {
        "unknown"
    }
    .to_string();
    let (default_entry, timeout, timeout_style, theme, gfxmode, recovery_enabled) =
        read_default_grub();
    let entries = config_path
        .as_deref()
        .map(parse_entries)
        .unwrap_or_default();
    let kernels = kernels();
    let partitions = partitions();
    let efi = efi();
    let theme_installed = Path::new("/boot/grub/themes/onyx/theme.txt").exists();
    let mut warnings = Vec::new();
    if config_path.is_none() {
        warnings.push("GRUB configuration was not found at a known path.".into());
    }
    if !Path::new(DEFAULT_GRUB).exists() {
        warnings.push(
            "/etc/default/grub is missing; timeout and theme changes are unavailable.".into(),
        );
    }
    if entries.is_empty() && kernels.is_empty() {
        warnings.push("No verified boot entries or kernels were detected.".into());
    }
    if !efi.enabled {
        warnings.push(
            "EFI firmware was not detected. Legacy boot configurations are reported only.".into(),
        );
    }
    GrubReport {
        detected,
        bootloader,
        config_path: config_path.unwrap_or_default(),
        default_entry,
        timeout,
        timeout_style,
        theme,
        gfxmode,
        recovery_enabled,
        theme_installed,
        kernels,
        entries,
        partitions,
        efi,
        backups: backups(),
        warnings,
    }
}

pub fn helper_path() -> PathBuf {
    if let Ok(path) = std::env::var("ONYX_GRUB_HELPER") {
        return PathBuf::from(path);
    }
    for path in ["/usr/local/lib/onyx/onyx-grub", "/usr/local/bin/onyx-grub"] {
        if Path::new(path).is_file() {
            return PathBuf::from(path);
        }
    }
    PathBuf::from("onyx-grub")
}

fn find_config() -> Option<String> {
    for path in [GRUB_CFG, "/boot/grub2/grub.cfg", "/boot/efi/grub/grub.cfg"] {
        if Path::new(path).is_file() {
            return Some(path.into());
        }
    }
    None
}

fn read_default_grub() -> (String, Option<u32>, String, String, String, bool) {
    let text = fs::read_to_string(DEFAULT_GRUB).unwrap_or_default();
    let mut default_entry = String::new();
    let mut timeout = None;
    let mut timeout_style = String::new();
    let mut theme = String::new();
    let mut gfxmode = String::new();
    let mut recovery_enabled = true;
    for line in text.lines() {
        let Some((key, raw)) = line.split_once('=') else {
            continue;
        };
        let value = raw.trim().trim_matches('"').trim_matches('\'').to_string();
        match key.trim() {
            "GRUB_DEFAULT" => default_entry = value,
            "GRUB_TIMEOUT" => timeout = value.parse::<u32>().ok(),
            "GRUB_TIMEOUT_STYLE" => timeout_style = value,
            "GRUB_THEME" => theme = value,
            "GRUB_GFXMODE" => gfxmode = value,
            "GRUB_DISABLE_RECOVERY" => recovery_enabled = value != "true",
            _ => {}
        }
    }
    (
        default_entry,
        timeout,
        timeout_style,
        theme,
        gfxmode,
        recovery_enabled,
    )
}

fn parse_entries(path: &str) -> Vec<BootEntry> {
    let Ok(text) = fs::read_to_string(path) else {
        return Vec::new();
    };
    let mut entries = Vec::new();
    for line in text.lines() {
        let trimmed = line.trim_start();
        let (kind, rest) = if let Some(rest) = trimmed.strip_prefix("menuentry ") {
            ("menuentry", rest)
        } else if let Some(rest) = trimmed.strip_prefix("submenu ") {
            ("submenu", rest)
        } else {
            continue;
        };
        let title = first_quoted(rest).unwrap_or_else(|| "Untitled entry".into());
        entries.push(BootEntry {
            title,
            kind: kind.into(),
            index: entries.len(),
        });
    }
    entries
}

fn first_quoted(text: &str) -> Option<String> {
    let quote = text.find(['"', '\''])?;
    let rest = &text[quote + 1..];
    let end = rest.find(['"', '\''])?;
    Some(rest[..end].to_string())
}

fn kernels() -> Vec<String> {
    let mut result = Vec::new();
    collect_kernels(Path::new("/boot"), &mut result);
    if let Ok(entries) = fs::read_dir("/usr/lib/modules") {
        for entry in entries.filter_map(Result::ok) {
            let candidate = entry.path().join("vmlinuz");
            if candidate.is_file() {
                result.push(candidate.display().to_string());
            }
        }
    }
    result.sort();
    result.dedup();
    result
}

fn collect_kernels(dir: &Path, out: &mut Vec<String>) {
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    for entry in entries.filter_map(Result::ok) {
        let name = entry.file_name().to_string_lossy().to_string();
        if name.starts_with("vmlinuz") || name.starts_with("vmlinux") {
            out.push(entry.path().display().to_string());
        }
    }
}

fn partitions() -> Vec<BootPartition> {
    if let Some(mut result) = lsblk_partitions() {
        result.sort_by(|a, b| a.device.cmp(&b.device));
        return result;
    }
    mount_partitions()
}

fn lsblk_partitions() -> Option<Vec<BootPartition>> {
    let output = Command::new("lsblk")
        .args(["-J", "-o", "NAME,PATH,TYPE,FSTYPE,MOUNTPOINTS,SIZE"])
        .output()
        .ok()?;
    if !output.status.success() {
        return None;
    }
    let value: serde_json::Value = serde_json::from_slice(&output.stdout).ok()?;
    let mut result = Vec::new();
    if let Some(devices) = value.get("blockdevices").and_then(|v| v.as_array()) {
        for device in devices {
            collect_lsblk(device, &mut result);
        }
    }
    Some(result)
}

fn collect_lsblk(device: &serde_json::Value, out: &mut Vec<BootPartition>) {
    let device_path = device.get("path").and_then(|v| v.as_str()).unwrap_or("");
    let name = device.get("name").and_then(|v| v.as_str()).unwrap_or("");
    let fstype = device.get("fstype").and_then(|v| v.as_str()).unwrap_or("");
    let size = device.get("size").and_then(|v| v.as_str()).unwrap_or("");
    let mountpoint = device
        .get("mountpoints")
        .and_then(|v| v.as_array())
        .and_then(|v| v.first())
        .and_then(|v| v.as_str())
        .unwrap_or("");
    let verified = !device_path.is_empty()
        && !fstype.is_empty()
        && (mountpoint == "/boot" || mountpoint == "/boot/efi" || mountpoint == "/efi");
    if !device_path.is_empty() && (device.get("type").and_then(|v| v.as_str()) == Some("part")) {
        out.push(BootPartition {
            device: device_path.into(),
            name: name.into(),
            fstype: fstype.into(),
            mountpoint: mountpoint.into(),
            size: size.into(),
            verified,
            role: if mountpoint == "/boot" {
                "boot".into()
            } else if mountpoint == "/boot/efi" || mountpoint == "/efi" {
                "efi".into()
            } else {
                "detected".into()
            },
        });
    }
    if let Some(children) = device.get("children").and_then(|v| v.as_array()) {
        for child in children {
            collect_lsblk(child, out);
        }
    }
}

fn mount_partitions() -> Vec<BootPartition> {
    let text = fs::read_to_string("/proc/mounts").unwrap_or_default();
    let mut result = Vec::new();
    for line in text.lines() {
        let fields: Vec<&str> = line.split_whitespace().collect();
        if fields.len() < 3 {
            continue;
        }
        let mount = fields[1];
        if mount != "/boot" && mount != "/boot/efi" && mount != "/efi" && mount != "/" {
            continue;
        }
        result.push(BootPartition {
            device: fields[0].into(),
            name: fields[0].into(),
            fstype: fields[2].into(),
            mountpoint: mount.into(),
            size: String::new(),
            verified: mount == "/boot" || mount == "/boot/efi" || mount == "/efi",
            role: if mount == "/boot" {
                "boot".into()
            } else if mount == "/boot/efi" || mount == "/efi" {
                "efi".into()
            } else {
                "root".into()
            },
        });
    }
    result
}

fn efi() -> EfiReport {
    let enabled = Path::new("/sys/firmware/efi").exists();
    let mut current_boot = String::new();
    let mut boot_order = String::new();
    let mut entries = Vec::new();
    if enabled {
        if let Ok(output) = Command::new("efibootmgr").output() {
            if output.status.success() {
                for line in String::from_utf8_lossy(&output.stdout).lines() {
                    if let Some(value) = line.strip_prefix("BootCurrent:") {
                        current_boot = value.trim().into();
                    } else if let Some(value) = line.strip_prefix("BootOrder:") {
                        boot_order = value.trim().into();
                    } else if line.starts_with("Boot") && line.contains('*') {
                        entries.push(line.trim().into());
                    }
                }
            }
        }
    }
    EfiReport {
        enabled,
        current_boot,
        boot_order,
        entries,
    }
}

fn backups() -> Vec<String> {
    let mut result = Vec::new();
    for dir in ["/etc/default", "/boot/grub/themes"] {
        let Ok(entries) = fs::read_dir(dir) else {
            continue;
        };
        for entry in entries.filter_map(Result::ok) {
            let name = entry.file_name().to_string_lossy().to_string();
            if name.starts_with("grub.bak-") || name.starts_with("onyx.bak-") {
                result.push(entry.path().display().to_string());
            }
        }
    }
    result.sort();
    result
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn report_serializes() {
        let report = inspect();
        assert!(!report.bootloader.is_empty());
        let value = serde_json::to_value(&report).unwrap();
        assert!(value.get("entries").is_some());
    }

    #[test]
    fn quoted_titles_are_extracted() {
        assert_eq!(
            first_quoted("'Arch Linux' --class arch"),
            Some("Arch Linux".into())
        );
    }
}
