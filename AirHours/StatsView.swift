import SwiftUI
import Charts

struct StatsView: View {
    @EnvironmentObject private var health: HealthKitManager
    @EnvironmentObject private var store: DeviceStore
    @State private var selectedDeviceID: UUID?
    @State private var period: StatsPeriod = .day

    private var selectedDevice: Device? {
        guard let id = selectedDeviceID else { return nil }
        return store.devices.first { $0.id == id }
    }

    private var samples: [UsageSample] { health.samples }

    private var currentInterval: DateInterval {
        UsageAnalytics.interval(for: period)
    }

    private var periodTotal: TimeInterval {
        UsageAnalytics.total(samples: samples, deviceKey: selectedDevice?.rawName, in: currentInterval)
    }

    private var buckets: [UsageBucket] {
        UsageAnalytics.series(samples: samples, deviceKey: selectedDevice?.rawName, period: period)
    }

    private var ringProgress: Double {
        let peak = buckets.map(\.duration).max() ?? 0
        let base = max(peak, periodTotal, 1800)
        guard base > 0 else { return 0 }
        return min(1, periodTotal / base)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header
                if store.devices.isEmpty {
                    emptyState
                } else {
                    UsageRing(
                        progress: ringProgress,
                        total: periodTotal,
                        caption: period.caption,
                        deviceName: selectedDevice?.displayName ?? "全部耳机"
                    )
                    .padding(.top, 4)
                    deviceStrip
                    detailSection
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 130)
        }
        .scrollIndicators(.hidden)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("统计")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text("已分析 \(store.devices.count) 台蓝牙耳机")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "headphones")
                .font(.system(size: 50, weight: .semibold))
                .foregroundStyle(Theme.accent)
            Text("还没有设备数据")
                .font(.headline)
            Text("请在「设置」中读取健康数据，或开启演示数据体验完整效果。")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 26)
        .padding(.top, 40)
    }

    private var deviceStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                allChip(isSelected: selectedDevice == nil)
                ForEach(store.devices) { device in
                    deviceChip(device, isSelected: device.id == selectedDevice?.id)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
        }
        .frame(maxWidth: .infinity)
    }

    private func allChip(isSelected: Bool) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.3)) {
                selectedDeviceID = nil
            }
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(LinearGradient(colors: [Theme.accent, Theme.accent2], startPoint: .topLeading, endPoint: .bottomTrailing))
                    Image(systemName: "headphones")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(width: 50, height: 50)
                .padding(4)
                .background {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(isSelected ? Theme.accent : Color.clear, lineWidth: 2.5)
                }
                .scaleEffect(isSelected ? 1.08 : 1.0)
                Text("全部")
                    .font(.caption2.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Color.primary : Color.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func deviceChip(_ device: Device, isSelected: Bool) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.3)) {
                selectedDeviceID = device.id
            }
        } label: {
            VStack(spacing: 6) {
                HeadphoneIconView(model: device.model, size: 50)
                    .padding(4)
                    .background {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(isSelected ? Theme.accent : Color.clear, lineWidth: 2.5)
                    }
                    .scaleEffect(isSelected ? 1.08 : 1.0)
                Text(device.displayName)
                    .font(.caption2.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                    .lineLimit(1)
                    .frame(maxWidth: 72)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var detailSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("详细数据")
                    .font(.headline)
                Spacer()
                Text(selectedDevice?.model.name ?? "全部耳机合计")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Picker("视图", selection: $period) {
                ForEach(StatsPeriod.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.segmented)

            Chart(buckets) { bucket in
                BarMark(
                    x: .value("时间", bucket.label),
                    y: .value("时长", bucket.duration / 60)
                )
                .foregroundStyle(
                    LinearGradient(colors: [Theme.accent, Theme.accent2], startPoint: .top, endPoint: .bottom)
                )
                .cornerRadius(6)
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine()
                        .foregroundStyle(Color.primary.opacity(0.08))
                    AxisValueLabel {
                        if let minutes = value.as(Double.self) {
                            Text("\(Int(minutes))m")
                        }
                    }
                }
            }
            .frame(height: 190)

            Divider()
                .opacity(0.4)

            ForEach(Array(buckets.reversed())) { bucket in
                bucketRow(bucket)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 26)
    }

    private func bucketRow(_ bucket: UsageBucket) -> some View {
        HStack(spacing: 10) {
            Text(bucket.label)
                .font(.subheadline.weight(.medium))
                .frame(width: 56, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.07))
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.accent, Theme.mint], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(bucket.duration > 0 ? 6 : 0, geo.size.width * CGFloat(share(bucket))))
                }
            }
            .frame(height: 8)
            Text(UsageFormat.chinese(bucket.duration))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 82, alignment: .trailing)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(height: 26)
    }

    private func share(_ bucket: UsageBucket) -> Double {
        let peak = buckets.map(\.duration).max() ?? 0
        guard peak > 0 else { return 0 }
        return bucket.duration / peak
    }
}

struct UsageRing: View {
    var progress: Double
    var total: TimeInterval
    var caption: String
    var deviceName: String

    var body: some View {
        ZStack {
            Circle()
                .fill(.ultraThinMaterial)
                .padding(20)
            Circle()
                .stroke(Color.primary.opacity(0.08), style: StrokeStyle(lineWidth: 24, lineCap: .round))
            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(
                    AngularGradient(
                        colors: [Theme.accent, Theme.mint, Theme.pink, Theme.accent2, Theme.accent],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360)
                    ),
                    style: StrokeStyle(lineWidth: 24, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: Theme.accent.opacity(0.45), radius: 14)
                .animation(.easeInOut(duration: 0.7), value: progress)
            Circle()
                .stroke(Color.white.opacity(0.25), lineWidth: 1)
                .padding(34)
            VStack(spacing: 7) {
                Image(systemName: "headphones")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                Text(UsageFormat.chinese(total))
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.55)
                    .lineLimit(1)
                    .contentTransition(.numericText())
                Text(caption)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                if !deviceName.isEmpty {
                    Text(deviceName)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 46)
        }
        .frame(width: 270, height: 270)
    }
}
