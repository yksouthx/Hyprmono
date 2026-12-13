use std::path::{Path, PathBuf};

use anyhow::{Context, Result};
use tokio::process::Command;

use crate::config::{set_wallpaper as persist_wallpaper, Settings};

const IMAGE_EXTENSIONS: [&str; 8] = ["jpg", "jpeg", "png", "webp", "bmp", "gif", "mp4", "webm"];

pub fn list_wallpapers(dir: &Path) -> Vec<String> {
    let mut out = Vec::new();
    collect(dir, &mut out, 0);
    out.sort();
    out
}

fn collect(dir: &Path, out: &mut Vec<String>, depth: u8) {
    if depth > 3 {
        return;
    }
    let Ok(entries) = std::fs::read_dir(dir) else {
        return;
    };
    for entry in entries.filter_map(|e| e.ok()) {
        let path = entry.path();
        if path.is_dir() {
            collect(&path, out, depth + 1);
        } else if path
            .extension()
            .and_then(|e| e.to_str())
            .is_some_and(|e| IMAGE_EXTENSIONS.contains(&e.to_ascii_lowercase().as_str()))
        {
            out.push(path.to_string_lossy().to_string());
        }
    }
}

pub fn default_dir(settings: &Settings) -> PathBuf {
    if !settings.backend.wallpaper_dir.is_empty() {
        return PathBuf::from(&settings.backend.wallpaper_dir);
    }
    crate::system::default_wallpaper_dir()
}

pub async fn set_wallpaper(
    settings: &mut Settings,
    config_dir: &Path,
    path: &Path,
    monitor: Option<&str>,
) -> Result<String> {
    if !path.exists() {
        anyhow::bail!("wallpaper does not exist: {}", path.display());
    }
    let path_str = path.to_string_lossy().to_string();
    let backend = settings.backend.wallpaper_backend.as_str();
    let mut attempts = Vec::new();

    if backend == "auto" || backend == "hyprpaper" {
        if command_ok("hyprctl", &["hyprpaper", "listactive"]).await {
            let _ = run("hyprctl", &["hyprpaper", "unload", "all"]).await;
            let _ = run("hyprctl", &["hyprpaper", "preload", &path_str]).await;
            let target = format!("{},{}", monitor.unwrap_or(""), path_str);
            match run("hyprctl", &["hyprpaper", "wallpaper", &target]).await {
                Ok(_) => {
                    persist_wallpaper(config_dir, &path_str)?;
                    settings.general.wallpaper = path_str.clone();
                    generate_theme(settings, &path_str).await;
                    return Ok("hyprpaper".into());
                }
                Err(e) => attempts.push(format!("hyprpaper: {e}")),
            }
        } else {
            attempts.push("hyprpaper: not running".into());
        }
    }

    if backend == "auto" || backend == "swww" {
        if command_ok("swww", &["query"]).await {
            let mut args = vec!["img"];
            if let Some(monitor) = monitor {
                args.push("--outputs");
                args.push(monitor);
            }
            args.push(path_str.as_str());
            match run("swww", &args).await {
                Ok(_) => {
                    persist_wallpaper(config_dir, &path_str)?;
                    settings.general.wallpaper = path_str.clone();
                    generate_theme(settings, &path_str).await;
                    return Ok("swww".into());
                }
                Err(e) => attempts.push(format!("swww: {e}")),
            }
        } else {
            attempts.push("swww: daemon not running".into());
        }
    }

    if backend == "auto" || backend == "awww" {
        if command_ok("awww", &["query"]).await {
            match run("awww", &["img", &path_str]).await {
                Ok(_) => {
                    persist_wallpaper(config_dir, &path_str)?;
                    settings.general.wallpaper = path_str.clone();
                    generate_theme(settings, &path_str).await;
                    return Ok("awww".into());
                }
                Err(e) => attempts.push(format!("awww: {e}")),
            }
        } else {
            attempts.push("awww: daemon not running".into());
        }
    }

    anyhow::bail!(
        "no usable wallpaper backend ({}). Start hyprpaper, swww, or awww first.",
        attempts.join("; ")
    )
}

async fn generate_theme(_settings: &Settings, path: &str) {
    if !command_ok("matugen", &["--version"]).await {
        return;
    }
    let _ = run(
        "matugen",
        &[
            "image",
            path,
            "--mode",
            "dark",
            "--type",
            "scheme-tonal-spot",
            "--quiet",
        ],
    )
    .await;
}

async fn command_ok(command: &str, args: &[&str]) -> bool {
    run(command, args).await.is_ok()
}

async fn run(command: &str, args: &[&str]) -> Result<String> {
    let output = tokio::time::timeout(
        std::time::Duration::from_secs(12),
        Command::new(command).args(args).kill_on_drop(true).output(),
    )
    .await
    .with_context(|| format!("timed out running {command}"))?
    .with_context(|| format!("running {command}"))?;
    if !output.status.success() {
        anyhow::bail!(
            "{} exited with {}: {}",
            command,
            output.status,
            String::from_utf8_lossy(&output.stderr).trim()
        );
    }
    Ok(String::from_utf8_lossy(&output.stdout).to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn lists_images_and_skips_other_files() {
        let dir = std::env::temp_dir().join(format!("onyx-wall-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(dir.join("nested")).unwrap();
        std::fs::write(dir.join("a.png"), b"x").unwrap();
        std::fs::write(dir.join("b.txt"), b"x").unwrap();
        std::fs::write(dir.join("nested/c.jpg"), b"x").unwrap();
        let list = list_wallpapers(&dir);
        assert_eq!(list.len(), 2);
        assert!(list.iter().any(|p| p.ends_with("a.png")));
        assert!(list.iter().any(|p| p.ends_with("c.jpg")));
        let _ = std::fs::remove_dir_all(&dir);
    }
}
