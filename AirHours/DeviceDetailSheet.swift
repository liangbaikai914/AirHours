import SwiftUI

struct DeviceDetailSheet: View {
    @EnvironmentObject private var store: DeviceStore
    @Environment(\.dismiss) private var dismiss
    let deviceID: UUID

    @State private var name = ""
    @State private var modelID = HeadphoneCatalog.generic.id
    @State private var loaded = false

    private var device: Device? {
        store.devices.first { $0.id == deviceID }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        if let device {
                            previewCard(device)
                            nameCard
                            modelCard
                            Button(role: .destructive) {
                                store.delete(device)
                                dismiss()
                            } label: {
                                Label("删除设备", systemImage: "trash")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                            }
                            .buttonStyle(.bordered)
                            .tint(.red)
                        } else {
                            Text("设备已不存在")
                                .foregroundStyle(.secondary)
                                .padding(.top, 40)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(20)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("编辑设备")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .fontWeight(.semibold)
                }
            }
        }
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded, let device else { return }
        name = device.displayName
        modelID = device.modelID
        loaded = true
    }

    private func save() {
        guard let device else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        store.rename(device, to: trimmed == device.rawName ? "" : trimmed)
        store.updateModel(device, to: modelID)
        dismiss()
    }

    private func previewCard(_ device: Device) -> some View {
        HStack(spacing: 14) {
            HeadphoneIconView(model: HeadphoneCatalog.model(for: modelID), size: 58)
            VStack(alignment: .leading, spacing: 4) {
                Text(name.isEmpty ? device.rawName : name)
                    .font(.headline)
                    .lineLimit(1)
                Text(HeadphoneCatalog.model(for: modelID).name)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("原始识别名：\(device.rawName)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 24)
    }

    private var nameCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("设备名称")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            TextField("输入新名称", text: $name)
                .textFieldStyle(.plain)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                )
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 24)
    }

    private var modelCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("耳机型号")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            ForEach(HeadphoneBrand.allCases) { brand in
                brandSection(brand)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 24)
    }

    @ViewBuilder
    private func brandSection(_ brand: HeadphoneBrand) -> some View {
        let models = HeadphoneCatalog.models(for: brand)
        if !models.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(brand.label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(brand.colors[0])
                    .padding(.top, 6)
                ForEach(models) { model in
                    modelRow(model)
                }
            }
        }
    }

    private func modelRow(_ model: HeadphoneModel) -> some View {
        Button {
            modelID = model.id
        } label: {
            HStack(spacing: 10) {
                HeadphoneIconView(model: model, size: 32)
                Text(model.name)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                Spacer()
                if modelID == model.id {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.accent)
                }
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
