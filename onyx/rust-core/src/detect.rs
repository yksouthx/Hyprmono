//! Read-only detection of the parts of a machine that decide how Hyprmono is
//! installed: the login manager, existing Hyprland and Quickshell installs,
//! relevant services, existing user configuration and installed applications.
//!
//! Nothing here writes to disk or changes system state. The parsers are pure
//! functions over text and every filesystem lookup takes its root as an
//! argument, so the tests run against fixture trees instead of the host.
//!
//! Detection only reports. It never moves an application to a workspace and
//! never edits a login manager; those decisions belong to later patches and to
//! the user.

use std::collections::BTreeSet;
use std::fs;
use std::io::Read;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::time::{Duration, Instant};

use serde::Serialize;

/// Longest a detection helper may run (`Hyprland --version`, `systemctl ...`).
const HELPER_TIMEOUT: Duration = Duration::from_secs(2);

// ---------------------------------------------------------------------------
// Running helpers
// ---------------------------------------------------------------------------

fn find_in_path(command: &str) -> Option<PathBuf> {
    let paths = std::env::var_os("PATH")?;
    std::env::split_paths(&paths)
        .map(|dir| dir.join(command))
        .find(|candidate| candidate.is_file())
}

/// True when `name` is an absolute path to a file or a command on `PATH`.
/// This is the `TryExec` rule of the desktop-entry specification.
fn command_exists(name: &str) -> bool {
    if name.contains('/') {
        Path::new(name).is_file()
    } else {
        find_in_path(name).is_some()
    }
}

/// Run a program and return its standard output and standard error, or `None`
/// when it cannot start or does not finish within `limit`. The exit status is
/// ignored on purpose: `systemctl is-enabled` reports state through it.
fn capture(program: &Path, args: &[&str], limit: Duration) -> Option<(String, String)> {
    let mut child = Command::new(program)
        .args(args)
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .ok()?;
    let deadline = Instant::now() + limit;
    loop {
        match child.try_wait() {
            Ok(Some(_)) => break,
            Ok(None) if Instant::now() < deadline => std::thread::sleep(Duration::from_millis(10)),
            _ => {
                let _ = child.kill();
                let _ = child.wait();
                return None;
            }
        }
    }
    let read = |pipe: Option<&mut dyn Read>| -> String {
        let mut bytes = Vec::new();
        if let Some(pipe) = pipe {
            let _ = pipe.take(8192).read_to_end(&mut bytes);
        }
        String::from_utf8_lossy(&bytes).into_owned()
    };
    let stdout = read(child.stdout.as_mut().map(|p| p as &mut dyn Read));
    let stderr = read(child.stderr.as_mut().map(|p| p as &mut dyn Read));
    Some((stdout, stderr))
}

// ---------------------------------------------------------------------------
// Display manager
// ---------------------------------------------------------------------------

/// Login managers recognized by name: (id, executable).
const KNOWN_DISPLAY_MANAGERS: [(&str, &str); 8] = [
    ("sddm", "sddm"),
    ("gdm", "gdm"),
    ("lightdm", "lightdm"),
    ("greetd", "greetd"),
    ("ly", "ly"),
    ("lxdm", "lxdm"),
    ("slim", "slim"),
    ("xdm", "xdm"),
];

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct DisplayManager {
    /// The enabled login manager (`sddm`, `gdm`, `greetd`, ...), or `none`.
    pub active: String,
    /// The systemd unit behind `display-manager.service`; empty when unknown.
    pub unit: String,
    /// Known login managers whose executable is on `PATH`, sorted.
    pub installed: Vec<String>,
}

/// Reduce a unit name or executable path to a login manager id:
/// `sddm.service` and `/usr/bin/sddm` become `sddm`, Debian's `gdm3` becomes
/// `gdm`. Unrecognized names pass through unchanged so the report stays useful.
pub fn normalize_display_manager(name: &str) -> String {
    let name = name.trim().trim_end_matches(".service");
    let stem = name.rsplit('/').next().unwrap_or(name);
    match stem {
        "gdm3" => "gdm".to_string(),
        other => other.to_string(),
    }
}

/// The enabled login manager under `root`, and the unit that provides it.
///
/// systemd points `/etc/systemd/system/display-manager.service` at the unit of
/// the manager that `systemctl enable` last selected. Debian additionally
/// records its default in `/etc/X11/default-display-manager`, which is used
/// only when the systemd alias is absent.
pub fn active_display_manager(root: &Path) -> (String, String) {
    let alias = root.join("etc/systemd/system/display-manager.service");
    if let Some(unit) = fs::read_link(&alias)
        .ok()
        .and_then(|target| target.file_name().map(|n| n.to_string_lossy().into_owned()))
    {
        return (normalize_display_manager(&unit), unit);
    }
    if let Ok(text) = fs::read_to_string(root.join("etc/X11/default-display-manager")) {
        if let Some(line) = text.lines().map(str::trim).find(|line| !line.is_empty()) {
            return (normalize_display_manager(line), String::new());
        }
    }
    ("none".to_string(), String::new())
}

pub fn display_manager() -> DisplayManager {
    let (active, unit) = active_display_manager(Path::new("/"));
    let mut installed: Vec<String> = KNOWN_DISPLAY_MANAGERS
        .iter()
        .filter(|(_, executable)| command_exists(executable))
        .map(|(id, _)| (*id).to_string())
        .collect();
    installed.sort();
    DisplayManager {
        active,
        unit,
        installed,
    }
}

// ---------------------------------------------------------------------------
// Hyprland and Quickshell
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize)]
pub struct ToolInfo {
    pub installed: bool,
    pub path: String,
    /// Empty when the tool is missing or its output has no recognizable version.
    pub version: String,
}

/// First version-looking token of a tool's `--version` output.
///
/// A token counts when, after an optional leading `v`, it starts with a digit,
/// contains a dot and uses only characters found in version strings. Words
/// such as `Hyprland` or `built` never match; a bare date would, so the
/// version has to come before any date, as it does in the tools checked here.
pub fn parse_version(text: &str) -> String {
    let separators = |c: char| c.is_whitespace() || matches!(c, ',' | '(' | ')');
    for token in text.split(separators) {
        let token = token.trim_matches(|c: char| matches!(c, ';' | ':' | '\'' | '"'));
        let candidate = token.strip_prefix('v').unwrap_or(token);
        let starts_with_digit = candidate.chars().next().is_some_and(|c| c.is_ascii_digit());
        let plausible = candidate
            .chars()
            .all(|c| c.is_ascii_alphanumeric() || matches!(c, '.' | '-' | '+' | '_' | '~'));
        if starts_with_digit && candidate.contains('.') && plausible {
            return candidate.to_string();
        }
    }
    String::new()
}

pub fn tool_info(command: &str, version_args: &[&str]) -> ToolInfo {
    match find_in_path(command) {
        Some(path) => describe_tool(&path, version_args),
        None => ToolInfo::default(),
    }
}

fn describe_tool(path: &Path, version_args: &[&str]) -> ToolInfo {
    let version = capture(path, version_args, HELPER_TIMEOUT)
        .map(|(stdout, stderr)| {
            let from_stdout = parse_version(&stdout);
            if from_stdout.is_empty() {
                parse_version(&stderr)
            } else {
                from_stdout
            }
        })
        .unwrap_or_default();
    ToolInfo {
        installed: true,
        path: path.display().to_string(),
        version,
    }
}

// ---------------------------------------------------------------------------
// Existing user configuration
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct ExistingConfig {
    /// `lua`, `conf`, `both` or `none`, from `hypr/hyprland.{lua,conf}`.
    pub hypr: String,
    /// True when `onyx/settings.toml` exists, i.e. a previous install.
    pub onyx: bool,
    /// Quickshell configurations (directories containing `shell.qml`), sorted.
    pub quickshell_configs: Vec<String>,
}

pub fn existing_config(config_home: &Path) -> ExistingConfig {
    let lua = config_home.join("hypr/hyprland.lua").is_file();
    let conf = config_home.join("hypr/hyprland.conf").is_file();
    let hypr = match (lua, conf) {
        (true, true) => "both",
        (true, false) => "lua",
        (false, true) => "conf",
        (false, false) => "none",
    };
    let mut quickshell_configs: Vec<String> = fs::read_dir(config_home.join("quickshell"))
        .into_iter()
        .flatten()
        .filter_map(Result::ok)
        .filter(|entry| entry.path().join("shell.qml").is_file())
        .map(|entry| entry.file_name().to_string_lossy().into_owned())
        .collect();
    quickshell_configs.sort();
    ExistingConfig {
        hypr: hypr.to_string(),
        onyx: config_home.join("onyx/settings.toml").is_file(),
        quickshell_configs,
    }
}

// ---------------------------------------------------------------------------
// Services
// ---------------------------------------------------------------------------

const WATCHED_SERVICES: [&str; 4] = [
    "NetworkManager.service",
    "bluetooth.service",
    "power-profiles-daemon.service",
    "upower.service",
];

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct ServiceState {
    pub unit: String,
    /// `None` when systemd cannot say (static unit, unknown unit, no systemd).
    pub enabled: Option<bool>,
    pub active: Option<bool>,
}

/// Interpret the output of `systemctl is-enabled UNIT`.
pub fn parse_unit_enabled(output: &str) -> Option<bool> {
    match output.trim() {
        "enabled" | "enabled-runtime" => Some(true),
        "disabled" | "masked" | "masked-runtime" => Some(false),
        _ => None,
    }
}

/// Interpret the output of `systemctl is-active UNIT`.
pub fn parse_unit_active(output: &str) -> Option<bool> {
    match output.trim() {
        "active" | "activating" | "reloading" => Some(true),
        "inactive" | "failed" | "deactivating" => Some(false),
        _ => None,
    }
}

/// State of the services the desktop relies on. Empty when `systemctl` is not
/// installed (a non-systemd system); `None` fields when it is installed but
/// cannot answer, as in a container.
pub fn services() -> Vec<ServiceState> {
    let Some(systemctl) = find_in_path("systemctl") else {
        return Vec::new();
    };
    let ask = |verb: &str, unit: &str| {
        capture(&systemctl, &[verb, unit], HELPER_TIMEOUT)
            .map(|(stdout, _)| stdout)
            .unwrap_or_default()
    };
    WATCHED_SERVICES
        .iter()
        .map(|unit| ServiceState {
            unit: (*unit).to_string(),
            enabled: parse_unit_enabled(&ask("is-enabled", unit)),
            active: parse_unit_active(&ask("is-active", unit)),
        })
        .collect()
}

// ---------------------------------------------------------------------------
// Installed applications
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct AppEntry {
    /// Desktop file ID (`firefox`, `org.kde.kate`; subdirectories use `-`).
    pub id: String,
    pub name: String,
    /// The `Exec` line without field codes such as `%U`.
    pub exec: String,
    /// What the application is for: `browser`, `music_player`,
    /// `communication`, `code_editor`, `office`, `file_manager`,
    /// `calculator`, `monitor` or `terminal`. Never empty.
    pub roles: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
struct DesktopEntry {
    name: String,
    exec: String,
    try_exec: String,
    categories: Vec<String>,
}

fn split_list(value: &str) -> Vec<String> {
    value
        .split(';')
        .map(str::trim)
        .filter(|item| !item.is_empty())
        .map(str::to_string)
        .collect()
}

/// Drop `%f`, `%U` and the other field codes; they are placeholders for the
/// launcher, not part of the command.
fn strip_field_codes(exec: &str) -> String {
    exec.split_whitespace()
        .filter(|token| !(token.len() == 2 && token.starts_with('%') && *token != "%%"))
        .collect::<Vec<_>>()
        .join(" ")
}

/// Parse the `[Desktop Entry]` group. Returns `None` for entries that must not
/// be offered: wrong type, `NoDisplay`, `Hidden`, or no name or command.
/// Localized keys (`Name[pl]`) and `[Desktop Action ...]` groups are ignored.
fn parse_desktop_entry(text: &str) -> Option<DesktopEntry> {
    let mut in_main_group = false;
    let mut kind = String::new();
    let mut name = String::new();
    let mut exec = String::new();
    let mut try_exec = String::new();
    let mut categories = Vec::new();
    let (mut no_display, mut hidden) = (false, false);
    for line in text.lines() {
        let line = line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        if line.starts_with('[') {
            in_main_group = line == "[Desktop Entry]";
            continue;
        }
        if !in_main_group {
            continue;
        }
        let Some((key, value)) = line.split_once('=') else {
            continue;
        };
        let value = value.trim();
        match key.trim() {
            "Type" => kind = value.to_string(),
            "Name" => name = value.to_string(),
            "Exec" => exec = strip_field_codes(value),
            "TryExec" => try_exec = value.to_string(),
            "Categories" => categories = split_list(value),
            "NoDisplay" => no_display = value == "true",
            "Hidden" => hidden = value == "true",
            _ => {}
        }
    }
    if kind != "Application" || no_display || hidden || name.is_empty() || exec.is_empty() {
        return None;
    }
    Some(DesktopEntry {
        name,
        exec,
        try_exec,
        categories,
    })
}

/// Map desktop-entry categories to roles. Only the registered categories of
/// the freedesktop menu specification are used, never application names, so an
/// unknown program is classified like any other. The specification has no
/// "code editor" category: `IDE` and `TextEditor` both count.
fn classify(categories: &[String]) -> Vec<&'static str> {
    let has = |wanted: &str| categories.iter().any(|category| category == wanted);
    let mut roles = Vec::new();
    if has("WebBrowser") {
        roles.push("browser");
    }
    if has("Player") && (has("Audio") || has("Music")) {
        roles.push("music_player");
    }
    if [
        "InstantMessaging",
        "Chat",
        "IRCClient",
        "Email",
        "VideoConference",
        "Telephony",
    ]
    .iter()
    .any(|category| has(category))
    {
        roles.push("communication");
    }
    if has("IDE") || has("TextEditor") {
        roles.push("code_editor");
    }
    if has("Office") {
        roles.push("office");
    }
    if has("FileManager") {
        roles.push("file_manager");
    }
    if has("Calculator") {
        roles.push("calculator");
    }
    if has("Monitor") {
        roles.push("monitor");
    }
    if has("TerminalEmulator") {
        roles.push("terminal");
    }
    roles
}

fn collect_desktop_files(dir: &Path, depth: usize, out: &mut Vec<PathBuf>) {
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    let mut paths: Vec<PathBuf> = entries.filter_map(Result::ok).map(|e| e.path()).collect();
    paths.sort();
    for path in paths {
        if path.is_dir() {
            if depth < 3 {
                collect_desktop_files(&path, depth + 1, out);
            }
        } else if path.extension().is_some_and(|ext| ext == "desktop") {
            out.push(path);
        }
    }
}

/// Desktop file ID: the path below the applications directory with `/`
/// replaced by `-` and the `.desktop` suffix removed.
fn desktop_id(base: &Path, file: &Path) -> Option<String> {
    let relative = file.strip_prefix(base).ok()?;
    let joined = relative
        .components()
        .map(|part| part.as_os_str().to_string_lossy().into_owned())
        .collect::<Vec<_>>()
        .join("-");
    joined.strip_suffix(".desktop").map(str::to_string)
}

/// Applications with at least one role, found in `dirs` (highest priority
/// first). As the specification requires, the first directory that has a given
/// ID wins, so a user entry with `Hidden=true` hides the system one.
pub fn discover_applications(dirs: &[PathBuf]) -> Vec<AppEntry> {
    let mut seen = BTreeSet::new();
    let mut apps = Vec::new();
    for dir in dirs {
        let mut files = Vec::new();
        collect_desktop_files(dir, 0, &mut files);
        for file in files {
            let Some(id) = desktop_id(dir, &file) else {
                continue;
            };
            if !seen.insert(id.clone()) {
                continue;
            }
            let Ok(text) = fs::read_to_string(&file) else {
                continue;
            };
            let Some(entry) = parse_desktop_entry(&text) else {
                continue;
            };
            if !entry.try_exec.is_empty() && !command_exists(&entry.try_exec) {
                continue;
            }
            let roles = classify(&entry.categories);
            if roles.is_empty() {
                continue;
            }
            apps.push(AppEntry {
                id,
                name: entry.name,
                exec: entry.exec,
                roles: roles.into_iter().map(str::to_string).collect(),
            });
        }
    }
    apps.sort_by(|a, b| {
        a.name
            .to_lowercase()
            .cmp(&b.name.to_lowercase())
            .then_with(|| a.id.cmp(&b.id))
    });
    apps
}

/// `applications/` below `$XDG_DATA_HOME` and each of `$XDG_DATA_DIRS`, in
/// priority order, with the defaults of the XDG base directory specification.
pub fn application_dirs_from(
    data_home: Option<&str>,
    home: Option<&str>,
    data_dirs: Option<&str>,
) -> Vec<PathBuf> {
    let mut dirs = Vec::new();
    match (data_home.filter(|v| !v.is_empty()), home) {
        (Some(data_home), _) => dirs.push(PathBuf::from(data_home).join("applications")),
        (None, Some(home)) => dirs.push(PathBuf::from(home).join(".local/share/applications")),
        (None, None) => {}
    }
    let data_dirs = data_dirs
        .filter(|v| !v.is_empty())
        .unwrap_or("/usr/local/share:/usr/share");
    dirs.extend(
        data_dirs
            .split(':')
            .filter(|dir| !dir.is_empty())
            .map(|dir| PathBuf::from(dir).join("applications")),
    );
    dirs
}

pub fn application_dirs() -> Vec<PathBuf> {
    application_dirs_from(
        std::env::var("XDG_DATA_HOME").ok().as_deref(),
        std::env::var("HOME").ok().as_deref(),
        std::env::var("XDG_DATA_DIRS").ok().as_deref(),
    )
}

// ---------------------------------------------------------------------------
// Report
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Serialize)]
pub struct DesktopReport {
    pub display_manager: DisplayManager,
    pub hyprland: ToolInfo,
    pub quickshell: ToolInfo,
    pub config: ExistingConfig,
    pub services: Vec<ServiceState>,
}

pub fn desktop_report(config_home: &Path) -> DesktopReport {
    DesktopReport {
        display_manager: display_manager(),
        hyprland: tool_info("Hyprland", &["--version"]),
        quickshell: tool_info("qs", &["--version"]),
        config: existing_config(config_home),
        services: services(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::atomic::{AtomicUsize, Ordering};

    /// A scratch directory that is removed when dropped.
    struct Scratch(PathBuf);

    impl Scratch {
        fn new(label: &str) -> Self {
            static NEXT: AtomicUsize = AtomicUsize::new(0);
            let dir = std::env::temp_dir().join(format!(
                "onyx-detect-{label}-{}-{}",
                std::process::id(),
                NEXT.fetch_add(1, Ordering::Relaxed)
            ));
            let _ = fs::remove_dir_all(&dir);
            fs::create_dir_all(&dir).unwrap();
            Self(dir)
        }

        fn write(&self, relative: &str, text: &str) -> PathBuf {
            let path = self.0.join(relative);
            fs::create_dir_all(path.parent().unwrap()).unwrap();
            fs::write(&path, text).unwrap();
            path
        }
    }

    impl Drop for Scratch {
        fn drop(&mut self) {
            let _ = fs::remove_dir_all(&self.0);
        }
    }

    fn entry(body: &str) -> String {
        format!("[Desktop Entry]\nType=Application\n{body}\n")
    }

    #[test]
    fn display_manager_names_are_normalized() {
        assert_eq!(normalize_display_manager("sddm.service"), "sddm");
        assert_eq!(normalize_display_manager("/usr/bin/sddm\n"), "sddm");
        assert_eq!(normalize_display_manager("/usr/sbin/gdm3"), "gdm");
        assert_eq!(normalize_display_manager("greetd.service"), "greetd");
        assert_eq!(
            normalize_display_manager("cosmic-greeter"),
            "cosmic-greeter"
        );
    }

    #[test]
    fn display_manager_comes_from_the_systemd_alias() {
        let root = Scratch::new("dm-systemd");
        let dir = root.0.join("etc/systemd/system");
        fs::create_dir_all(&dir).unwrap();
        std::os::unix::fs::symlink(
            "/usr/lib/systemd/system/sddm.service",
            dir.join("display-manager.service"),
        )
        .unwrap();
        assert_eq!(
            active_display_manager(&root.0),
            ("sddm".to_string(), "sddm.service".to_string())
        );
    }

    #[test]
    fn display_manager_falls_back_to_the_debian_default() {
        let root = Scratch::new("dm-debian");
        root.write("etc/X11/default-display-manager", "\n/usr/sbin/gdm3\n");
        assert_eq!(
            active_display_manager(&root.0),
            ("gdm".to_string(), String::new())
        );
    }

    #[test]
    fn no_display_manager_is_reported_as_none() {
        let root = Scratch::new("dm-none");
        assert_eq!(
            active_display_manager(&root.0),
            ("none".to_string(), String::new())
        );
    }

    #[test]
    fn versions_are_read_from_real_tool_output() {
        assert_eq!(
            parse_version("Hyprland 0.54.0 built from branch main at commit 1a2b3c4 (2026-11-01)."),
            "0.54.0"
        );
        assert_eq!(
            parse_version("quickshell 0.2.1, revision 4f8a9c, distributed by: Arch Linux"),
            "0.2.1"
        );
        assert_eq!(parse_version("tool version v1.2.3-rc1"), "1.2.3-rc1");
        assert_eq!(parse_version("no version here, built from branch main"), "");
        assert_eq!(parse_version(""), "");
    }

    #[test]
    fn unit_states_are_interpreted() {
        assert_eq!(parse_unit_enabled("enabled\n"), Some(true));
        assert_eq!(parse_unit_enabled("masked\n"), Some(false));
        assert_eq!(parse_unit_enabled("static\n"), None);
        assert_eq!(parse_unit_enabled(""), None);
        assert_eq!(parse_unit_active("active\n"), Some(true));
        assert_eq!(parse_unit_active("failed\n"), Some(false));
        assert_eq!(parse_unit_active("unknown\n"), None);
    }

    #[test]
    fn a_missing_tool_is_not_installed() {
        assert_eq!(
            tool_info("onyx-definitely-not-a-command", &["--version"]),
            ToolInfo::default()
        );
    }

    fn script(dir: &Scratch, name: &str, body: &str) -> PathBuf {
        use std::os::unix::fs::PermissionsExt;
        let path = dir.write(name, &format!("#!/bin/sh\n{body}\n"));
        fs::set_permissions(&path, fs::Permissions::from_mode(0o755)).unwrap();
        path
    }

    #[test]
    fn a_tool_reports_its_path_and_version() {
        let bin = Scratch::new("tool");
        let hypr = script(
            &bin,
            "Hyprland",
            "echo 'Hyprland 0.54.0 built from branch main at commit 1a2b3c4 (2026-11-01).'",
        );
        let info = describe_tool(&hypr, &["--version"]);
        assert!(info.installed);
        assert_eq!(info.version, "0.54.0");
        assert_eq!(info.path, hypr.display().to_string());
    }

    #[test]
    fn a_version_printed_to_stderr_is_found() {
        let bin = Scratch::new("tool-stderr");
        let qs = script(&bin, "qs", "echo 'quickshell 0.2.1, revision abc' >&2");
        assert_eq!(describe_tool(&qs, &["--version"]).version, "0.2.1");
    }

    #[test]
    fn a_tool_without_a_version_is_still_installed() {
        let bin = Scratch::new("tool-silent");
        let tool = script(&bin, "odd", "echo 'built from git'");
        let info = describe_tool(&tool, &["--version"]);
        assert!(info.installed);
        assert_eq!(info.version, "");
    }

    #[test]
    fn a_hanging_helper_is_killed_at_the_deadline() {
        let started = Instant::now();
        let result = capture(Path::new("/bin/sleep"), &["5"], Duration::from_millis(150));
        assert!(result.is_none());
        assert!(started.elapsed() < Duration::from_secs(3));
    }

    #[test]
    fn existing_config_is_detected() {
        let home = Scratch::new("config");
        assert_eq!(
            existing_config(&home.0),
            ExistingConfig {
                hypr: "none".into(),
                onyx: false,
                quickshell_configs: Vec::new()
            }
        );
        home.write("hypr/hyprland.lua", "");
        home.write("hypr/hyprland.conf", "");
        home.write("onyx/settings.toml", "mode = \"balanced\"\n");
        home.write("quickshell/onyx/shell.qml", "");
        home.write("quickshell/caelestia/shell.qml", "");
        home.write("quickshell/notes/readme.txt", "");
        let found = existing_config(&home.0);
        assert_eq!(found.hypr, "both");
        assert!(found.onyx);
        assert_eq!(found.quickshell_configs, ["caelestia", "onyx"]);
    }

    #[test]
    fn desktop_entries_are_parsed() {
        let parsed = parse_desktop_entry(
            "# comment\n[Desktop Entry]\nType=Application\nName=Firefox\nName[pl]=Przeglądarka\n\
             Exec=firefox %u\nCategories=Network;WebBrowser;\n\n\
             [Desktop Action new-window]\nName=New Window\nExec=firefox --new-window\n",
        )
        .unwrap();
        assert_eq!(parsed.name, "Firefox");
        assert_eq!(parsed.exec, "firefox");
        assert_eq!(parsed.categories, ["Network", "WebBrowser"]);
    }

    #[test]
    fn entries_that_must_not_be_offered_are_rejected() {
        let base = "Name=X\nExec=x\n";
        assert!(parse_desktop_entry(&entry(base)).is_some());
        assert!(parse_desktop_entry(&entry(&format!("{base}NoDisplay=true"))).is_none());
        assert!(parse_desktop_entry(&entry(&format!("{base}Hidden=true"))).is_none());
        assert!(parse_desktop_entry(&entry("Exec=x")).is_none());
        assert!(parse_desktop_entry(&entry("Name=X")).is_none());
        assert!(parse_desktop_entry("[Desktop Entry]\nType=Link\nName=X\nExec=x\n").is_none());
        assert!(parse_desktop_entry("Name=X\nExec=x\n").is_none());
    }

    #[test]
    fn field_codes_are_removed_from_exec() {
        assert_eq!(
            strip_field_codes("code --no-sandbox %F"),
            "code --no-sandbox"
        );
        assert_eq!(
            strip_field_codes("sh -c 'echo 100%%'"),
            "sh -c 'echo 100%%'"
        );
        assert_eq!(strip_field_codes("app %% %u"), "app %%");
    }

    fn roles_of(categories: &str) -> Vec<&'static str> {
        classify(&split_list(categories))
    }

    #[test]
    fn roles_follow_registered_categories() {
        assert_eq!(roles_of("Network;WebBrowser;"), ["browser"]);
        assert_eq!(roles_of("Audio;Music;Player;AudioVideo;"), ["music_player"]);
        assert_eq!(roles_of("Network;InstantMessaging;"), ["communication"]);
        assert_eq!(roles_of("Network;VideoConference;"), ["communication"]);
        assert_eq!(
            roles_of("Utility;TextEditor;Development;IDE;"),
            ["code_editor"]
        );
        assert_eq!(roles_of("Utility;TextEditor;"), ["code_editor"]);
        assert_eq!(roles_of("Office;WordProcessor;"), ["office"]);
        assert_eq!(
            roles_of("System;Utility;Core;FileManager;"),
            ["file_manager"]
        );
        assert_eq!(roles_of("GNOME;GTK;Utility;Calculator;"), ["calculator"]);
        assert_eq!(roles_of("System;Monitor;ConsoleOnly;"), ["monitor"]);
        assert_eq!(roles_of("System;TerminalEmulator;"), ["terminal"]);
        assert_eq!(
            roles_of("Network;Email;Office;"),
            ["communication", "office"]
        );
    }

    #[test]
    fn unrelated_categories_get_no_role() {
        // A video player is not a music player, and a generic utility is nothing.
        assert!(roles_of("AudioVideo;Player;Recorder;").is_empty());
        assert!(roles_of("Utility;").is_empty());
        assert!(roles_of("").is_empty());
    }

    #[test]
    fn applications_are_discovered_with_xdg_precedence() {
        let user = Scratch::new("apps-user");
        let system = Scratch::new("apps-system");
        system.write(
            "firefox.desktop",
            &entry("Name=Firefox\nExec=firefox %u\nCategories=Network;WebBrowser;"),
        );
        system.write(
            "kde/org.kde.kate.desktop",
            &entry("Name=Kate\nExec=kate %U\nCategories=Utility;TextEditor;"),
        );
        system.write(
            "spotify.desktop",
            &entry("Name=Spotify\nExec=spotify\nCategories=Audio;Music;Player;AudioVideo;"),
        );
        system.write(
            "thunar.desktop",
            &entry("Name=Thunar\nExec=thunar\nCategories=System;FileManager;"),
        );
        // The user hides the system Thunar entry with the same ID.
        user.write(
            "thunar.desktop",
            &entry("Name=Thunar\nExec=thunar\nHidden=true"),
        );
        // Removed program: TryExec points at nothing.
        system.write(
            "ghost.desktop",
            &entry("Name=Ghost\nExec=ghost\nTryExec=/nonexistent/ghost\nCategories=WebBrowser;"),
        );
        // No role: not reported.
        system.write(
            "about.desktop",
            &entry("Name=About\nExec=about\nCategories=Utility;"),
        );
        system.write("notes.txt", "not a desktop file");
        let apps = discover_applications(&[user.0.clone(), system.0.clone()]);
        let summary: Vec<(&str, &str, Vec<&str>)> = apps
            .iter()
            .map(|app| {
                (
                    app.id.as_str(),
                    app.name.as_str(),
                    app.roles.iter().map(String::as_str).collect(),
                )
            })
            .collect();
        assert_eq!(
            summary,
            [
                ("firefox", "Firefox", vec!["browser"]),
                ("kde-org.kde.kate", "Kate", vec!["code_editor"]),
                ("spotify", "Spotify", vec!["music_player"]),
            ]
        );
        assert_eq!(apps[0].exec, "firefox");
    }

    #[test]
    fn application_dirs_follow_the_xdg_defaults() {
        assert_eq!(
            application_dirs_from(None, Some("/home/u"), None),
            [
                PathBuf::from("/home/u/.local/share/applications"),
                PathBuf::from("/usr/local/share/applications"),
                PathBuf::from("/usr/share/applications"),
            ]
        );
        assert_eq!(
            application_dirs_from(Some("/data"), Some("/home/u"), Some("/a::/b")),
            [
                PathBuf::from("/data/applications"),
                PathBuf::from("/a/applications"),
                PathBuf::from("/b/applications"),
            ]
        );
        assert_eq!(
            application_dirs_from(Some(""), None, Some("")),
            [
                PathBuf::from("/usr/local/share/applications"),
                PathBuf::from("/usr/share/applications"),
            ]
        );
    }
}
