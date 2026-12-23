import Foundation
import HealthKit
import Combine

struct UsageSample: Identifiable, Hashable {
    let id = UUID()
    let deviceKey: String
    let start: Date
    let end: Date

    var duration: TimeInterval { max(0, end.timeIntervalSince(start)) }
}

final class HealthKitManager: ObservableObject {
    private let store = HKHealthStore()

    @Published var samples: [UsageSample]
    @Published var isLoading = false
    @Published var authorizationRequested = false
    @Published var errorMessage: String?
    @Published var useDemoData: Bool {
        didSet {
            guard oldValue != useDemoData else { return }
            UserDefaults.standard.set(useDemoData, forKey: Self.demoKey)
            reload()
        }
    }
    @Published var importedSamples: [UsageSample] = []

    private var healthSamples: [UsageSample] = []

    private static let demoKey = "airhours.useDemoData"
    private static let unknownDevice = "未知蓝牙耳机"

    init() {
        let demo = UserDefaults.standard.bool(forKey: Self.demoKey)
        useDemoData = demo
        samples = []
        importedSamples = loadImportedSamples()
        if demo {
            samples = DemoData.samples()
        } else if !importedSamples.isEmpty {
            samples = importedSamples
        }
    }

    var isHealthDataAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestHealthAccess() async {
        guard HKHealthStore.isHealthDataAvailable(),
              let type = HKObjectType.quantityType(forIdentifier: .headphoneAudioExposure) else {
            errorMessage = "当前设备不支持读取健康数据"
            return
        }
        do {
            try await store.requestAuthorization(toShare: [], read: [type])
            await MainActor.run {
                self.authorizationRequested = true
                self.reload()
            }
        } catch {
            await MainActor.run {
                self.errorMessage = "健康数据授权失败：\(error.localizedDescription)"
            }
        }
    }

    func reload() {
        if useDemoData {
            samples = DemoData.samples()
            return
        }
        if !importedSamples.isEmpty {
            samples = importedSamples
            return
        }
        fetchSamples()
    }

    func fetchSamples(days: Int = 90) {
        guard HKHealthStore.isHealthDataAvailable(),
              let type = HKObjectType.quantityType(forIdentifier: .headphoneAudioExposure) else { return }
        isLoading = true
        errorMessage = nil
        let calendar = Calendar.current
        let end = Date()
        let start = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -days, to: end) ?? end)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let sort = [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
        let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: sort) { [weak self] _, results, error in
            let raw = results as? [HKQuantitySample] ?? []
            DispatchQueue.main.async {
                guard let self else { return }
                self.isLoading = false
                if let error {
                    self.errorMessage = "读取健康数据失败：\(error.localizedDescription)"
                }
                let mapped = raw.map { sample in
                    UsageSample(deviceKey: Self.deviceKey(for: sample), start: sample.startDate, end: sample.endDate)
                }
                self.healthSamples = mapped
                if !self.useDemoData && self.importedSamples.isEmpty {
                    self.samples = mapped
                }
            }
        }
        store.execute(query)
    }

    // MARK: - 手动导入（export.zip / export.xml）

    func applyImported(samples newSamples: [UsageSample]) {
        importedSamples = newSamples
        persistImportedSamples(newSamples)
        if useDemoData {
            useDemoData = false
        } else {
            samples = newSamples
        }
    }

    func clearImported() {
        importedSamples = []
        try? FileManager.default.removeItem(at: importedFileURL)
        if useDemoData {
            samples = DemoData.samples()
        } else {
            samples = healthSamples
            fetchSamples()
        }
    }

    private struct PersistedSample: Codable {
        let deviceKey: String
        let start: Date
        let end: Date
    }

    private var importedFileURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("imported_samples.json")
    }

    private func persistImportedSamples(_ newSamples: [UsageSample]) {
        let items = newSamples.map {
            PersistedSample(deviceKey: $0.deviceKey, start: $0.start, end: $0.end)
        }
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: importedFileURL, options: .atomic)
        }
    }

    private func loadImportedSamples() -> [UsageSample] {
        guard let data = try? Data(contentsOf: importedFileURL),
              let items = try? JSONDecoder().decode([PersistedSample].self, from: data) else {
            return []
        }
        return items.map { UsageSample(deviceKey: $0.deviceKey, start: $0.start, end: $0.end) }
    }

    private static func deviceKey(for sample: HKQuantitySample) -> String {
        let candidates: [String?] = [
            sample.device?.name,
            sample.device?.model,
            sample.metadata?["HKDeviceName"] as? String,
            sample.metadata?["DeviceName"] as? String
        ]
        for candidate in candidates {
            guard let name = candidate?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { continue }
            let lower = name.lowercased()
            if lower.contains("iphone") || lower.contains("ipad") || lower.contains("watch") { continue }
            return name
        }
        return unknownDevice
    }
}

enum DemoData {
    static let deviceNames = [
        "AirPods Pro (2nd generation)",
        "Redmi Buds 5 Pro",
        "Enco X3",
        "FreeBuds Pro 3"
    ]

    private struct SeededGenerator: RandomNumberGenerator {
        private var state: UInt64
        init(seed: UInt64) { state = seed }
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }
    }

    static func samples() -> [UsageSample] {
        var rng = SeededGenerator(seed: 20261222)
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let popularity: [Double] = [0.95, 0.7, 0.6, 0.5]
        var result: [UsageSample] = []

        for dayOffset in 0..<90 {
            guard let day = calendar.date(byAdding: .day, value: -dayOffset, to: today) else { continue }
            let weekday = calendar.component(.weekday, from: day)
            let isWeekend = weekday == 1 || weekday == 7
            let maxSessions = isWeekend ? 3 : 2

            for (index, name) in deviceNames.enumerated() {
                let sessionCount = Int.random(in: 0...maxSessions, using: &rng)
                for session in 0..<sessionCount {
                    let roll = Double.random(in: 0...1, using: &rng)
                    if roll > popularity[index % popularity.count] { continue }
                    let hour = min(7 + (session * 5 + Int.random(in: 0...3, using: &rng)) % 15, 23)
                    let minute = Int.random(in: 0...55, using: &rng)
                    guard let start = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) else { continue }
                    let duration = TimeInterval(Int.random(in: 8...75, using: &rng) * 60)
                    let end = min(start.addingTimeInterval(duration), day.addingTimeInterval(86399))
                    guard end > start else { continue }
                    result.append(UsageSample(deviceKey: name, start: start, end: end))
                }
            }
        }
        return result.sorted { $0.start < $1.start }
    }
}
