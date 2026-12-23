import AppKit
import NovaPadCore
import SwiftUI

enum NovaTab: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case glide = "Edge"
    case gestures = "Gestures"
    case tuning = "Tuning"
    case system = "System"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .overview: return "sparkles"
        case .glide: return "slider.vertical.3"
        case .gestures: return "hand.draw"
        case .tuning: return "dial.medium"
        case .system: return "cpu"
        }
    }
}

struct NovaPadView: View {
    @ObservedObject var viewModel: NovaPadViewModel
    @State private var selectedTab: NovaTab = .overview

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.25)
            tabBar
            Divider().opacity(0.2)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    switch selectedTab {
                    case .overview:
                        overviewSection
                    case .glide:
                        glideSection
                    case .gestures:
                        gesturesSection
                    case .tuning:
                        tuningSection
                    case .system:
                        systemSection
                    }
                }
                .padding(16)
            }
            Divider().opacity(0.2)
            footer
        }
        .frame(width: 480, height: 640)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.08, blue: 0.14),
                    Color(red: 0.09, green: 0.11, blue: 0.19)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.cyan, .blue, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 34, height: 34)
                Image(systemName: "rectangle.and.hand.point.up.left.filled")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("NovaPad")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("\(viewModel.diagnostics.architecture.friendlyName) • v\(novaPadVersion)")
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundColor(.cyan.opacity(0.9))
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { viewModel.config.engineEnabled },
                set: { _ in viewModel.toggleEngine() }
            ))
            .toggleStyle(.switch)
            .labelsHidden()
            .tint(.cyan)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var tabBar: some View {
        HStack(spacing: 6) {
            ForEach(NovaTab.allCases) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 12, weight: .semibold))
                        Text(tab.rawValue)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(selectedTab == tab ? Color.cyan.opacity(0.18) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(selectedTab == tab ? Color.cyan.opacity(0.55) : Color.clear, lineWidth: 1)
                    )
                    .foregroundColor(selectedTab == tab ? .cyan : .gray)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            trackpadRadarCard

            statusCard(
                title: "Live Engine",
                value: viewModel.engineRunning ? "ACTIVE" : "PAUSED",
                subtitle: viewModel.engineStatus,
                accent: viewModel.engineRunning ? .green : .orange
            )

            statusCard(
                title: "Last Gesture Pulse",
                value: viewModel.lastEventLabel,
                subtitle: viewModel.diagnostics.accessibilityTrusted
                    ? "Accessibility granted — all gestures active"
                    : "Accessibility permission needed for snapping, middle-click & scroll tuning",
                accent: viewModel.diagnostics.accessibilityTrusted ? .cyan : .orange
            )

            if !viewModel.diagnostics.accessibilityTrusted {
                Button {
                    viewModel.requestAccessibilityPermission()
                } label: {
                    Label("Enable Accessibility Permission", systemImage: "lock.open.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(.cyan)
            }

            sectionCard(title: "Unified Power Modules") {
                moduleRow("Glide Edge Sliders", enabled: viewModel.config.edgeSliders.enabled)
                moduleRow("MiddleClick (3-Finger Tap)", enabled: viewModel.config.middleClickDrag.middleClickEnabled)
                moduleRow("MiddleDrag (3-Finger CAD Pan)", enabled: viewModel.config.middleClickDrag.middleDragEnabled)
                moduleRow("Linear Tuning & Scroll", enabled: true)
                moduleRow("OpenGestures Rule Engine", enabled: !viewModel.config.gestureRules.isEmpty)
            }
        }
    }

    private var trackpadRadarCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("LIVE TRACKPAD RADAR")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.cyan)
                Spacer()
                Text("\(viewModel.liveContacts.count) finger(s)")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(viewModel.liveContacts.isEmpty ? .gray : .green)
            }

            GeometryReader { geo in
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.black.opacity(0.45))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.cyan.opacity(0.35), lineWidth: 1)
                        )

                    // Left / right edge slider zones
                    if viewModel.config.edgeSliders.enabled {
                        let edgeW = max(14, geo.size.width * CGFloat(viewModel.config.edgeSliders.edgeWidth))
                        HStack {
                            Rectangle()
                                .fill(Color.cyan.opacity(0.10))
                                .frame(width: edgeW)
                            Spacer()
                            Rectangle()
                                .fill(Color.purple.opacity(0.10))
                                .frame(width: edgeW)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    if viewModel.liveContacts.isEmpty {
                        Text("Slide or tap trackpad to see live touch points")
                            .font(.system(size: 11))
                            .foregroundColor(.gray.opacity(0.85))
                    } else {
                        ForEach(viewModel.liveContacts, id: \.fingerID) { contact in
                            let cx = CGFloat(contact.position.x) * geo.size.width
                            let cy = (1.0 - CGFloat(contact.position.y)) * geo.size.height
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [.white, .cyan, .clear],
                                        center: .center,
                                        startRadius: 2,
                                        endRadius: 18
                                    )
                                )
                                .frame(width: 34, height: 34)
                                .position(x: cx, y: cy)
                        }
                    }
                }
            }
            .frame(height: 110)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.cyan.opacity(0.25), lineWidth: 1))
    }

    private var glideSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionCard(title: "Edge Sliders (Glide Mode)") {
                Toggle("Enable Edge Sliders", isOn: Binding(
                    get: { viewModel.config.edgeSliders.enabled },
                    set: { viewModel.config.edgeSliders.enabled = $0; viewModel.saveAndApply() }
                ))

                Picker("Left Edge", selection: Binding(
                    get: { viewModel.config.edgeSliders.leftTarget },
                    set: { viewModel.config.edgeSliders.leftTarget = $0; viewModel.saveAndApply() }
                )) {
                    ForEach(EdgeControlTarget.allCases, id: \.self) { t in
                        Text(t.rawValue.capitalized).tag(t)
                    }
                }

                Picker("Right Edge", selection: Binding(
                    get: { viewModel.config.edgeSliders.rightTarget },
                    set: { viewModel.config.edgeSliders.rightTarget = $0; viewModel.saveAndApply() }
                )) {
                    ForEach(EdgeControlTarget.allCases, id: \.self) { t in
                        Text(t.rawValue.capitalized).tag(t)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Edge Width: \(Int(viewModel.config.edgeSliders.edgeWidth * 100))%")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Slider(value: Binding(
                        get: { Double(viewModel.config.edgeSliders.edgeWidth) },
                        set: { viewModel.config.edgeSliders.edgeWidth = Float($0); viewModel.saveAndApply() }
                    ), in: 0.04...0.16)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(String(format: "Slider Sensitivity: %.1fx", viewModel.config.edgeSliders.sensitivity))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Slider(value: Binding(
                        get: { Double(viewModel.config.edgeSliders.sensitivity) },
                        set: { viewModel.config.edgeSliders.sensitivity = Float($0); viewModel.saveAndApply() }
                    ), in: 0.4...2.5)
                }
            }

            sectionCard(title: "Middle Click & Drag (CAD / 3D)") {
                Toggle("Enable Middle Click", isOn: Binding(
                    get: { viewModel.config.middleClickDrag.middleClickEnabled },
                    set: { viewModel.config.middleClickDrag.middleClickEnabled = $0; viewModel.saveAndApply() }
                ))
                Stepper("Click Fingers: \(viewModel.config.middleClickDrag.middleClickFingers)", value: Binding(
                    get: { viewModel.config.middleClickDrag.middleClickFingers },
                    set: { viewModel.config.middleClickDrag.middleClickFingers = $0; viewModel.saveAndApply() }
                ), in: 2...5)

                Divider().opacity(0.2)

                Toggle("Enable Middle Drag", isOn: Binding(
                    get: { viewModel.config.middleClickDrag.middleDragEnabled },
                    set: { viewModel.config.middleClickDrag.middleDragEnabled = $0; viewModel.saveAndApply() }
                ))
                Stepper("Drag Fingers: \(viewModel.config.middleClickDrag.middleDragFingers)", value: Binding(
                    get: { viewModel.config.middleClickDrag.middleDragFingers },
                    set: { viewModel.config.middleClickDrag.middleDragFingers = $0; viewModel.saveAndApply() }
                ), in: 3...5)
            }
        }
    }

    private var gesturesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Declarative rules synced with ~/.config/novapad/config.json")
                .font(.caption)
                .foregroundColor(.secondary)

            ForEach(Array(viewModel.config.gestureRules.enumerated()), id: \.element.id) { index, rule in
                HStack(spacing: 10) {
                    Toggle("", isOn: Binding(
                        get: { rule.enabled },
                        set: {
                            viewModel.config.gestureRules[index].enabled = $0
                            viewModel.saveAndApply()
                        }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .tint(.cyan)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(rule.triggerDescription)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                        Text(rule.action.displayName)
                            .font(.system(size: 11))
                            .foregroundColor(.cyan.opacity(0.85))
                    }
                    Spacer()

                    Button {
                        viewModel.removeRule(id: rule.id)
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 11))
                            .foregroundColor(.red.opacity(0.8))
                    }
                    .buttonStyle(.plain)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.05)))
            }

            HStack {
                Button("Add Mission Control") {
                    viewModel.addCustomRule(
                        name: "3-Finger Swipe Up → Mission Control",
                        fingers: 3,
                        direction: .up,
                        action: .missionControl
                    )
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("Open JSON") {
                    viewModel.openConfigFolder()
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var tuningSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionCard(title: "LinearMouse-Style Scroll Engine") {
                Toggle("Reverse Vertical Scroll", isOn: Binding(
                    get: { viewModel.config.linearTuning.reverseVerticalScroll },
                    set: { viewModel.config.linearTuning.reverseVerticalScroll = $0; viewModel.saveAndApply() }
                ))
                Toggle("Disable Scroll Acceleration", isOn: Binding(
                    get: { viewModel.config.linearTuning.disableScrollAcceleration },
                    set: { viewModel.config.linearTuning.disableScrollAcceleration = $0; viewModel.saveAndApply() }
                ))

                VStack(alignment: .leading, spacing: 4) {
                    Text(String(format: "Scroll Speed Multiplier: %.2fx", viewModel.config.linearTuning.scrollMultiplier))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Slider(value: Binding(
                        get: { viewModel.config.linearTuning.scrollMultiplier },
                        set: { viewModel.config.linearTuning.scrollMultiplier = $0; viewModel.saveAndApply() }
                    ), in: 0.25...3.0)
                }
            }

            sectionCard(title: "Futuristic TrackPoint Mode") {
                Toggle("Double-Tap & Hold Pointer Mode", isOn: Binding(
                    get: { viewModel.config.linearTuning.trackPointModeEnabled },
                    set: { viewModel.config.linearTuning.trackPointModeEnabled = $0; viewModel.saveAndApply() }
                ))
                Toggle("Haptic Feedback Pulse", isOn: Binding(
                    get: { viewModel.config.hapticsEnabled },
                    set: { viewModel.config.hapticsEnabled = $0; viewModel.saveAndApply() }
                ))
            }
        }
    }

    private var systemSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionCard(title: "Native macOS Trackpad Tweaks") {
                Toggle("Tap to Click", isOn: Binding(
                    get: { viewModel.systemState.tapToClick },
                    set: { viewModel.setTapToClick($0) }
                ))
                Toggle("3-Finger Drag (Native)", isOn: Binding(
                    get: { viewModel.systemState.threeFingerDrag },
                    set: { viewModel.setThreeFingerDrag($0) }
                ))
                Toggle("Natural Scrolling", isOn: Binding(
                    get: { viewModel.systemState.naturalScrolling },
                    set: { viewModel.setNaturalScrolling($0) }
                ))
                Toggle("Force Touch Haptics", isOn: Binding(
                    get: { viewModel.systemState.hapticsEnabled },
                    set: { viewModel.setSystemHaptics($0) }
                ))

                VStack(alignment: .leading, spacing: 4) {
                    Text(String(format: "Tracking Speed: %.2f", viewModel.systemState.trackingSpeed))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Slider(value: Binding(
                        get: { viewModel.systemState.trackingSpeed },
                        set: { viewModel.setTrackingSpeed($0) }
                    ), in: 0.0...3.0)
                }
            }

            sectionCard(title: "Hardware Diagnostics") {
                infoRow("Mac Model", viewModel.diagnostics.modelIdentifier)
                infoRow("Binary Arch", viewModel.diagnostics.architecture.friendlyName)
                infoRow("macOS", viewModel.diagnostics.macOSVersion)
                infoRow("Multitouch API", viewModel.diagnostics.multitouchFrameworkAvailable ? "Available" : "Unavailable")
                infoRow("Accessibility", viewModel.diagnostics.accessibilityTrusted ? "Granted" : "Missing")
                Toggle("Launch at Login", isOn: Binding(
                    get: { viewModel.launchAtLogin },
                    set: { viewModel.toggleLaunchAtLogin($0) }
                ))
            }
        }
    }

    private var footer: some View {
        HStack {
            Button("Reset Defaults") {
                viewModel.resetDefaults()
            }
            .buttonStyle(.plain)
            .font(.system(size: 11))
            .foregroundColor(.secondary)

            Spacer()

            Button("Quit NovaPad") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(.red.opacity(0.9))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func statusCard(title: String, value: String, subtitle: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(accent)
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text(subtitle)
                .font(.system(size: 11))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.055))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(accent.opacity(0.35), lineWidth: 1)
        )
    }

    private func sectionCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.cyan)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }

    private func moduleRow(_ name: String, enabled: Bool) -> some View {
        HStack {
            Text(name)
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.9))
            Spacer()
            Text(enabled ? "ON" : "OFF")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(enabled ? .green : .gray)
        }
    }

    private func infoRow(_ key: String, _ value: String) -> some View {
        HStack {
            Text(key)
                .font(.system(size: 11))
                .foregroundColor(.gray)
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(.white)
                .lineLimit(1)
        }
    }
}
