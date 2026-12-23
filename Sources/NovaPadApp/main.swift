import AppKit
import Foundation
import NovaPadCore

let novaPadVersion = "1.0.1"

let args = CommandLine.arguments

if args.contains("--version") {
    let arch = ArchitectureInfo.current
    print("NovaPad \(novaPadVersion) (\(arch.friendlyName))")
    exit(0)
}

if args.contains("--diagnostics") {
    let report = DiagnosticsReport.collect(version: novaPadVersion)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    if let data = try? encoder.encode(report) {
        print(String(decoding: data, as: UTF8.self))
        exit(0)
    } else {
        fputs("Failed to encode diagnostics report\n", stderr)
        exit(1)
    }
}

if args.contains("--export-config") {
    let store = ConfigStore()
    if let json = try? store.jsonString(for: .default) {
        print(json)
        exit(0)
    } else {
        fputs("Failed to export default config\n", stderr)
        exit(1)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
// Regular activation policy ensures Dock icon + visible window appear on launch
app.setActivationPolicy(.regular)
app.run()
