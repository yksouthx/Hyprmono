use std::path::PathBuf;

use anyhow::{Context, Result};
use serde_json::Value;

use onyx_core::client;
use onyx_core::config::{self, Settings};
use onyx_core::protocol::Capabilities;
use onyx_core::setup::{self, SetupOptions};
use onyx_core::system::format_bytes;

#[tokio::main]
async fn main() {
    if let Err(error) = run().await {
        eprintln!("onyx-core: {error:#}");
        std::process::exit(1);
    }
}

async fn run() -> Result<()> {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let command = args.first().map(String::as_str).unwrap_or("help");
    match command {
        "daemon" => {
            let dir = parse_config_dir(&args[1..]).unwrap_or_else(config::config_dir);
            eprintln!("onyx-core {}: config {}", onyx_core::VERSION, dir.display());
            onyx_core::server::run(dir).await
        }
        "status" => {
            let json_mode = args.iter().any(|a| a == "--json");
            let event = client::get("system").await?;
            if json_mode {
                println!("{}", serde_json::to_string_pretty(&event)?);
            } else {
                print_status(&event);
            }
            Ok(())
        }
        "snapshot" => {
            let event = client::get("snapshot").await?;
            println!("{}", serde_json::to_string_pretty(&event)?);
            Ok(())
        }
        "get" => {
            let target = args.get(1).context("usage: onyx-core get <target>")?;
            let event = client::get(target).await?;
            ensure_event_ok(&event)?;
            println!("{}", serde_json::to_string_pretty(&event)?);
            Ok(())
        }
        "ipc" => {
            let raw = args.get(1).context("usage: onyx-core ipc '<json>'")?;
            let event = client::send_raw(raw).await?;
            ensure_event_ok(&event)?;
            println!("{}", serde_json::to_string_pretty(&event)?);
            Ok(())
        }
        "wallpaper" => {
            let path = args
                .get(1)
                .context("usage: onyx-core wallpaper <path> [monitor]")?;
            let monitor = args.get(2).map(String::as_str);
            let event = client::action("wallpaper", Some(path), None, monitor).await?;
            print_action(&event)
        }
        "mode" => {
            let mode = args
                .get(1)
                .context("usage: onyx-core mode <balanced|visual|minimal|gaming>")?;
            let event = client::action("mode", None, Some(mode), None).await?;
            print_action(&event)
        }
        "theme" => {
            let theme = args
                .get(1)
                .context("usage: onyx-core theme <obsidian|ruby|purple|cream|titanium> [accent]")?;
            let accent = args.get(2).map(String::as_str);
            let event = client::action("theme", None, Some(theme), accent).await?;
            print_action(&event)
        }
        "reload" => {
            let event = client::action("reload", None, None, None).await?;
            print_action(&event)
        }
        "updates" => {
            let event = client::get("updates").await?;
            ensure_event_ok(&event)?;
            println!("{}", serde_json::to_string_pretty(&event)?);
            Ok(())
        }
        "update-check" => {
            let event = client::action("update-check", None, None, None).await?;
            print_action(&event)
        }
        "update-install" => {
            anyhow::ensure!(
                args.iter().any(|arg| arg == "--confirm"),
                "usage: onyx-core update-install --confirm"
            );
            let event = client::action_confirmed("update-install", None, None, None, true).await?;
            print_action(&event)
        }
        "power" => {
            let action = args.get(1).context(
                "usage: onyx-core power <logout|lock|reboot|shutdown|suspend|hibernate>",
            )?;
            let event = client::action("power", None, Some(action), None).await?;
            print_action(&event)
        }
        "brightness" => {
            let value = args.get(1).context("usage: onyx-core brightness <value>")?;
            let event = client::action("brightness", None, Some(value), None).await?;
            print_action(&event)
        }
        "volume" => {
            let value = args.get(1).context("usage: onyx-core volume <value>")?;
            let event = client::action("volume", None, Some(value), None).await?;
            print_action(&event)
        }
        "dispatch" => {
            let command = args[1..].join(" ");
            anyhow::ensure!(
                !command.trim().is_empty(),
                "usage: onyx-core dispatch <command>"
            );
            let event = client::dispatch(&command).await?;
            print_action(&event)
        }
        "inspect" => {
            let config_home = parse_flag_path(&args[1..], "--config-home")
                .unwrap_or_else(onyx_core::inspect::default_config_home);
            let dir = parse_config_dir(&args[1..]).unwrap_or_else(config::config_dir);
            let report = onyx_core::inspect::inspect_at(&config_home, &dir);
            if args[1..].iter().any(|arg| arg == "--shell") {
                print!("{}", onyx_core::inspect::shell_summary(&report));
            } else {
                println!("{}", serde_json::to_string_pretty(&report)?);
            }
            Ok(())
        }
        "profile" => profile_command(&args[1..]).await,
        "grub-info" => {
            let report = onyx_core::grub::inspect();
            println!("{}", serde_json::to_string_pretty(&report)?);
            Ok(())
        }
        "setup" => {
            let dir = parse_config_dir(&args[1..]).unwrap_or_else(config::config_dir);
            let options = parse_setup_options(&args[1..])?;
            setup::apply(&dir, &options)?;
            let settings = Settings::load(&dir);
            println!(
                "{}",
                serde_json::to_string_pretty(&serde_json::json!({
                    "ok": true,
                    "config": dir,
                    "theme": settings.general.theme,
                    "mode": settings.general.mode,
                    "wallpaper": settings.general.wallpaper,
                    "bar_layout": settings.shell.bar_layout,
                }))?
            );
            Ok(())
        }
        "validate" => {
            let dir = parse_config_dir(&args[1..]).unwrap_or_else(config::config_dir);
            let settings = Settings::load(&dir);
            println!(
                "{}",
                serde_json::to_string_pretty(&serde_json::json!({
                    "ok": true,
                    "config": dir,
                    "theme": settings.general.theme,
                    "mode": settings.general.mode,
                    "bar_layout": settings.shell.bar_layout,
                }))?
            );
            Ok(())
        }
        "list-wallpapers" => {
            let settings = Settings::load(&config::config_dir());
            let dir = onyx_core::wallpaper::default_dir(&settings);
            for path in onyx_core::wallpaper::list_wallpapers(&dir) {
                println!("{path}");
            }
            Ok(())
        }
        "doctor" => doctor().await,
        "version" | "--version" | "-V" => {
            println!("onyx-core {}", onyx_core::VERSION);
            Ok(())
        }
        "help" | "--help" | "-h" => {
            print_help();
            Ok(())
        }
        other => anyhow::bail!("unknown command: {other} (try onyx-core help)"),
    }
}

fn ensure_event_ok(event: &Value) -> anyhow::Result<()> {
    let failed_action = event["type"] == "action" && event["ok"] == false;
    if event["type"] == "error" || failed_action {
        anyhow::bail!(
            "{}",
            event["message"]
                .as_str()
                .unwrap_or("backend request failed")
        );
    }
    Ok(())
}

fn parse_setup_options(args: &[String]) -> Result<SetupOptions> {
    let mut options = SetupOptions::default();
    let mut index = 0;
    while index < args.len() {
        let key = args[index].as_str();
        let value = args.get(index + 1).map(String::as_str);
        match key {
            "--config-dir" => index += 2,
            "--theme" => {
                options.theme = value.map(str::to_string);
                index += 2;
            }
            "--accent" => {
                options.accent = value.map(str::to_string);
                index += 2;
            }
            "--wallpaper" => {
                options.wallpaper = value.map(str::to_string);
                index += 2;
            }
            "--mode" => {
                options.mode = value.map(str::to_string);
                index += 2;
            }
            "--bar-layout" => {
                options.bar_layout = value.map(str::to_string);
                index += 2;
            }
            "--bar-position" => {
                options.bar_position = value.map(str::to_string);
                index += 2;
            }
            "--bar-modules" => {
                options.bar_modules = value.map(|value| {
                    value
                        .split(',')
                        .filter(|item| !item.trim().is_empty())
                        .map(|item| item.trim().to_string())
                        .collect()
                });
                index += 2;
            }
            "--animations" => {
                options.animations = value.map(|value| value == "true");
                index += 2;
            }
            "--blur" => {
                options.blur = value.map(|value| value == "true");
                index += 2;
            }
            "--cava" => {
                options.cava_enabled = value.map(|value| value == "true");
                index += 2;
            }
            "--first-run" => {
                options.first_run = value.map(|value| value == "true");
                index += 2;
            }
            "--help" | "-h" => {
                return Err(anyhow::anyhow!("usage: onyx-core setup [--theme NAME] [--wallpaper PATH] [--mode MODE] [--bar-layout LAYOUT] [--bar-position top|bottom] [--bar-modules a,b] [--animations true|false] [--blur true|false] [--cava true|false] [--first-run true|false]"));
            }
            other => anyhow::bail!("unknown setup option: {other}"),
        }
    }
    Ok(options)
}

fn parse_config_dir(args: &[String]) -> Option<PathBuf> {
    parse_flag_path(args, "--config-dir")
}

/// The value of `--flag VALUE` or `--flag=VALUE`.
fn parse_flag_path(args: &[String], flag: &str) -> Option<PathBuf> {
    let mut iter = args.iter();
    while let Some(arg) = iter.next() {
        if arg == flag {
            return iter.next().map(PathBuf::from);
        }
        if let Some(value) = arg
            .strip_prefix(flag)
            .and_then(|rest| rest.strip_prefix('='))
        {
            return Some(PathBuf::from(value));
        }
    }
    None
}

/// Positional arguments: everything that is not a `--flag` or the value after
/// `--config-dir`.
fn positional(args: &[String]) -> Vec<&str> {
    let mut result = Vec::new();
    let mut skip_value = false;
    for arg in args {
        if skip_value {
            skip_value = false;
        } else if arg == "--config-dir" {
            skip_value = true;
        } else if !arg.starts_with("--") {
            result.push(arg.as_str());
        }
    }
    result
}

const PROFILE_USAGE: &str =
    "usage: onyx-core profile <list | show | recommend | set NAME> [--config-dir DIR]";

async fn profile_command(args: &[String]) -> Result<()> {
    let dir = parse_config_dir(args).unwrap_or_else(config::config_dir);
    let words = positional(args);
    match words.first().copied() {
        Some("list") => {
            for info in onyx_core::profile::profiles() {
                let note = if info.installable {
                    ""
                } else {
                    " (runtime mode)"
                };
                println!("{:<9} {}{note}", info.name, info.summary);
            }
            Ok(())
        }
        Some("show") => {
            let settings = Settings::load(&dir);
            println!("profile: {}", settings.general.mode);
            println!("sample interval: {} ms", settings.sample_interval());
            Ok(())
        }
        Some("recommend") => {
            let system = onyx_core::inspect::system_report();
            let advice =
                onyx_core::profile::recommend(system.memory.total_mib, system.cpu.logical_cores);
            println!("{}\t{}", advice.profile, advice.reason);
            Ok(())
        }
        Some("set") => {
            let name = words.get(1).copied().context(PROFILE_USAGE)?;
            anyhow::ensure!(
                config::MODES.contains(&name),
                "unknown profile: {name} (choose one of: {})",
                config::MODES.join(", ")
            );
            let settings = Settings::load(&dir);
            let socket = config::socket_path(&settings);
            // A running daemon applies the change to the live shell and
            // persists it; without one the file is edited directly.
            if tokio::net::UnixStream::connect(&socket).await.is_ok() {
                let event = client::action("mode", None, Some(name), None).await?;
                print_action(&event)
            } else {
                config::set_profile(&dir, name)?;
                println!("profile set to {name}; the shell uses it the next time it starts");
                Ok(())
            }
        }
        _ => anyhow::bail!(PROFILE_USAGE),
    }
}

fn print_status(event: &Value) {
    let data = &event["data"];
    let cpu = data["cpu"]["total_percent"].as_f64().unwrap_or(0.0);
    let memory = &data["memory"];
    let total = memory["total_kib"].as_u64().unwrap_or(0) as f64 * 1024.0;
    let used = memory["used_kib"].as_u64().unwrap_or(0) as f64 * 1024.0;
    let memory_percent = memory["percent"].as_f64().unwrap_or(0.0);
    let load = &data["load"];
    let temp = data["temperature_c"].as_f64();
    let uptime = data["uptime_secs"].as_u64().unwrap_or(0);
    let processes = data["process_count"].as_u64().unwrap_or(0);
    let network = &data["network"];
    let disk = &data["disk"];

    println!(
        "CPU {:>5.1}%  |  RAM {} / {} ({:.0}%){}",
        cpu,
        format_bytes(used),
        format_bytes(total),
        memory_percent,
        temp.map(|t| format!("  |  {t:.0}°C")).unwrap_or_default()
    );
    println!(
        "Load {:.2} {:.2} {:.2}  |  Up {}  |  {} processes",
        load["one"].as_f64().unwrap_or(0.0),
        load["five"].as_f64().unwrap_or(0.0),
        load["fifteen"].as_f64().unwrap_or(0.0),
        format_uptime(uptime),
        processes
    );
    if let Some(battery) = data.get("battery").filter(|b| !b.is_null()) {
        let percent = battery["percent"].as_f64().unwrap_or(0.0);
        let state = battery["state"].as_str().unwrap_or("Unknown");
        let time = battery["time_to_empty_secs"].as_u64().unwrap_or(0);
        println!(
            "Battery {:.0}%  |  {}  |  {} remaining",
            percent,
            state,
            if time > 0 {
                format_uptime(time)
            } else {
                "—".into()
            }
        );
    }
    println!(
        "Net ↓ {}  ↑ {}  |  Disk R {}  W {}",
        format_bytes(network["rx_bytes_per_sec"].as_f64().unwrap_or(0.0)),
        format_bytes(network["tx_bytes_per_sec"].as_f64().unwrap_or(0.0)),
        format_bytes(disk["read_bytes_per_sec"].as_f64().unwrap_or(0.0)),
        format_bytes(disk["write_bytes_per_sec"].as_f64().unwrap_or(0.0)),
    );
    println!(
        "Root {} free of {} ({:.0}% used)",
        format_bytes(disk["root_free_bytes"].as_u64().unwrap_or(0) as f64),
        format_bytes(disk["root_total_bytes"].as_u64().unwrap_or(0) as f64),
        disk["root_used_percent"].as_f64().unwrap_or(0.0)
    );
}

fn format_uptime(seconds: u64) -> String {
    let days = seconds / 86_400;
    let hours = (seconds % 86_400) / 3_600;
    let minutes = (seconds % 3_600) / 60;
    if days > 0 {
        format!("{days}d {hours}h")
    } else if hours > 0 {
        format!("{hours}h {minutes}m")
    } else {
        format!("{minutes}m")
    }
}

fn print_action(event: &Value) -> Result<()> {
    let ok = event["ok"].as_bool().unwrap_or(false);
    let message = event["message"].as_str().unwrap_or("");
    if ok {
        println!("{message}");
        Ok(())
    } else {
        anyhow::bail!("{message}")
    }
}

async fn doctor() -> Result<()> {
    let dir = config::config_dir();
    let settings = Settings::load(&dir);
    let capabilities = Capabilities::detect();
    println!("onyx-core {}", onyx_core::VERSION);
    println!("config: {}", dir.display());
    println!("socket: {}", config::socket_path(&settings).display());
    println!("mode: {}", settings.general.mode);
    println!("theme: {}", settings.general.theme);
    println!(
        "bar: {} ({})",
        settings.shell.bar_layout, settings.shell.bar_position
    );
    println!("sample interval: {} ms", settings.sample_interval());
    println!(
        "update checks: {} every {} h",
        settings.backend.update_check_enabled, settings.backend.update_check_interval_hours
    );
    println!(
        "capabilities: {}",
        serde_json::to_string_pretty(&capabilities)?
    );
    Ok(())
}

fn print_help() {
    println!(
        "onyx-core {}\n\n\
Usage: onyx-core <command>\n\n\
Commands:\n\
  daemon [--config-dir DIR]   Run the system/config/Hyprland backend\n\
  status [--json]             Print a system snapshot\n\
  snapshot                    Print the full backend snapshot\n\
  get <target>                Get system, settings, wallpapers, weather, updates, hyprland, capabilities\n\
  ipc <json>                  Send a raw JSON request\n\
  wallpaper <path> [monitor]  Set a wallpaper\n\
  mode <mode>                 balanced, visual, minimal, gaming\n\
  profile <list|show|set|recommend>\n\
                              Profiles: list, show current, switch, hardware advice\n\
  theme <theme> [accent]      obsidian, ruby, purple, cream, titanium\n\
  reload                      Reload configuration\n\
  updates                     Print cached package update status\n\
  update-check                Check repositories now\n\
  update-install --confirm    Install approved updates (explicit confirmation)\n\
  power <action>              logout, lock, reboot, shutdown, suspend, hibernate\n\
  brightness <value>          brightnessctl value, e.g. 5%+ or 50%\n\
  volume <value>              wpctl value, e.g. 5%+ or 0.5\n\
  dispatch <command>          Hyprland dispatcher\n\
  list-wallpapers             List wallpapers\n\
  inspect [--shell]           Print hardware, desktop and dependency inspection\n\
                              (JSON, or key=value lines with --shell)\n\
  grub-info                   Print bootloader and GRUB inspection JSON\n\
  setup [options]             Persist installer/first-run setup choices\n\
  validate                    Validate persisted TOML configuration\n\
  doctor                      Print configuration and capabilities\n\
  version                     Print the version",
        onyx_core::VERSION
    );
}
