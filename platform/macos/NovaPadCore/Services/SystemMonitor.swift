import Darwin
import Foundation
import IOKit.ps

public struct HardwareSnapshot: Codable, Equatable, Sendable {
    public let cpuBrand: String
    public let cpuCores: Int
    public let cpuUsagePercent: Double
    public let ramUsedGB: Double
    public let ramTotalGB: Double
    public let ramUsagePercent: Double
    public let batteryPresent: Bool
    public let batteryPercent: Int
    public let batteryCharging: Bool
    public let powerSource: String
    public let uptimeSeconds: TimeInterval

    public init(
        cpuBrand: String,
        cpuCores: Int,
        cpuUsagePercent: Double,
        ramUsedGB: Double,
        ramTotalGB: Double,
        ramUsagePercent: Double,
        batteryPresent: Bool,
        batteryPercent: Int,
        batteryCharging: Bool,
        powerSource: String,
        uptimeSeconds: TimeInterval
    ) {
        self.cpuBrand = cpuBrand
        self.cpuCores = cpuCores
        self.cpuUsagePercent = cpuUsagePercent
        self.ramUsedGB = ramUsedGB
        self.ramTotalGB = ramTotalGB
        self.ramUsagePercent = ramUsagePercent
        self.batteryPresent = batteryPresent
        self.batteryPercent = batteryPercent
        self.batteryCharging = batteryCharging
        self.powerSource = powerSource
        self.uptimeSeconds = uptimeSeconds
    }

    public var uptimeFormatted: String {
        let total = Int(uptimeSeconds)
        let days = total / 86400
        let hours = (total % 86400) / 3600
        let mins = (total % 3600) / 60
        if days > 0 { return "\(days)d \(hours)h \(mins)m" }
        if hours > 0 { return "\(hours)h \(mins)m" }
        return "\(mins)m"
    }
}

/// Real macOS hardware telemetry using Mach host_statistics, sysctl, and IOKit power sources.
/// Zero simulated or hardcoded numbers.
public final class SystemMonitor {
    private var prevCPU: host_cpu_load_info?

    public init() {}

    public func sample() -> HardwareSnapshot {
        let cpuBrand = sysctlString("machdep.cpu.brand_string")
            ?? sysctlString("hw.model")
            ?? "Apple Mac Processor"
        let cores = ProcessInfo.processInfo.processorCount
        let cpuUsage = readCPUUsagePercent()
        let (usedGB, totalGB, ramPct) = readMemoryUsage()
        let battery = readBatteryInfo()
        let uptime = ProcessInfo.processInfo.systemUptime

        return HardwareSnapshot(
            cpuBrand: cpuBrand,
            cpuCores: cores,
            cpuUsagePercent: cpuUsage,
            ramUsedGB: usedGB,
            ramTotalGB: totalGB,
            ramUsagePercent: ramPct,
            batteryPresent: battery.present,
            batteryPercent: battery.percent,
            batteryCharging: battery.charging,
            powerSource: battery.source,
            uptimeSeconds: uptime
        )
    }

    private func readCPUUsagePercent() -> Double {
        var size = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        var load = host_cpu_load_info()
        let result = withUnsafeMutablePointer(to: &load) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &size)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }

        defer { prevCPU = load }
        guard let prev = prevCPU else {
            let user = Double(load.cpu_ticks.0)
            let sys = Double(load.cpu_ticks.1)
            let idle = Double(load.cpu_ticks.2)
            let nice = Double(load.cpu_ticks.3)
            let total = user + sys + idle + nice
            return total > 0 ? min(100, max(0, ((user + sys + nice) / total) * 100.0)) : 0
        }

        let user = Double(load.cpu_ticks.0 &- prev.cpu_ticks.0)
        let sys = Double(load.cpu_ticks.1 &- prev.cpu_ticks.1)
        let idle = Double(load.cpu_ticks.2 &- prev.cpu_ticks.2)
        let nice = Double(load.cpu_ticks.3 &- prev.cpu_ticks.3)
        let total = user + sys + idle + nice
        guard total > 0 else { return 0 }
        return min(100, max(0, ((user + sys + nice) / total) * 100.0))
    }

    private func readMemoryUsage() -> (Double, Double, Double) {
        let totalBytes = Double(ProcessInfo.processInfo.physicalMemory)
        let totalGB = totalBytes / 1_073_741_824.0

        var vmStats = vm_statistics64()
        var size = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &vmStats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &size)
            }
        }
        guard result == KERN_SUCCESS else {
            return (0, totalGB, 0)
        }

        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let active = Double(vmStats.active_count) * Double(pageSize)
        let wired = Double(vmStats.wire_count) * Double(pageSize)
        let compressed = Double(vmStats.compressor_page_count) * Double(pageSize)
        let usedBytes = active + wired + compressed
        let usedGB = usedBytes / 1_073_741_824.0
        let pct = totalBytes > 0 ? min(100, max(0, (usedBytes / totalBytes) * 100.0)) : 0
        return (usedGB, totalGB, pct)
    }

    private func readBatteryInfo() -> (present: Bool, percent: Int, charging: Bool, source: String) {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else {
            return (false, 0, false, "AC Power")
        }

        for ps in sources {
            guard let desc = IOPSGetPowerSourceDescription(blob, ps)?.takeUnretainedValue() as? [String: Any] else {
                continue
            }
            let type = desc[kIOPSTypeKey as String] as? String ?? ""
            if type == kIOPSInternalBatteryType as String {
                let current = desc[kIOPSCurrentCapacityKey as String] as? Int ?? 0
                let maxCap = desc[kIOPSMaxCapacityKey as String] as? Int ?? 100
                let pct = maxCap > 0 ? Int((Double(current) / Double(maxCap)) * 100.0) : current
                let charging = desc[kIOPSIsChargingKey as String] as? Bool ?? false
                let state = desc[kIOPSPowerSourceStateKey as String] as? String ?? "AC Power"
                return (true, pct, charging, state)
            }
        }
        return (false, 0, false, "AC Power")
    }

    private func sysctlString(_ name: String) -> String? {
        var size: Int = 0
        sysctlbyname(name, nil, &size, nil, 0)
        guard size > 0 else { return nil }
        var buf = [CChar](repeating: 0, count: size)
        sysctlbyname(name, &buf, &size, nil, 0)
        return String(cString: buf)
    }
}
