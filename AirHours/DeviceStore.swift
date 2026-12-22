import Foundation
import Combine

struct Device: Identifiable, Codable, Hashable {
    var id: UUID
    var rawName: String
    var customName: String
    var modelID: String
    var dateAdded: Date

    var displayName: String { customName.isEmpty ? rawName : customName }
    var model: HeadphoneModel { HeadphoneCatalog.model(for: modelID) }
}

final class DeviceStore: ObservableObject {
    @Published private(set) var devices: [Device] = []

    private var hiddenNames: Set<String> = []
    private let devicesKey = "airhours.devices.v1"
    private let hiddenKey = "airhours.hiddenDevices.v1"

    init() {
        load()
    }

    func sync(detectedNames: [String]) {
        var changed = false
        for name in detectedNames where !name.isEmpty && !hiddenNames.contains(name) {
            if !devices.contains(where: { $0.rawName == name }) {
                let model = HeadphoneCatalog.match(name: name) ?? HeadphoneCatalog.generic
                devices.append(Device(id: UUID(), rawName: name, customName: "", modelID: model.id, dateAdded: Date()))
                changed = true
            }
        }
        if changed { save() }
    }

    func rename(_ device: Device, to newName: String) {
        guard let index = devices.firstIndex(where: { $0.id == device.id }) else { return }
        devices[index].customName = newName
        save()
    }

    func updateModel(_ device: Device, to modelID: String) {
        guard let index = devices.firstIndex(where: { $0.id == device.id }) else { return }
        devices[index].modelID = modelID
        save()
    }

    func delete(_ device: Device) {
        devices.removeAll { $0.id == device.id }
        hiddenNames.insert(device.rawName)
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(devices) {
            UserDefaults.standard.set(data, forKey: devicesKey)
        }
        UserDefaults.standard.set(Array(hiddenNames), forKey: hiddenKey)
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: devicesKey),
           let decoded = try? JSONDecoder().decode([Device].self, from: data) {
            devices = decoded
        }
        if let hidden = UserDefaults.standard.stringArray(forKey: hiddenKey) {
            hiddenNames = Set(hidden)
        }
    }
}
