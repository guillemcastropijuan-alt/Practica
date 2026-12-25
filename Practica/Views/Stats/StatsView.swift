import Charts
import SwiftUI

struct StatsView: View {
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    @State private var period: StatsPeriod = .week
    @State private var anchor = Date()
    @State private var paywall: ProFeature?
    @State private var selectedDay: DaySelection?
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker(L("Periodo"), selection: $period) {
                        ForEach(StatsPeriod.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    if period != .week && !pro.canUse(.fullStats) {
                        ProLockedCard(feature: .fullStats) { paywall = .fullStats }
                    } else {
                        PeriodStats(period: period, anchor: $anchor)
                    }

                    StreakCard()

                    AchievementsCard()

                    if pro.canUse(.fullStats) {
                        CalendarHeatmapCard { day in selectedDay = DaySelection(date: day) }
                    } else {
                        ProLockedCard(feature: .fullStats) { paywall = .fullStats }
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle(L("Progreso"))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        HistoryView().themedBackground()
                    } label: {
                        Label(L("Historial"), systemImage: "clock.arrow.circlepath")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Label(L("Ajustes"), systemImage: "gearshape") }
                }
            }
            .sheet(isPresented: $showSettings) { MoreView() }
            .onChange(of: period) { anchor = Date() }
            .sheet(item: $paywall) { PaywallView(highlight: $0) }
            .sheet(item: $selectedDay) { DaySessionsSheet(day: $0.date) }
        }
    }
}

struct DaySelection: Identifiable {
    let date: Date
    var id: Date { date }
}

/// Resumen, gráfica, piezas y tipos de trabajo del periodo elegido
struct PeriodStats: View {
    @Environment(Store.self) private var store
    let period: StatsPeriod
    @Binding var anchor: Date

    var body: some View {
        let interval = Stats.interval(of: period, containing: anchor)
        let sessions = Stats.sessions(store.data.sessions, in: interval)
        let byDay = Stats.secondsByDay(sessions)
        let total = sessions.reduce(0) { $0 + $1.totalSeconds }
        let daysPracticed = byDay.values.filter { $0 > 0 }.count
        let elapsedDays = max(1, Stats.dailySeries(byDay, in: DateInterval(start: interval.start,
                                                                          end: min(interval.end, Stats.addDays(1, to: Stats.day(Date()))))).count)

        VStack(spacing: 16) {
            navigator(interval)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatTile(title: L("Total"), value: Fmt.duration(total), systemImage: "clock.fill")
                StatTile(title: L("Media al día"), value: Fmt.duration(total / elapsedDays), systemImage: "chart.line.uptrend.xyaxis")
                StatTile(title: L("Días practicados"), value: "\(daysPracticed)", systemImage: "checkmark.circle.fill", tint: .green)
                StatTile(title: L("Sesiones"), value: "\(sessions.count)", systemImage: "music.note", tint: .orange)
            }

            VStack(alignment: .leading, spacing: 12) {
                Text(period == .year ? L("Minutos por mes") : L("Minutos por día")).font(.headline)
                switch period {
                case .week:
                    DailyChart(series: Stats.dailySeries(byDay, in: interval),
                               goal: store.settings.dailyGoalMinutes, labelEveryDays: 1, weekdayLabels: true)
                case .month:
                    DailyChart(series: Stats.dailySeries(byDay, in: interval),
                               goal: store.settings.dailyGoalMinutes, labelEveryDays: 7, weekdayLabels: false)
                case .year:
                    MonthlyChart(series: Stats.monthlySeries(sessions, in: interval))
                }
            }
            .card()

            let pieces = Stats.timeByPiece(sessions) { store.title(for: $0) }
            if !pieces.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L("Tiempo por pieza")).font(.headline)
                    ForEach(pieces.prefix(10)) { item in
                        ShareBar(title: item.title, seconds: item.seconds, maxSeconds: pieces.first?.seconds ?? 1)
                    }
                }
                .card()
            }

            let parts = Stats.byTimeOfDay(sessions)
            if parts.count > 1 && sessions.filter({ $0.rating > 0 }).count >= 5 {
                TimeOfDayCard(parts: parts)
            }

            let focus = Stats.timeByFocus(sessions)
            if !focus.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L("Qué has trabajado")).font(.headline)
                    ForEach(focus.prefix(10)) { item in
                        ShareBar(title: item.title, seconds: item.seconds, maxSeconds: focus.first?.seconds ?? 1)
                    }
                }
                .card()
            }
        }
    }

    private func navigator(_ interval: DateInterval) -> some View {
        let isCurrent = interval.contains(Date())
        return HStack {
            Button {
                anchor = Stats.shift(anchor, by: period, -1)
            } label: {
                Image(systemName: "chevron.left").padding(8)
            }
            Spacer()
            Text(title(interval)).font(.headline)
            Spacer()
            Button {
                anchor = Stats.shift(anchor, by: period, 1)
            } label: {
                Image(systemName: "chevron.right").padding(8)
            }
            .disabled(isCurrent)
        }
    }

    private func title(_ interval: DateInterval) -> String {
        switch period {
        case .week:
            let last = Stats.addDays(-1, to: interval.end)
            return "\(Fmt.date(interval.start, "dMMM")) – \(Fmt.date(last, "dMMM"))"
        case .month:
            return Fmt.date(interval.start, "MMMMyyyy").capitalized
        case .year:
            return Fmt.date(interval.start, "yyyy")
        }
    }
}

struct DailyChart: View {
    let series: [DayValue]
    let goal: Int
    let labelEveryDays: Int
    let weekdayLabels: Bool

    var body: some View {
        Chart {
            ForEach(series) { day in
                BarMark(x: .value(L("Día"), day.date, unit: .day),
                        y: .value(L("Minutos"), day.minutes))
                    .foregroundStyle(day.minutes >= Double(goal) ? Color.accentColor : Color.accentColor.opacity(0.55))
                    .cornerRadius(4)
            }
            RuleMark(y: .value(L("Objetivo"), Double(goal)))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .foregroundStyle(Color.secondary)
                .annotation(position: .top, alignment: .trailing) {
                    Text(L("Objetivo")).font(.caption2).foregroundStyle(.secondary)
                }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: labelEveryDays)) { _ in
                AxisGridLine()
                AxisValueLabel(format: labelFormat, centered: true)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        .frame(height: 200)
    }

    private var labelFormat: Date.FormatStyle {
        weekdayLabels ? Date.FormatStyle.dateTime.weekday(.narrow) : Date.FormatStyle.dateTime.day()
    }
}

struct MonthlyChart: View {
    let series: [DayValue]

    var body: some View {
        Chart {
            ForEach(series) { month in
                BarMark(x: .value(L("Mes"), month.date, unit: .month),
                        y: .value(L("Horas"), month.minutes / 60))
                    .foregroundStyle(Color.accentColor.gradient)
                    .cornerRadius(4)
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) { _ in
                AxisValueLabel(format: .dateTime.month(.narrow), centered: true)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        .chartYAxisLabel(L("horas"))
        .frame(height: 200)
    }
}

struct StreakCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        let byDay = Stats.secondsByDay(store.data.sessions)
        HStack(spacing: 12) {
            StatTile(title: L("Racha actual"), value: days(Stats.currentStreak(byDay)), systemImage: "flame.fill", tint: .orange)
            StatTile(title: L("Mejor racha"), value: days(Stats.bestStreak(byDay)), systemImage: "trophy.fill", tint: .yellow)
        }
    }

    private func days(_ n: Int) -> String { n == 1 ? L("1 día") : L("{0} días", n) }
}

/// Cuándo practicas y cuándo te sale mejor (según tu valoración)
struct TimeOfDayCard: View {
    let parts: [DayPart]

    var body: some View {
        let best = parts.filter { $0.averageRating > 0 }.max { $0.averageRating < $1.averageRating }
        VStack(alignment: .leading, spacing: 12) {
            Text(L("Cuándo te sale mejor")).font(.headline)
            ForEach(parts) { part in
                HStack(spacing: 12) {
                    Image(systemName: part.symbol)
                        .foregroundStyle(part.id == best?.id ? Color.orange : Color.secondary)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(part.name).font(.subheadline.weight(.medium))
                        Text(L("{0} sesiones · {1}", part.sessions, Fmt.duration(part.seconds)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if part.averageRating > 0 {
                        Text(String(format: "%.1f", part.averageRating).replacingOccurrences(of: ".", with: ","))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                        Image(systemName: "star.fill").font(.caption).foregroundStyle(.yellow)
                    }
                }
            }
            if let best {
                Text(L("Tus sesiones de {0} son las que mejor valoras.", best.name.inSentence))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .card()
    }
}

/// Medallas: hitos que se consiguen practicando (como las insignias de otras apps)
struct AchievementsCard: View {
    @Environment(Store.self) private var store
    @State private var selected: Achievement?

    var body: some View {
        let list = store.achievements
        let done = list.filter(\.done).count
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(L("Medallas"), systemImage: "medal.fill").font(.headline).foregroundStyle(Theme.purpleDark)
                Spacer()
                Text(L("{0} de {1}", done, list.count)).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            }
            HStack(spacing: 6) {
                Image(systemName: "star.fill").foregroundStyle(.yellow)
                Text(L("{0} estrellas en lecciones", store.totalStars)).font(.subheadline)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 14) {
                ForEach(list) { a in
                    Button { selected = a } label: {
                        VStack(spacing: 4) {
                            ZStack {
                                Circle()
                                    .fill(a.done ? Theme.purple : Theme.purple.opacity(0.08))
                                    .frame(width: 52, height: 52)
                                Circle()
                                    .trim(from: 0, to: a.done ? 0 : a.progress)
                                    .stroke(Theme.purple, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                    .frame(width: 52, height: 52)
                                Image(systemName: a.symbol)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(a.done ? Color.white : Theme.purple.opacity(0.45))
                            }
                            Text(a.title)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(a.done ? .primary : .secondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .softCard()
        .alert(selected?.title ?? "", isPresented: Binding(get: { selected != nil }, set: { if !$0 { selected = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            if let a = selected {
                Text(a.done ? L("{0}. ¡Conseguida!", a.detail) : L("{0}. Llevas {1} de {2}.", a.detail, min(a.current, a.goal), a.goal))
            }
        }
    }
}
