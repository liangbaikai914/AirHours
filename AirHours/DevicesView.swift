import SwiftUI

struct DevicesView: View {
    @EnvironmentObject private var store: DeviceStore
    @EnvironmentObject private var health: HealthKitManager
    @AppStorage("airhours.deviceGridLayout") private var isGrid = false
    @State private var editingDeviceID: UUID?

    private var columns: [GridItem] {
        [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]
    }

    private var editingBinding: Binding<Device?> {
        Binding(
            get: { store.devices.first { $0.id == editingDeviceID } },
            set: { editingDeviceID = $0?.id }
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                if store.devices.isEmpty {
                    emptyState
                } else if isGrid {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(store.devices) { device in
                            gridCard(device)
                        }
                    }
                } else {
                    VStack(spacing: 12) {
                        ForEach(store.devices) { device in
                            listRow(device)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 130)
        }
        .scrollIndicators(.hidden)
        .sheet(item: editingBinding) { device in
            DeviceDetailSheet(deviceID: device.id)
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text("设备")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text(store.devices.isEmpty ? "等待读取健康数据" : "共 \(store.devices.count) 台 · 点击卡片可改名 / 换型号")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    isGrid.toggle()
                }
            } label: {
                Image(systemName: isGrid ? "list.bullet" : "square.grid.2x2")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 42, height: 42)
                    .glassCard(cornerRadius: 14)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "headphones")
                .font(.system(size: 46, weight: .semibold))
                .foregroundStyle(Theme.accent)
            Text("暂无设备报告")
                .font(.headline)
            Text("AirHours 会从健康 App 的耳机听力数据中自动整理设备。你可以先读取健康数据，或开启演示数据预览效果。")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 12) {
                Button("读取健康数据") {
                    Task { await health.requestHealthAccess() }
                }
                .buttonStyle(.borderedProminent)
                Button("开启演示数据") {
                    health.useDemoData = true
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 26)
    }

    private func listRow(_ device: Device) -> some View {
        Button {
            editingDeviceID = device.id
        } label: {
            HStack(spacing: 14) {
                HeadphoneIconView(model: device.model, size: 48)
                VStack(alignment: .leading, spacing: 3) {
                    Text(device.displayName)
                        .font(.headline)
                        .lineLimit(1)
                    Text("\(device.model.brand.label) · \(device.model.name)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 3) {
                    Text(UsageFormat.chinese(todayDuration(device)))
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                    Text("今日")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(cornerRadius: 22)
            .contentShape(RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                editingDeviceID = device.id
            } label: {
                Label("编辑设备", systemImage: "pencil")
            }
            Button(role: .destructive) {
                delete(device)
            } label: {
                Label("删除设备", systemImage: "trash")
            }
        }
    }

    private func gridCard(_ device: Device) -> some View {
        Button {
            editingDeviceID = device.id
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HeadphoneIconView(model: device.model, size: 52)
                Text(device.displayName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(device.model.name)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption2)
                    Text(UsageFormat.chinese(todayDuration(device)))
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                }
                .foregroundStyle(Theme.accent)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(cornerRadius: 22)
            .contentShape(RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                editingDeviceID = device.id
            } label: {
                Label("编辑设备", systemImage: "pencil")
            }
            Button(role: .destructive) {
                delete(device)
            } label: {
                Label("删除设备", systemImage: "trash")
            }
        }
    }

    private func todayDuration(_ device: Device) -> TimeInterval {
        UsageAnalytics.total(
            samples: health.samples,
            deviceKey: device.rawName,
            in: UsageAnalytics.interval(for: .day)
        )
    }

    private func delete(_ device: Device) {
        withAnimation {
            store.delete(device)
        }
    }
}
