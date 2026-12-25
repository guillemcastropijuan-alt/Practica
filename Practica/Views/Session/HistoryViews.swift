import SwiftUI

struct SessionRow: View {
    @Environment(Store.self) private var store
    let session: PracticeSession
    var showDay: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(titles)
                    .font(.body)
                    .lineLimit(2)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !session.focus.isEmpty {
                    Text(session.focus.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(Color.accentColor)
                        .lineLimit(1)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(Fmt.duration(session.totalSeconds))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                if session.rating > 0 {
                    StarRating(rating: session.rating, size: 9)
                }
            }
        }
        .padding(.vertical, 2)
    }

    private var titles: String {
        var names: [String] = []
        for seg in session.segments {
            let t = store.title(for: seg)
            if !names.contains(t) { names.append(t) }
        }
        return names.isEmpty ? L("Práctica") : names.joined(separator: ", ")
    }

    private var subtitle: String {
        var parts: [String] = []
        if showDay { parts.append(Fmt.shortDay(session.start)) }
        parts.append(session.isManual ? L("Añadida a mano") : "\(Fmt.time(session.start))–\(Fmt.time(session.end))")
        if let r = session.routineName { parts.append(r) }
        return parts.joined(separator: " · ")
    }
}

struct SessionDetailView: View {
    let sessionID: UUID
    @Environment(Store.self) private var store
    @State private var editing: PracticeSession?

    var body: some View {
        if let session = store.data.sessions.first(where: { $0.id == sessionID }) {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Fmt.duration(session.totalSeconds))
                            .font(.largeTitle.weight(.bold))
                        Text("\(Fmt.dayTitle(session.start)) · \(session.isManual ? L("añadida a mano") : "\(Fmt.time(session.start))–\(Fmt.time(session.end))")")
                            .foregroundStyle(.secondary)
                        if let r = session.routineName {
                            Label(r, systemImage: "list.bullet.rectangle")
                                .font(.subheadline)
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section(L("Tiempo")) {
                    ForEach(session.segments) { seg in
                        if let pieceID = seg.pieceID, store.piece(pieceID) != nil {
                            NavigationLink {
                                PieceDetailView(pieceID: pieceID)
                            } label: {
                                segmentRow(seg)
                            }
                        } else {
                            segmentRow(seg)
                        }
                    }
                }

                if !session.focus.isEmpty {
                    Section(L("Qué has trabajado")) {
                        FlowLayout(spacing: 8) {
                            ForEach(session.focus, id: \.self) { TagChip(text: $0, selected: true) }
                        }
                        .padding(.vertical, 4)
                    }
                }

                if session.rating > 0 {
                    Section(L("Cómo ha ido")) { StarRating(rating: session.rating, size: 18) }
                }

                if !session.notes.isEmpty {
                    Section(L("Notas")) { Text(session.notes) }
                }

                let recs = store.recordings(forSession: session.id)
                if !recs.isEmpty {
                    Section(L("Grabaciones")) {
                        ForEach(recs) { RecordingRow(recording: $0) }
                    }
                }
            }
            .navigationTitle(L("Sesión"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Editar")) { editing = session }
                }
            }
            .sheet(item: $editing) { s in
                SessionEditorView(mode: .edit, session: s)
            }
        } else {
            ContentUnavailableView(L("Sesión borrada"), systemImage: "trash")
        }
    }

    private func segmentRow(_ seg: Segment) -> some View {
        HStack {
            Text(store.title(for: seg))
            Spacer()
            Text(Fmt.duration(seg.seconds)).foregroundStyle(.secondary).monospacedDigit()
        }
    }
}

struct DayGroup: Identifiable {
    let day: Date
    let sessions: [PracticeSession]
    var id: Date { day }
    var total: Int { sessions.reduce(0) { $0 + $1.totalSeconds } }
}

func groupByDay(_ sessions: [PracticeSession]) -> [DayGroup] {
    Dictionary(grouping: sessions) { Stats.day($0.start) }
        .map { DayGroup(day: $0.key, sessions: $0.value.sorted { $0.start > $1.start }) }
        .sorted { $0.day > $1.day }
}

struct HistoryView: View {
    @Environment(Store.self) private var store
    @State private var showManual = false
    @State private var toDelete: PracticeSession?

    var body: some View {
        List {
            ForEach(groupByDay(store.data.sessions)) { group in
                Section {
                    ForEach(group.sessions) { session in
                        NavigationLink {
                            SessionDetailView(sessionID: session.id)
                        } label: {
                            SessionRow(session: session)
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                toDelete = session
                            } label: {
                                Label(L("Borrar"), systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text(Fmt.dayTitle(group.day))
                        Spacer()
                        Text(Fmt.duration(group.total))
                    }
                }
            }
        }
        .overlay {
            if store.data.sessions.isEmpty {
                ContentUnavailableView(L("Aún no hay sesiones"), systemImage: "clock",
                                       description: Text(L("Empieza a practicar desde Hoy o añade una sesión con el botón +.")))
            }
        }
        .navigationTitle(L("Historial"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showManual = true
                } label: {
                    Label(L("Añadir sesión"), systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showManual) {
            SessionEditorView(mode: .manual)
        }
        .confirmationDialog(L("¿Borrar esta sesión?"), isPresented: deleteBinding, titleVisibility: .visible,
                            presenting: toDelete) { s in
            Button(L("Borrar sesión"), role: .destructive) { store.deleteSession(s.id) }
        }
    }

    private var deleteBinding: Binding<Bool> {
        Binding(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } })
    }
}

/// Sesiones de un día (al tocar el calendario)
struct DaySessionsSheet: View {
    let day: Date
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            let sessions = store.data.sessions.filter { Calendar.practice.isDate($0.start, inSameDayAs: day) }
            List {
                if sessions.isEmpty {
                    Text(L("Este día no practicaste.")).foregroundStyle(.secondary)
                } else {
                    Section {
                        ForEach(sessions) { s in
                            NavigationLink {
                                SessionDetailView(sessionID: s.id)
                            } label: {
                                SessionRow(session: s)
                            }
                        }
                    } footer: {
                        Text(L("Total: {0}", Fmt.duration(sessions.reduce(0) { $0 + $1.totalSeconds })))
                    }
                }
            }
            .navigationTitle(Fmt.dayTitle(day))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Listo")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
