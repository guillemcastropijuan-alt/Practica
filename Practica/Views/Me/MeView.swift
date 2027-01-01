import SwiftUI

/// Yo: la racha, tres números y las herramientas para tocar por tu cuenta
struct MeView: View {
    @Environment(Store.self) private var store
    @Environment(UIState.self) private var ui
    @State private var showSettings = false
    @State private var tool: Tool?
    @State private var reviewing = false

    private enum Tool: String, Identifiable {
        case metronome, record, note, extra, progress, keyboard
        var id: String { rawValue }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    numbers
                    VStack(alignment: .leading, spacing: 12) {
                        Text(L("Para tocar por tu cuenta")).heavy(.title3).accessibilityAddTraits(.isHeader)
                        VStack(spacing: 0) {
                            row(L("Repaso de hoy"), "target") { reviewing = true }
                            divider
                            row(L("Metrónomo"), "metronome.fill") { tool = .metronome }
                            divider
                            row(L("Conectar mi teclado"), "pianokeys") { tool = .keyboard }
                            divider
                            row(L("Grabarme"), "mic.fill") { tool = .record }
                            divider
                            row(store.activeSession == nil ? L("Contar el tiempo que practico") : L("Volver a la sesión en marcha"), "timer") {
                                if store.activeSession == nil { store.startSession() }
                                ui.showLiveSession = true
                            }
                            divider
                            row(L("¿Qué nota es?"), "music.note") { tool = .note }
                            divider
                            row(L("Ejercicios sueltos"), "dumbbell.fill") { tool = .extra }
                        }
                        .padding(.horizontal, 18)
                        .keyShape(.white, radius: 22)
                    }
                    Button(L("Ver todo mi progreso")) { tool = .progress }
                        .buttonStyle(KeyButtonStyle(tone: .white, font: .headline))
                }
                .padding(20)
            }
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.background.ignoresSafeArea())
        .fullScreenCover(isPresented: $reviewing) { ReviewView().fontDesign(.rounded).tint(Theme.red) }
        .sheet(isPresented: $showSettings) { MoreView().fontDesign(.rounded) }
        .sheet(item: $tool) { tool in
            Group {
                switch tool {
                case .metronome: closable(L("Metrónomo")) { MetronomeControls() }
                case .keyboard: closable(L("Conectar mi teclado")) { KeyboardConnectView() }
                case .record: closable(L("Grabarme")) { RecordingsView() }
                case .note: closable(L("¿Qué nota es?")) { NoteFinderView() }
                case .extra: closable(L("Ejercicios sueltos")) { ExtraList() }
                case .progress: StatsView()
                }
            }
            .fontDesign(.rounded)
            .tint(Theme.red)
        }
    }

    private func closable<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        NavigationStack {
            content()
                .themedBackground()
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L("Cerrar")) { tool = nil } } }
        }
    }

    // MARK: Arriba

    private var header: some View {
        let streak = store.activityStreak
        let active = store.activeDays
        return EbonyHeader {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(streak == 0 ? L("Hoy empieza tu racha") : streak == 1 ? L("1 día seguido") : L("{0} días seguidos", streak))
                        .heavy(.title)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    RoundIconButton(symbol: "slider.horizontal.3", label: L("Ajustes"), filled: true, onDark: true) { showSettings = true }
                }
                HStack(spacing: 5) {
                    ForEach(week, id: \.self) { day in
                        let done = active.contains(Store.dayKey(day))
                        let today = Calendar.current.isDateInToday(day)
                        VStack(spacing: 4) {
                            Spacer(minLength: 0)
                            if done { Image(systemName: "checkmark").font(.caption.weight(.black)) }
                            Text(letter(day)).heavy(.callout)
                        }
                        .foregroundStyle(day > Date() ? Theme.lock : Theme.ebony)
                        .padding(.bottom, 8)
                        .frame(maxWidth: .infinity)
                        .frame(height: 72)
                        .keyShape(done ? .yellow : .ivory, radius: 10, edge: 4, flatTop: true)
                        .overlay(alignment: .top) { if today { Circle().fill(Theme.felt).frame(width: 8, height: 8).padding(.top, 9) } }
                        .accessibilityElement()
                        .accessibilityLabel("\(day.formatted(.dateTime.weekday(.wide).locale(Language.locale))): \(done ? L("hecho") : L("sin tocar"))")
                    }
                }
            }
        }
    }

    /// De lunes a domingo
    private var week: [Date] {
        let start = Stats.interval(of: .week, containing: Date()).start
        return (0..<7).compactMap { Calendar.practice.date(byAdding: .day, value: $0, to: start) }
    }

    private func letter(_ day: Date) -> String {
        let index = Calendar.practice.component(.weekday, from: day)
        var calendar = Calendar.practice
        calendar.locale = Language.locale
        let letters = calendar.veryShortStandaloneWeekdaySymbols
        return letters[max(0, min(letters.count - 1, index - 1))]
    }

    // MARK: Números

    private var numbers: some View {
        let week = Stats.sessions(store.data.sessions, in: Stats.interval(of: .week, containing: Date()))
        let minutes = week.reduce(0) { $0 + $1.totalSeconds } / 60
        let lessons = store.settings.foundationsDone.count
        let songs = store.settings.fragmentProgress.filter { $0.hasSuffix("|tocada") }.count
        return HStack(alignment: .top, spacing: 10) {
            number(minutes, minutes == 1 ? L("minuto esta semana") : L("minutos esta semana"))
            number(lessons, lessons == 1 ? L("lección hecha") : L("lecciones hechas"))
            number(songs, songs == 1 ? L("canción que tocas") : L("canciones que tocas"))
        }
    }

    private func number(_ value: Int, _ text: String) -> some View {
        VStack(spacing: 3) {
            Text("\(value)").heavy(.title)
            Text(text).strong(.footnote).foregroundStyle(Theme.grey).multilineTextAlignment(.center)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: 104)
        .keyShape(.white, radius: 20)
        .accessibilityElement(children: .combine)
    }

    private var divider: some View { Rectangle().fill(Theme.track).frame(height: 2) }

    private func row(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.headline.weight(.black)).foregroundStyle(Theme.purple).frame(width: 26)
                Text(title).strong(.headline).multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.right").font(.subheadline.weight(.black)).foregroundStyle(Theme.lock)
            }
            .frame(minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Ejercicios cortos fuera del camino
private struct ExtraList: View {
    @Environment(Store.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                NavigationLink { WarmupView() } label: { card(L("Calentar los dedos"), L("4 ejercicios, 3 minutos"), "flame.fill") }
                NavigationLink { TravelListView() } label: { card(L("Arpegios y escalas largas"), L("Dos y tres octavas sin atascarte"), "arrow.left.and.right") }
                NavigationLink { FoundationLessonView(lesson: store.dailyChallenge) } label: {
                    card(L("Leer 5 melodías nuevas"), store.challengeDoneToday ? L("Hecho hoy") : L("Cada día son distintas"), "eye.fill")
                }
                NavigationLink { TrainersView() } label: { card(L("Contrarreloj"), L("Notas y oído, un minuto"), "timer") }
                NavigationLink { GlossaryView() } label: { card(L("Diccionario"), L("Qué significa cada palabra"), "character.book.closed.fill") }
            }
            .buttonStyle(.plain)
            .padding(20)
        }
        .foregroundStyle(Theme.ink)
    }

    private func card(_ title: String, _ subtitle: String, _ icon: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(Theme.violet, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).heavy(.headline)
                Text(subtitle).strong(.subheadline).foregroundStyle(Theme.grey)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.headline.weight(.black)).foregroundStyle(Theme.lock)
        }
        .padding(12)
        .keyShape(.white, radius: 20)
    }
}
