use std::collections::HashMap;
use std::ffi::CString;
use std::fs;
use std::path::{Path, PathBuf};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use serde::Serialize;

#[derive(Debug, Clone, Default, Serialize)]
pub struct CpuSnapshot {
    pub total_percent: f32,
    pub cores: Vec<f32>,
    pub model: String,
    pub logical_cores: u32,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct MemorySnapshot {
    pub total_kib: u64,
    pub used_kib: u64,
    pub available_kib: u64,
    pub percent: f32,
    pub swap_total_kib: u64,
    pub swap_used_kib: u64,
    pub swap_percent: f32,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct LoadSnapshot {
    pub one: f32,
    pub five: f32,
    pub fifteen: f32,
    pub runnable: u32,
    pub threads: u32,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct BatterySnapshot {
    pub percent: f32,
    pub state: String,
    pub power_w: f32,
    pub time_to_empty_secs: u64,
    pub time_to_full_secs: u64,
    pub health_percent: Option<f32>,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct InterfaceSnapshot {
    pub name: String,
    pub rx_bytes_per_sec: f64,
    pub tx_bytes_per_sec: f64,
    pub operstate: String,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct NetworkSnapshot {
    pub rx_bytes_per_sec: f64,
    pub tx_bytes_per_sec: f64,
    pub interfaces: Vec<InterfaceSnapshot>,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct DiskSnapshot {
    pub read_bytes_per_sec: f64,
    pub write_bytes_per_sec: f64,
    pub root_total_bytes: u64,
    pub root_free_bytes: u64,
    pub root_used_percent: f32,
    pub home_total_bytes: u64,
    pub home_free_bytes: u64,
    pub home_used_percent: f32,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct GpuSnapshot {
    pub name: String,
    pub busy_percent: Option<f32>,
    pub frequency_mhz: Option<u32>,
    pub max_frequency_mhz: Option<u32>,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct HostSnapshot {
    pub hostname: String,
    pub kernel: String,
    pub desktop: String,
    pub session_type: String,
    pub cpu_model: String,
    pub logical_cores: u32,
    pub total_memory_kib: u64,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct SystemSnapshot {
    pub timestamp_ms: u64,
    pub uptime_secs: u64,
    pub process_count: u32,
    pub cpu: CpuSnapshot,
    pub memory: MemorySnapshot,
    pub load: LoadSnapshot,
    pub temperature_c: Option<f32>,
    pub battery: Option<BatterySnapshot>,
    pub network: NetworkSnapshot,
    pub disk: DiskSnapshot,
    pub gpu: Option<GpuSnapshot>,
    pub host: HostSnapshot,
}

pub struct Sampler {
    previous_cpu: Option<Vec<(u64, u64)>>,
    previous_network: HashMap<String, (u64, u64)>,
    previous_disk: HashMap<String, (u64, u64)>,
    previous_sample: Instant,
    host: HostSnapshot,
}

impl Sampler {
    pub fn new() -> Self {
        Self {
            previous_cpu: Some(read_cpu_times()),
            previous_network: HashMap::new(),
            previous_disk: HashMap::new(),
            previous_sample: Instant::now(),
            host: read_host(),
        }
    }

    pub fn sample(&mut self) -> SystemSnapshot {
        let now = Instant::now();
        let elapsed = now
            .duration_since(self.previous_sample)
            .max(Duration::from_millis(250))
            .as_secs_f64();
        self.previous_sample = now;

        let cpu_times = read_cpu_times();
        let cpu = cpu_snapshot(&cpu_times, self.previous_cpu.as_deref());
        self.previous_cpu = Some(cpu_times);

        let memory = read_memory();
        let load = read_load();
        let network = read_network(&mut self.previous_network, elapsed);
        let disk = read_disk(&mut self.previous_disk, elapsed);
        let battery = read_battery();
        let gpu = read_gpu();

        SystemSnapshot {
            timestamp_ms: SystemTime::now()
                .duration_since(UNIX_EPOCH)
                .unwrap_or_default()
                .as_millis() as u64,
            uptime_secs: read_uptime(),
            process_count: count_processes(),
            cpu: CpuSnapshot {
                model: self.host.cpu_model.clone(),
                logical_cores: self.host.logical_cores,
                ..cpu
            },
            memory,
            load,
            temperature_c: read_temperature(),
            battery,
            network,
            disk,
            gpu,
            host: self.host.clone(),
        }
    }
}

impl Default for Sampler {
    fn default() -> Self {
        Self::new()
    }
}

fn read_host() -> HostSnapshot {
    let cpu_model = fs::read_to_string("/proc/cpuinfo")
        .ok()
        .and_then(|s| {
            s.lines()
                .find(|l| l.starts_with("model name"))
                .and_then(|l| l.split_once(':'))
                .map(|(_, v)| v.trim().to_string())
        })
        .unwrap_or_else(|| "unknown CPU".into());
    let logical_cores = std::thread::available_parallelism()
        .map(|n| n.get() as u32)
        .unwrap_or(1);
    HostSnapshot {
        hostname: fs::read_to_string("/proc/sys/kernel/hostname")
            .map(|s| s.trim().to_string())
            .unwrap_or_else(|_| "localhost".into()),
        kernel: fs::read_to_string("/proc/sys/kernel/osrelease")
            .map(|s| s.trim().to_string())
            .unwrap_or_default(),
        desktop: std::env::var("XDG_CURRENT_DESKTOP").unwrap_or_else(|_| "Onyx".into()),
        session_type: std::env::var("XDG_SESSION_TYPE").unwrap_or_else(|_| "wayland".into()),
        cpu_model,
        logical_cores,
        total_memory_kib: read_memory().total_kib,
    }
}

fn read_cpu_times() -> Vec<(u64, u64)> {
    let Ok(text) = fs::read_to_string("/proc/stat") else {
        return vec![(0, 1)];
    };
    let mut out = Vec::new();
    for line in text.lines() {
        if !line.starts_with("cpu") {
            continue;
        }
        let mut fields = line.split_whitespace();
        let _name = fields.next();
        let values: Vec<u64> = fields.filter_map(|v| v.parse().ok()).collect();
        if values.len() < 4 {
            continue;
        }
        let idle = values[3] + values.get(4).copied().unwrap_or(0);
        let total: u64 = values.iter().take(8).sum();
        out.push((total.saturating_sub(idle), total));
    }
    if out.is_empty() {
        out.push((0, 1));
    }
    out
}

fn cpu_snapshot(current: &[(u64, u64)], previous: Option<&[(u64, u64)]>) -> CpuSnapshot {
    let mut cores = Vec::with_capacity(current.len().saturating_sub(1));
    let mut total_busy = 0u64;
    let mut total_ticks = 0u64;
    for (i, (busy, total)) in current.iter().enumerate() {
        let (prev_busy, prev_total) = previous
            .and_then(|p| p.get(i))
            .copied()
            .unwrap_or((*busy, total.saturating_sub(1)));
        let delta_busy = busy.saturating_sub(prev_busy);
        let delta_total = total.saturating_sub(prev_total).max(1);
        let percent = (delta_busy as f64 / delta_total as f64 * 100.0) as f32;
        if i == 0 {
            total_busy = delta_busy;
            total_ticks = delta_total;
        } else {
            cores.push(percent.clamp(0.0, 100.0));
        }
    }
    let total_percent = if total_ticks > 0 {
        (total_busy as f64 / total_ticks as f64 * 100.0) as f32
    } else {
        0.0
    };
    CpuSnapshot {
        total_percent: total_percent.clamp(0.0, 100.0),
        cores,
        model: String::new(),
        logical_cores: 0,
    }
}

fn read_memory() -> MemorySnapshot {
    let text = fs::read_to_string("/proc/meminfo").unwrap_or_default();
    let mut map = HashMap::new();
    for line in text.lines() {
        if let Some((key, rest)) = line.split_once(':') {
            if let Some(value) = rest
                .split_whitespace()
                .next()
                .and_then(|v| v.parse::<u64>().ok())
            {
                map.insert(key.trim().to_string(), value);
            }
        }
    }
    let total = *map.get("MemTotal").unwrap_or(&0);
    let available = *map.get("MemAvailable").unwrap_or(&0);
    let used = total.saturating_sub(available);
    let swap_total = *map.get("SwapTotal").unwrap_or(&0);
    let swap_free = *map.get("SwapFree").unwrap_or(&0);
    MemorySnapshot {
        total_kib: total,
        used_kib: used,
        available_kib: available,
        percent: percent(used, total),
        swap_total_kib: swap_total,
        swap_used_kib: swap_total.saturating_sub(swap_free),
        swap_percent: percent(swap_total.saturating_sub(swap_free), swap_total),
    }
}

fn read_load() -> LoadSnapshot {
    let text = fs::read_to_string("/proc/loadavg").unwrap_or_default();
    let mut fields = text.split_whitespace();
    let one = fields.next().and_then(|v| v.parse().ok()).unwrap_or(0.0);
    let five = fields.next().and_then(|v| v.parse().ok()).unwrap_or(0.0);
    let fifteen = fields.next().and_then(|v| v.parse().ok()).unwrap_or(0.0);
    let tasks = fields.next().unwrap_or("0/0");
    let (runnable, threads) = tasks
        .split_once('/')
        .map(|(a, b)| (a.parse().unwrap_or(0), b.parse().unwrap_or(0)))
        .unwrap_or((0, 0));
    LoadSnapshot {
        one,
        five,
        fifteen,
        runnable,
        threads,
    }
}

fn read_uptime() -> u64 {
    fs::read_to_string("/proc/uptime")
        .ok()
        .and_then(|s| s.split_whitespace().next()?.parse::<f64>().ok())
        .unwrap_or(0.0) as u64
}

fn count_processes() -> u32 {
    fs::read_dir("/proc")
        .map(|dir| {
            dir.filter_map(|e| e.ok())
                .filter(|e| {
                    e.file_name()
                        .to_string_lossy()
                        .chars()
                        .all(|c| c.is_ascii_digit())
                })
                .count() as u32
        })
        .unwrap_or(0)
}

fn percent(part: u64, total: u64) -> f32 {
    if total == 0 {
        0.0
    } else {
        ((part as f64 / total as f64) * 100.0).clamp(0.0, 100.0) as f32
    }
}

fn read_network(previous: &mut HashMap<String, (u64, u64)>, elapsed: f64) -> NetworkSnapshot {
    let Ok(text) = fs::read_to_string("/proc/net/dev") else {
        return NetworkSnapshot::default();
    };
    let mut interfaces = Vec::new();
    let mut total_rx = 0.0;
    let mut total_tx = 0.0;
    for line in text.lines().skip(2) {
        let Some((name, rest)) = line.split_once(':') else {
            continue;
        };
        let name = name.trim().to_string();
        if name == "lo" {
            continue;
        }
        let fields: Vec<u64> = rest
            .split_whitespace()
            .filter_map(|v| v.parse().ok())
            .collect();
        if fields.len() < 9 {
            continue;
        }
        let rx = fields[0];
        let tx = fields[8];
        let (prev_rx, prev_tx) = previous.get(&name).copied().unwrap_or((rx, tx));
        let rx_rate = rx.saturating_sub(prev_rx) as f64 / elapsed;
        let tx_rate = tx.saturating_sub(prev_tx) as f64 / elapsed;
        previous.insert(name.clone(), (rx, tx));
        total_rx += rx_rate;
        total_tx += tx_rate;
        interfaces.push(InterfaceSnapshot {
            name: name.clone(),
            rx_bytes_per_sec: rx_rate,
            tx_bytes_per_sec: tx_rate,
            operstate: fs::read_to_string(format!("/sys/class/net/{name}/operstate"))
                .map(|s| s.trim().to_string())
                .unwrap_or_else(|_| "unknown".into()),
        });
    }
    interfaces.sort_by(|a, b| a.name.cmp(&b.name));
    NetworkSnapshot {
        rx_bytes_per_sec: total_rx,
        tx_bytes_per_sec: total_tx,
        interfaces,
    }
}

fn read_disk(previous: &mut HashMap<String, (u64, u64)>, elapsed: f64) -> DiskSnapshot {
    let mut read_rate = 0.0;
    let mut write_rate = 0.0;
    if let Ok(text) = fs::read_to_string("/proc/diskstats") {
        for line in text.lines() {
            let fields: Vec<&str> = line.split_whitespace().collect();
            if fields.len() < 10 {
                continue;
            }
            let name = fields[2];
            if !is_physical_disk(name) {
                continue;
            }
            let sectors_read: u64 = fields[5].parse().unwrap_or(0);
            let sectors_written: u64 = fields[9].parse().unwrap_or(0);
            let (prev_read, prev_write) = previous
                .get(name)
                .copied()
                .unwrap_or((sectors_read, sectors_written));
            read_rate += sectors_read.saturating_sub(prev_read) as f64 * 512.0 / elapsed;
            write_rate += sectors_written.saturating_sub(prev_write) as f64 * 512.0 / elapsed;
            previous.insert(name.to_string(), (sectors_read, sectors_written));
        }
    }
    let root = disk_usage("/");
    let home = std::env::var("HOME")
        .ok()
        .map(|h| disk_usage(&h))
        .unwrap_or_default();
    DiskSnapshot {
        read_bytes_per_sec: read_rate,
        write_bytes_per_sec: write_rate,
        root_total_bytes: root.0,
        root_free_bytes: root.1,
        root_used_percent: percent(root.0.saturating_sub(root.1), root.0),
        home_total_bytes: home.0,
        home_free_bytes: home.1,
        home_used_percent: percent(home.0.saturating_sub(home.1), home.0),
    }
}

fn is_physical_disk(name: &str) -> bool {
    let n = name.as_bytes();
    if name.starts_with("nvme") {
        return name.matches('n').count() >= 2 && !name.contains('p');
    }
    if name.starts_with("mmcblk") {
        return !name.contains('p');
    }
    if name.starts_with("sd") || name.starts_with("vd") || name.starts_with("xvd") {
        return n.last().is_some_and(|c| c.is_ascii_alphabetic());
    }
    false
}

fn disk_usage(path: &str) -> (u64, u64) {
    let Ok(c_path) = CString::new(path) else {
        return (0, 0);
    };
    let mut stat: libc::statvfs = unsafe { std::mem::zeroed() };
    let rc = unsafe { libc::statvfs(c_path.as_ptr(), &mut stat) };
    if rc != 0 {
        return (0, 0);
    }
    let block = stat.f_frsize;
    (stat.f_blocks * block, stat.f_bavail * block)
}

fn read_battery() -> Option<BatterySnapshot> {
    let entries = fs::read_dir("/sys/class/power_supply").ok()?;
    let mut batteries = Vec::new();
    for entry in entries.filter_map(|e| e.ok()) {
        let path = entry.path();
        let kind = fs::read_to_string(path.join("type")).unwrap_or_default();
        if kind.trim() != "Battery" {
            continue;
        }
        batteries.push(path);
    }
    if batteries.is_empty() {
        return None;
    }
    let mut percent_sum = 0.0;
    let mut count = 0.0;
    let mut power_w = 0.0;
    let mut state = "Unknown".to_string();
    let mut time_to_empty = 0u64;
    let mut time_to_full = 0u64;
    let mut health = None;
    for path in batteries {
        if let Some(p) = read_number(&path.join("capacity")) {
            percent_sum += p;
            count += 1.0;
        }
        if let Some(p) = read_number(&path.join("power_now")) {
            power_w += p / 1_000_000.0;
        }
        if let Ok(s) = fs::read_to_string(path.join("status")) {
            state = s.trim().to_string();
        }
        if let Some(energy) = read_number(&path.join("energy_now")) {
            if let Some(power) = read_number(&path.join("power_now")) {
                if power > 0.0 {
                    let hours = energy / power;
                    if state == "Discharging" {
                        time_to_empty = (hours * 3600.0) as u64;
                    } else if state == "Charging" {
                        time_to_full = (hours * 3600.0) as u64;
                    }
                }
            }
        }
        if let (Some(full), Some(design)) = (
            read_number(&path.join("energy_full")),
            read_number(&path.join("energy_full_design")),
        ) {
            if design > 0.0 {
                health = Some((full / design * 100.0).clamp(0.0, 100.0) as f32);
            }
        }
    }
    Some(BatterySnapshot {
        percent: if count > 0.0 {
            (percent_sum / count) as f32
        } else {
            0.0
        },
        state,
        power_w: power_w as f32,
        time_to_empty_secs: time_to_empty,
        time_to_full_secs: time_to_full,
        health_percent: health,
    })
}

fn read_number(path: &Path) -> Option<f64> {
    fs::read_to_string(path).ok()?.trim().parse().ok()
}

fn read_temperature() -> Option<f32> {
    let mut best: Option<f32> = None;
    if let Ok(entries) = fs::read_dir("/sys/class/thermal") {
        for entry in entries.filter_map(|e| e.ok()) {
            let path = entry.path();
            if !path
                .file_name()
                .and_then(|n| n.to_str())
                .is_some_and(|n| n.starts_with("thermal_zone"))
            {
                continue;
            }
            if let Some(raw) = read_number(&path.join("temp")) {
                let c = (raw / 1000.0) as f32;
                if (0.0..=125.0).contains(&c) {
                    best = Some(best.map_or(c, |b| b.max(c)));
                }
            }
        }
    }
    if let Ok(entries) = fs::read_dir("/sys/class/hwmon") {
        for entry in entries.filter_map(|e| e.ok()) {
            let dir = entry.path();
            if let Ok(files) = fs::read_dir(&dir) {
                for file in files.filter_map(|f| f.ok()) {
                    let name = file.file_name().to_string_lossy().to_string();
                    if !name.starts_with("temp") || !name.ends_with("_input") {
                        continue;
                    }
                    if let Some(raw) = read_number(&file.path()) {
                        let c = (raw / 1000.0) as f32;
                        if (0.0..=125.0).contains(&c) {
                            best = Some(best.map_or(c, |b| b.max(c)));
                        }
                    }
                }
            }
        }
    }
    best
}

fn read_gpu() -> Option<GpuSnapshot> {
    let entries = fs::read_dir("/sys/class/drm").ok()?;
    for entry in entries.filter_map(|e| e.ok()) {
        let name = entry.file_name().to_string_lossy().to_string();
        if !name.starts_with("card") || name.contains('-') {
            continue;
        }
        let device = entry.path().join("device");
        let busy = read_number(&device.join("gpu_busy_percent")).map(|v| v as f32);
        let freq = read_number(&entry.path().join("gt_cur_freq_mhz")).map(|v| v as u32);
        let max_freq = read_number(&entry.path().join("gt_max_freq_mhz")).map(|v| v as u32);
        let label = fs::read_to_string(device.join("uevent"))
            .ok()
            .and_then(|s| {
                s.lines()
                    .find_map(|l| l.strip_prefix("DRIVER=").map(|v| v.to_string()))
            })
            .unwrap_or_else(|| name.clone());
        return Some(GpuSnapshot {
            name: label,
            busy_percent: busy,
            frequency_mhz: freq,
            max_frequency_mhz: max_freq,
        });
    }
    None
}

pub fn format_bytes(value: f64) -> String {
    const UNITS: [&str; 6] = ["B", "KiB", "MiB", "GiB", "TiB", "PiB"];
    let mut value = value.max(0.0);
    let mut unit = 0;
    while value >= 1024.0 && unit < UNITS.len() - 1 {
        value /= 1024.0;
        unit += 1;
    }
    format!("{value:.1} {}", UNITS[unit])
}

pub fn default_wallpaper_dir() -> PathBuf {
    let home = std::env::var("HOME").unwrap_or_else(|_| ".".into());
    PathBuf::from(home).join("Pictures/onyx/wallpapers")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn cpu_percent_uses_deltas() {
        let prev = vec![(100, 200), (50, 100)];
        let cur = vec![(150, 300), (60, 120)];
        let snap = cpu_snapshot(&cur, Some(&prev));
        assert!((snap.total_percent - 50.0).abs() < 0.01);
        assert_eq!(snap.cores.len(), 1);
        assert!((snap.cores[0] - 50.0).abs() < 0.01);
    }

    #[test]
    fn cpu_percent_never_exceeds_bounds() {
        let snap = cpu_snapshot(&[(1, 1)], None);
        assert!(snap.total_percent <= 100.0);
    }

    #[test]
    fn physical_disk_filter() {
        assert!(is_physical_disk("sda"));
        assert!(is_physical_disk("nvme0n1"));
        assert!(!is_physical_disk("sda1"));
        assert!(!is_physical_disk("nvme0n1p1"));
        assert!(!is_physical_disk("loop0"));
    }

    #[test]
    fn byte_formatting() {
        assert_eq!(format_bytes(0.0), "0.0 B");
        assert_eq!(format_bytes(1024.0), "1.0 KiB");
    }

    #[test]
    fn sampler_produces_snapshot() {
        let mut sampler = Sampler::new();
        let snap = sampler.sample();
        assert!(snap.memory.total_kib > 0);
        assert!(!snap.host.hostname.is_empty());
    }
}
