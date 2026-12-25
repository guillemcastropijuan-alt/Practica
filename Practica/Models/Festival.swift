import Foundation

/// Fiestas con canciones propias. Solo se ven desde un mes antes y hasta que acaban
enum Festival: String, CaseIterable, Identifiable {
    case christmas = "navidad", newYear = "nochevieja", kings = "reyes", valentine = "valentin", carnival = "carnaval"
    case patrick = "patricio", easter = "santa", mother = "madre", halloween, hanukkah = "hanuka", lunar = "chino"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .christmas: return L("Navidad")
        case .newYear: return L("Nochevieja")
        case .kings: return L("Reyes")
        case .valentine: return L("San Valentín")
        case .carnival: return L("Carnaval")
        case .patrick: return L("San Patricio")
        case .easter: return L("Semana Santa y Pascua")
        case .mother: return L("Día de la Madre")
        case .halloween: return L("Halloween")
        case .hanukkah: return L("Janucá")
        case .lunar: return L("Año Nuevo chino")
        }
    }

    var symbol: String {
        switch self {
        case .christmas: return "snowflake"
        case .newYear: return "party.popper.fill"
        case .kings: return "crown.fill"
        case .valentine: return "heart.fill"
        case .carnival: return "theatermasks.fill"
        case .patrick: return "leaf.fill"
        case .easter: return "sunrise.fill"
        case .mother: return "gift.fill"
        case .halloween: return "moon.stars.fill"
        case .hanukkah: return "flame.fill"
        case .lunar: return "sparkles"
        }
    }

    private static let gregorian: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        return c
    }()

    private static func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        gregorian.date(from: DateComponents(year: year, month: month, day: day)) ?? .distantPast
    }

    /// Domingo de Pascua (algoritmo gregoriano anónimo)
    static func easterSunday(_ year: Int) -> Date {
        let a = year % 19, b = year / 100, c = year % 100
        let d = b / 4, e = b % 4, f = (b + 8) / 25, g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let n = h + l - 7 * m + 114
        return day(year, n / 31, n % 31 + 1)
    }

    private static func shift(_ date: Date, _ days: Int) -> Date { gregorian.date(byAdding: .day, value: days, to: date) ?? date }

    /// Primer y último día de la fiesta que empieza ese año
    func dates(_ year: Int) -> (first: Date, last: Date)? {
        switch self {
        case .christmas: return (Self.day(year, 12, 24), Self.day(year + 1, 1, 6))
        case .newYear: return (Self.day(year, 12, 31), Self.day(year + 1, 1, 1))
        case .kings: return (Self.day(year, 1, 5), Self.day(year, 1, 6))
        case .valentine: return (Self.day(year, 2, 14), Self.day(year, 2, 14))
        case .carnival:
            // Del Jueves Lardero al entierro de la sardina
            let ash = Self.shift(Self.easterSunday(year), -46)
            return (Self.shift(ash, -6), ash)
        case .patrick: return (Self.day(year, 3, 17), Self.day(year, 3, 17))
        case .easter:
            let sunday = Self.easterSunday(year)
            return (Self.shift(sunday, -7), Self.shift(sunday, 1))
        case .mother:
            // Primer domingo de mayo
            let first = Self.day(year, 5, 1)
            let sunday = Self.shift(first, (8 - Self.gregorian.component(.weekday, from: first)) % 7)
            return (sunday, sunday)
        case .halloween: return (Self.day(year, 10, 31), Self.day(year, 11, 1))
        case .hanukkah:
            // 25 de kislev, ocho días
            return Self.other(.hebrew, month: 3, day: 25, year: year).map { ($0, Self.shift($0, 7)) }
        case .lunar:
            // Hasta la fiesta de los faroles
            return Self.other(.chinese, month: 1, day: 1, year: year).map { ($0, Self.shift($0, 14)) }
        }
    }

    /// El día de otro calendario que cae dentro de este año nuestro
    private static func other(_ identifier: Calendar.Identifier, month: Int, day wanted: Int, year: Int) -> Date? {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = .current
        return calendar.nextDate(after: shift(day(year, 1, 1), -1), matching: DateComponents(month: month, day: wanted), matchingPolicy: .nextTime)
            .flatMap { gregorian.component(.year, from: $0) == year ? $0 : nil }
    }

    /// Desde un mes antes de empezar hasta el final del último día
    func isOn(_ now: Date = Date()) -> Bool {
        let year = Self.gregorian.component(.year, from: now)
        return (year - 1...year + 1).contains { y in
            guard let (first, last) = dates(y), let opens = Self.gregorian.date(byAdding: .month, value: -1, to: first) else { return false }
            return now >= opens && now < Self.shift(last, 1)
        }
    }

    /// Las de ahora: primero la que antes empieza
    static func current(_ now: Date = Date()) -> [Festival] {
        let year = gregorian.component(.year, from: now)
        func starts(_ f: Festival) -> Date {
            (year - 1...year + 1).compactMap { f.dates($0) }.filter { shift($0.last, 1) > now }.map(\.first).min() ?? .distantFuture
        }
        return allCases.filter { $0.isOn(now) }.sorted { starts($0) < starts($1) }
    }
}
