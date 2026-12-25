import SwiftUI

/// Calendario del último año: un cuadrito por día, más intenso cuanto más cerca del objetivo
struct CalendarHeatmapCard: View {
    @Environment(Store.self) private var store
    let onSelect: (Date) -> Void

    private let weeks = 53
    private let cell: CGFloat = 14
    private let gap: CGFloat = 3

    var body: some View {
        let byDay = Stats.secondsByDay(store.data.sessions)
        let goal = Double(max(1, store.settings.dailyGoalMinutes) * 60)
        let columns = makeColumns()
        let today = Stats.day(Date())
        let practiced = columns.joined().filter { (byDay[$0] ?? 0) > 0 }.count

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L("Calendario")).font(.headline)
                Spacer()
                Text(practiced == 1 ? L("1 día en el último año") : L("{0} días en el último año", practiced))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .top, spacing: 4) {
                // Lunes, miércoles y viernes
                VStack(alignment: .trailing, spacing: gap) {
                    Color.clear.frame(width: 10, height: 12)
                    ForEach(0..<7, id: \.self) { i in
                        Text(["L", "", "X", "", "V", "", ""][i])
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                            .frame(width: 10, height: cell)
                    }
                }

                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: gap) {
                            ForEach(Array(columns.enumerated()), id: \.offset) { index, week in
                                HeatmapColumn(week: week, label: monthLabel(for: week), today: today,
                                              cell: cell, gap: gap,
                                              colorFor: { day in color(seconds: byDay[day] ?? 0, goal: goal, future: day > today) },
                                              onSelect: onSelect)
                                    .id(index)
                            }
                        }
                        .padding(.trailing, 2)
                    }
                    .onAppear { proxy.scrollTo(columns.count - 1, anchor: .trailing) }
                }
            }

            HStack(spacing: 4) {
                Spacer()
                Text(L("Menos")).font(.caption2).foregroundStyle(.secondary)
                ForEach([0.0, 0.3, 0.6, 0.9, 1.2], id: \.self) { f in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(color(seconds: Int(f * goal), goal: goal, future: false))
                        .frame(width: 12, height: 12)
                }
                Text(L("Más")).font(.caption2).foregroundStyle(.secondary)
            }
            Text(L("Toca un día para ver sus sesiones. Lleno = objetivo cumplido."))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .card()
    }

    /// 53 columnas de lunes a domingo, la última es la semana actual
    private func makeColumns() -> [[Date]] {
        let thisWeek = Stats.interval(of: .week, containing: Date()).start
        let first = Stats.addDays(-(weeks - 1) * 7, to: thisWeek)
        return (0..<weeks).map { w in
            (0..<7).map { d in Stats.day(Stats.addDays(w * 7 + d, to: first)) }
        }
    }

    private func monthLabel(for week: [Date]) -> String {
        guard let firstOfMonth = week.first(where: { Calendar.practice.component(.day, from: $0) == 1 }) else { return "" }
        return Fmt.date(firstOfMonth, "MMM").replacingOccurrences(of: ".", with: "")
    }

    private func color(seconds: Int, goal: Double, future: Bool) -> Color {
        if future { return .clear }
        if seconds <= 0 { return Color(.systemGray5) }
        let f = Double(seconds) / goal
        switch f {
        case ..<0.34: return Color.accentColor.opacity(0.3)
        case ..<0.67: return Color.accentColor.opacity(0.55)
        case ..<1: return Color.accentColor.opacity(0.8)
        default: return Color.accentColor
        }
    }
}

private struct HeatmapColumn: View {
    let week: [Date]
    let label: String
    let today: Date
    let cell: CGFloat
    let gap: CGFloat
    let colorFor: (Date) -> Color
    let onSelect: (Date) -> Void

    var body: some View {
        VStack(spacing: gap) {
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
                .fixedSize()
                .frame(width: cell, height: 12, alignment: .leading)
            ForEach(week, id: \.self) { day in
                dayCell(day)
            }
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let isToday = Calendar.practice.isDate(day, inSameDayAs: today)
        let shape = RoundedRectangle(cornerRadius: 3, style: .continuous)
        return shape
            .fill(colorFor(day))
            .overlay(shape.stroke(Color.primary.opacity(isToday ? 0.6 : 0), lineWidth: 1))
            .frame(width: cell, height: cell)
            .contentShape(Rectangle())
            .onTapGesture { if day <= today { onSelect(day) } }
    }
}
