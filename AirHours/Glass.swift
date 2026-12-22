import SwiftUI

struct GlassCardModifier: ViewModifier {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var colorScheme
    var cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        if settings.glassStyle == .liquid {
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(colorScheme == .dark ? 0.16 : 0.32),
                                            Color.white.opacity(0.02),
                                            Color.white.opacity(colorScheme == .dark ? 0.08 : 0.14)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        }
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: settings.glassStyle == .liquid
                                        ? [Color.white.opacity(0.65), Color.white.opacity(0.08), Color.white.opacity(0.35)]
                                        : [Color.white.opacity(0.28), Color.white.opacity(0.05)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    }
                    .shadow(
                        color: .black.opacity(settings.glassStyle == .liquid ? 0.10 : 0.16),
                        radius: settings.glassStyle == .liquid ? 14 : 20,
                        x: 0,
                        y: 8
                    )
            }
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 24) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
    }
}

struct AmbientBackground: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            baseColor.ignoresSafeArea()
            if settings.glassStyle == .liquid {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    ZStack {
                        Circle()
                            .fill(Theme.accent.opacity(colorScheme == .dark ? 0.45 : 0.34))
                            .frame(width: w * 0.9)
                            .blur(radius: 90)
                            .offset(x: -w * 0.25, y: -h * 0.28)
                        Circle()
                            .fill(Theme.pink.opacity(colorScheme == .dark ? 0.32 : 0.28))
                            .frame(width: w * 0.85)
                            .blur(radius: 90)
                            .offset(x: w * 0.32, y: -h * 0.05)
                        Circle()
                            .fill(Theme.mint.opacity(colorScheme == .dark ? 0.28 : 0.26))
                            .frame(width: w * 0.8)
                            .blur(radius: 90)
                            .offset(x: -w * 0.15, y: h * 0.32)
                        Circle()
                            .fill(Theme.accent2.opacity(colorScheme == .dark ? 0.30 : 0.25))
                            .frame(width: w * 0.7)
                            .blur(radius: 90)
                            .offset(x: w * 0.3, y: h * 0.42)
                    }
                }
                .ignoresSafeArea()
            } else {
                LinearGradient(
                    colors: colorScheme == .dark
                        ? [Color(red: 0.07, green: 0.08, blue: 0.12), Color(red: 0.11, green: 0.12, blue: 0.18)]
                        : [Color(red: 0.93, green: 0.95, blue: 0.99), Color(red: 0.97, green: 0.96, blue: 0.99)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            }
        }
    }

    private var baseColor: Color {
        colorScheme == .dark
            ? Color(red: 0.05, green: 0.06, blue: 0.10)
            : Color(red: 0.95, green: 0.96, blue: 0.99)
    }
}
