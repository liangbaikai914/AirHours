import SwiftUI

enum HeadphoneBrand: String, CaseIterable, Codable, Identifiable {
    case airpods = "AirPods"
    case xiaomi = "Xiaomi"
    case oppo = "OPPO"
    case huawei = "HUAWEI"
    case other = "其他"

    var id: String { rawValue }

    var label: String { self == .other ? "其他品牌" : rawValue }

    var colors: [Color] {
        switch self {
        case .airpods: return [Color(red: 0.58, green: 0.66, blue: 0.80), Color(red: 0.30, green: 0.36, blue: 0.52)]
        case .xiaomi: return [Color(red: 1.0, green: 0.64, blue: 0.22), Color(red: 1.0, green: 0.36, blue: 0.12)]
        case .oppo: return [Color(red: 0.20, green: 0.80, blue: 0.56), Color(red: 0.04, green: 0.52, blue: 0.42)]
        case .huawei: return [Color(red: 0.96, green: 0.32, blue: 0.36), Color(red: 0.70, green: 0.10, blue: 0.20)]
        case .other: return [Color(red: 0.62, green: 0.52, blue: 0.96), Color(red: 0.40, green: 0.30, blue: 0.76)]
        }
    }
}

enum EarphoneKind: String, Codable {
    case classic
    case inEar
    case overEar
}

struct HeadphoneModel: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let brand: HeadphoneBrand
    let kind: EarphoneKind
    let keywords: [String]
    let sfSymbol: String?
}

enum HeadphoneCatalog {
    static let generic = HeadphoneModel(
        id: "generic",
        name: "通用蓝牙耳机",
        brand: .other,
        kind: .inEar,
        keywords: [],
        sfSymbol: nil
    )

    static let all: [HeadphoneModel] = [
        HeadphoneModel(id: "airpods-pro-2", name: "AirPods Pro (第二代)", brand: .airpods, kind: .inEar, keywords: ["airpods pro 2nd", "airpods pro (2nd", "airpods pro 第二代", "airpods pro 2", "airpods pro (2"], sfSymbol: "airpodspro"),
        HeadphoneModel(id: "airpods-pro", name: "AirPods Pro", brand: .airpods, kind: .inEar, keywords: ["airpods pro"], sfSymbol: "airpodspro"),
        HeadphoneModel(id: "airpods-4", name: "AirPods 4", brand: .airpods, kind: .inEar, keywords: ["airpods 4", "airpods (4"], sfSymbol: "airpods"),
        HeadphoneModel(id: "airpods-3", name: "AirPods (第三代)", brand: .airpods, kind: .classic, keywords: ["airpods 3", "airpods (3", "airpods 第三代"], sfSymbol: "airpods"),
        HeadphoneModel(id: "airpods-2", name: "AirPods (第二代)", brand: .airpods, kind: .classic, keywords: ["airpods 2", "airpods (2", "airpods 第二代"], sfSymbol: "airpods"),
        HeadphoneModel(id: "airpods-1", name: "AirPods (第一代)", brand: .airpods, kind: .classic, keywords: ["airpods 1", "airpods (1", "airpods 第一代"], sfSymbol: "airpods"),
        HeadphoneModel(id: "airpods-max", name: "AirPods Max", brand: .airpods, kind: .overEar, keywords: ["airpods max"], sfSymbol: "airpodsmax"),
        HeadphoneModel(id: "airpods-generic", name: "AirPods", brand: .airpods, kind: .classic, keywords: ["airpods"], sfSymbol: "airpods"),

        HeadphoneModel(id: "redmi-buds-6-pro", name: "Redmi Buds 6 Pro", brand: .xiaomi, kind: .inEar, keywords: ["redmi buds 6 pro"], sfSymbol: nil),
        HeadphoneModel(id: "redmi-buds-6", name: "Redmi Buds 6", brand: .xiaomi, kind: .inEar, keywords: ["redmi buds 6"], sfSymbol: nil),
        HeadphoneModel(id: "redmi-buds-5-pro", name: "Redmi Buds 5 Pro", brand: .xiaomi, kind: .inEar, keywords: ["redmi buds 5 pro"], sfSymbol: nil),
        HeadphoneModel(id: "redmi-buds-5", name: "Redmi Buds 5", brand: .xiaomi, kind: .inEar, keywords: ["redmi buds 5"], sfSymbol: nil),
        HeadphoneModel(id: "redmi-buds-4-pro", name: "Redmi Buds 4 Pro", brand: .xiaomi, kind: .inEar, keywords: ["redmi buds 4 pro"], sfSymbol: nil),
        HeadphoneModel(id: "redmi-buds-4", name: "Redmi Buds 4", brand: .xiaomi, kind: .inEar, keywords: ["redmi buds 4"], sfSymbol: nil),
        HeadphoneModel(id: "xiaomi-buds-5", name: "Xiaomi Buds 5", brand: .xiaomi, kind: .inEar, keywords: ["xiaomi buds 5"], sfSymbol: nil),
        HeadphoneModel(id: "xiaomi-buds-4-pro", name: "Xiaomi Buds 4 Pro", brand: .xiaomi, kind: .inEar, keywords: ["xiaomi buds 4 pro"], sfSymbol: nil),
        HeadphoneModel(id: "xiaomi-generic", name: "小米 / Redmi 耳机", brand: .xiaomi, kind: .inEar, keywords: ["redmi", "xiaomi", "小米"], sfSymbol: nil),

        HeadphoneModel(id: "enco-x3", name: "OPPO Enco X3", brand: .oppo, kind: .inEar, keywords: ["enco x3"], sfSymbol: nil),
        HeadphoneModel(id: "enco-x2", name: "OPPO Enco X2", brand: .oppo, kind: .inEar, keywords: ["enco x2"], sfSymbol: nil),
        HeadphoneModel(id: "enco-free4", name: "OPPO Enco Free4", brand: .oppo, kind: .inEar, keywords: ["enco free4"], sfSymbol: nil),
        HeadphoneModel(id: "enco-free3", name: "OPPO Enco Free3", brand: .oppo, kind: .inEar, keywords: ["enco free3"], sfSymbol: nil),
        HeadphoneModel(id: "enco-air4-pro", name: "OPPO Enco Air4 Pro", brand: .oppo, kind: .inEar, keywords: ["enco air4 pro"], sfSymbol: nil),
        HeadphoneModel(id: "enco-air3-pro", name: "OPPO Enco Air3 Pro", brand: .oppo, kind: .inEar, keywords: ["enco air3 pro"], sfSymbol: nil),
        HeadphoneModel(id: "enco-air2-pro", name: "OPPO Enco Air2 Pro", brand: .oppo, kind: .inEar, keywords: ["enco air2 pro"], sfSymbol: nil),
        HeadphoneModel(id: "oppo-generic", name: "OPPO / 一加 耳机", brand: .oppo, kind: .inEar, keywords: ["enco", "oppo", "oneplus", "一加"], sfSymbol: nil),

        HeadphoneModel(id: "freebuds-pro-4", name: "HUAWEI FreeBuds Pro 4", brand: .huawei, kind: .inEar, keywords: ["freebuds pro 4"], sfSymbol: nil),
        HeadphoneModel(id: "freebuds-pro-3", name: "HUAWEI FreeBuds Pro 3", brand: .huawei, kind: .inEar, keywords: ["freebuds pro 3"], sfSymbol: nil),
        HeadphoneModel(id: "freebuds-pro-2", name: "HUAWEI FreeBuds Pro 2", brand: .huawei, kind: .inEar, keywords: ["freebuds pro 2"], sfSymbol: nil),
        HeadphoneModel(id: "freebuds-6i", name: "HUAWEI FreeBuds 6i", brand: .huawei, kind: .inEar, keywords: ["freebuds 6i"], sfSymbol: nil),
        HeadphoneModel(id: "freebuds-5i", name: "HUAWEI FreeBuds 5i", brand: .huawei, kind: .inEar, keywords: ["freebuds 5i"], sfSymbol: nil),
        HeadphoneModel(id: "freebuds-se-3", name: "HUAWEI FreeBuds SE 3", brand: .huawei, kind: .inEar, keywords: ["freebuds se 3"], sfSymbol: nil),
        HeadphoneModel(id: "freebuds-studio", name: "HUAWEI FreeBuds Studio", brand: .huawei, kind: .overEar, keywords: ["freebuds studio"], sfSymbol: nil),
        HeadphoneModel(id: "huawei-generic", name: "华为 FreeBuds 耳机", brand: .huawei, kind: .inEar, keywords: ["freebuds", "huawei", "华为"], sfSymbol: nil)
    ]

    static func model(for id: String) -> HeadphoneModel {
        all.first { $0.id == id } ?? generic
    }

    static func models(for brand: HeadphoneBrand) -> [HeadphoneModel] {
        all.filter { $0.brand == brand }
    }

    static func match(name: String) -> HeadphoneModel? {
        let lower = name.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !lower.isEmpty else { return nil }
        var best: (model: HeadphoneModel, score: Int)?
        for model in all {
            for keyword in model.keywords where lower.contains(keyword) {
                if best == nil || keyword.count > best!.score {
                    best = (model, keyword.count)
                }
            }
        }
        return best?.model
    }
}
