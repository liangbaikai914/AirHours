import SwiftUI

enum Theme {
    static let accent = Color(red: 0.34, green: 0.55, blue: 1.0)
    static let accent2 = Color(red: 0.58, green: 0.42, blue: 1.0)
    static let mint = Color(red: 0.22, green: 0.82, blue: 0.74)
    static let pink = Color(red: 1.0, green: 0.45, blue: 0.62)
}

enum GlassStyle: String, CaseIterable, Identifiable, Codable {
    case liquid, frosted

    var id: String { rawValue }

    var title: String {
        switch self {
        case .liquid: return "液态玻璃"
        case .frosted: return "磨砂玻璃"
        }
    }

    var subtitle: String {
        switch self {
        case .liquid: return "通透高光 · 流动光感"
        case .frosted: return "柔和雾面 · 沉稳耐看"
        }
    }
}

enum AppearanceMode: String, CaseIterable, Identifiable, Codable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "日间"
        case .dark: return "夜间"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

final class AppSettings: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var glassStyle: GlassStyle {
        didSet { defaults.set(glassStyle.rawValue, forKey: "airhours.glassStyle") }
    }

    @Published var appearance: AppearanceMode {
        didSet { defaults.set(appearance.rawValue, forKey: "airhours.appearance") }
    }

    init() {
        glassStyle = GlassStyle(rawValue: defaults.string(forKey: "airhours.glassStyle") ?? "") ?? .liquid
        appearance = AppearanceMode(rawValue: defaults.string(forKey: "airhours.appearance") ?? "") ?? .system
    }
}
