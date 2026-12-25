import Foundation

extension Calendar {
    /// Calendario de la app: semanas de lunes a domingo
    static let practice: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Language.locale
        c.firstWeekday = 2
        c.minimumDaysInFirstWeek = 4
        return c
    }()
}

struct DayValue: Identifiable, Hashable {
    let date: Date
    let seconds: Int
    var id: Date { date }
    var minutes: Double { Double(seconds) / 60 }
}

struct TimeShare: Identifiable, Hashable {
    let id: String
    let title: String
    let pieceID: UUID?
    let seconds: Int
}

struct DayPart: Identifiable, Hashable {
    let name: String
    let symbol: String
    let sessions: Int
    let seconds: Int
    let averageRating: Double
    var id: String { name }
}

enum StatsPeriod: String, CaseIterable, Identifiable {
    case week, month, year
    var id: String { rawValue }
    var title: String {
        switch self {
        case .week: return L("Semana")
        case .month: return L("Mes")
        case .year: return L("Año")
        }
    }
    var component: Calendar.Component {
        switch self {
        case .week: return .weekOfYear
        case .month: return .month
        case .year: return .year
        }
    }
}

enum Stats {
    static var cal: Calendar { Calendar.practice }

    static func day(_ date: Date) -> Date { cal.startOfDay(for: date) }

    static func addDays(_ n: Int, to date: Date) -> Date {
        cal.date(byAdding: .day, value: n, to: date) ?? date.addingTimeInterval(Double(n) * 86_400)
    }

    static func secondsByDay(_ sessions: [PracticeSession]) -> [Date: Int] {
        var result: [Date: Int] = [:]
        for s in sessions { result[day(s.start), default: 0] += s.totalSeconds }
        return result
    }

    static func sessions(_ sessions: [PracticeSession], in interval: DateInterval) -> [PracticeSession] {
        sessions.filter { $0.start >= interval.start && $0.start < interval.end }
    }

    static func seconds(_ sessions: [PracticeSession], in interval: DateInterval) -> Int {
        Self.sessions(sessions, in: interval).reduce(0) { $0 + $1.totalSeconds }
    }

    static func secondsToday(_ sessions: [PracticeSession], now: Date = Date()) -> Int {
        let start = day(now)
        return seconds(sessions, in: DateInterval(start: start, end: addDays(1, to: start)))
    }

    /// Racha actual: días seguidos practicando. Si hoy aún no has practicado, la racha de ayer sigue viva.
    static func currentStreak(_ byDay: [Date: Int], now: Date = Date()) -> Int {
        var d = day(now)
        if (byDay[d] ?? 0) == 0 { d = addDays(-1, to: d) }
        var count = 0
        while (byDay[d] ?? 0) > 0 {
            count += 1
            d = addDays(-1, to: d)
        }
        return count
    }

    static func bestStreak(_ byDay: [Date: Int]) -> Int {
        let days = byDay.filter { $0.value > 0 }.keys.sorted()
        var best = 0
        var run = 0
        var previous: Date?
        for d in days {
            if let p = previous, cal.isDate(addDays(1, to: p), inSameDayAs: d) {
                run += 1
            } else {
                run = 1
            }
            best = max(best, run)
            previous = d
        }
        return best
    }

    static func interval(of period: StatsPeriod, containing date: Date) -> DateInterval {
        cal.dateInterval(of: period.component, for: date)
            ?? DateInterval(start: day(date), duration: 86_400)
    }

    static func shift(_ date: Date, by period: StatsPeriod, _ n: Int) -> Date {
        cal.date(byAdding: period.component, value: n, to: date) ?? date
    }

    /// Minutos de cada día dentro del intervalo
    static func dailySeries(_ byDay: [Date: Int], in interval: DateInterval) -> [DayValue] {
        var result: [DayValue] = []
        var d = day(interval.start)
        while d < interval.end {
            result.append(DayValue(date: d, seconds: byDay[d] ?? 0))
            d = addDays(1, to: d)
        }
        return result
    }

    /// Minutos de cada mes dentro del año
    static func monthlySeries(_ sessions: [PracticeSession], in year: DateInterval) -> [DayValue] {
        var result: [DayValue] = []
        var m = year.start
        while m < year.end {
            let next = cal.date(byAdding: .month, value: 1, to: m) ?? year.end
            result.append(DayValue(date: m, seconds: seconds(sessions, in: DateInterval(start: m, end: next))))
            m = next
        }
        return result
    }

    /// Tiempo por pieza (o por bloque, si no hay pieza)
    static func timeByPiece(_ sessions: [PracticeSession], title: (Segment) -> String) -> [TimeShare] {
        var totals: [String: (title: String, pieceID: UUID?, seconds: Int)] = [:]
        for s in sessions {
            for seg in s.segments {
                let key = seg.pieceID?.uuidString ?? "label:\(seg.label)"
                if var existing = totals[key] {
                    existing.seconds += seg.seconds
                    totals[key] = existing
                } else {
                    totals[key] = (title: title(seg), pieceID: seg.pieceID, seconds: seg.seconds)
                }
            }
        }
        return totals
            .map { TimeShare(id: $0.key, title: $0.value.title, pieceID: $0.value.pieceID, seconds: $0.value.seconds) }
            .filter { $0.seconds > 0 }
            .sorted { $0.seconds > $1.seconds }
    }

    /// Valoración media y tiempo por franja del día (solo sesiones valoradas)
    static func byTimeOfDay(_ sessions: [PracticeSession]) -> [DayPart] {
        let parts: [(String, String, ClosedRange<Int>)] = [
            (L("Mañana"), "sunrise.fill", 6...11), (L("Tarde"), "sun.max.fill", 12...19), (L("Noche"), "moon.stars.fill", 20...29),
        ]
        return parts.compactMap { part -> DayPart? in
            let (name, symbol, hours) = part
            let matching = sessions.filter { s in
                var h = cal.component(.hour, from: s.start)
                if h < 6 { h += 24 }
                return hours.contains(h)
            }
            guard !matching.isEmpty else { return nil }
            let rated = matching.filter { $0.rating > 0 }
            let avg = rated.isEmpty ? 0 : Double(rated.reduce(0) { $0 + $1.rating }) / Double(rated.count)
            return DayPart(name: name, symbol: symbol, sessions: matching.count,
                           seconds: matching.reduce(0) { $0 + $1.totalSeconds }, averageRating: avg)
        }
    }

    /// Tiempo dedicado a cada tipo de trabajo (la sesión entera cuenta para cada etiqueta)
    static func timeByFocus(_ sessions: [PracticeSession]) -> [TimeShare] {
        var totals: [String: Int] = [:]
        for s in sessions {
            for tag in s.focus { totals[tag, default: 0] += s.totalSeconds }
        }
        return totals
            .map { TimeShare(id: $0.key, title: $0.key, pieceID: nil, seconds: $0.value) }
            .sorted { $0.seconds > $1.seconds }
    }
}

// MARK: - Formato de textos

enum Fmt {
    static let locale = Language.locale
    private static var formatters: [String: DateFormatter] = [:]

    static func date(_ date: Date, _ format: String) -> String {
        if let f = formatters[format] { return f.string(from: date) }
        let f = DateFormatter()
        f.locale = locale
        f.calendar = Calendar.practice
        f.setLocalizedDateFormatFromTemplate(format)
        formatters[format] = f
        return f.string(from: date)
    }

    /// "45 min", "1 h 20 min", "30 s"
    static func duration(_ seconds: Int) -> String {
        if seconds < 60 { return "\(max(0, seconds)) s" }
        let minutes = seconds / 60
        let h = minutes / 60
        let m = minutes % 60
        if h == 0 { return L("{0} min", minutes) }
        return m == 0 ? "\(h) h" : L("{0} h {1} min", h, m)
    }

    /// Minutos para gráficas: "45", "1,5 h"
    static func shortMinutes(_ seconds: Int) -> String {
        let minutes = seconds / 60
        if minutes < 60 { return L("{0} min", minutes) }
        let hours = Double(seconds) / 3600
        return String(format: "%.1f h", hours).replacingOccurrences(of: ".", with: ",")
    }

    /// "05:03" o "1:05:03"
    static func clock(_ seconds: Double) -> String {
        let t = max(0, Int(seconds))
        let h = t / 3600
        let m = (t % 3600) / 60
        let s = t % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }

    static func time(_ value: Date) -> String { Fmt.date(value, "HH:mm") }

    /// "Hoy", "Ayer", "jueves, 11 de diciembre"
    static func dayTitle(_ d: Date) -> String {
        let cal = Calendar.practice
        if cal.isDateInToday(d) { return L("Hoy") }
        if cal.isDateInYesterday(d) { return L("Ayer") }
        let sameYear = cal.isDate(d, equalTo: Date(), toGranularity: .year)
        return date(d, sameYear ? "EEEEdMMMM" : "EEEEdMMMMyyyy")
    }

    static func shortDay(_ d: Date) -> String {
        let cal = Calendar.practice
        if cal.isDateInToday(d) { return L("Hoy") }
        if cal.isDateInYesterday(d) { return L("Ayer") }
        return date(d, "dMMM")
    }

    static func bytes(_ n: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: n, countStyle: .file)
    }

    static func tempoName(_ bpm: Int) -> String {
        switch bpm {
        case ..<40: return L("Grave")
        case 40..<60: return L("Largo")
        case 60..<66: return L("Larghetto")
        case 66..<76: return L("Adagio")
        case 76..<108: return L("Andante")
        case 108..<120: return L("Moderato")
        case 120..<156: return L("Allegro")
        case 156..<176: return L("Vivace")
        case 176..<200: return L("Presto")
        default: return L("Prestissimo")
        }
    }
}
