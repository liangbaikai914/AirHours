import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case devices, stats, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .devices: return "设备"
        case .stats: return "统计"
        case .settings: return "设置"
        }
    }

    var icon: String {
        switch self {
        case .devices: return "headphones"
        case .stats: return "chart.pie.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var health: HealthKitManager
    @EnvironmentObject private var store: DeviceStore
    @State private var tab: AppTab = .stats

    var body: some View {
        ZStack(alignment: .bottom) {
            AmbientBackground()

            Group {
                switch tab {
                case .devices: DevicesView()
                case .stats: StatsView()
                case .settings: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            GlassDock(selection: $tab)
                .padding(.bottom, 6)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onAppear {
            health.reload()
        }
        .onReceive(health.$samples) { samples in
            store.sync(detectedNames: Set(samples.map(\.deviceKey)).sorted())
        }
    }
}

struct GlassDock: View {
    @Binding var selection: AppTab
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        selection = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 19, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(selection == tab ? Theme.accent : Color.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background {
                        if selection == tab {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.primary.opacity(0.08))
                                .matchedGeometryEffect(id: "dock.selection", in: namespace)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: 330)
        .glassCard(cornerRadius: 30)
        .padding(.horizontal, 24)
    }
}
