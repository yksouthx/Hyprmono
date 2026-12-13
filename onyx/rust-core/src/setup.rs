use std::fs;
use std::path::Path;

use anyhow::{Context, Result};
use serde_json::{Map, Value};

use crate::config::{self, Settings, BAR_LAYOUTS, MODES, THEMES};

#[derive(Debug, Clone, Default)]
pub struct SetupOptions {
    pub theme: Option<String>,
    pub accent: Option<String>,
    pub wallpaper: Option<String>,
    pub mode: Option<String>,
    pub bar_layout: Option<String>,
    pub bar_position: Option<String>,
    pub bar_modules: Option<Vec<String>>,
    pub animations: Option<bool>,
    pub blur: Option<bool>,
    pub cava_enabled: Option<bool>,
    pub first_run: Option<bool>,
}

pub fn apply(dir: &Path, options: &SetupOptions) -> Result<()> {
    config::ensure_defaults(dir)?;
    if let Some(theme) = &options.theme {
        anyhow::ensure!(THEMES.contains(&theme.as_str()), "unknown theme: {theme}");
    }
    if let Some(mode) = &options.mode {
        anyhow::ensure!(MODES.contains(&mode.as_str()), "unknown mode: {mode}");
    }
    if let Some(layout) = &options.bar_layout {
        anyhow::ensure!(
            BAR_LAYOUTS.contains(&layout.as_str()),
            "unknown bar layout: {layout}"
        );
    }
    if let Some(position) = &options.bar_position {
        anyhow::ensure!(
            position == "top" || position == "bottom",
            "unknown bar position: {position}"
        );
    }

    let shell_path = dir.join("shell.json");
    let mut shell = if shell_path.exists() {
        let text = fs::read_to_string(&shell_path)?;
        serde_json::from_str::<Map<String, Value>>(&text).context("parsing shell.json")?
    } else {
        Map::new()
    };
    if let Some(value) = &options.theme {
        shell.insert("theme".into(), Value::String(value.clone()));
    }
    if let Some(value) = &options.accent {
        shell.insert("accent".into(), Value::String(value.clone()));
    }
    if let Some(value) = &options.wallpaper {
        shell.insert("wallpaperPath".into(), Value::String(value.clone()));
    }
    if let Some(value) = &options.mode {
        shell.insert("mode".into(), Value::String(value.clone()));
    }
    if let Some(value) = &options.bar_layout {
        shell.insert("barLayout".into(), Value::String(value.clone()));
    }
    if let Some(value) = &options.bar_position {
        shell.insert("barPosition".into(), Value::String(value.clone()));
    }
    if let Some(value) = &options.bar_modules {
        shell.insert(
            "barModules".into(),
            Value::Array(value.iter().cloned().map(Value::String).collect()),
        );
    }
    if let Some(value) = options.animations {
        shell.insert("animations".into(), Value::Bool(value));
    }
    if let Some(value) = options.blur {
        shell.insert("blur".into(), Value::Bool(value));
    }
    if let Some(value) = options.cava_enabled {
        shell.insert("cavaEnabled".into(), Value::Bool(value));
    }
    if let Some(value) = options.first_run {
        shell.insert("firstRun".into(), Value::Bool(value));
    }
    let text = serde_json::to_string_pretty(&Value::Object(shell))?;
    fs::write(&shell_path, format!("{text}\n"))
        .with_context(|| format!("writing {}", shell_path.display()))?;

    if let Some(value) = &options.theme {
        config::update_toml_string(&dir.join("settings.toml"), "general", "theme", value)?;
    }
    if let Some(value) = &options.accent {
        config::update_toml_string(&dir.join("settings.toml"), "general", "accent", value)?;
    }
    if let Some(value) = &options.wallpaper {
        config::set_wallpaper(dir, value)?;
    }
    if let Some(value) = &options.mode {
        config::set_profile(dir, value)?;
    }
    if let Some(value) = &options.bar_layout {
        config::update_toml_string(&dir.join("shell.toml"), "shell", "bar_layout", value)?;
    }
    if let Some(value) = &options.bar_position {
        config::update_toml_string(&dir.join("shell.toml"), "shell", "bar_position", value)?;
    }
    if let Some(value) = options.cava_enabled {
        config::update_toml_bool(&dir.join("widgets.toml"), "widgets", "cava_enabled", value)?;
    }
    let settings = Settings::load(dir);
    let mut validated = settings;
    validated.validate();
    Ok(())
}
