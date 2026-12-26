use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Arc;
use std::time::{Duration, Instant};

use anyhow::{Context, Result};
use tokio::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use tokio::net::{UnixListener, UnixStream};
use tokio::sync::{broadcast, mpsc, Mutex, RwLock};
use tokio::time::sleep;

use crate::config::{self, Settings};
use crate::grub;
use crate::hyprland::{watch_events, HyprlandClient};
use crate::inspect;
use crate::protocol::{Capabilities, ClientRequest, HyprlandState, ServerEvent, Snapshot};
use crate::system::{Sampler, SystemSnapshot};
use crate::updates::{self, UpdateReport};
use crate::wallpaper::{default_dir, list_wallpapers, set_wallpaper};
use crate::weather::{self, WeatherSnapshot};

pub struct AppState {
    pub settings: RwLock<Settings>,
    pub system: RwLock<SystemSnapshot>,
    pub hyprland: RwLock<Option<HyprlandState>>,
    pub wallpapers: RwLock<Vec<String>>,
    pub weather: RwLock<Option<WeatherSnapshot>>,
    pub updates: RwLock<Option<UpdateReport>>,
    pub update_running: AtomicBool,
    pub sampler: Mutex<Sampler>,
    pub last_rotation: Mutex<Instant>,
    pub runtime_gaming: AtomicBool,
    pub config_dir: PathBuf,
    pub events: broadcast::Sender<ServerEvent>,
    pub capabilities: Capabilities,
    pub version: String,
}

impl AppState {
    pub async fn new(config_dir: PathBuf) -> Arc<Self> {
        let settings = Settings::load(&config_dir);
        let wallpapers = list_wallpapers(&default_dir(&settings));
        let updates = updates::load_cached();
        let (events, _) = broadcast::channel(128);
        let mut sampler = Sampler::new();
        let system = sampler.sample();
        // Filled by hyprland_state_loop so a slow compositor cannot delay startup.
        let hyprland = None;
        Arc::new(Self {
            settings: RwLock::new(settings),
            system: RwLock::new(system),
            hyprland: RwLock::new(hyprland),
            wallpapers: RwLock::new(wallpapers),
            weather: RwLock::new(None),
            updates: RwLock::new(updates),
            update_running: AtomicBool::new(false),
            sampler: Mutex::new(sampler),
            last_rotation: Mutex::new(Instant::now()),
            runtime_gaming: AtomicBool::new(false),
            config_dir,
            events,
            capabilities: Capabilities::detect(),
            version: env!("CARGO_PKG_VERSION").to_string(),
        })
    }

    pub async fn snapshot_event(&self) -> ServerEvent {
        let settings = self.settings.read().await.clone();
        let system = self.system.read().await.clone();
        let hyprland = self.hyprland.read().await.clone();
        let wallpapers = self.wallpapers.read().await.clone();
        let weather = self.weather.read().await.clone();
        let updates = self.updates.read().await.clone();
        ServerEvent::Snapshot {
            data: Box::new(Snapshot {
                settings,
                system,
                hyprland,
                wallpapers,
                weather,
                updates,
                version: self.version.clone(),
                capabilities: self.capabilities.clone(),
            }),
        }
    }

    async fn broadcast_settings(&self) {
        let settings = self.settings.read().await.clone();
        let _ = self.events.send(ServerEvent::Settings {
            data: Box::new(settings),
        });
    }

    async fn broadcast_wallpapers(&self) {
        let list = self.wallpapers.read().await.clone();
        let _ = self.events.send(ServerEvent::Wallpapers { data: list });
    }

    async fn broadcast_weather(&self) {
        let weather = self.weather.read().await.clone();
        let _ = self.events.send(ServerEvent::Weather { data: weather });
    }

    async fn broadcast_updates(&self) {
        if let Some(updates) = self.updates.read().await.clone() {
            let _ = self.events.send(ServerEvent::Updates {
                data: Box::new(updates),
            });
        }
    }

    async fn persist_updates(&self) {
        if let Some(report) = self.updates.read().await.clone() {
            let _ = updates::save_cached(&report);
        }
    }

    async fn reload_settings(&self) {
        let fresh = Settings::load(&self.config_dir);
        *self.settings.write().await = fresh;
    }

    async fn sample_interval(&self) -> u64 {
        let settings = self.settings.read().await;
        if self.runtime_gaming.load(Ordering::Relaxed) {
            settings
                .backend
                .sample_interval_ms
                .saturating_mul(3)
                .clamp(1000, 10_000)
        } else {
            settings.sample_interval()
        }
    }
}

pub async fn run(config_dir: PathBuf) -> Result<()> {
    std::fs::create_dir_all(&config_dir)
        .with_context(|| format!("creating {}", config_dir.display()))?;
    config::ensure_defaults(&config_dir)?;
    let state = AppState::new(config_dir.clone()).await;
    let settings_snapshot = state.settings.read().await.clone();
    let socket = config::socket_path(&settings_snapshot);
    if let Some(parent) = socket.parent() {
        std::fs::create_dir_all(parent)?;
    }
    if socket.exists() {
        if UnixStream::connect(&socket).await.is_ok() {
            anyhow::bail!("onyx-core is already running at {}", socket.display());
        }
        let _ = std::fs::remove_file(&socket);
    }
    let listener =
        UnixListener::bind(&socket).with_context(|| format!("binding {}", socket.display()))?;
    set_socket_permissions(&socket)?;

    let _ = state.events.send(state.snapshot_event().await);

    tokio::spawn(sample_loop(state.clone()));
    tokio::spawn(hyprland_state_loop(state.clone()));
    tokio::spawn(wallpaper_schedule_loop(state.clone()));
    tokio::spawn(weather_loop(state.clone()));
    tokio::spawn(updates_loop(state.clone()));
    if state.settings.read().await.backend.hyprland_events {
        tokio::spawn(watch_events(state.events.clone()));
    }

    let mut sigterm = tokio::signal::unix::signal(tokio::signal::unix::SignalKind::terminate())?;
    loop {
        tokio::select! {
            accepted = listener.accept() => {
                match accepted {
                    Ok((stream, _)) => {
                        let state = state.clone();
                        tokio::spawn(async move { handle_client(stream, state).await });
                    }
                    Err(e) => eprintln!("onyx-core: accept failed: {e}"),
                }
            }
            _ = tokio::signal::ctrl_c() => break,
            _ = sigterm.recv() => break,
        }
    }
    let _ = std::fs::remove_file(&socket);
    Ok(())
}

fn set_socket_permissions(path: &Path) -> Result<()> {
    use std::os::unix::fs::PermissionsExt;
    let mut permissions = std::fs::metadata(path)?.permissions();
    permissions.set_mode(0o600);
    std::fs::set_permissions(path, permissions)?;
    Ok(())
}

async fn handle_client(stream: UnixStream, state: Arc<AppState>) {
    let (read, write) = stream.into_split();
    let (direct_tx, mut direct_rx) = mpsc::channel::<ServerEvent>(64);
    let mut broadcast_rx = state.events.subscribe();
    let initial = state.snapshot_event().await;
    let _ = direct_tx.send(initial).await;

    let writer_state = state.clone();
    let writer = tokio::spawn(async move {
        let mut write = write;
        loop {
            let event = tokio::select! {
                direct = direct_rx.recv() => match direct {
                    Some(event) => event,
                    None => break,
                },
                broadcast = broadcast_rx.recv() => match broadcast {
                    Ok(event) => event,
                    Err(broadcast::error::RecvError::Lagged(_)) => writer_state.snapshot_event().await,
                    Err(broadcast::error::RecvError::Closed) => break,
                },
            };
            if write_event(&mut write, &event).await.is_err() {
                break;
            }
        }
    });

    let mut lines = BufReader::new(read).lines();
    while let Ok(Some(line)) = lines.next_line().await {
        if line.trim().is_empty() {
            continue;
        }
        match serde_json::from_str::<ClientRequest>(&line) {
            Ok(request) => {
                if let Err(error) = handle_request(request, &state, &direct_tx).await {
                    let _ = direct_tx
                        .send(ServerEvent::Error {
                            message: error.to_string(),
                        })
                        .await;
                }
            }
            Err(error) => {
                let _ = direct_tx
                    .send(ServerEvent::Error {
                        message: format!("bad request: {error}"),
                    })
                    .await;
            }
        }
    }
    drop(direct_tx);
    let _ = writer.await;
}

async fn write_event(
    write: &mut tokio::net::unix::OwnedWriteHalf,
    event: &ServerEvent,
) -> Result<()> {
    let mut bytes = serde_json::to_vec(event)?;
    bytes.push(b'\n');
    write.write_all(&bytes).await?;
    Ok(())
}

async fn handle_request(
    request: ClientRequest,
    state: &Arc<AppState>,
    direct: &mpsc::Sender<ServerEvent>,
) -> Result<()> {
    match request {
        ClientRequest::Subscribe { .. } => {
            let _ = direct.send(state.snapshot_event().await).await;
        }
        ClientRequest::Ping => {
            let _ = direct.send(ServerEvent::Pong).await;
        }
        ClientRequest::Get { target } => {
            let event = match target.as_str() {
                "snapshot" => state.snapshot_event().await,
                "system" => ServerEvent::System {
                    data: Box::new(state.system.read().await.clone()),
                },
                "settings" => ServerEvent::Settings {
                    data: Box::new(state.settings.read().await.clone()),
                },
                "wallpapers" => ServerEvent::Wallpapers {
                    data: state.wallpapers.read().await.clone(),
                },
                "weather" => ServerEvent::Weather {
                    data: state.weather.read().await.clone(),
                },
                "updates" => ServerEvent::Updates {
                    data: Box::new(state.updates.read().await.clone().unwrap_or_default()),
                },
                "capabilities" => ServerEvent::Capabilities {
                    data: state.capabilities.clone(),
                },
                "inspect" => ServerEvent::Inspect {
                    data: Box::new(inspect::inspect()),
                },
                "grub" => ServerEvent::Grub {
                    data: Box::new(grub::inspect()),
                },
                "profiles" => ServerEvent::Profiles {
                    data: list_profiles(&state.config_dir),
                },
                "hyprland" => match HyprlandClient::discover() {
                    Some(client) => ServerEvent::HyprlandState {
                        data: client.state().await,
                    },
                    None => ServerEvent::Error {
                        message: "Hyprland is not running".into(),
                    },
                },
                other => ServerEvent::Error {
                    message: format!("unknown target: {other}"),
                },
            };
            let _ = direct.send(event).await;
        }
        ClientRequest::Dispatch { command } => {
            let result = match HyprlandClient::discover() {
                Some(client) => client.dispatch(&command).await,
                None => Err(anyhow::anyhow!("Hyprland is not running")),
            };
            let (ok, message) = match result {
                Ok(message) => (true, message),
                Err(error) => (false, error.to_string()),
            };
            let _ = direct
                .send(ServerEvent::Action {
                    action: "dispatch".into(),
                    ok,
                    message,
                })
                .await;
        }
        ClientRequest::Action {
            action,
            path,
            value,
            name,
            confirm,
        } => {
            let result = run_action(
                state,
                &action,
                path.as_deref(),
                value.as_deref(),
                name.as_deref(),
                confirm,
            )
            .await;
            let (ok, message) = match result {
                Ok(message) => (true, message),
                Err(error) => (false, error.to_string()),
            };
            let _ = direct
                .send(ServerEvent::Action {
                    action,
                    ok,
                    message,
                })
                .await;
        }
    }
    Ok(())
}

async fn run_action(
    state: &Arc<AppState>,
    action: &str,
    path: Option<&str>,
    value: Option<&str>,
    name: Option<&str>,
    confirm: bool,
) -> Result<String> {
    match action {
        "wallpaper" => {
            let path = path.context("wallpaper action requires path")?;
            let mut settings = state.settings.write().await;
            let backend =
                set_wallpaper(&mut settings, &state.config_dir, Path::new(path), name).await?;
            drop(settings);
            state.broadcast_settings().await;
            Ok(format!("wallpaper set via {backend}"))
        }
        "mode" | "profile" => {
            let value = value.context("mode action requires value")?;
            config::set_profile(&state.config_dir, value)?;
            state.reload_settings().await;
            state.broadcast_settings().await;
            Ok(format!("mode set to {value}"))
        }
        "theme" => {
            let theme = value.context("theme action requires value")?;
            config::set_theme(&state.config_dir, theme, name.unwrap_or(""))?;
            state.reload_settings().await;
            state.broadcast_settings().await;
            Ok(format!("theme set to {theme}"))
        }
        "reload" => {
            state.reload_settings().await;
            let dir = {
                let settings = state.settings.read().await;
                default_dir(&settings)
            };
            *state.wallpapers.write().await = list_wallpapers(&dir);
            state.broadcast_settings().await;
            state.broadcast_wallpapers().await;
            Ok("configuration reloaded".into())
        }
        "rescan-wallpapers" => {
            let dir = {
                let settings = state.settings.read().await;
                default_dir(&settings)
            };
            *state.wallpapers.write().await = list_wallpapers(&dir);
            state.broadcast_wallpapers().await;
            Ok("wallpapers rescanned".into())
        }
        "wallpaper-schedule" => {
            let value = value.context("wallpaper-schedule action requires minutes")?;
            let minutes = value
                .parse::<u64>()
                .context("invalid wallpaper schedule")?
                .min(1440);
            config::update_toml_integer(
                &state.config_dir.join("backend.toml"),
                "backend",
                "wallpaper_schedule_minutes",
                minutes,
            )?;
            state.reload_settings().await;
            *state.last_rotation.lock().await = Instant::now();
            state.broadcast_settings().await;
            Ok(format!("wallpaper schedule set to {minutes} minutes"))
        }
        "general-set" => {
            let key = path.context("general-set requires a key")?;
            let value = value.unwrap_or("");
            let mut settings = state.settings.write().await;
            match key {
                "terminal" => settings.general.terminal = value.into(),
                "file_manager" => settings.general.file_manager = value.into(),
                "browser" => settings.general.browser = value.into(),
                "editor" => settings.general.editor = value.into(),
                "wallpaper" => settings.general.wallpaper = value.into(),
                other => anyhow::bail!("unknown general setting: {other}"),
            }
            drop(settings);
            config::update_toml_string(
                &state.config_dir.join("settings.toml"),
                "general",
                key,
                value,
            )?;
            state.reload_settings().await;
            state.broadcast_settings().await;
            Ok(format!("{key} updated"))
        }
        "weather-refresh" => {
            let settings = state.settings.read().await.clone();
            let location = path
                .map(str::to_string)
                .filter(|value| !value.trim().is_empty())
                .unwrap_or_else(|| settings.widgets.weather_location.clone());
            let latitude = value
                .and_then(|value| value.parse::<f64>().ok())
                .unwrap_or(settings.widgets.weather_latitude);
            let longitude = name
                .and_then(|value| value.parse::<f64>().ok())
                .unwrap_or(settings.widgets.weather_longitude);
            let mut changed = false;
            if !location.trim().is_empty() {
                config::update_toml_string(
                    &state.config_dir.join("widgets.toml"),
                    "widgets",
                    "weather_location",
                    &location,
                )?;
                changed = true;
            }
            if value.and_then(|value| value.parse::<f64>().ok()).is_some()
                && name.and_then(|value| value.parse::<f64>().ok()).is_some()
            {
                config::update_toml_float(
                    &state.config_dir.join("widgets.toml"),
                    "widgets",
                    "weather_latitude",
                    &latitude.to_string(),
                )?;
                config::update_toml_float(
                    &state.config_dir.join("widgets.toml"),
                    "widgets",
                    "weather_longitude",
                    &longitude.to_string(),
                )?;
                changed = true;
            }
            if changed {
                state.reload_settings().await;
                state.broadcast_settings().await;
            }
            let snapshot = weather::fetch(latitude, longitude, &location).await?;
            let summary = format!("{} {:.0}°", snapshot.condition, snapshot.temperature);
            *state.weather.write().await = Some(snapshot);
            state.broadcast_weather().await;
            Ok(format!("weather updated: {summary}"))
        }
        "brightness" => {
            let value = value.context("brightness action requires value")?;
            run_command("brightnessctl", &["set", value]).await
        }
        "volume" => {
            let value = value.context("volume action requires value")?;
            run_command("wpctl", &["set-volume", "@DEFAULT_AUDIO_SINK@", value]).await
        }
        "mute" => run_command("wpctl", &["set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]).await,
        "mic-mute" => run_command("wpctl", &["set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]).await,
        "power" => {
            let value = value.context("power action requires value")?;
            power_action(value).await
        }
        "open" => {
            let value = value.context("open action requires value")?;
            let settings = state.settings.read().await;
            let command = match value {
                "terminal" => settings.general.terminal.clone(),
                "files" => settings.general.file_manager.clone(),
                "browser" => settings.general.browser.clone(),
                "editor" => settings.general.editor.clone(),
                "settings" => "qs ipc call onyx settings".into(),
                other => other.to_string(),
            };
            drop(settings);
            spawn_command(&command)?;
            Ok(format!("opened {value}"))
        }
        "notify" => {
            let summary = name.unwrap_or("Onyx");
            let body = value.unwrap_or("");
            run_command("notify-send", &["-a", "Onyx", summary, body]).await
        }
        "gaming-auto" => {
            let enabled = value.unwrap_or("true") == "true";
            config::update_toml_bool(
                &state.config_dir.join("settings.toml"),
                "general",
                "gaming_auto",
                enabled,
            )?;
            state.reload_settings().await;
            state.broadcast_settings().await;
            Ok(format!("gaming auto set to {enabled}"))
        }
        "gaming-active" => {
            let active = value.unwrap_or("false") == "true";
            state.runtime_gaming.store(active, Ordering::Relaxed);
            Ok(format!("runtime gaming set to {active}"))
        }
        "sample-interval" => {
            let value = value.context("sample-interval requires milliseconds")?;
            let interval = value
                .parse::<u64>()
                .context("invalid sample interval")?
                .clamp(250, 10_000);
            config::update_toml_integer(
                &state.config_dir.join("backend.toml"),
                "backend",
                "sample_interval_ms",
                interval,
            )?;
            state.reload_settings().await;
            state.broadcast_settings().await;
            Ok(format!("sample interval set to {interval} ms"))
        }
        "update-check" => {
            if state.update_running.swap(true, Ordering::AcqRel) {
                anyhow::bail!("an update check or installation is already running");
            }
            let previous = state
                .updates
                .read()
                .await
                .as_ref()
                .and_then(|report| report.last_operation.clone());
            let result = updates::check(previous).await;
            state.update_running.store(false, Ordering::Release);
            let report = result?;
            let count = report.available();
            let error = report.last_error.clone();
            *state.updates.write().await = Some(report);
            state.broadcast_updates().await;
            if !error.is_empty() {
                anyhow::bail!("update check failed: {error}");
            }
            Ok(format!("update check complete: {count} available"))
        }
        "update-install" => {
            require_confirm(confirm, "installing system updates")?;
            if state.update_running.swap(true, Ordering::AcqRel) {
                anyhow::bail!("an update check or installation is already running");
            }
            let report = state
                .updates
                .read()
                .await
                .clone()
                .context("run an update check first")?;
            let result = updates::install(&report).await;
            match result {
                Ok(operation) if operation.ok => {
                    let refreshed = updates::check(Some(operation.clone())).await;
                    if let Ok(report) = refreshed {
                        *state.updates.write().await = Some(report);
                        state.broadcast_updates().await;
                    }
                    state.update_running.store(false, Ordering::Release);
                    Ok(format!(
                        "{} (log: {})",
                        operation.message, operation.log_path
                    ))
                }
                Ok(operation) => {
                    if let Some(report) = state.updates.write().await.as_mut() {
                        report.last_error = operation.message.clone();
                        report.last_operation = Some(operation.clone());
                    }
                    state.persist_updates().await;
                    state.broadcast_updates().await;
                    state.update_running.store(false, Ordering::Release);
                    anyhow::bail!("{} (log: {})", operation.message, operation.log_path)
                }
                Err(error) => {
                    if let Some(report) = state.updates.write().await.as_mut() {
                        report.last_error = error.to_string();
                    }
                    state.persist_updates().await;
                    state.broadcast_updates().await;
                    state.update_running.store(false, Ordering::Release);
                    Err(error)
                }
            }
        }
        "update-enabled" => {
            let enabled = value.unwrap_or("true") == "true";
            config::update_toml_bool(
                &state.config_dir.join("backend.toml"),
                "backend",
                "update_check_enabled",
                enabled,
            )?;
            state.reload_settings().await;
            state.broadcast_settings().await;
            Ok(format!("update checks enabled: {enabled}"))
        }
        "update-interval" => {
            let hours = value
                .context("update-interval requires hours")?
                .parse::<u64>()
                .context("invalid update interval")?
                .clamp(1, 168);
            config::update_toml_integer(
                &state.config_dir.join("backend.toml"),
                "backend",
                "update_check_interval_hours",
                hours,
            )?;
            state.reload_settings().await;
            state.broadcast_settings().await;
            Ok(format!("update interval set to {hours} hours"))
        }
        "grub-set-timeout" => {
            require_confirm(confirm, "changing the GRUB timeout")?;
            let value = value.context("grub-set-timeout requires seconds")?;
            let timeout = value.parse::<u32>().context("invalid GRUB timeout")?;
            anyhow::ensure!(timeout <= 60, "GRUB timeout must be between 0 and 60");
            run_grub_helper(&["set-timeout", &timeout.to_string(), "--confirm"]).await
        }
        "grub-set-default" => {
            require_confirm(confirm, "changing the default boot entry")?;
            let value = value.context("grub-set-default requires an entry")?;
            anyhow::ensure!(!value.contains(['\n', '\r']), "invalid boot entry");
            anyhow::ensure!(value.len() <= 256, "boot entry is too long");
            run_grub_helper(&["set-default", value, "--confirm"]).await
        }
        "grub-apply-theme" => {
            require_confirm(confirm, "applying the ONYX GRUB theme")?;
            run_grub_helper(&["apply-theme", "--confirm"]).await
        }
        "grub-remove-theme" => {
            require_confirm(confirm, "restoring the previous GRUB theme")?;
            run_grub_helper(&["restore-theme", "--confirm"]).await
        }
        "grub-regenerate" => {
            require_confirm(confirm, "regenerating GRUB configuration")?;
            run_grub_helper(&["regenerate", "--confirm"]).await
        }
        other => anyhow::bail!("unknown action: {other}"),
    }
}

fn require_confirm(confirmed: bool, what: &str) -> Result<()> {
    anyhow::ensure!(confirmed, "confirmation is required before {what}");
    Ok(())
}

fn list_profiles(dir: &Path) -> Vec<String> {
    let mut profiles = Vec::new();
    if let Ok(entries) = std::fs::read_dir(dir.join("profiles")) {
        for entry in entries.filter_map(Result::ok) {
            let name = entry.file_name().to_string_lossy().to_string();
            if let Some(name) = name.strip_suffix(".json") {
                profiles.push(name.to_string());
            }
        }
    }
    profiles.sort();
    profiles
}

async fn run_grub_helper(args: &[&str]) -> Result<String> {
    let helper = grub::helper_path();
    anyhow::ensure!(
        helper.is_file(),
        "GRUB helper is not installed (run the ONYX installer first)"
    );
    let mut command = if unsafe { libc::geteuid() } == 0 {
        let mut command = tokio::process::Command::new(&helper);
        command.args(args);
        command
    } else {
        let mut command = tokio::process::Command::new("pkexec");
        command.arg(&helper).args(args);
        command
    };
    let output = tokio::time::timeout(
        Duration::from_secs(120),
        command.kill_on_drop(true).output(),
    )
    .await
    .context("GRUB helper timed out")?
    .context("running GRUB helper")?;
    if !output.status.success() {
        anyhow::bail!(
            "GRUB helper failed: {}",
            String::from_utf8_lossy(&output.stderr).trim()
        );
    }
    Ok(String::from_utf8_lossy(&output.stdout).trim().to_string())
}

async fn power_action(value: &str) -> Result<String> {
    match value {
        "logout" => run_command("hyprctl", &["dispatch", "exit"]).await,
        "lock" => {
            if run_command("qs", &["ipc", "call", "onyx", "lock"])
                .await
                .is_err()
            {
                run_command("loginctl", &["lock-session"]).await
            } else {
                Ok("session locked".into())
            }
        }
        "reboot" => run_command("systemctl", &["reboot"]).await,
        "shutdown" => run_command("systemctl", &["poweroff"]).await,
        "suspend" => run_command("systemctl", &["suspend"]).await,
        "hibernate" => run_command("systemctl", &["hibernate"]).await,
        other => anyhow::bail!("unknown power action: {other}"),
    }
}

async fn run_command(command: &str, args: &[&str]) -> Result<String> {
    let output = tokio::time::timeout(
        Duration::from_secs(10),
        tokio::process::Command::new(command)
            .args(args)
            .kill_on_drop(true)
            .output(),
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
    Ok(String::from_utf8_lossy(&output.stdout).trim().to_string())
}

fn spawn_command(command: &str) -> Result<()> {
    let mut parts = command.split_whitespace();
    let program = parts.next().context("empty command")?;
    let args: Vec<&str> = parts.collect();
    std::process::Command::new(program)
        .args(args)
        .spawn()
        .with_context(|| format!("spawning {command}"))?;
    Ok(())
}

async fn sample_loop(state: Arc<AppState>) {
    loop {
        let interval = state.sample_interval().await;
        sleep(Duration::from_millis(interval)).await;
        let snapshot = {
            let mut sampler = state.sampler.lock().await;
            sampler.sample()
        };
        *state.system.write().await = snapshot.clone();
        let _ = state.events.send(ServerEvent::System {
            data: Box::new(snapshot),
        });
    }
}

async fn hyprland_state_loop(state: Arc<AppState>) {
    loop {
        sleep(Duration::from_secs(2)).await;
        if let Some(client) = HyprlandClient::discover() {
            let snapshot = client.state().await;
            *state.hyprland.write().await = Some(snapshot);
        } else {
            *state.hyprland.write().await = None;
        }
    }
}

async fn weather_loop(state: Arc<AppState>) {
    loop {
        let settings = state.settings.read().await.clone();
        let latitude = settings.widgets.weather_latitude;
        let longitude = settings.widgets.weather_longitude;
        let location = settings.widgets.weather_location.clone();
        if (latitude.abs() >= 0.0001 && longitude.abs() >= 0.0001) || !location.trim().is_empty() {
            match weather::fetch(latitude, longitude, &location).await {
                Ok(snapshot) => {
                    *state.weather.write().await = Some(snapshot);
                    state.broadcast_weather().await;
                }
                Err(error) => eprintln!("onyx-core: weather refresh failed: {error:#}"),
            }
        }
        sleep(Duration::from_secs(900)).await;
    }
}

async fn wallpaper_schedule_loop(state: Arc<AppState>) {
    loop {
        sleep(Duration::from_secs(60)).await;
        let settings = state.settings.read().await.clone();
        if settings.backend.wallpaper_schedule_minutes == 0 {
            continue;
        }
        let due = settings.backend.wallpaper_schedule_minutes * 60;
        let should_rotate = {
            let last = state.last_rotation.lock().await;
            last.elapsed().as_secs() >= due
        };
        if !should_rotate {
            continue;
        }
        let list = {
            let dir = default_dir(&settings);
            list_wallpapers(&dir)
        };
        if list.is_empty() {
            continue;
        }
        let current = settings.general.wallpaper.clone();
        let next = list
            .iter()
            .position(|p| *p == current)
            .map(|i| list[(i + 1) % list.len()].clone())
            .unwrap_or_else(|| list[0].clone());
        let mut settings = state.settings.write().await;
        let _ = set_wallpaper(&mut settings, &state.config_dir, Path::new(&next), None).await;
        drop(settings);
        *state.last_rotation.lock().await = Instant::now();
        state.broadcast_settings().await;
    }
}

async fn updates_loop(state: Arc<AppState>) {
    loop {
        let (enabled, interval) = {
            let settings = state.settings.read().await;
            (
                settings.backend.update_check_enabled,
                settings.backend.update_check_interval_hours,
            )
        };
        let current = state.updates.read().await.clone();
        let should_check = enabled
            && current
                .as_ref()
                .map(|report| updates::due(report, interval))
                .unwrap_or(true)
            && !state.update_running.swap(true, Ordering::AcqRel);
        if should_check {
            let previous = current.and_then(|report| report.last_operation);
            match updates::check(previous).await {
                Ok(report) => {
                    *state.updates.write().await = Some(report);
                    state.broadcast_updates().await;
                }
                Err(error) => eprintln!("onyx-core: update check failed: {error:#}"),
            }
            state.update_running.store(false, Ordering::Release);
        }
        sleep(Duration::from_secs(300)).await;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn state_snapshot_contains_settings() {
        let dir = std::env::temp_dir().join(format!("onyx-server-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let state = AppState::new(dir.clone()).await;
        match state.snapshot_event().await {
            ServerEvent::Snapshot { data } => {
                assert!(data.system.memory.total_kib > 0);
                assert!(!data.version.is_empty());
                assert!(data.updates.is_none() || data.updates.as_ref().unwrap().checked_at > 0);
            }
            _ => panic!("expected snapshot"),
        }
        let _ = std::fs::remove_dir_all(&dir);
    }
}
