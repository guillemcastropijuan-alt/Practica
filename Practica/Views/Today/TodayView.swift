import SwiftUI

struct TodayView: View {
    @Environment(Store.self) private var store
    @Environment(UIState.self) private var ui
    @State private var showStart = false
    @State private var showManual = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TodayHeader()
                }

                if let active = store.activeSession {
                    Section {
                        Button {
                            ui.showLiveSession = true
                        } label: {
                            ActiveSessionRow(session: active)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    Section {
                        Button {
                            showStart = true
                        } label: {
                            Label("Empezar a practicar", systemImage: "play.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .listRowBackground(Color.clear)

                        ForEach(store.data.routines.prefix(3)) { routine in
                            Button {
                                store.startSession(routine: routine)
                                ui.showLiveSession = true
                            } label: {
                                HStack {
                                    Label(routine.name, systemImage: "list.bullet.rectangle")
                                    Spacer()
                                    Text("\(routine.totalMinutes) min").foregroundStyle(.secondary)
                                }
                            }
                            .disabled(routine.blocks.isEmpty)
                        }
                    }
                }

                CurrentPiecesSection()
                ReviewSection()
                RecentSessionsSection()
            }
            .navigationTitle("Hoy")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showManual = true
                    } label: {
                        Label("Añadir sesión", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showStart, onDismiss: {
                if store.activeSession != nil { ui.showLiveSession = true }
            }) {
                StartSessionSheet()
            }
            .sheet(isPresented: $showManual) {
                SessionEditorView(mode: .manual)
            }
        }
    }
}

/// Anillo del objetivo, racha y semana
struct TodayHeader: View {
    @Environment(Store.self) private var store

    var body: some View {
        let today = store.secondsToday
        let goal = max(1, store.settings.dailyGoalMinutes) * 60
        let byDay = Stats.secondsByDay(store.data.sessions)
        let streak = Stats.currentStreak(byDay)
        let week = Stats.seconds(store.data.sessions, in: Stats.interval(of: .week, containing: Date()))

        HStack(spacing: 20) {
            ZStack {
                GoalRing(progress: Double(today) / Double(goal), lineWidth: 11)
                VStack(spacing: 0) {
                    Text("\(today / 60)").font(.title.weight(.bold)).monospacedDigit()
                    Text("min").font(.caption).foregroundStyle(.secondary)
                }
            }
            .frame(width: 96, height: 96)

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(today >= goal ? "¡Objetivo cumplido!" : "Objetivo de hoy")
                        .font(.headline)
                    Text("\(today / 60) de \(goal / 60) min")
                        .foregroundStyle(.secondary)
                }
                Label(streak == 1 ? "1 día seguido" : "\(streak) días seguidos", systemImage: "flame.fill")
                    .foregroundStyle(streak > 0 ? Color.orange : Color.secondary)
                    .font(.subheadline.weight(.medium))
                Label("Semana: \(Fmt.duration(week))", systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
    }
}

/// Fila de la sesión en curso, con el tiempo en vivo
struct ActiveSessionRow: View {
    @Environment(Store.self) private var store
    let session: ActiveSession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack(spacing: 14) {
                Image(systemName: session.isPaused ? "pause.circle.fill" : "record.circle")
                    .font(.title)
                    .foregroundStyle(session.isPaused ? Color.secondary : Color.red)
                    .symbolEffect(.pulse, isActive: !session.isPaused)
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.isPaused ? "Sesión en pausa" : "Sesión en curso").font(.headline)
                    Text(currentTitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                Text(Fmt.clock(session.totalSeconds(at: context.date)))
                    .font(.title3.monospacedDigit().weight(.semibold))
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
            .padding(.vertical, 4)
        }
    }

    private var currentTitle: String {
        let seg = Segment(pieceID: session.currentPieceID, pieceTitle: session.currentPieceTitle,
                          label: session.currentLabel)
        return store.title(for: seg)
    }
}

struct CurrentPiecesSection: View {
    @Environment(Store.self) private var store

    var body: some View {
        let pieces = store.visiblePieces
            .filter { $0.status != .mastered }
            .sorted { (store.lastPracticed($0.id) ?? $0.createdAt) > (store.lastPracticed($1.id) ?? $1.createdAt) }
            .prefix(5)
        if pieces.isEmpty {
            Section {
                NavigationLink {
                    LibraryView()
                } label: {
                    Label("Elige una obra de la biblioteca para empezar", systemImage: "books.vertical.fill")
                }
            }
        } else {
            Section("Estás tocando") {
                ForEach(Array(pieces)) { piece in
                    NavigationLink {
                        PieceDetailView(pieceID: piece.id)
                    } label: {
                        PieceRow(piece: piece)
                    }
                }
            }
        }
    }
}

struct RecentSessionsSection: View {
    @Environment(Store.self) private var store

    var body: some View {
        Section {
            if store.data.sessions.isEmpty {
                Text("Aquí verás tus sesiones de práctica.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(store.data.sessions.prefix(5)) { session in
                    NavigationLink {
                        SessionDetailView(sessionID: session.id)
                    } label: {
                        SessionRow(session: session, showDay: true)
                    }
                }
                NavigationLink("Ver todo el historial") {
                    HistoryView()
                }
            }
        } header: {
            Text("Últimas sesiones")
        }
    }
}

/// Elegir qué practicar: libre, una pieza o una rutina
struct StartSessionSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        start(piece: nil, routine: nil)
                    } label: {
                        Label("Práctica libre", systemImage: "music.note")
                    }
                } footer: {
                    Text("Puedes cambiar de pieza durante la sesión.")
                }

                let routines = store.data.routines.filter { !$0.blocks.isEmpty }
                if !routines.isEmpty {
                    Section("Rutina") {
                        ForEach(routines) { routine in
                            Button {
                                start(piece: nil, routine: routine)
                            } label: {
                                HStack {
                                    Label(routine.name, systemImage: "list.bullet.rectangle")
                                    Spacer()
                                    Text("\(routine.blocks.count) bloques · \(routine.totalMinutes) min")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                ForEach(PieceStatus.allCases) { status in
                    let pieces = store.visiblePieces.filter { $0.status == status }
                    if !pieces.isEmpty {
                        Section(status.title) {
                            ForEach(pieces) { piece in
                                Button {
                                    start(piece: piece, routine: nil)
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(piece.title).foregroundStyle(.primary)
                                        if !piece.composer.isEmpty {
                                            Text(piece.composer).font(.caption).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("¿Qué vas a practicar?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }

    private func start(piece: Piece?, routine: Routine?) {
        store.startSession(piece: piece, routine: routine)
        dismiss()
    }
}

/// Piezas dominadas que hace tiempo que no tocas
struct ReviewSection: View {
    @Environment(Store.self) private var store

    var body: some View {
        let items = Array(store.piecesToReview().prefix(3))
        if !items.isEmpty {
            Section {
                ForEach(items, id: \.piece.id) { item in
                    NavigationLink {
                        PieceDetailView(pieceID: item.piece.id)
                    } label: {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundStyle(.green)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.piece.title).lineLimit(1)
                                Text(item.last.map { "Última vez: \(Fmt.dayTitle($0).lowercased())" } ?? "Aún no la has repasado")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            } header: {
                Text("Toca repasar")
            } footer: {
                Text("Piezas dominadas que llevas más de dos semanas sin tocar.")
            }
        }
    }
}
