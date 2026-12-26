use std::collections::BTreeSet;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

use serde::Serialize;

use crate::config;
use crate::detect::{self, AppEntry, DesktopReport};
use crate::profile::{self, ProfileAdvice};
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
    /// Login manager, existing Hyprland/Quickshell installs, services and
    /// existing user configuration.
    pub desktop: DesktopReport,
    /// Installed applications that have a role (browser, music player, ...).
    pub applications: Vec<AppEntry>,
    pub profile: ProfileAdvice,
}

/// The package manifest shared with the installer. It is compiled in so that an
/// installed `onyx-core` can report on dependencies without the repository.
const PACKAGE_MANIFEST: &str = include_str!("../../config/packages.tsv");

/// One line of `onyx/config/packages.tsv`.
#[derive(Debug, Clone, PartialEq, Eq)]
struct DependencySpec {
    package: String,
    command: String,
    required: bool,
    // Validated by the parser and read by the installer's shell reader, not by
    // the inspect report itself.
    #[allow(dead_code)]
    install: InstallMode,
    purpose: String,
}

/// How the installer treats a package. Not part of the inspect report.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[allow(dead_code)]
enum InstallMode {
    Default,
    Optional,
    Aur,
}

/// Parse the manifest. Blank lines and `#` comments are skipped; a malformed
/// line is an error naming the line, so a bad edit fails the unit test below
/// instead of silently dropping a package.
fn parse_manifest(text: &str) -> Result<Vec<DependencySpec>, String> {
    let mut specs: Vec<DependencySpec> = Vec::new();
    for (index, line) in text.lines().enumerate() {
        let line = line.trim_end();
        if line.trim().is_empty() || line.starts_with('#') {
            continue;
        }
        let number = index + 1;
        let fields: Vec<&str> = line.split('\t').collect();
        let [package, command, required, install, purpose] = fields[..] else {
            return Err(format!("line {number}: expected 5 tab-separated fields"));
        };
        if package.is_empty() {
            return Err(format!("line {number}: empty package name"));
        }
        if specs.iter().any(|spec| spec.package == package) {
            return Err(format!("line {number}: duplicate package {package}"));
        }
        let required = match required {
            "yes" => true,
            "no" => false,
            other => {
                return Err(format!(
                    "line {number}: required must be yes or no, got {other:?}"
                ))
            }
        };
        let install = match install {
            "default" => InstallMode::Default,
            "optional" => InstallMode::Optional,
            "aur" => InstallMode::Aur,
            other => {
                return Err(format!(
                    "line {number}: install must be default, optional or aur, got {other:?}"
                ))
            }
        };
        specs.push(DependencySpec {
            package: package.into(),
            command: command.into(),
            required,
            install,
            purpose: purpose.into(),
        });
    }
    Ok(specs)
}

fn dependencies() -> Vec<DependencySpec> {
    // The manifest is embedded and covered by `manifest_is_well_formed`, so a
    // parse failure here cannot happen in a tested build.
    parse_manifest(PACKAGE_MANIFEST).unwrap_or_default()
}

/// `$XDG_CONFIG_HOME`, or `~/.config`.
pub fn default_config_home() -> PathBuf {
    match std::env::var_os("XDG_CONFIG_HOME").filter(|value| !value.is_empty()) {
        Some(dir) => PathBuf::from(dir),
        None => {
            PathBuf::from(std::env::var_os("HOME").unwrap_or_else(|| ".".into())).join(".config")
        }
    }
}

pub fn inspect() -> InspectReport {
    inspect_at(&default_config_home(), &config::config_dir())
}

/// Inspect the machine. `config_home` is where existing Hyprland and
/// Quickshell configuration is looked for; `config_dir` is the ONYX
/// configuration directory whose `settings.toml` gives the current profile.
pub fn inspect_at(config_home: &Path, config_dir: &Path) -> InspectReport {
    let system = system_report();
    let advice = profile_advice(&system, config_dir);
    InspectReport {
        system,
        dependencies: dependency_report(),
        desktop: detect::desktop_report(config_home),
        applications: detect::discover_applications(&detect::application_dirs()),
        profile: advice,
    }
}

fn profile_advice(system: &SystemReport, config_dir: &Path) -> ProfileAdvice {
    let recommendation = profile::recommend(system.memory.total_mib, system.cpu.logical_cores);
    let current = if config_dir.join("settings.toml").is_file() {
        config::Settings::load(config_dir).general.mode
    } else {
        String::new()
    };
    ProfileAdvice {
        current,
        recommended: recommendation.profile,
        reason: recommendation.reason,
        available: profile::profiles(),
    }
}

/// One `key=value` line per fact an installer script needs to decide on.
///
/// This is the stable interface for shell scripts, which cannot be expected to
/// parse JSON: keys are fixed, every value is a single line, and the order does
/// not matter. Scripts must read it line by line and never `eval` it.
pub fn shell_summary(report: &InspectReport) -> String {
    let flat = |value: &str| value.replace(['\n', '\r'], " ");
    let yes_no = |value: bool| if value { "yes" } else { "no" };
    let lines = [
        ("distro", flat(&report.system.distro.id)),
        (
            "memory_total_mib",
            report.system.memory.total_mib.to_string(),
        ),
        ("logical_cores", report.system.cpu.logical_cores.to_string()),
        ("wayland", yes_no(report.system.display.wayland).into()),
        (
            "display_manager",
            flat(&report.desktop.display_manager.active),
        ),
        (
            "display_manager_installed",
            flat(&report.desktop.display_manager.installed.join(",")),
        ),
        (
            "hyprland_installed",
            yes_no(report.desktop.hyprland.installed).into(),
        ),
        ("hyprland_version", flat(&report.desktop.hyprland.version)),
        (
            "quickshell_installed",
            yes_no(report.desktop.quickshell.installed).into(),
        ),
        (
            "quickshell_version",
            flat(&report.desktop.quickshell.version),
        ),
        ("existing_hypr_config", flat(&report.desktop.config.hypr)),
        (
            "existing_onyx_config",
            yes_no(report.desktop.config.onyx).into(),
        ),
        ("current_profile", flat(&report.profile.current)),
        ("recommended_profile", flat(&report.profile.recommended)),
        ("recommended_reason", flat(&report.profile.reason)),
        ("applications_found", report.applications.len().to_string()),
    ];
    let mut summary = String::new();
    for (key, value) in lines {
        summary.push_str(key);
        summary.push('=');
        summary.push_str(&value);
        summary.push('\n');
    }
    summary
}

/// Names of the optional packages in the shared package manifest.
#[cfg(test)]
pub(crate) fn manifest_optional_packages() -> Vec<String> {
    dependencies()
        .into_iter()
        .filter(|spec| spec.install == InstallMode::Optional)
        .map(|spec| spec.package)
        .collect()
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
    let specs = dependencies();
    let mut packages = Vec::with_capacity(specs.len());
    let mut missing_required = Vec::new();
    let mut missing_optional = Vec::new();
    for spec in specs {
        let installed = installed_packages.contains(spec.package.as_str())
            || (!spec.command.is_empty()
                && (which(&spec.command) || (spec.command == "python3" && which("python"))));
        if !installed {
            if spec.required {
                missing_required.push(spec.package.clone());
            } else {
                missing_optional.push(spec.package.clone());
            }
        }
        packages.push(Dependency {
            package: spec.package,
            command: spec.command,
            required: spec.required,
            installed,
            purpose: spec.purpose,
        });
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
    fn manifest_is_well_formed() {
        let specs = parse_manifest(PACKAGE_MANIFEST).expect("packages.tsv must parse");
        assert!(
            specs.len() >= 40,
            "manifest looks truncated: {} rows",
            specs.len()
        );
        let quickshell = specs
            .iter()
            .find(|spec| spec.package == "quickshell-git")
            .expect("quickshell-git must be listed");
        assert!(quickshell.required);
        assert_eq!(quickshell.install, InstallMode::Aur);
        assert_eq!(quickshell.command, "qs");
        // The installer has always installed these; inspect used to be unaware
        // of them. They must stay in the shared manifest.
        for package in ["pacman-contrib", "xdg-utils"] {
            let spec = specs.iter().find(|spec| spec.package == package).unwrap();
            assert_eq!(spec.install, InstallMode::Default);
        }
        assert!(specs
            .iter()
            .filter(|spec| spec.install == InstallMode::Optional)
            .all(|spec| !spec.required));
    }

    #[test]
    fn manifest_parser_rejects_bad_lines() {
        let good = "pkg\tcmd\tyes\tdefault\tPurpose";
        assert_eq!(parse_manifest(good).unwrap().len(), 1);
        assert_eq!(parse_manifest("# comment\n\n").unwrap().len(), 0);
        for (bad, needle) in [
            ("pkg\tcmd\tyes\tdefault", "5 tab-separated"),
            ("pkg\tcmd\tmaybe\tdefault\tx", "yes or no"),
            ("pkg\tcmd\tyes\tnow\tx", "default, optional or aur"),
            ("\tcmd\tyes\tdefault\tx", "empty package"),
            (
                "p\tc\tyes\tdefault\tx\np\tc\tno\toptional\tx",
                "duplicate package p",
            ),
        ] {
            let error = parse_manifest(bad).unwrap_err();
            assert!(error.contains(needle), "{bad:?} gave {error:?}");
        }
    }

    #[test]
    fn dependency_report_covers_the_whole_manifest() {
        let report = dependency_report();
        assert_eq!(report.packages.len(), dependencies().len());
        assert!(report
            .packages
            .iter()
            .any(|item| item.package == "quickshell-git"));
    }

    #[test]
    fn report_has_system_and_dependency_fields() {
        let report = inspect();
        assert!(!report.system.kernel.is_empty());
        assert!(report.system.cpu.logical_cores >= 1);
        assert!(!report.dependencies.packages.is_empty());
    }
}
