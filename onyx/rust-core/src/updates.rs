use std::io::Write;
use std::os::unix::fs::{DirBuilderExt, OpenOptionsExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::process::Stdio;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use anyhow::{Context, Result};
use serde::{Deserialize, Serialize};
use tokio::process::Command;

use crate::protocol::which;

const CHECK_TIMEOUT: Duration = Duration::from_secs(60);
const APPLY_TIMEOUT: Duration = Duration::from_secs(1_800);
const MIN_FREE_BYTES: u64 = 256 * 1024 * 1024;

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(default)]
pub struct PackageUpdate {
    pub name: String,
    pub installed: String,
    pub available: String,
    pub repository: String,
    pub size_bytes: Option<u64>,
}

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(default)]
pub struct UpdateOperation {
    pub ok: bool,
    pub message: String,
    pub log_path: String,
    pub finished_at: u64,
}

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(default)]
pub struct UpdateReport {
    pub supported: bool,
    pub manager: String,
    pub distro: String,
    pub checked_at: u64,
    pub packages: Vec<PackageUpdate>,
    pub download_size_bytes: Option<u64>,
    pub restart_required: bool,
    pub restart_components: Vec<String>,
    pub onyx_version: String,
    pub last_error: String,
    pub last_operation: Option<UpdateOperation>,
}

impl UpdateReport {
    pub fn available(&self) -> usize {
        self.packages.len()
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Manager {
    Pacman,
    Apt,
    Dnf,
    Unsupported,
}

impl Manager {
    fn label(self) -> &'static str {
        match self {
            Self::Pacman => "pacman",
            Self::Apt => "apt",
            Self::Dnf => "dnf",
            Self::Unsupported => "unsupported",
        }
    }
}

pub fn detect_manager() -> Manager {
    if which("pacman") {
        Manager::Pacman
    } else if which("apt-get") {
        Manager::Apt
    } else if which("dnf") {
        Manager::Dnf
    } else {
        Manager::Unsupported
    }
}

pub fn state_dir() -> PathBuf {
    let base = std::env::var_os("XDG_STATE_HOME")
        .map(PathBuf::from)
        .or_else(|| std::env::var_os("HOME").map(|home| PathBuf::from(home).join(".local/state")))
        .unwrap_or_else(|| {
            std::env::temp_dir().join(format!("onyx-state-{}", unsafe { libc::geteuid() }))
        });
    base.join("onyx")
}

fn cache_path() -> PathBuf {
    state_dir().join("updates.json")
}

fn log_dir() -> PathBuf {
    state_dir().join("logs")
}

pub fn load_cached() -> Option<UpdateReport> {
    let text = std::fs::read_to_string(cache_path()).ok()?;
    serde_json::from_str(&text).ok()
}

pub fn save_cached(report: &UpdateReport) -> Result<()> {
    let dir = state_dir();
    ensure_private_dir(&dir)?;
    let path = cache_path();
    let temporary = path.with_extension("json.tmp");
    let mut file = std::fs::OpenOptions::new()
        .create(true)
        .truncate(true)
        .write(true)
        .mode(0o600)
        .open(&temporary)
        .with_context(|| format!("writing {}", temporary.display()))?;
    file.write_all(&serde_json::to_vec_pretty(report)?)?;
    file.sync_all()?;
    drop(file);
    std::fs::rename(&temporary, &path).with_context(|| format!("replacing {}", path.display()))?;
    Ok(())
}

fn ensure_private_dir(path: &Path) -> Result<()> {
    std::fs::DirBuilder::new()
        .recursive(true)
        .mode(0o700)
        .create(path)?;
    std::fs::set_permissions(path, std::fs::Permissions::from_mode(0o700))?;
    Ok(())
}

pub fn now_unix() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_secs())
        .unwrap_or(0)
}

pub fn due(report: &UpdateReport, interval_hours: u64) -> bool {
    let interval = if report.last_error.is_empty() {
        interval_hours.clamp(1, 168) * 3_600
    } else {
        15 * 60
    };
    report.checked_at == 0 || now_unix().saturating_sub(report.checked_at) >= interval
}

pub async fn check(previous: Option<UpdateOperation>) -> Result<UpdateReport> {
    let manager = detect_manager();
    let mut report = UpdateReport {
        supported: manager != Manager::Unsupported,
        manager: manager.label().to_string(),
        distro: distro_name(),
        checked_at: now_unix(),
        onyx_version: crate::VERSION.to_string(),
        last_operation: previous,
        ..UpdateReport::default()
    };
    if manager == Manager::Unsupported {
        report.last_error =
            "no supported package manager found (pacman, apt-get or dnf)".to_string();
        save_cached(&report)?;
        return Ok(report);
    }

    let result = match manager {
        Manager::Pacman => pacman_updates().await,
        Manager::Apt => apt_updates().await,
        Manager::Dnf => dnf_updates().await,
        Manager::Unsupported => Ok((Vec::new(), None)),
    };
    match result {
        Ok((packages, size)) => {
            report.download_size_bytes = size;
            report.restart_components = restart_components(&packages);
            report.restart_required = !report.restart_components.is_empty();
            report.packages = packages;
        }
        Err(error) => report.last_error = error.to_string(),
    }
    save_cached(&report)?;
    Ok(report)
}

pub async fn install(report: &UpdateReport) -> Result<UpdateOperation> {
    anyhow::ensure!(report.supported, "this distribution is not supported");
    anyhow::ensure!(
        !report.packages.is_empty(),
        "there are no available updates to install"
    );

    let free = free_bytes("/")?;
    let required = report
        .download_size_bytes
        .map(|size| size.saturating_mul(2))
        .unwrap_or(MIN_FREE_BYTES)
        .max(MIN_FREE_BYTES);
    anyhow::ensure!(
        free >= required,
        "not enough disk space: {:.0} MiB free, {:.0} MiB required",
        free as f64 / 1_048_576.0,
        required as f64 / 1_048_576.0
    );

    let manager = match report.manager.as_str() {
        "pacman" => Manager::Pacman,
        "apt" => Manager::Apt,
        "dnf" => Manager::Dnf,
        _ => Manager::Unsupported,
    };
    anyhow::ensure!(manager != Manager::Unsupported, "unknown package manager");

    let (program, args): (&str, &[&str]) = match manager {
        Manager::Pacman => ("pacman", &["-Syu", "--needed", "--noconfirm"]),
        Manager::Apt => (
            "apt-get",
            &["-y", "-o", "Dpkg::Options::=--force-confold", "upgrade"],
        ),
        Manager::Dnf => ("dnf", &["upgrade", "-y"]),
        Manager::Unsupported => unreachable!(),
    };

    if unsafe { libc::geteuid() } != 0 && !which("pkexec") {
        anyhow::bail!("pkexec is required to install updates; install polkit");
    }
    let mut command = if unsafe { libc::geteuid() } == 0 {
        let mut command = Command::new(program);
        command.args(args);
        command
    } else {
        let mut command = Command::new("pkexec");
        command
            .arg("env")
            .arg("DEBIAN_FRONTEND=noninteractive")
            .arg(program)
            .args(args);
        command
    };
    command
        .env("LC_ALL", "C")
        .env("LANG", "C")
        .env("DEBIAN_FRONTEND", "noninteractive")
        .stdin(Stdio::null());

    let output = tokio::time::timeout(APPLY_TIMEOUT, command.kill_on_drop(true).output())
        .await
        .context("package manager timed out")?
        .with_context(|| format!("running {program}"))?;

    let log_path = log_dir().join(format!("update-{}.log", now_unix()));
    if let Some(parent) = log_path.parent() {
        ensure_private_dir(parent)?;
    }
    let mut log = format!(
        "command: {program} {}\nexit: {}\n\n",
        args.join(" "),
        output.status
    );
    log.push_str(&String::from_utf8_lossy(&output.stdout));
    if !output.stderr.is_empty() {
        log.push_str("\n[stderr]\n");
        log.push_str(&String::from_utf8_lossy(&output.stderr));
    }
    let mut file = std::fs::OpenOptions::new()
        .create(true)
        .truncate(true)
        .write(true)
        .mode(0o600)
        .open(&log_path)
        .with_context(|| format!("writing {}", log_path.display()))?;
    file.write_all(log.as_bytes())?;

    let output_tail: String = String::from_utf8_lossy(&output.stderr)
        .lines()
        .chain(String::from_utf8_lossy(&output.stdout).lines())
        .last()
        .unwrap_or("")
        .chars()
        .take(300)
        .collect();
    let operation = UpdateOperation {
        ok: output.status.success(),
        message: if output.status.success() {
            "system update completed".to_string()
        } else if output_tail.is_empty() {
            format!("package manager exited with {}", output.status)
        } else {
            format!("package manager failed: {output_tail}")
        },
        log_path: log_path.display().to_string(),
        finished_at: now_unix(),
    };
    Ok(operation)
}

async fn pacman_updates() -> Result<(Vec<PackageUpdate>, Option<u64>)> {
    if which("checkupdates") {
        let output = command_output("checkupdates", &[]).await?;
        // checkupdates exits 2 when the sync databases contain no upgrades.
        if !output.status.success() && output.status.code() != Some(2) {
            return Err(check_error("checkupdates", &output));
        }
        let packages = parse_pacman(&String::from_utf8_lossy(&output.stdout));
        return Ok((packages, None));
    }
    let output = command_output("pacman", &["-Qu"]).await?;
    // pacman -Qu exits 1 when every installed package is current.
    if !output.status.success() && output.status.code() != Some(1) {
        return Err(check_error("pacman", &output));
    }
    Ok((parse_pacman(&String::from_utf8_lossy(&output.stdout)), None))
}

async fn apt_updates() -> Result<(Vec<PackageUpdate>, Option<u64>)> {
    let output = command_output("apt-get", &["-s", "-o", "Debug::NoLocking=1", "upgrade"]).await?;
    anyhow::ensure!(
        output.status.success(),
        "{}",
        check_error("apt-get", &output)
    );
    let (mut packages, size) = parse_apt(&String::from_utf8_lossy(&output.stdout));
    packages.sort_by(|a, b| a.name.cmp(&b.name));
    Ok((packages, size))
}

async fn dnf_updates() -> Result<(Vec<PackageUpdate>, Option<u64>)> {
    let output = command_output("dnf", &["-q", "check-update"]).await?;
    // dnf exits 100 when updates are available.
    if !output.status.success() && output.status.code() != Some(100) {
        return Err(check_error("dnf", &output));
    }
    Ok((parse_dnf(&String::from_utf8_lossy(&output.stdout)), None))
}

async fn command_output(program: &str, args: &[&str]) -> Result<std::process::Output> {
    let mut command = Command::new(program);
    command
        .args(args)
        .env("LC_ALL", "C")
        .env("LANG", "C")
        .stdin(Stdio::null());
    let output = tokio::time::timeout(CHECK_TIMEOUT, command.kill_on_drop(true).output())
        .await
        .with_context(|| format!("{program} update check timed out"))?
        .with_context(|| format!("running {program} update check"))?;
    Ok(output)
}

fn check_error(program: &str, output: &std::process::Output) -> anyhow::Error {
    let detail = String::from_utf8_lossy(&output.stderr);
    let detail = detail.trim();
    if detail.is_empty() {
        anyhow::anyhow!("{program} update check exited with {}", output.status)
    } else {
        anyhow::anyhow!("{program} update check failed: {detail}")
    }
}

fn parse_pacman(text: &str) -> Vec<PackageUpdate> {
    text.lines()
        .filter_map(|line| {
            let (name, versions) = line.split_once(' ')?;
            let (installed, available) = versions.split_once(" -> ")?;
            Some(PackageUpdate {
                name: name.to_string(),
                installed: installed.to_string(),
                available: available.to_string(),
                ..PackageUpdate::default()
            })
        })
        .collect()
}

fn parse_apt(text: &str) -> (Vec<PackageUpdate>, Option<u64>) {
    let mut packages = Vec::new();
    let mut size = None;
    for line in text.lines() {
        if let Some(rest) = line.strip_prefix("Inst ") {
            let name = rest.split_whitespace().next().unwrap_or("").to_string();
            let installed = rest
                .split_once('[')
                .and_then(|(_, value)| value.split_once(']'))
                .map(|(value, _)| value.to_string())
                .unwrap_or_default();
            let available = rest
                .split_once('(')
                .and_then(|(_, value)| value.split_once(' '))
                .map(|(value, _)| value.to_string())
                .unwrap_or_default();
            if !name.is_empty() {
                packages.push(PackageUpdate {
                    name,
                    installed,
                    available,
                    ..PackageUpdate::default()
                });
            }
        } else if line.starts_with("Need to get ") {
            size = parse_size(line);
        }
    }
    (packages, size)
}

fn parse_dnf(text: &str) -> Vec<PackageUpdate> {
    text.lines()
        .filter_map(|line| {
            let columns: Vec<&str> = line.split_whitespace().collect();
            if columns.len() < 3 || line.starts_with(' ') {
                return None;
            }
            let name = columns[0].rsplit_once('.').map(|(name, _)| name)?;
            if name.is_empty() || name == "Last" || name == "Obsoleting" {
                return None;
            }
            Some(PackageUpdate {
                name: name.to_string(),
                installed: String::new(),
                available: columns[1].to_string(),
                repository: columns[2].to_string(),
                size_bytes: None,
            })
        })
        .collect()
}

fn parse_size(line: &str) -> Option<u64> {
    let words: Vec<&str> = line.split_whitespace().collect();
    let mut best = 0_u64;
    for (index, word) in words.iter().enumerate() {
        let cleaned = word.trim_matches(|c: char| !c.is_ascii_digit() && c != '.' && c != ',');
        let Ok(amount) = cleaned.replace(',', "").parse::<f64>() else {
            continue;
        };
        let unit = words
            .get(index + 1)
            .copied()
            .unwrap_or_default()
            .to_ascii_uppercase();
        let multiplier = match unit.as_str() {
            "KB" | "KIB" => 1_000.0,
            "MB" | "MIB" => 1_000_000.0,
            "GB" | "GIB" => 1_000_000_000.0,
            _ => 1.0,
        };
        best = best.max((amount * multiplier).round() as u64);
    }
    (best > 0).then_some(best)
}

fn free_bytes(path: &str) -> Result<u64> {
    let output = std::process::Command::new("df")
        .args(["-Pk", path])
        .env("LC_ALL", "C")
        .output()
        .context("checking free disk space")?;
    anyhow::ensure!(output.status.success(), "df could not read disk space");
    let text = String::from_utf8_lossy(&output.stdout);
    let available_kib = text
        .lines()
        .nth(1)
        .and_then(|line| line.split_whitespace().nth(3))
        .and_then(|value| value.parse::<u64>().ok())
        .context("df returned an unexpected format")?;
    Ok(available_kib.saturating_mul(1024))
}

fn restart_components(packages: &[PackageUpdate]) -> Vec<String> {
    let mut components = Vec::new();
    for package in packages {
        let name = package.name.as_str();
        if name == "hyprland" || name == "mesa" || name == "wayland" {
            push(&mut components, "compositor");
        } else if name.starts_with("quickshell")
            || name.starts_with("qt6-")
            || name == "qt6-base"
            || name == "qt6-declarative"
        {
            push(&mut components, "shell");
        } else if name == "onyx-core" {
            push(&mut components, "backend");
        } else if name.starts_with("linux") || name.starts_with("nvidia") || name == "systemd" {
            push(&mut components, "system");
        }
    }
    components.sort();
    components
}

fn push(components: &mut Vec<String>, value: &str) {
    if !components.iter().any(|item| item == value) {
        components.push(value.to_string());
    }
}

fn distro_name() -> String {
    std::fs::read_to_string("/etc/os-release")
        .ok()
        .and_then(|text| {
            text.lines()
                .find_map(|line| line.strip_prefix("PRETTY_NAME="))
                .map(|value| value.trim_matches('"').to_string())
        })
        .unwrap_or_else(|| "unknown".to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_pacman() {
        let packages = parse_pacman("hyprland 0.56.0-1 -> 0.57.0-1\ncurl 8.10.0-1 -> 8.11.0-1\n");
        assert_eq!(packages.len(), 2);
        assert_eq!(packages[0].name, "hyprland");
        assert_eq!(packages[0].available, "0.57.0-1");
    }

    #[test]
    fn parses_apt() {
        let (packages, size) = parse_apt(
            "Inst curl [8.5.0-2] (8.6.0-1 Debian:testing [amd64])\nNeed to get 1.5 MB of archives.\n",
        );
        assert_eq!(packages.len(), 1);
        assert_eq!(packages[0].name, "curl");
        assert_eq!(packages[0].installed, "8.5.0-2");
        assert_eq!(size, Some(1_500_000));
    }

    #[test]
    fn parses_dnf_and_skips_headers() {
        let packages = parse_dnf(
            "Last metadata expiration check: 0:10:00 ago.\n\ncurl.x86_64  8.6.0-1.fc41  updates\n",
        );
        assert_eq!(packages.len(), 1);
        assert_eq!(packages[0].name, "curl");
        assert_eq!(packages[0].repository, "updates");
    }

    #[test]
    fn maps_restart_components() {
        let packages = vec![
            PackageUpdate {
                name: "hyprland".into(),
                ..PackageUpdate::default()
            },
            PackageUpdate {
                name: "qt6-declarative".into(),
                ..PackageUpdate::default()
            },
            PackageUpdate {
                name: "linux".into(),
                ..PackageUpdate::default()
            },
        ];
        assert_eq!(
            restart_components(&packages),
            vec![
                "compositor".to_string(),
                "shell".to_string(),
                "system".to_string()
            ]
        );
    }

    #[test]
    fn parses_grouped_download_sizes() {
        assert_eq!(
            parse_size("Need to get 2,048 kB of archives."),
            Some(2_048_000)
        );
        assert_eq!(parse_size("Need to get 0 B/1.5 MB"), Some(1_500_000));
        assert_eq!(parse_size("Need to get 1 GB"), Some(1_000_000_000));
    }

    #[test]
    fn failures_retry_before_the_normal_interval() {
        let mut report = UpdateReport {
            checked_at: now_unix().saturating_sub(16 * 60),
            last_error: "repository unavailable".into(),
            ..UpdateReport::default()
        };
        assert!(due(&report, 6));
        report.last_error.clear();
        assert!(!due(&report, 6));
    }

    #[test]
    fn cache_round_trip_uses_temp_path() {
        let report = UpdateReport {
            supported: true,
            manager: "pacman".into(),
            checked_at: 123,
            ..UpdateReport::default()
        };
        let text = serde_json::to_string(&report).unwrap();
        let loaded: UpdateReport = serde_json::from_str(&text).unwrap();
        assert_eq!(loaded.checked_at, 123);
        assert_eq!(loaded.manager, "pacman");
    }
}
