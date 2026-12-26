use std::fs;
use std::path::{Path, PathBuf};

use anyhow::{Context, Result};
use serde::{Deserialize, Serialize};
use toml_edit::{value, DocumentMut};

use crate::system::default_wallpaper_dir;

pub const THEMES: [&str; 5] = ["obsidian", "ruby", "purple", "cream", "titanium"];
pub const BAR_LAYOUTS: [&str; 6] = [
    "classic",
    "segmented",
    "islands",
    "pill",
    "notch",
    "minimal",
];
pub const BAR_POSITIONS: [&str; 2] = ["top", "bottom"];
pub const MODES: [&str; 4] = ["balanced", "visual", "minimal", "gaming"];

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(default)]
pub struct General {
    pub mode: String,
    pub theme: String,
    pub accent: String,
    pub wallpaper: String,
    pub terminal: String,
    pub file_manager: String,
    pub browser: String,
    pub editor: String,
    pub launcher_command: String,
    pub gaming_classes: Vec<String>,
    pub gaming_auto: bool,
}

impl Default for General {
    fn default() -> Self {
        Self {
            mode: "balanced".into(),
            theme: "obsidian".into(),
            accent: "#d7d7d7".into(),
            wallpaper: String::new(),
            terminal: "kitty".into(),
            file_manager: "thunar".into(),
            browser: "firefox".into(),
            editor: "kate".into(),
            launcher_command: "onyx-launcher".into(),
            gaming_classes: vec![
                "steam_app_.*".into(),
                "gamescope".into(),
                "^(cs2|dota2|hl2_linux)$".into(),
            ],
            gaming_auto: true,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(default)]
pub struct Shell {
    pub bar_layout: String,
    pub bar_position: String,
    pub bar_height: u16,
    pub bar_gap: u16,
    pub bar_auto_hide: bool,
    pub bar_modules: Vec<String>,
    pub bar_show_on_all_monitors: bool,
    pub ui_scale: f32,
    pub font_scale: f32,
    pub corner_radius: u16,
    pub animations: bool,
    pub animation_speed: f32,
    pub blur: bool,
    pub opacity: f32,
    pub notification_timeout: u16,
    pub notification_position: String,
    pub launcher_width: u16,
    pub launcher_max_results: u8,
    pub dashboard_enabled: bool,
    pub desktop_widgets: bool,
    pub settings_shortcut: String,
    pub island_enabled: bool,
    pub island_show_media: bool,
    pub island_show_profile: bool,
    pub island_width: u16,
    pub startup_apps: Vec<String>,
}

impl Default for Shell {
    fn default() -> Self {
        Self {
            bar_layout: "pill".into(),
            bar_position: "top".into(),
            bar_height: 38,
            bar_gap: 6,
            bar_auto_hide: false,
            bar_modules: vec![
                "launcher".into(),
                "workspaces".into(),
                "active-window".into(),
                "updates".into(),
                "dynamic-island".into(),
                "system".into(),
                "tray".into(),
                "notifications".into(),
                "network".into(),
                "audio".into(),
                "battery".into(),
                "clock".into(),
                "control-center".into(),
            ],
            bar_show_on_all_monitors: true,
            ui_scale: 1.0,
            font_scale: 1.0,
            corner_radius: 14,
            animations: true,
            animation_speed: 1.0,
            blur: true,
            opacity: 0.92,
            notification_timeout: 6,
            notification_position: "top-right".into(),
            launcher_width: 720,
            launcher_max_results: 8,
            dashboard_enabled: true,
            desktop_widgets: true,
            settings_shortcut: "SUPER+ALT+S".into(),
            island_enabled: true,
            island_show_media: true,
            island_show_profile: true,
            island_width: 252,
            startup_apps: Vec::new(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(default)]
pub struct Widgets {
    pub desktop_widgets: Vec<String>,
    pub dashboard_widgets: Vec<String>,
    pub layouts: serde_json::Value,
    pub active_layout: String,
    pub weather_latitude: f64,
    pub weather_longitude: f64,
    pub weather_location: String,
    pub cava_enabled: bool,
    pub cava_bars: u8,
}

impl Default for Widgets {
    fn default() -> Self {
        Self {
            desktop_widgets: vec![
                "clock".into(),
                "calendar".into(),
                "system".into(),
                "media".into(),
            ],
            dashboard_widgets: vec![
                "clock".into(),
                "calendar".into(),
                "weather".into(),
                "system".into(),
                "media".into(),
                "audio".into(),
                "network".into(),
                "battery".into(),
            ],
            layouts: serde_json::json!({
                "default": [
                    {"id":"clock","type":"clock","x":40,"y":40,"w":320,"h":180,"options":{}},
                    {"id":"calendar","type":"calendar","x":40,"y":240,"w":320,"h":320,"options":{}},
                    {"id":"system","type":"system","x":40,"y":580,"w":320,"h":190,"options":{}},
                    {"id":"media","type":"media","x":40,"y":790,"w":360,"h":170,"options":{}}
                ]
            }),
            active_layout: "default".into(),
            weather_latitude: 0.0,
            weather_longitude: 0.0,
            weather_location: String::new(),
            cava_enabled: true,
            cava_bars: 24,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(default)]
pub struct Theme {
    pub background: String,
    pub surface: String,
    pub surface_alt: String,
    pub border: String,
    pub accent: String,
    pub foreground: String,
    pub muted: String,
    pub danger: String,
    pub success: String,
    pub warning: String,
    pub font_display: String,
    pub font_body: String,
    pub font_mono: String,
    pub spacing: u16,
}

impl Default for Theme {
    fn default() -> Self {
        Self {
            background: "#000000".into(),
            surface: "#111111".into(),
            surface_alt: "#1a1a1a".into(),
            border: "#444444".into(),
            accent: "#cccccc".into(),
            foreground: "#ffffff".into(),
            muted: "#999999".into(),
            danger: "#e06c75".into(),
            success: "#98c379".into(),
            warning: "#e5c07b".into(),
            font_display: "JetBrainsMono Nerd Font".into(),
            font_body: "Noto Sans".into(),
            font_mono: "JetBrainsMono Nerd Font".into(),
            spacing: 8,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(default)]
pub struct Backend {
    pub sample_interval_ms: u64,
    pub socket: String,
    pub hyprland_events: bool,
    pub wallpaper_backend: String,
    pub wallpaper_schedule_minutes: u64,
    pub wallpaper_dir: String,
    pub update_check_enabled: bool,
    pub update_check_interval_hours: u64,
}

impl Default for Backend {
    fn default() -> Self {
        Self {
            sample_interval_ms: 1000,
            socket: String::new(),
            hyprland_events: true,
            wallpaper_backend: "auto".into(),
            wallpaper_schedule_minutes: 0,
            wallpaper_dir: String::new(),
            update_check_enabled: true,
            update_check_interval_hours: 6,
        }
    }
}

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(default)]
pub struct Settings {
    pub general: General,
    pub shell: Shell,
    pub widgets: Widgets,
    pub theme: Theme,
    pub backend: Backend,
}

impl Settings {
    pub fn load(dir: &Path) -> Self {
        let mut settings = Self {
            general: read_section(dir, "settings.toml").unwrap_or_default(),
            shell: read_section(dir, "shell.toml").unwrap_or_default(),
            widgets: read_section(dir, "widgets.toml").unwrap_or_default(),
            theme: read_section(dir, "theme.toml").unwrap_or_default(),
            backend: read_section(dir, "backend.toml").unwrap_or_default(),
        };
        if settings.general.accent.is_empty() || settings.general.accent == "#d7d7d7" {
            settings.general.accent = settings.theme.accent.clone();
        }
        settings.validate();
        settings
    }

    pub fn validate(&mut self) {
        if !MODES.contains(&self.general.mode.as_str()) {
            self.general.mode = "balanced".into();
        }
        if !THEMES.contains(&self.general.theme.as_str()) {
            self.general.theme = "obsidian".into();
        }
        if !BAR_LAYOUTS.contains(&self.shell.bar_layout.as_str()) {
            self.shell.bar_layout = "pill".into();
        }
        if !BAR_POSITIONS.contains(&self.shell.bar_position.as_str()) {
            self.shell.bar_position = "top".into();
        }
        self.shell.bar_height = self.shell.bar_height.clamp(28, 72);
        self.shell.bar_gap = self.shell.bar_gap.clamp(0, 18);
        self.shell.island_width = self.shell.island_width.clamp(180, 420);
        self.shell.ui_scale = self.shell.ui_scale.clamp(0.7, 1.5);
        self.shell.font_scale = self.shell.font_scale.clamp(0.7, 1.6);
        self.shell.corner_radius = self.shell.corner_radius.clamp(0, 32);
        self.shell.animation_speed = self.shell.animation_speed.clamp(0.25, 3.0);
        self.shell.opacity = self.shell.opacity.clamp(0.35, 1.0);
        self.shell.notification_timeout = self.shell.notification_timeout.clamp(1, 60);
        self.shell.launcher_width = self.shell.launcher_width.clamp(420, 1100);
        self.shell.launcher_max_results = self.shell.launcher_max_results.clamp(3, 24);
        self.widgets.cava_bars = self.widgets.cava_bars.clamp(8, 64);
        self.backend.sample_interval_ms = self.backend.sample_interval_ms.clamp(250, 10_000);
        self.backend.wallpaper_schedule_minutes =
            self.backend.wallpaper_schedule_minutes.min(24 * 60);
        self.backend.update_check_interval_hours =
            self.backend.update_check_interval_hours.clamp(1, 168);
        if self.general.gaming_classes.is_empty() {
            self.general.gaming_classes = General::default().gaming_classes;
        }
        if self.shell.bar_modules.is_empty() {
            self.shell.bar_modules = Shell::default().bar_modules;
        }
        for module in &mut self.shell.bar_modules {
            if !KNOWN_MODULES.contains(&module.as_str()) {
                *module = "clock".into();
            }
        }
    }

    pub fn is_performance(&self) -> bool {
        self.general.mode == "gaming"
    }

    pub fn sample_interval(&self) -> u64 {
        match self.general.mode.as_str() {
            "gaming" => self
                .backend
                .sample_interval_ms
                .saturating_mul(3)
                .clamp(1000, 10_000),
            "visual" => self.backend.sample_interval_ms.min(500),
            "minimal" => self
                .backend
                .sample_interval_ms
                .saturating_mul(2)
                .clamp(1000, 10_000),
            _ => self.backend.sample_interval_ms,
        }
    }
}

pub const KNOWN_MODULES: [&str; 19] = [
    "launcher",
    "workspaces",
    "active-window",
    "media",
    "dynamic-island",
    "system",
    "tray",
    "notifications",
    "network",
    "bluetooth",
    "audio",
    "battery",
    "clock",
    "control-center",
    "dashboard",
    "settings",
    "power",
    "spacer",
    "updates",
];

fn read_section<T: for<'de> Deserialize<'de> + Default>(dir: &Path, name: &str) -> Result<T> {
    let path = dir.join(name);
    if !path.exists() {
        return Ok(T::default());
    }
    let text = fs::read_to_string(&path).with_context(|| format!("reading {}", path.display()))?;
    let value: toml::Value =
        toml::from_str(&text).with_context(|| format!("parsing {}", path.display()))?;
    // Accept both a flat file (the format written by ensure_defaults) and a
    // legacy single-section file such as [general].
    let section = match name {
        "settings.toml" => "general",
        "shell.toml" => "shell",
        "widgets.toml" => "widgets",
        "theme.toml" => "theme",
        "backend.toml" => "backend",
        _ => "",
    };
    let value = if !section.is_empty() {
        value.get(section).cloned().unwrap_or(value)
    } else {
        value
    };
    T::deserialize(value).with_context(|| format!("validating {}", path.display()))
}

pub fn ensure_defaults(dir: &Path) -> Result<()> {
    fs::create_dir_all(dir)?;
    let defaults = Settings::default();
    write_if_missing(dir.join("settings.toml"), &defaults.general)?;
    write_if_missing(dir.join("shell.toml"), &defaults.shell)?;
    write_if_missing(dir.join("widgets.toml"), &defaults.widgets)?;
    write_if_missing(dir.join("theme.toml"), &defaults.theme)?;
    write_if_missing(dir.join("backend.toml"), &defaults.backend)?;
    if !dir.join("hypr-profile").exists() {
        fs::write(
            dir.join("hypr-profile"),
            format!("{}\n", defaults.general.mode),
        )?;
    }
    fs::create_dir_all(default_wallpaper_dir())?;
    fs::create_dir_all(dir.join("profiles"))?;
    Ok(())
}

fn write_if_missing<T: Serialize>(path: PathBuf, value: &T) -> Result<()> {
    if path.exists() {
        return Ok(());
    }
    let text = toml::to_string_pretty(value)?;
    fs::write(&path, text).with_context(|| format!("writing {}", path.display()))?;
    Ok(())
}

pub fn config_dir() -> PathBuf {
    if let Ok(dir) = std::env::var("ONYX_CONFIG_DIR") {
        return PathBuf::from(dir);
    }
    if let Ok(dir) = std::env::var("XDG_CONFIG_HOME") {
        return PathBuf::from(dir).join("onyx");
    }
    PathBuf::from(std::env::var("HOME").unwrap_or_else(|_| ".".into())).join(".config/onyx")
}

pub fn runtime_dir() -> PathBuf {
    if let Ok(dir) = std::env::var("XDG_RUNTIME_DIR") {
        return PathBuf::from(dir).join("onyx");
    }
    PathBuf::from(format!("/tmp/onyx-{}", current_uid()))
}

fn current_uid() -> u32 {
    fs::read_to_string("/proc/self/status")
        .ok()
        .and_then(|s| {
            s.lines()
                .find_map(|l| l.strip_prefix("Uid:"))
                .and_then(|v| v.split_whitespace().next()?.parse().ok())
        })
        .unwrap_or(1000)
}

pub fn socket_path(settings: &Settings) -> PathBuf {
    if !settings.backend.socket.is_empty() {
        return PathBuf::from(&settings.backend.socket);
    }
    runtime_dir().join("backend.sock")
}

pub fn update_toml_string(path: &Path, _section: &str, key: &str, value_str: &str) -> Result<()> {
    let mut doc = if path.exists() {
        fs::read_to_string(path)?.parse::<DocumentMut>()?
    } else {
        DocumentMut::new()
    };
    // Config files hold exactly one section at the top level. Accept a legacy
    // [section] table as well, but write flat keys so a partial update never
    // discards the rest of the file.
    if let Some(table) = doc.get_mut(_section).and_then(|item| item.as_table_mut()) {
        table[key] = value(value_str);
    } else {
        doc[key] = value(value_str);
    }
    fs::write(path, doc.to_string()).with_context(|| format!("writing {}", path.display()))?;
    Ok(())
}

pub fn update_toml_bool(path: &Path, section: &str, key: &str, value_bool: bool) -> Result<()> {
    let mut doc = if path.exists() {
        fs::read_to_string(path)?.parse::<DocumentMut>()?
    } else {
        DocumentMut::new()
    };
    if let Some(table) = doc.get_mut(section).and_then(|item| item.as_table_mut()) {
        table[key] = value(value_bool);
    } else {
        doc[key] = value(value_bool);
    }
    fs::write(path, doc.to_string()).with_context(|| format!("writing {}", path.display()))?;
    Ok(())
}

pub fn update_toml_integer(path: &Path, section: &str, key: &str, value_int: u64) -> Result<()> {
    let mut doc = if path.exists() {
        fs::read_to_string(path)?.parse::<DocumentMut>()?
    } else {
        DocumentMut::new()
    };
    if let Some(table) = doc.get_mut(section).and_then(|item| item.as_table_mut()) {
        table[key] = value(value_int as i64);
    } else {
        doc[key] = value(value_int as i64);
    }
    fs::write(path, doc.to_string()).with_context(|| format!("writing {}", path.display()))?;
    Ok(())
}

pub fn update_toml_float(path: &Path, section: &str, key: &str, value_str: &str) -> Result<()> {
    let parsed: f64 = value_str
        .parse()
        .context("invalid floating point setting")?;
    let mut doc = if path.exists() {
        fs::read_to_string(path)?.parse::<DocumentMut>()?
    } else {
        DocumentMut::new()
    };
    if let Some(table) = doc.get_mut(section).and_then(|item| item.as_table_mut()) {
        table[key] = value(parsed);
    } else {
        doc[key] = value(parsed);
    }
    fs::write(path, doc.to_string()).with_context(|| format!("writing {}", path.display()))?;
    Ok(())
}

pub fn set_profile(dir: &Path, mode: &str) -> Result<()> {
    if !MODES.contains(&mode) {
        anyhow::bail!("unknown mode: {mode}");
    }
    fs::create_dir_all(dir)?;
    update_toml_string(&dir.join("settings.toml"), "general", "mode", mode)?;
    fs::write(dir.join("hypr-profile"), format!("{mode}\n"))?;
    Ok(())
}

pub fn set_wallpaper(dir: &Path, path: &str) -> Result<()> {
    update_toml_string(&dir.join("settings.toml"), "general", "wallpaper", path)?;
    Ok(())
}

pub fn set_theme(dir: &Path, theme: &str, accent: &str) -> Result<()> {
    if !THEMES.contains(&theme) {
        anyhow::bail!("unknown theme: {theme}");
    }
    update_toml_string(&dir.join("settings.toml"), "general", "theme", theme)?;
    update_toml_string(&dir.join("settings.toml"), "general", "accent", accent)?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn defaults_are_valid() {
        let mut s = Settings::default();
        s.validate();
        assert!(THEMES.contains(&s.general.theme.as_str()));
        assert!(BAR_LAYOUTS.contains(&s.shell.bar_layout.as_str()));
        assert!(s.backend.sample_interval_ms >= 250);
    }

    #[test]
    fn invalid_values_are_clamped() {
        let mut s = Settings::default();
        s.shell.bar_height = 999;
        s.shell.opacity = 9.0;
        s.backend.sample_interval_ms = 1;
        s.general.mode = "nope".into();
        s.validate();
        assert_eq!(s.shell.bar_height, 72);
        assert_eq!(s.shell.opacity, 1.0);
        assert_eq!(s.backend.sample_interval_ms, 250);
        assert_eq!(s.general.mode, "balanced");
    }

    #[test]
    fn performance_mode_slows_sampling() {
        let mut s = Settings::default();
        s.backend.sample_interval_ms = 500;
        s.general.mode = "gaming".into();
        assert!(s.sample_interval() >= 1000);
    }

    #[test]
    fn profiles_set_background_sampling_as_documented() {
        let interval = |mode: &str, base: u64| {
            let mut s = Settings::default();
            s.backend.sample_interval_ms = base;
            s.general.mode = mode.into();
            s.sample_interval()
        };
        // Balanced and Full Visual behave as they did before `minimal` existed.
        assert_eq!(interval("balanced", 1000), 1000);
        assert_eq!(interval("visual", 1000), 500);
        assert_eq!(interval("visual", 200), 200);
        assert_eq!(interval("gaming", 1000), 3000);
        // Minimal samples half as often, within the same bounds as gaming.
        assert_eq!(interval("minimal", 1000), 2000);
        assert_eq!(interval("minimal", 3000), 6000);
        assert_eq!(interval("minimal", 200), 1000);
        assert_eq!(interval("minimal", 8000), 10_000);
    }

    #[test]
    fn minimal_is_an_accepted_and_persisted_mode() {
        let dir = std::env::temp_dir().join(format!("onyx-minimal-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        set_profile(&dir, "minimal").unwrap();
        assert_eq!(Settings::load(&dir).general.mode, "minimal");
        assert!(set_profile(&dir, "turbo").is_err());
        assert_eq!(Settings::load(&dir).general.mode, "minimal");
        let _ = fs::remove_dir_all(&dir);

        let mut s = Settings::default();
        s.general.mode = "minimal".into();
        s.validate();
        assert_eq!(s.general.mode, "minimal");
    }

    #[test]
    fn bottom_bar_position_is_valid() {
        let mut s = Settings::default();
        s.shell.bar_position = "bottom".into();
        s.validate();
        assert_eq!(s.shell.bar_position, "bottom");
        s.shell.bar_position = "left".into();
        s.validate();
        assert_eq!(s.shell.bar_position, "top");
    }

    #[test]
    fn theme_change_clears_custom_accent() {
        let dir = std::env::temp_dir().join(format!("onyx-theme-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        ensure_defaults(&dir).unwrap();
        set_theme(&dir, "ruby", "#123456").unwrap();
        let settings = Settings::load(&dir);
        assert_eq!(settings.general.accent, "#123456");
        set_theme(&dir, "obsidian", "").unwrap();
        let settings = Settings::load(&dir);
        assert_eq!(settings.general.accent, Theme::default().accent);
        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn float_update_writes_a_number() {
        let dir = std::env::temp_dir().join(format!("onyx-float-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        fs::create_dir_all(&dir).unwrap();
        fs::write(dir.join("widgets.toml"), "weather_latitude = 0.0\n").unwrap();
        update_toml_float(
            &dir.join("widgets.toml"),
            "widgets",
            "weather_latitude",
            "51.5",
        )
        .unwrap();
        let settings: Widgets = read_section(&dir, "widgets.toml").unwrap();
        assert!((settings.weather_latitude - 51.5).abs() < 0.001);
        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn toml_update_preserves_other_keys() {
        let dir = std::env::temp_dir().join(format!("onyx-test-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        fs::create_dir_all(&dir).unwrap();
        fs::write(
            dir.join("settings.toml"),
            "[general]\nmode = \"visual\"\n# keep me\nterminal = \"kitty\"\n",
        )
        .unwrap();
        update_toml_string(&dir.join("settings.toml"), "general", "mode", "gaming").unwrap();
        let text = fs::read_to_string(dir.join("settings.toml")).unwrap();
        assert!(text.contains("# keep me"));
        assert!(text.contains("mode = \"gaming\""));
        let _ = fs::remove_dir_all(&dir);
    }
}
