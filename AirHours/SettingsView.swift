import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var health: HealthKitManager
    @EnvironmentObject private var store: DeviceStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("设置")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                    Text("AirHours · 耳机使用时长分析")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                card("外观") {
                    Picker("显示模式", selection: $settings.appearance) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text("日间模式明亮通透，夜间模式深邃护眼，也可以跟随系统自动切换。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                card("界面风格") {
                    ForEach(GlassStyle.allCases) { style in
                        styleRow(style)
                    }
                }

                card("健康数据") {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(healthStatusTitle)
                                .font(.subheadline.weight(.medium))
                            Text(healthStatusDetail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if health.isLoading {
                            ProgressView()
                        }
                    }
                    Button {
                        Task { await health.requestHealthAccess() }
                    } label: {
                        Label("读取健康数据", systemImage: "heart.text.square.fill")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(health.isLoading)
                    if let error = health.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    Divider()
                        .opacity(0.4)
                    Toggle(isOn: $health.useDemoData) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("加载演示数据")
                                .font(.subheadline)
                            Text("没有健康数据时，用模拟的 90 天耳机使用记录预览全部功能")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Text("AirHours 仅读取「耳机音频暴露」记录，所有数据只保存在本机。")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                card("关于") {
                    HStack(spacing: 12) {
                        HeadphoneIconView(model: HeadphoneCatalog.match(name: "AirPods Pro 2") ?? HeadphoneCatalog.generic, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("AirHours")
                                .font(.headline)
                            Text("蓝牙耳机使用时长分析")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("V1.0")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color.primary.opacity(0.07)))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 130)
        }
        .scrollIndicators(.hidden)
    }

    private var healthStatusTitle: String {
        if health.useDemoData { return "演示数据已开启" }
        if health.isLoading { return "正在读取健康数据…" }
        if !health.samples.isEmpty { return "已读取 \(health.samples.count) 条耳机记录" }
        return "尚未读取健康数据"
    }

    private var healthStatusDetail: String {
        if health.useDemoData { return "当前统计来自模拟数据，共 \(health.samples.count) 条" }
        if health.samples.isEmpty { return "点击下方按钮授权后读取近 90 天的耳机听力记录" }
        let last = health.samples.last?.start.formatted(date: .abbreviated, time: .shortened) ?? "-"
        return "最近记录：\(last)"
    }

    private func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 24)
    }

    private func styleRow(_ style: GlassStyle) -> some View {
        let selected = settings.glassStyle == style
        return Button {
            withAnimation(.easeInOut(duration: 0.3)) {
                settings.glassStyle = style
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(swatchGradient(for: style))
                    if style == .liquid {
                        Circle()
                            .fill(Color.white.opacity(0.55))
                            .frame(width: 16, height: 16)
                            .blur(radius: 3)
                            .offset(x: -8, y: -7)
                    }
                }
                .frame(width: 44, height: 44)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(style.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(style.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? Theme.accent : Color.secondary.opacity(0.5))
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func swatchGradient(for style: GlassStyle) -> LinearGradient {
        if style == .liquid {
            return LinearGradient(
                colors: [Theme.accent.opacity(0.85), Theme.mint.opacity(0.7), Theme.pink.opacity(0.45)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [Color.white.opacity(0.5), Color.white.opacity(0.12)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
