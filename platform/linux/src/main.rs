//! NovaPad Ultimate — Native Linux Adapter (X11 & Wayland aware)
//!
//! Zero external crates. Uses real Linux interfaces and honestly reports unavailable tools:
//! - Hardware telemetry: `/proc/meminfo`, `/proc/cpuinfo`, `/proc/uptime`, `/sys/class/power_supply`
//! - Session detection: `XDG_SESSION_TYPE` (X11 vs Wayland), `WAYLAND_DISPLAY`, `DISPLAY`
//! - Touchpad detection: `/proc/bus/input/devices`
//! - Actions via installed system utilities: `xdotool`, `wmctrl`, `pactl`, `brightnessctl`

use novapad_core::{built_in_presets, CapabilityStatus, VERSION};
use std::fs;
use std::process::Command;

fn has_cmd(name: &str) -> bool {
    Command::new("sh")
        .arg("-c")
        .arg(format!("command -v {} >/dev/null 2>&1", name))
        .status()
        .map(|s| s.success())
        .unwrap_or(false)
}

fn read_mem_gb() -> (f64, f64) {
    let text = fs::read_to_string("/proc/meminfo").unwrap_or_default();
    let mut total_kb = 0.0_f64;
    let mut avail_kb = 0.0_f64;
    for line in text.lines() {
        if line.starts_with("MemTotal:") {
            total_kb = line.split_whitespace().nth(1).and_then(|s| s.parse().ok()).unwrap_or(0.0);
        } else if line.starts_with("MemAvailable:") {
            avail_kb = line.split_whitespace().nth(1).and_then(|s| s.parse().ok()).unwrap_or(0.0);
        }
    }
    let total = total_kb / 1_048_576.0;
    let used = (total_kb - avail_kb).max(0.0) / 1_048_576.0;
    (used, total)
}

fn read_cpu_model() -> (String, usize) {
    let text = fs::read_to_string("/proc/cpuinfo").unwrap_or_default();
    let mut model = String::from("Unknown CPU");
    let mut cores = 0usize;
    for line in text.lines() {
        if line.starts_with("processor") {
            cores += 1;
        }
        if model == "Unknown CPU" && (line.starts_with("model name") || line.starts_with("Hardware")) {
            if let Some(val) = line.split(':').nth(1) {
                model = val.trim().to_string();
            }
        }
    }
    (model, cores.max(1))
}

fn read_battery() -> Option<(u32, String)> {
    let dir = fs::read_dir("/sys/class/power_supply").ok()?;
    for entry in dir.flatten() {
        let name = entry.file_name().to_string_lossy().to_string();
        if name.starts_with("BAT") {
            let cap = fs::read_to_string(entry.path().join("capacity"))
                .ok()
                .and_then(|s| s.trim().parse::<u32>().ok())?;
            let status = fs::read_to_string(entry.path().join("status"))
                .unwrap_or_else(|_| "Unknown".to_string())
                .trim()
                .to_string();
            return Some((cap, status));
        }
    }
    None
}

fn detect_touchpads() -> Vec<String> {
    let text = fs::read_to_string("/proc/bus/input/devices").unwrap_or_default();
    let mut pads = Vec::new();
    for line in text.lines() {
        if line.starts_with("N: Name=") {
            let lower = line.to_lowercase();
            if lower.contains("touchpad") || lower.contains("trackpad") || lower.contains("synaptics") || lower.contains("elan") {
                pads.push(line.trim_start_matches("N: Name=").trim_matches('"').to_string());
            }
        }
    }
    pads
}

fn session_type() -> String {
    if let Ok(s) = std::env::var("XDG_SESSION_TYPE") {
        return s;
    }
    if std::env::var("WAYLAND_DISPLAY").is_ok() {
        return "wayland".into();
    }
    if std::env::var("DISPLAY").is_ok() {
        return "x11".into();
    }
    "headless".into()
}

fn capabilities() -> Vec<CapabilityStatus> {
    let sess = session_type();
    let is_x11 = sess == "x11";
    let has_xdotool = has_cmd("xdotool");
    let has_wmctrl = has_cmd("wmctrl");
    let has_pactl = has_cmd("pactl");
    let has_bright = has_cmd("brightnessctl");
    let pads = detect_touchpads();

    vec![
        CapabilityStatus {
            name: "CPU / RAM / Battery Monitor",
            supported: fs::metadata("/proc/meminfo").is_ok(),
            detail: "Native /proc & /sys/class/power_supply telemetry".into(),
        },
        CapabilityStatus {
            name: "Touchpad Hardware Detection",
            supported: !pads.is_empty(),
            detail: if pads.is_empty() {
                "No touchpad found in /proc/bus/input/devices".into()
            } else {
                pads.join(", ")
            },
        },
        CapabilityStatus {
            name: "Middle-Click Injection",
            supported: is_x11 && has_xdotool,
            detail: if is_x11 && has_xdotool {
                "xdotool click 2".into()
            } else {
                format!("Requires X11 + xdotool (current session: {})", sess)
            },
        },
        CapabilityStatus {
            name: "Window Snapping",
            supported: is_x11 && has_wmctrl,
            detail: if is_x11 && has_wmctrl {
                "wmctrl active window resize".into()
            } else {
                format!("Wayland restricts global window repositioning (session: {})", sess)
            },
        },
        CapabilityStatus {
            name: "Volume Control (Edge/Gesture)",
            supported: has_pactl,
            detail: if has_pactl { "pactl @DEFAULT_SINK@".into() } else { "Install pulseaudio-utils (pactl)".into() },
        },
        CapabilityStatus {
            name: "Brightness Control (Edge/Gesture)",
            supported: has_bright,
            detail: if has_bright { "brightnessctl".into() } else { "Install brightnessctl".into() },
        },
        CapabilityStatus {
            name: "Force Touch Haptics",
            supported: false,
            detail: "macOS-only hardware actuator".into(),
        },
    ]
}

fn print_diagnostics() {
    let (cpu, cores) = read_cpu_model();
    let (ram_used, ram_total) = read_mem_gb();
    let sess = session_type();
    let pads = detect_touchpads();
    let battery = match read_battery() {
        Some((pct, st)) => format!("{}% ({})", pct, st),
        None => "Not present".into(),
    };
    println!("{{");
    println!("  \"app\": \"NovaPad Ultimate\",");
    println!("  \"platform\": \"linux\",");
    println!("  \"arch\": \"{}\",", std::env::consts::ARCH);
    println!("  \"version\": \"{}\",", VERSION);
    println!("  \"session_type\": \"{}\",", sess);
    println!("  \"cpu\": \"{}\",", cpu.replace('"', "\\\""));
    println!("  \"cpu_cores\": {},", cores);
    println!("  \"ram_used_gb\": {:.2},", ram_used);
    println!("  \"ram_total_gb\": {:.2},", ram_total);
    println!("  \"battery\": \"{}\",", battery);
    println!("  \"touchpads\": {:?}", pads);
    println!("}}");
}

fn run_cmd(prog: &str, args: &[&str]) -> bool {
    Command::new(prog).args(args).status().map(|s| s.success()).unwrap_or(false)
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--version") {
        println!("NovaPad Ultimate {} (Linux {})", VERSION, std::env::consts::ARCH);
        return;
    }
    if args.iter().any(|a| a == "--presets") {
        for p in built_in_presets() {
            println!("{}: {} — {}", p.id, p.name, p.description);
        }
        return;
    }
    if args.iter().any(|a| a == "--diagnostics") {
        print_diagnostics();
        return;
    }
    if args.iter().any(|a| a == "--capabilities") {
        for c in capabilities() {
            println!("{}", c);
        }
        return;
    }
    if args.iter().any(|a| a == "--middle-click") {
        let ok = run_cmd("xdotool", &["click", "2"]);
        println!("middle-click -> {}", if ok { "OK" } else { "UNAVAILABLE (requires X11 + xdotool)" });
        return;
    }
    if args.iter().any(|a| a == "--volume-up") {
        let ok = run_cmd("pactl", &["set-sink-volume", "@DEFAULT_SINK@", "+5%"]);
        println!("volume-up -> {}", if ok { "OK" } else { "UNAVAILABLE (install pactl)" });
        return;
    }
    if args.iter().any(|a| a == "--volume-down") {
        let ok = run_cmd("pactl", &["set-sink-volume", "@DEFAULT_SINK@", "-5%"]);
        println!("volume-down -> {}", if ok { "OK" } else { "UNAVAILABLE (install pactl)" });
        return;
    }
    if args.iter().any(|a| a == "--brightness-up") {
        let ok = run_cmd("brightnessctl", &["set", "+5%"]);
        println!("brightness-up -> {}", if ok { "OK" } else { "UNAVAILABLE (install brightnessctl)" });
        return;
    }
    if args.iter().any(|a| a == "--brightness-down") {
        let ok = run_cmd("brightnessctl", &["set", "5%-"]);
        println!("brightness-down -> {}", if ok { "OK" } else { "UNAVAILABLE (install brightnessctl)" });
        return;
    }

    println!("NovaPad Ultimate v{} — Linux Native Control Utility", VERSION);
    println!("Session: {} | Usage: novapad-linux [--version | --diagnostics | --capabilities | --presets | --middle-click | --volume-up | --volume-down | --brightness-up | --brightness-down]", session_type());
    println!();
    for c in capabilities() {
        println!("  {}", c);
    }
}
