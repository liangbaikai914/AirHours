import Foundation

struct UsageBucket: Identifiable {
    let label: String
    let date: Date
    let duration: TimeInterval

    var id: Date { date }
}

enum StatsPeriod: String, CaseIterable, Identifiable {
    case day, week, month, total

    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: return "日"
        case .week: return "周"
        case .month: return "月"
        case .total: return "全部"
        }
    }

    var caption: String {
        switch self {
        case .day: return "今日使用时长"
        case .week: return "本周使用时长"
        case .month: return "本月使用时长"
        case .total: return "累计使用时长"
        }
    }
}

enum UsageAnalytics {
    static func interval(for period: StatsPeriod, reference: Date = Date(), calendar: Calendar = .current) -> DateInterval {
        switch period {
        case .day:
            return calendar.dateInterval(of: .day, for: reference)
                ?? DateInterval(start: calendar.startOfDay(for: reference), duration: 86400)
        case .week:
            return calendar.dateInterval(of: .weekOfYear, for: reference)
                ?? DateInterval(start: calendar.startOfDay(for: reference), duration: 86400)
        case .month:
            return calendar.dateInterval(of: .month, for: reference)
                ?? DateInterval(start: calendar.startOfDay(for: reference), duration: 86400)
        case .total:
            return DateInterval(start: .distantPast, end: .distantFuture)
        }
    }

    static func total(samples: [UsageSample], deviceKey: String?, in interval: DateInterval) -> TimeInterval {
        samples.reduce(0) { partial, sample in
            guard deviceKey == nil || sample.deviceKey == deviceKey else { return partial }
            guard sample.start >= interval.start && sample.start < interval.end else { return partial }
            return partial + sample.duration
        }
    }

    static func series(samples: [UsageSample], deviceKey: String?, period: StatsPeriod, reference: Date = Date(), calendar: Calendar = .current) -> [UsageBucket] {
        let filtered = deviceKey == nil ? samples : samples.filter { $0.deviceKey == deviceKey }
        switch period {
        case .day:
            let today = calendar.startOfDay(for: reference)
            return (0..<7).reversed().compactMap { offset in
                guard let day = calendar.date(byAdding: .day, value: -offset, to: today),
                      let dayInterval = calendar.dateInterval(of: .day, for: day) else { return nil }
                let duration = filtered
                    .filter { $0.start >= dayInterval.start && $0.start < dayInterval.end }
                    .reduce(0) { $0 + $1.duration }
                let label = offset == 0 ? "今天" : weekdayLabel(for: day, calendar: calendar)
                return UsageBucket(label: label, date: day, duration: duration)
            }
        case .week:
            guard let currentStart = calendar.dateInterval(of: .weekOfYear, for: reference)?.start else { return [] }
            return (0..<8).reversed().compactMap { offset in
                guard let weekStart = calendar.date(byAdding: .weekOfYear, value: -offset, to: currentStart),
                      let weekInterval = calendar.dateInterval(of: .weekOfYear, for: weekStart) else { return nil }
                let duration = filtered
                    .filter { $0.start >= weekInterval.start && $0.start < weekInterval.end }
                    .reduce(0) { $0 + $1.duration }
                let label = offset == 0 ? "本周" : monthDayLabel(for: weekStart, calendar: calendar)
                return UsageBucket(label: label, date: weekStart, duration: duration)
            }
        case .month:
            guard let currentStart = calendar.dateInterval(of: .month, for: reference)?.start else { return [] }
            return (0..<6).reversed().compactMap { offset in
                guard let monthStart = calendar.date(byAdding: .month, value: -offset, to: currentStart),
                      let monthInterval = calendar.dateInterval(of: .month, for: monthStart) else { return nil }
                let duration = filtered
                    .filter { $0.start >= monthInterval.start && $0.start < monthInterval.end }
                    .reduce(0) { $0 + $1.duration }
                let comps = calendar.dateComponents([.year, .month], from: monthStart)
                let year = comps.year ?? 0
                let month = comps.month ?? 0
                let isCurrentYear = year == calendar.component(.year, from: reference)
                let label: String
                if offset == 0 {
                    label = "本月"
                } else if isCurrentYear {
                    label = "\(month)月"
                } else {
                    label = "\(String(format: "%02d", year % 100))/\(month)"
                }
                return UsageBucket(label: label, date: monthStart, duration: duration)
            }
        case .total:
            guard let earliest = filtered.map(\.start).min() else { return [] }
            let firstMonthStart = calendar.dateInterval(of: .month, for: earliest)?.start ?? earliest
            let currentMonthStart = calendar.dateInterval(of: .month, for: reference)?.start ?? reference
            var monthStarts: [Date] = []
            var cursor = firstMonthStart
            while cursor <= currentMonthStart {
                monthStarts.append(cursor)
                guard let next = calendar.date(byAdding: .month, value: 1, to: cursor), next > cursor else { break }
                cursor = next
            }
            if monthStarts.count > 24 {
                let years = Set(monthStarts.map { calendar.component(.year, from: $0) }).sorted()
                return years.compactMap { year -> UsageBucket? in
                    guard let start = calendar.date(from: DateComponents(year: year, month: 1, day: 1)),
                          let end = calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1)) else { return nil }
                    let duration = filtered
                        .filter { $0.start >= start && $0.start < end }
                        .reduce(0) { $0 + $1.duration }
                    return UsageBucket(label: "\(year)年", date: start, duration: duration)
                }
            }
            return monthStarts.map { monthStart -> UsageBucket in
                var duration: TimeInterval = 0
                if let monthInterval = calendar.dateInterval(of: .month, for: monthStart) {
                    duration = filtered
                        .filter { $0.start >= monthInterval.start && $0.start < monthInterval.end }
                        .reduce(0) { $0 + $1.duration }
                }
                let comps = calendar.dateComponents([.year, .month], from: monthStart)
                let label = String(format: "%02d/%d", (comps.year ?? 0) % 100, comps.month ?? 1)
                return UsageBucket(label: label, date: monthStart, duration: duration)
            }
        }
    }

    private static func weekdayLabel(for date: Date, calendar: Calendar) -> String {
        let names = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        let index = calendar.component(.weekday, from: date) - 1
        return names.indices.contains(index) ? names[index] : ""
    }

    private static func monthDayLabel(for date: Date, calendar: Calendar) -> String {
        let comps = calendar.dateComponents([.month, .day], from: date)
        return "\(comps.month ?? 0)/\(comps.day ?? 0)"
    }
}

enum UsageFormat {
    static func chinese(_ t: TimeInterval) -> String {
        let totalMinutes = Int(t / 60)
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours > 0 {
            return minutes > 0 ? "\(hours)小时\(minutes)分" : "\(hours)小时"
        }
        if totalMinutes > 0 { return "\(minutes)分钟" }
        return t > 0 ? "不足1分钟" : "0分钟"
    }
}
