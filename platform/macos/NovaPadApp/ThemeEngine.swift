import NovaPadCore
import SwiftUI

struct NovaPalette {
    let mode: NovaThemeMode
    let accentPreset: NovaAccentColor

    var isLight: Bool { mode == .lightGlass }

    var accent: Color {
        switch accentPreset {
        case .cyan: return Color(red: 0.13, green: 0.83, blue: 0.93)
        case .electricBlue: return Color(red: 0.23, green: 0.51, blue: 0.96)
        case .auroraPurple: return Color(red: 0.66, green: 0.33, blue: 0.97)
        case .softTeal: return Color(red: 0.18, green: 0.83, blue: 0.75)
        case .indigo: return Color(red: 0.39, green: 0.40, blue: 0.95)
        case .emerald: return Color(red: 0.06, green: 0.73, blue: 0.51)
        }
    }

    var secondaryAccent: Color {
        switch accentPreset {
        case .cyan: return Color(red: 0.39, green: 0.40, blue: 0.95)
        case .electricBlue: return Color(red: 0.13, green: 0.83, blue: 0.93)
        case .auroraPurple: return Color(red: 0.18, green: 0.83, blue: 0.75)
        case .softTeal: return Color(red: 0.23, green: 0.51, blue: 0.96)
        case .indigo: return Color(red: 0.66, green: 0.33, blue: 0.97)
        case .emerald: return Color(red: 0.13, green: 0.83, blue: 0.93)
        }
    }

    var backgroundGradient: LinearGradient {
        switch mode {
        case .darkGlass:
            return LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.06, blue: 0.12), // Midnight Navy
                    Color(red: 0.07, green: 0.09, blue: 0.15), // Deep Graphite
                    Color(red: 0.06, green: 0.07, blue: 0.16)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .lightGlass:
            return LinearGradient(
                colors: [
                    Color(red: 0.92, green: 0.95, blue: 0.99),
                    Color(red: 0.89, green: 0.92, blue: 0.98),
                    Color(red: 0.93, green: 0.93, blue: 0.99)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .aurora:
            return LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.04, blue: 0.15),
                    Color(red: 0.13, green: 0.06, blue: 0.24),
                    Color(red: 0.04, green: 0.15, blue: 0.22)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    var cardFill: Color {
        isLight ? Color.white.opacity(0.68) : Color.white.opacity(0.055)
    }

    var sidebarFill: Color {
        isLight ? Color.white.opacity(0.55) : Color.black.opacity(0.28)
    }

    var cardBorder: Color {
        isLight ? Color.black.opacity(0.09) : Color.white.opacity(0.10)
    }

    var primaryText: Color {
        isLight ? Color(red: 0.09, green: 0.12, blue: 0.20) : .white
    }

    var secondaryText: Color {
        isLight ? Color(red: 0.31, green: 0.36, blue: 0.46) : Color.white.opacity(0.62)
    }

    var subtleFill: Color {
        isLight ? Color.black.opacity(0.05) : Color.white.opacity(0.05)
    }

    var colorScheme: ColorScheme {
        isLight ? .light : .dark
    }
}

struct GlassCard<Content: View>: View {
    let palette: NovaPalette
    let title: String?
    let icon: String?
    @ViewBuilder let content: () -> Content

    init(palette: NovaPalette, title: String? = nil, icon: String? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.palette = palette
        self.title = title
        self.icon = icon
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title = title {
                HStack(spacing: 8) {
                    if let icon = icon {
                        Image(systemName: icon)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(palette.accent)
                    }
                    Text(title)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(palette.primaryText)
                    Spacer()
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(palette.cardFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(palette.cardBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(palette.isLight ? 0.06 : 0.28), radius: 14, x: 0, y: 6)
    }
}

struct MetricRing: View {
    let value: Double // 0..100
    let title: String
    let subtitle: String
    let color: Color
    let palette: NovaPalette

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(palette.subtleFill, lineWidth: 8)
                Circle()
                    .trim(from: 0, to: CGFloat(min(1, max(0, value / 100.0))))
                    .stroke(
                        AngularGradient(colors: [color, palette.secondaryAccent, color], center: .center),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.35), value: value)
                Text("\(Int(value))%")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(palette.primaryText)
            }
            .frame(width: 72, height: 72)

            VStack(spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.primaryText)
                Text(subtitle)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(palette.secondaryText)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
    }
}
