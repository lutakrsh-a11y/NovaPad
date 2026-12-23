fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--version") {
        println!("NovaPad Ultimate {} (core CLI)", novapad_core::VERSION);
        return;
    }
    if args.iter().any(|a| a == "--presets") {
        for p in novapad_core::built_in_presets() {
            println!("{}: {} — {}", p.id, p.name, p.description);
        }
        return;
    }
    println!("NovaPad Ultimate v{}", novapad_core::VERSION);
    println!("Native platform binaries:");
    println!("  macOS:   NovaPad.app (SwiftUI Liquid Glass — Intel, Apple Silicon, Universal)");
    println!("  Windows: novapad-win.exe (Win32 APIs — Setup.exe & Portable ZIP)");
    println!("  Linux:   novapad-linux (X11/Wayland/evdev — AppImage, .deb, .rpm)");
}
