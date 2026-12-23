import AppKit
import NovaPadCore
import SwiftUI

enum NovaSidebarPage: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case gestureStudio = "Gesture Studio"
    case trackpadControls = "Trackpad Controls"
    case edgeControls = "Edge Controls"
    case windowManager = "Window Manager"
    case automationStudio = "Automation Studio"
    case deviceMonitor = "Device Monitor"
    case appearance = "Appearance"
    case settings = "Settings"
    case diagnostics = "Diagnostics"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .overview: return "sparkles"
        case .gestureStudio: return "hand.draw.fill"
        case .trackpadControls: return "rectangle.and.hand.point.up.left.filled"
        case .edgeControls: return "slider.vertical.3"
        case .windowManager: return "uiwindow.split.2x1"
        case .automationStudio: return "bolt.horizontal.circle.fill"
        case .deviceMonitor: return "cpu.fill"
        case .appearance: return "paintpalette.fill"
        case .settings: return "gearshape.fill"
        case .diagnostics: return "stethoscope"
        }
    }
    static func fromCLI(_ name: String?) -> NovaSidebarPage {
        switch name {
        case "gestures", "gesture": return .gestureStudio
        case "trackpad", "controls": return .trackpadControls
        case "edges", "edge": return .edgeControls
        case "windows", "window": return .windowManager
        case "automation", "presets": return .automationStudio
        case "monitor", "device": return .deviceMonitor
        case "appearance", "theme": return .appearance
        case "settings": return .settings
        case "diagnostics", "logs": return .diagnostics
        default: return .overview
        }
    }
}

struct NovaPadView: View {
    @ObservedObject var viewModel: NovaPadViewModel
    @State private var selectedPage: NovaSidebarPage = NovaSidebarPage.fromCLI(initialPageName)

    // Gesture Studio creation state
    @State private var newRuleName = ""
    @State private var newRuleFingers = 3
    @State private var newRuleIsSwipe = false
    @State private var newRuleDirection: SwipeDirection = .up
    @State private var newRuleActionKind = "Mission Control"
    @State private var newRuleBundleFilter = ""

    // Automation Studio custom runners
    @State private var customShellCmd = ""
    @State private var customAppBundle = "com.apple.Safari"

    private var palette: NovaPalette {
        NovaPalette(mode: viewModel.config.appearance.theme, accentPreset: viewModel.config.appearance.accent)
    }

    var body: some View {
        ZStack {
            palette.backgroundGradient.ignoresSafeArea()

            // Subtle ambient Aurora glow orbs
            GeometryReader { geo in
                Circle()
                    .fill(palette.accent.opacity(palette.isLight ? 0.14 : 0.12))
                    .frame(width: 380, height: 380)
                    .blur(radius: 90)
                    .position(x: geo.size.width * 0.85, y: 60)

                Circle()
                    .fill(palette.secondaryAccent.opacity(palette.isLight ? 0.12 : 0.11))
                    .frame(width: 360, height: 360)
                    .blur(radius: 100)
                    .position(x: geo.size.width * 0.18, y: geo.size.height * 0.9)
            }
            .ignoresSafeArea()

            HStack(spacing: 0) {
                sidebar
                Divider().opacity(0.18)
                mainContent
            }
        }
        .preferredColorScheme(palette.colorScheme)
        .frame(minWidth: 820, minHeight: 580)
    }

    // MARK: - Sidebar
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Brand header (with space for macOS traffic lights)
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [palette.accent, palette.secondaryAccent],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 36, height: 36)
                    Image(systemName: "rectangle.and.hand.point.up.left.filled")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("NovaPad")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(palette.primaryText)
                    Text("ULTIMATE • v\(novaPadVersion)")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(palette.accent)
                }
                Spacer()
            }
            .padding(.top, 30)
            .padding(.bottom, 12)
            .padding(.horizontal, 14)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 4) {
                    ForEach(NovaSidebarPage.allCases) { page in
                        let active = selectedPage == page
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                selectedPage = page
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: page.icon)
                                    .font(.system(size: 13, weight: .semibold))
                                    .frame(width: 18)
                                Text(page.rawValue)
                                    .font(.system(size: 12.5, weight: active ? .semibold : .medium, design: .rounded))
                                Spacer()
                                if active {
                                    Circle()
                                        .fill(palette.accent)
                                        .frame(width: 6, height: 6)
                                }
                            }
                            .foregroundColor(active ? palette.primaryText : palette.secondaryText)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8.5)
                            .background(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(active ? palette.accent.opacity(palette.isLight ? 0.18 : 0.16) : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .stroke(active ? palette.accent.opacity(0.42) : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
            }

            Spacer()

            // Live engine quick toggle pill
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Circle()
                        .fill(viewModel.engineRunning ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(viewModel.engineRunning ? "Engine Live" : "Engine Paused")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(palette.primaryText)
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { viewModel.config.engineEnabled },
                        set: { _ in viewModel.toggleEngine() }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .scaleEffect(0.75)
                    .tint(palette.accent)
                }
                Text(viewModel.diagnostics.architecture.friendlyName)
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundColor(palette.secondaryText)
                    .lineLimit(1)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(palette.subtleFill))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(palette.cardBorder, lineWidth: 1))
            .padding(10)
        }
        .frame(width: 224)
        .background(palette.sidebarFill)
    }

    // MARK: - Main Content
    private var mainContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top bar
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(selectedPage.rawValue)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(palette.primaryText)
                    Text("Preset: \(viewModel.config.activePresetName)  •  \(viewModel.diagnostics.modelIdentifier)")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(palette.secondaryText)
                }
                Spacer()
                if let banner = viewModel.statusBanner {
                    Text(banner)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(palette.accent.opacity(0.85)))
                        .transition(.opacity)
                }
                Button {
                    viewModel.refreshDiagnostics()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.primaryText)
                        .padding(8)
                        .background(Circle().fill(palette.subtleFill))
                }
                .buttonStyle(.plain)
                .help("Refresh hardware & diagnostics")
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)
            .padding(.bottom, 14)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch selectedPage {
                    case .overview: overviewPage
                    case .gestureStudio: gestureStudioPage
                    case .trackpadControls: trackpadControlsPage
                    case .edgeControls: edgeControlsPage
                    case .windowManager: windowManagerPage
                    case .automationStudio: automationStudioPage
                    case .deviceMonitor: deviceMonitorPage
                    case .appearance: appearancePage
                    case .settings: settingsPage
                    case .diagnostics: diagnosticsPage
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - 1. Overview Page
    private var overviewPage: some View {
        VStack(spacing: 16) {
            if !viewModel.diagnostics.accessibilityTrusted {
                GlassCard(palette: palette, title: "Accessibility Permission Required", icon: "exclamationmark.shield.fill") {
                    HStack {
                        Text("Grant Accessibility access so NovaPad can dispatch window snaps, middle-clicks, media controls, and scroll tuning.")
                            .font(.system(size: 12))
                            .foregroundColor(palette.secondaryText)
                        Spacer()
                        Button("Grant Access") {
                            viewModel.requestAccessibilityPermission()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(palette.accent)
                    }
                }
            }

            // Real-time Trackpad Radar
            GlassCard(palette: palette, title: "Live Trackpad Radar", icon: "dot.radiowaves.left.and.right") {
                HStack {
                    Text(viewModel.lastEventLabel)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(palette.primaryText)
                    Spacer()
                    Text("\(viewModel.liveContacts.count) active touch(es)")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(viewModel.liveContacts.isEmpty ? palette.secondaryText : palette.accent)
                }

                GeometryReader { geo in
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.black.opacity(palette.isLight ? 0.12 : 0.42))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(palette.accent.opacity(0.32), lineWidth: 1)
                            )

                        if viewModel.config.edgeSliders.enabled {
                            let edgeW = max(18, geo.size.width * CGFloat(viewModel.config.edgeSliders.edgeWidth))
                            HStack {
                                Rectangle()
                                    .fill(palette.accent.opacity(0.16))
                                    .frame(width: edgeW)
                                    .overlay(
                                        Text(viewModel.config.edgeSliders.leftTarget.rawValue.prefix(3).uppercased())
                                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                                            .foregroundColor(palette.accent)
                                    )
                                Spacer()
                                Rectangle()
                                    .fill(palette.secondaryAccent.opacity(0.16))
                                    .frame(width: edgeW)
                                    .overlay(
                                        Text(viewModel.config.edgeSliders.rightTarget.rawValue.prefix(3).uppercased())
                                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                                            .foregroundColor(palette.secondaryAccent)
                                    )
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        if viewModel.liveContacts.isEmpty {
                            Text("Touch, tap, or slide on your MacBook trackpad to stream live contacts")
                                .font(.system(size: 12))
                                .foregroundColor(palette.secondaryText)
                        } else {
                            ForEach(viewModel.liveContacts, id: \.fingerID) { c in
                                let x = CGFloat(c.position.x) * geo.size.width
                                let y = (1.0 - CGFloat(c.position.y)) * geo.size.height
                                ZStack {
                                    if viewModel.config.appearance.radarGlowEnabled {
                                        Circle()
                                            .fill(palette.accent.opacity(0.28))
                                            .frame(width: 44, height: 44)
                                            .blur(radius: 6)
                                    }
                                    Circle()
                                        .fill(palette.accent)
                                        .frame(width: 18, height: 18)
                                        .overlay(
                                            Circle().stroke(Color.white.opacity(0.85), lineWidth: 1.5)
                                        )
                                }
                                .position(x: x, y: y)
                            }
                        }
                    }
                }
                .frame(height: 155)
            }

            // Real live hardware rings
            HStack(spacing: 14) {
                GlassCard(palette: palette) {
                    MetricRing(
                        value: viewModel.hardware.cpuUsagePercent,
                        title: "CPU Load",
                        subtitle: "\(viewModel.hardware.cpuCores) cores",
                        color: palette.accent,
                        palette: palette
                    )
                }
                GlassCard(palette: palette) {
                    MetricRing(
                        value: viewModel.hardware.ramUsagePercent,
                        title: "Memory",
                        subtitle: String(format: "%.1f / %.0f GB", viewModel.hardware.ramUsedGB, viewModel.hardware.ramTotalGB),
                        color: palette.secondaryAccent,
                        palette: palette
                    )
                }
                GlassCard(palette: palette) {
                    MetricRing(
                        value: viewModel.hardware.batteryPresent ? Double(viewModel.hardware.batteryPercent) : 100,
                        title: viewModel.hardware.batteryPresent ? "Battery" : "Power",
                        subtitle: viewModel.hardware.batteryPresent
                            ? (viewModel.hardware.batteryCharging ? "Charging" : viewModel.hardware.powerSource)
                            : "AC Power",
                        color: viewModel.hardware.batteryPercent > 20 ? .green : .orange,
                        palette: palette
                    )
                }
            }

            // Unified module status grid
            GlassCard(palette: palette, title: "Active Engine Modules", icon: "square.grid.2x2.fill") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    modulePill("Glide Edge Sliders", active: viewModel.config.edgeSliders.enabled)
                    modulePill("MiddleClick (\(viewModel.config.middleClickDrag.middleClickFingers)-Finger Tap)", active: viewModel.config.middleClickDrag.middleClickEnabled)
                    modulePill("MiddleDrag CAD Pan", active: viewModel.config.middleClickDrag.middleDragEnabled)
                    modulePill("Linear Scroll Tuning", active: viewModel.config.linearTuning.disableScrollAcceleration || viewModel.config.linearTuning.reverseVerticalScroll || abs(viewModel.config.linearTuning.scrollMultiplier - 1.0) > 0.01)
                    modulePill("TrackPoint Velocity Mode", active: viewModel.config.linearTuning.trackPointModeEnabled)
                    modulePill("Custom Rules (\(viewModel.config.gestureRules.filter(\.enabled).count) active)", active: !viewModel.config.gestureRules.filter(\.enabled).isEmpty)
                }
            }
        }
    }

    // MARK: - 2. Gesture Studio Page
    private var gestureStudioPage: some View {
        VStack(spacing: 16) {
            GlassCard(palette: palette, title: "Create Custom Gesture Rule", icon: "plus.circle.fill") {
                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        TextField("Rule name (optional)", text: $newRuleName)
                            .textFieldStyle(.roundedBorder)
                        TextField("App bundle ID (blank = All Apps)", text: $newRuleBundleFilter)
                            .textFieldStyle(.roundedBorder)
                    }
                    HStack(spacing: 12) {
                        Stepper("Fingers: \(newRuleFingers)", value: $newRuleFingers, in: 2...5)
                        Toggle("Swipe", isOn: $newRuleIsSwipe)
                            .toggleStyle(.switch)
                            .tint(palette.accent)
                        if newRuleIsSwipe {
                            Picker("Direction", selection: $newRuleDirection) {
                                ForEach(SwipeDirection.allCases, id: \.self) { dir in
                                    Text(dir.rawValue.capitalized).tag(dir)
                                }
                            }
                            .frame(width: 140)
                        }
                        Picker("Action", selection: $newRuleActionKind) {
                            ForEach(actionKindOptions, id: \.self) { k in
                                Text(k).tag(k)
                            }
                        }
                    }
                    HStack {
                        Spacer()
                        Button {
                            viewModel.addCustomRule(
                                name: newRuleName,
                                fingers: newRuleFingers,
                                direction: newRuleIsSwipe ? newRuleDirection : nil,
                                action: buildAction(from: newRuleActionKind),
                                appBundleID: newRuleBundleFilter
                            )
                            newRuleName = ""
                            newRuleBundleFilter = ""
                        } label: {
                            Label("Add Gesture Rule", systemImage: "plus")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(palette.accent)
                    }
                }
            }

            GlassCard(palette: palette, title: "Configured Rules (\(viewModel.config.gestureRules.count))", icon: "list.bullet.rectangle") {
                if viewModel.config.gestureRules.isEmpty {
                    Text("No rules configured. Add a rule above or apply a preset in Automation Studio.")
                        .font(.system(size: 12))
                        .foregroundColor(palette.secondaryText)
                } else {
                    ForEach(Array(viewModel.config.gestureRules.enumerated()), id: \.element.id) { idx, rule in
                        HStack(spacing: 12) {
                            Toggle("", isOn: Binding(
                                get: { rule.enabled },
                                set: {
                                    viewModel.config.gestureRules[idx].enabled = $0
                                    viewModel.saveAndApply()
                                }
                            ))
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .tint(palette.accent)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(rule.name)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(palette.primaryText)
                                Text("\(rule.triggerDescription)  →  \(rule.action.displayName)  •  Scope: \(rule.scopeDescription)")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(palette.secondaryText)
                            }
                            Spacer()
                            Button {
                                viewModel.runActionNow(rule.action)
                            } label: {
                                Text("Test")
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .buttonStyle(.bordered)
                            Button {
                                viewModel.removeRule(id: rule.id)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundColor(.red.opacity(0.85))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(palette.subtleFill))
                    }
                }
            }
        }
    }

    // MARK: - 3. Trackpad Controls Page
    private var trackpadControlsPage: some View {
        VStack(spacing: 16) {
            GlassCard(palette: palette, title: "Native macOS Trackpad Settings", icon: "macwindow") {
                Toggle("Tap to Click", isOn: Binding(
                    get: { viewModel.systemState.tapToClick },
                    set: { viewModel.setTapToClick($0) }
                ))
                Toggle("Native 3-Finger Drag", isOn: Binding(
                    get: { viewModel.systemState.threeFingerDrag },
                    set: { viewModel.setThreeFingerDrag($0) }
                ))
                Toggle("Natural Scrolling", isOn: Binding(
                    get: { viewModel.systemState.naturalScrolling },
                    set: { viewModel.setNaturalScrolling($0) }
                ))
                Toggle("Force Touch Haptic Detents", isOn: Binding(
                    get: { viewModel.systemState.hapticsEnabled },
                    set: { viewModel.setSystemHaptics($0) }
                ))
                sliderRow(
                    title: "Pointer Tracking Speed",
                    valueText: String(format: "%.2f", viewModel.systemState.trackingSpeed),
                    value: Binding(
                        get: { viewModel.systemState.trackingSpeed },
                        set: { viewModel.setTrackingSpeed($0) }
                    ),
                    range: 0.0...3.0
                )
            }

            GlassCard(palette: palette, title: "MiddleClick & MiddleDrag (CAD / 3D)", icon: "cursorarrow.click.2") {
                Toggle("Enable MiddleClick (Multi-Finger Tap)", isOn: Binding(
                    get: { viewModel.config.middleClickDrag.middleClickEnabled },
                    set: { viewModel.config.middleClickDrag.middleClickEnabled = $0; viewModel.saveAndApply() }
                ))
                Stepper("MiddleClick Fingers: \(viewModel.config.middleClickDrag.middleClickFingers)", value: Binding(
                    get: { viewModel.config.middleClickDrag.middleClickFingers },
                    set: { viewModel.config.middleClickDrag.middleClickFingers = $0; viewModel.saveAndApply() }
                ), in: 2...5)

                Divider().opacity(0.2)

                Toggle("Enable MiddleDrag (3D Orbit / Pan)", isOn: Binding(
                    get: { viewModel.config.middleClickDrag.middleDragEnabled },
                    set: { viewModel.config.middleClickDrag.middleDragEnabled = $0; viewModel.saveAndApply() }
                ))
                Stepper("MiddleDrag Fingers: \(viewModel.config.middleClickDrag.middleDragFingers)", value: Binding(
                    get: { viewModel.config.middleClickDrag.middleDragFingers },
                    set: { viewModel.config.middleClickDrag.middleDragFingers = $0; viewModel.saveAndApply() }
                ), in: 3...5)
                sliderRow(
                    title: "Drag Sensitivity",
                    valueText: String(format: "%.0f", viewModel.config.middleClickDrag.dragSensitivity),
                    value: Binding(
                        get: { Double(viewModel.config.middleClickDrag.dragSensitivity) },
                        set: { viewModel.config.middleClickDrag.dragSensitivity = Float($0); viewModel.saveAndApply() }
                    ),
                    range: 400...2500
                )
            }

            GlassCard(palette: palette, title: "Linear Scroll & TrackPoint Engine", icon: "dial.high.fill") {
                Toggle("Reverse Vertical Scroll (CGEventTap)", isOn: Binding(
                    get: { viewModel.config.linearTuning.reverseVerticalScroll },
                    set: { viewModel.config.linearTuning.reverseVerticalScroll = $0; viewModel.saveAndApply() }
                ))
                Toggle("Disable Scroll Acceleration (Linear Mode)", isOn: Binding(
                    get: { viewModel.config.linearTuning.disableScrollAcceleration },
                    set: { viewModel.config.linearTuning.disableScrollAcceleration = $0; viewModel.saveAndApply() }
                ))
                sliderRow(
                    title: "Scroll Speed Multiplier",
                    valueText: String(format: "%.2fx", viewModel.config.linearTuning.scrollMultiplier),
                    value: Binding(
                        get: { viewModel.config.linearTuning.scrollMultiplier },
                        set: { viewModel.config.linearTuning.scrollMultiplier = $0; viewModel.saveAndApply() }
                    ),
                    range: 0.25...3.0
                )
                Divider().opacity(0.2)
                Toggle("TrackPoint Double-Tap-and-Hold Pointer", isOn: Binding(
                    get: { viewModel.config.linearTuning.trackPointModeEnabled },
                    set: { viewModel.config.linearTuning.trackPointModeEnabled = $0; viewModel.saveAndApply() }
                ))
                sliderRow(
                    title: "TrackPoint Sensitivity",
                    valueText: String(format: "%.0f", viewModel.config.linearTuning.trackPointSensitivity),
                    value: Binding(
                        get: { Double(viewModel.config.linearTuning.trackPointSensitivity) },
                        set: { viewModel.config.linearTuning.trackPointSensitivity = Float($0); viewModel.saveAndApply() }
                    ),
                    range: 300...1800
                )
            }
        }
    }

    // MARK: - 4. Edge Controls Page
    private var edgeControlsPage: some View {
        VStack(spacing: 16) {
            GlassCard(palette: palette, title: "Edge Rim Sliders (Glide Mode)", icon: "slider.vertical.3") {
                Toggle("Enable Edge Sliders", isOn: Binding(
                    get: { viewModel.config.edgeSliders.enabled },
                    set: { viewModel.config.edgeSliders.enabled = $0; viewModel.saveAndApply() }
                ))
                HStack(spacing: 20) {
                    Picker("Left Edge Action", selection: Binding(
                        get: { viewModel.config.edgeSliders.leftTarget },
                        set: { viewModel.config.edgeSliders.leftTarget = $0; viewModel.saveAndApply() }
                    )) {
                        ForEach(EdgeControlTarget.allCases, id: \.self) { t in
                            Text(t.rawValue.capitalized).tag(t)
                        }
                    }
                    Picker("Right Edge Action", selection: Binding(
                        get: { viewModel.config.edgeSliders.rightTarget },
                        set: { viewModel.config.edgeSliders.rightTarget = $0; viewModel.saveAndApply() }
                    )) {
                        ForEach(EdgeControlTarget.allCases, id: \.self) { t in
                            Text(t.rawValue.capitalized).tag(t)
                        }
                    }
                }
                sliderRow(
                    title: "Active Rim Width",
                    valueText: "\(Int(viewModel.config.edgeSliders.edgeWidth * 100))%",
                    value: Binding(
                        get: { Double(viewModel.config.edgeSliders.edgeWidth) },
                        set: { viewModel.config.edgeSliders.edgeWidth = Float($0); viewModel.saveAndApply() }
                    ),
                    range: 0.04...0.18
                )
                sliderRow(
                    title: "Slider Sensitivity",
                    valueText: String(format: "%.2fx", viewModel.config.edgeSliders.sensitivity),
                    value: Binding(
                        get: { Double(viewModel.config.edgeSliders.sensitivity) },
                        set: { viewModel.config.edgeSliders.sensitivity = Float($0); viewModel.saveAndApply() }
                    ),
                    range: 0.4...2.5
                )
            }

            GlassCard(palette: palette, title: "Quick Edge Zone Preview", icon: "rectangle.split.3x1") {
                GeometryReader { geo in
                    let w = max(24, geo.size.width * CGFloat(viewModel.config.edgeSliders.edgeWidth))
                    HStack(spacing: 0) {
                        ZStack {
                            palette.accent.opacity(viewModel.config.edgeSliders.enabled ? 0.35 : 0.08)
                            VStack {
                                Image(systemName: "sun.max.fill")
                                Text(viewModel.config.edgeSliders.leftTarget.rawValue.capitalized)
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundColor(palette.primaryText)
                        }
                        .frame(width: w)

                        ZStack {
                            Color.black.opacity(palette.isLight ? 0.08 : 0.32)
                            Text("Standard Multi-Touch Zone")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(palette.secondaryText)
                        }

                        ZStack {
                            palette.secondaryAccent.opacity(viewModel.config.edgeSliders.enabled ? 0.35 : 0.08)
                            VStack {
                                Image(systemName: "speaker.wave.3.fill")
                                Text(viewModel.config.edgeSliders.rightTarget.rawValue.capitalized)
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundColor(palette.primaryText)
                        }
                        .frame(width: w)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.cardBorder, lineWidth: 1))
                }
                .frame(height: 120)
            }
        }
    }

    // MARK: - 5. Window Manager Page
    private var windowManagerPage: some View {
        VStack(spacing: 16) {
            GlassCard(palette: palette, title: "Instant Window Snap Actions", icon: "uiwindow.split.2x1") {
                Text("Requires Accessibility permission. Works with both focused apps and custom 3/4/5-finger gestures.")
                    .font(.system(size: 12))
                    .foregroundColor(palette.secondaryText)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    actionTile("Snap Left", icon: "rectangle.lefthalf.filled", action: .snapLeft)
                    actionTile("Snap Right", icon: "rectangle.righthalf.filled", action: .snapRight)
                    actionTile("Snap Top", icon: "rectangle.tophalf.filled", action: .snapTop)
                    actionTile("Snap Bottom", icon: "rectangle.bottomhalf.filled", action: .snapBottom)
                    actionTile("Maximize", icon: "arrow.up.left.and.arrow.down.right", action: .snapMaximize)
                    actionTile("Center", icon: "rectangle.center.inset.filled", action: .snapCenter)
                }
            }

            GlassCard(palette: palette, title: "Workspace & App Switching", icon: "square.stack.3d.up.fill") {
                HStack(spacing: 12) {
                    actionTile("Mission Control", icon: "rectangle.3.group", action: .missionControl)
                    actionTile("Next App (⌘Tab)", icon: "arrow.right.square", action: .appSwitcherNext)
                    actionTile("Prev App (⇧⌘Tab)", icon: "arrow.left.square", action: .appSwitcherPrevious)
                }
            }
        }
    }

    // MARK: - 6. Automation Studio Page
    private var automationStudioPage: some View {
        VStack(spacing: 16) {
            GlassCard(palette: palette, title: "Curated Preset Profiles", icon: "wand.and.stars") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(PresetManager.allPresets) { preset in
                        let isActive = viewModel.config.activePresetName == preset.name
                        Button {
                            viewModel.applyPreset(id: preset.id)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Image(systemName: preset.icon)
                                        .foregroundColor(palette.accent)
                                    Text(preset.name)
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(palette.primaryText)
                                    Spacer()
                                    if isActive {
                                        Text("ACTIVE")
                                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                                            .foregroundColor(palette.accent)
                                    }
                                }
                                Text(preset.subtitle)
                                    .font(.system(size: 11))
                                    .foregroundColor(palette.secondaryText)
                                    .multilineTextAlignment(.leading)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12).fill(isActive ? palette.accent.opacity(0.14) : palette.subtleFill))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(isActive ? palette.accent.opacity(0.55) : palette.cardBorder, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            GlassCard(palette: palette, title: "Quick Automation Runners", icon: "terminal.fill") {
                HStack {
                    TextField("Shell command (e.g. open -a Terminal)", text: $customShellCmd)
                        .textFieldStyle(.roundedBorder)
                    Button("Run Now") {
                        guard !customShellCmd.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        viewModel.runActionNow(.shell(command: customShellCmd))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(palette.accent)
                }
                HStack {
                    TextField("App bundle ID (e.g. com.apple.Safari)", text: $customAppBundle)
                        .textFieldStyle(.roundedBorder)
                    Button("Launch App") {
                        viewModel.runActionNow(.launchApp(bundleIdentifier: customAppBundle))
                    }
                    .buttonStyle(.bordered)
                }
                HStack(spacing: 10) {
                    Button("Volume -") { viewModel.runActionNow(.volumeDown) }.buttonStyle(.bordered)
                    Button("Volume +") { viewModel.runActionNow(.volumeUp) }.buttonStyle(.bordered)
                    Button("Bright -") { viewModel.runActionNow(.brightnessDown) }.buttonStyle(.bordered)
                    Button("Bright +") { viewModel.runActionNow(.brightnessUp) }.buttonStyle(.bordered)
                    Button("Play/Pause") { viewModel.runActionNow(.mediaPlayPause) }.buttonStyle(.bordered)
                }
            }
        }
    }

    // MARK: - 7. Device Monitor Page
    private var deviceMonitorPage: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                GlassCard(palette: palette) {
                    MetricRing(
                        value: viewModel.hardware.cpuUsagePercent,
                        title: "CPU Usage",
                        subtitle: String(format: "%.1f%% live", viewModel.hardware.cpuUsagePercent),
                        color: palette.accent,
                        palette: palette
                    )
                }
                GlassCard(palette: palette) {
                    MetricRing(
                        value: viewModel.hardware.ramUsagePercent,
                        title: "RAM Usage",
                        subtitle: String(format: "%.2f / %.0f GB", viewModel.hardware.ramUsedGB, viewModel.hardware.ramTotalGB),
                        color: palette.secondaryAccent,
                        palette: palette
                    )
                }
                GlassCard(palette: palette) {
                    MetricRing(
                        value: viewModel.hardware.batteryPresent ? Double(viewModel.hardware.batteryPercent) : 100,
                        title: viewModel.hardware.batteryPresent ? "Battery Health" : "Power",
                        subtitle: viewModel.hardware.batteryPresent ? (viewModel.hardware.batteryCharging ? "Charging" : "Discharging") : "AC Power",
                        color: .green,
                        palette: palette
                    )
                }
            }

            GlassCard(palette: palette, title: "Live Hardware Telemetry (Mach / IOKit / sysctl)", icon: "server.rack") {
                infoRow("Processor", viewModel.hardware.cpuBrand)
                infoRow("CPU Cores", "\(viewModel.hardware.cpuCores)")
                infoRow("Mac Model", viewModel.diagnostics.modelIdentifier)
                infoRow("Architecture", viewModel.diagnostics.architecture.friendlyName)
                infoRow("macOS Version", viewModel.diagnostics.macOSVersion)
                infoRow("Power Source", viewModel.hardware.powerSource)
                infoRow("System Uptime", viewModel.hardware.uptimeFormatted)
                infoRow("Multitouch Framework", viewModel.diagnostics.multitouchFrameworkAvailable ? "Available (\(viewModel.diagnostics.multitouchStatus))" : "Unavailable")
            }
        }
    }

    // MARK: - 8. Appearance Page
    private var appearancePage: some View {
        VStack(spacing: 16) {
            GlassCard(palette: palette, title: "Glass Theme Mode", icon: "sparkles.rectangle.stack.fill") {
                HStack(spacing: 12) {
                    ForEach(NovaThemeMode.allCases, id: \.self) { mode in
                        let selected = viewModel.config.appearance.theme == mode
                        Button {
                            viewModel.config.appearance.theme = mode
                            viewModel.saveAndApply()
                        } label: {
                            VStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(NovaPalette(mode: mode, accentPreset: viewModel.config.appearance.accent).backgroundGradient)
                                    .frame(height: 54)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(selected ? palette.accent : palette.cardBorder, lineWidth: selected ? 2 : 1))
                                Text(mode.displayName)
                                    .font(.system(size: 12, weight: selected ? .bold : .medium))
                                    .foregroundColor(palette.primaryText)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            GlassCard(palette: palette, title: "Custom Accent Color", icon: "paintpalette.fill") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(NovaAccentColor.allCases, id: \.self) { accent in
                        let active = viewModel.config.appearance.accent == accent
                        let swatch = NovaPalette(mode: viewModel.config.appearance.theme, accentPreset: accent).accent
                        Button {
                            viewModel.config.appearance.accent = accent
                            viewModel.saveAndApply()
                        } label: {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(swatch)
                                    .frame(width: 16, height: 16)
                                Text(accent.displayName)
                                    .font(.system(size: 12, weight: active ? .bold : .medium))
                                    .foregroundColor(palette.primaryText)
                                Spacer()
                                if active {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(swatch)
                                }
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(active ? swatch.opacity(0.14) : palette.subtleFill))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(active ? swatch.opacity(0.55) : palette.cardBorder, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            GlassCard(palette: palette, title: "Visual Effects & Startup", icon: "rays") {
                Toggle("Live Radar Ambient Glow", isOn: Binding(
                    get: { viewModel.config.appearance.radarGlowEnabled },
                    set: { viewModel.config.appearance.radarGlowEnabled = $0; viewModel.saveAndApply() }
                ))
                Toggle("Haptic Pulse Feedback", isOn: Binding(
                    get: { viewModel.config.hapticsEnabled },
                    set: { viewModel.config.hapticsEnabled = $0; viewModel.saveAndApply() }
                ))
                Toggle("Launch at Login (SMAppService)", isOn: Binding(
                    get: { viewModel.launchAtLogin },
                    set: { viewModel.toggleLaunchAtLogin($0) }
                ))
            }
        }
    }

    // MARK: - 9. Settings Page
    private var settingsPage: some View {
        VStack(spacing: 16) {
            GlassCard(palette: palette, title: "Gesture Recognition Sensitivity", icon: "slider.horizontal.3") {
                sliderRow(
                    title: "Swipe Activation Threshold",
                    valueText: String(format: "%.2f", viewModel.config.swipeThreshold),
                    value: Binding(
                        get: { Double(viewModel.config.swipeThreshold) },
                        set: { viewModel.config.swipeThreshold = Float($0); viewModel.saveAndApply() }
                    ),
                    range: 0.06...0.30
                )
                sliderRow(
                    title: "Max Tap Duration",
                    valueText: String(format: "%.2fs", viewModel.config.middleClickDrag.maxTapDuration),
                    value: Binding(
                        get: { viewModel.config.middleClickDrag.maxTapDuration },
                        set: { viewModel.config.middleClickDrag.maxTapDuration = $0; viewModel.saveAndApply() }
                    ),
                    range: 0.12...0.45
                )
                sliderRow(
                    title: "Max Tap Drift",
                    valueText: String(format: "%.3f", viewModel.config.middleClickDrag.maxTapMovement),
                    value: Binding(
                        get: { Double(viewModel.config.middleClickDrag.maxTapMovement) },
                        set: { viewModel.config.middleClickDrag.maxTapMovement = Float($0); viewModel.saveAndApply() }
                    ),
                    range: 0.015...0.09
                )
            }

            GlassCard(palette: palette, title: "Configuration Import / Export", icon: "doc.badge.gearshape") {
                Text("Config file: \(viewModel.diagnostics.configPath)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(palette.secondaryText)
                HStack(spacing: 10) {
                    Button("Import JSON") { viewModel.importConfigJSON() }.buttonStyle(.borderedProminent).tint(palette.accent)
                    Button("Export JSON") { viewModel.exportConfigJSON() }.buttonStyle(.bordered)
                    Button("Open Folder") { viewModel.openConfigFolder() }.buttonStyle(.bordered)
                    Button("Reset Defaults") { viewModel.resetDefaults() }.buttonStyle(.bordered)
                }
            }

            GlassCard(palette: palette, title: "Maintenance & Clean Uninstall", icon: "trash.circle") {
                Text("Removes ~/.config/novapad, disables Launch at Login, and reveals NovaPad.app in Finder so you can drag it cleanly to Trash.")
                    .font(.system(size: 12))
                    .foregroundColor(palette.secondaryText)
                HStack {
                    Button("Prepare Clean Uninstall") { viewModel.cleanUninstallPrepare() }
                        .buttonStyle(.bordered)
                        .tint(.red)
                    Spacer()
                    Button("Quit NovaPad") { NSApplication.shared.terminate(nil) }
                        .buttonStyle(.bordered)
                }
            }
        }
    }

    // MARK: - 10. Diagnostics Page
    private var diagnosticsPage: some View {
        VStack(spacing: 16) {
            GlassCard(palette: palette, title: "Permissions & Health Checks", icon: "checkmark.shield.fill") {
                infoRow("Accessibility Permission", viewModel.diagnostics.accessibilityTrusted ? "GRANTED" : "MISSING")
                infoRow("MultitouchSupport API", viewModel.diagnostics.multitouchFrameworkAvailable ? "AVAILABLE" : "UNAVAILABLE")
                infoRow("Engine Service Status", viewModel.engineStatus)
                infoRow("Log File", viewModel.diagnostics.logPath)
                HStack(spacing: 10) {
                    if !viewModel.diagnostics.accessibilityTrusted {
                        Button("Grant Accessibility") { viewModel.requestAccessibilityPermission() }
                            .buttonStyle(.borderedProminent).tint(palette.accent)
                    }
                    Button("Copy Diagnostics JSON") { viewModel.copyDiagnosticsJSON() }.buttonStyle(.bordered)
                    Button("Clear Logs") { viewModel.clearLogs() }.buttonStyle(.bordered)
                }
            }

            GlassCard(palette: palette, title: "Live Event Log (\(viewModel.logs.count))", icon: "doc.plaintext") {
                if viewModel.logs.isEmpty {
                    Text("No log entries recorded yet.")
                        .font(.system(size: 11))
                        .foregroundColor(palette.secondaryText)
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(viewModel.logs.prefix(40)) { entry in
                            HStack(alignment: .top, spacing: 8) {
                                Text(entry.level)
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundColor(entry.level == "ERROR" ? .red : palette.accent)
                                    .frame(width: 40, alignment: .leading)
                                Text(entry.message)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(palette.primaryText)
                                Spacer()
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Helpers
    private func modulePill(_ title: String, active: Bool) -> some View {
        HStack {
            Circle()
                .fill(active ? Color.green : Color.gray.opacity(0.5))
                .frame(width: 7, height: 7)
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(palette.primaryText)
                .lineLimit(1)
            Spacer()
            Text(active ? "ON" : "OFF")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(active ? .green : palette.secondaryText)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 10).fill(palette.subtleFill))
    }

    private func infoRow(_ key: String, _ value: String) -> some View {
        HStack {
            Text(key)
                .font(.system(size: 12))
                .foregroundColor(palette.secondaryText)
            Spacer()
            Text(value)
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .foregroundColor(palette.primaryText)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    private func sliderRow(title: String, valueText: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(palette.primaryText)
                Spacer()
                Text(valueText)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.accent)
            }
            Slider(value: value, in: range)
                .tint(palette.accent)
        }
    }

    private func actionTile(_ title: String, icon: String, action: GestureAction) -> some View {
        Button {
            viewModel.runActionNow(action)
        } label: {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(palette.accent)
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.primaryText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(RoundedRectangle(cornerRadius: 12).fill(palette.subtleFill))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.cardBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var actionKindOptions: [String] {
        [
            "Middle Click",
            "Snap Left",
            "Snap Right",
            "Snap Top",
            "Snap Bottom",
            "Maximize",
            "Center",
            "Mission Control",
            "Next App",
            "Prev App",
            "Play / Pause",
            "Volume Up",
            "Volume Down",
            "Brightness Up",
            "Brightness Down"
        ]
    }

    private func buildAction(from kind: String) -> GestureAction {
        switch kind {
        case "Middle Click": return .middleClick
        case "Snap Left": return .snapLeft
        case "Snap Right": return .snapRight
        case "Snap Top": return .snapTop
        case "Snap Bottom": return .snapBottom
        case "Maximize": return .snapMaximize
        case "Center": return .snapCenter
        case "Mission Control": return .missionControl
        case "Next App": return .appSwitcherNext
        case "Prev App": return .appSwitcherPrevious
        case "Play / Pause": return .mediaPlayPause
        case "Volume Up": return .volumeUp
        case "Volume Down": return .volumeDown
        case "Brightness Up": return .brightnessUp
        case "Brightness Down": return .brightnessDown
        default: return .missionControl
        }
    }
}
