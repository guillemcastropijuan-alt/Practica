import SwiftUI

/// Formulario de sesión: al terminar una sesión, para añadir una a mano o para editarla.
struct SessionEditorView: View {
    enum Mode { case finish, manual, edit }

    let mode: Mode
    @State private var session: PracticeSession
    @State private var confirmDiscard = false
    @State private var confirmDelete = false
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    init(mode: Mode, session: PracticeSession? = nil) {
        self.mode = mode
        let now = Date()
        let fallback = PracticeSession(start: now.addingTimeInterval(-1800), end: now,
                                       segments: [Segment(seconds: 1800)], isManual: true)
        _session = State(initialValue: session ?? fallback)
    }

    var body: some View {
        NavigationStack {
            Form {
                headerSection
                timeSection
                focusSection
                Section(L("Cómo ha ido")) {
                    RatingPicker(rating: $session.rating)
                }
                Section(L("Notas")) {
                    TextField(L("Qué ha ido bien, qué repasar la próxima vez…"), text: $session.notes, axis: .vertical)
                        .lineLimit(3...12)
                }
                actionsSection
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if mode != .finish {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L("Cancelar")) { dismiss() }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Guardar")) { save() }
                        .bold()
                        .disabled(session.totalSeconds == 0)
                }
            }
            .confirmationDialog(L("¿Descartar esta sesión?"), isPresented: $confirmDiscard, titleVisibility: .visible) {
                Button(L("Descartar sesión"), role: .destructive) {
                    store.discardActive()
                    dismiss()
                }
            } message: {
                Text(L("No se guardará el tiempo. Las grabaciones que hayas hecho se conservan."))
            }
            .confirmationDialog(L("¿Borrar esta sesión?"), isPresented: $confirmDelete, titleVisibility: .visible) {
                Button(L("Borrar sesión"), role: .destructive) {
                    store.deleteSession(session.id)
                    dismiss()
                }
            }
        }
        .interactiveDismissDisabled(mode == .finish)
    }

    private var title: String {
        switch mode {
        case .finish: return L("Sesión terminada")
        case .manual: return L("Añadir sesión")
        case .edit: return L("Editar sesión")
        }
    }

    // MARK: Secciones

    @ViewBuilder
    private var headerSection: some View {
        Section {
            if mode == .finish {
                VStack(spacing: 4) {
                    Text(Fmt.clock(Double(session.totalSeconds)))
                        .font(.system(size: 48, weight: .light, design: .rounded))
                        .monospacedDigit()
                    Text("\(Fmt.dayTitle(session.start)), \(Fmt.time(session.start))–\(Fmt.time(session.end))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            } else {
                DatePicker(L("Empezó"), selection: $session.start, in: ...Date())
            }
        }
    }

    private var timeSection: some View {
        Section {
            ForEach($session.segments) { $segment in
                SegmentEditorRow(segment: $segment)
            }
            .onDelete { session.segments.remove(atOffsets: $0) }
            Button {
                session.segments.append(Segment(seconds: 600))
            } label: {
                Label(L("Añadir pieza"), systemImage: "plus.circle")
            }
        } header: {
            Text(L("Tiempo"))
        } footer: {
            Text(L("Total: {0}. Desliza a la izquierda para quitar un tramo.", Fmt.duration(session.totalSeconds)))
        }
    }

    private var focusSection: some View {
        Section(L("Qué has trabajado")) {
            let tags = allTags
            FlowLayout(spacing: 8) {
                ForEach(tags, id: \.self) { tag in
                    Button {
                        toggle(tag)
                    } label: {
                        TagChip(text: tag, selected: session.focus.contains(tag))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
    }

    @ViewBuilder
    private var actionsSection: some View {
        switch mode {
        case .finish:
            Section {
                Button(L("Seguir practicando")) { dismiss() }
                Button(L("Descartar sesión"), role: .destructive) { confirmDiscard = true }
            }
        case .edit:
            Section {
                Button(L("Borrar sesión"), role: .destructive) { confirmDelete = true }
            }
        case .manual:
            EmptyView()
        }
    }

    // MARK: Lógica

    private var allTags: [String] {
        var tags = store.settings.focusTags
        for t in session.focus where !tags.contains(t) { tags.append(t) }
        return tags
    }

    private func toggle(_ tag: String) {
        if let i = session.focus.firstIndex(of: tag) {
            session.focus.remove(at: i)
        } else {
            session.focus.append(tag)
        }
    }

    private func save() {
        var s = session
        s.segments = Store.merge(s.segments)
        switch mode {
        case .finish:
            store.commitActive(s)
        case .manual:
            s.end = s.start.addingTimeInterval(Double(s.totalSeconds))
            s.isManual = true
            store.addSession(s)
        case .edit:
            if s.isManual { s.end = s.start.addingTimeInterval(Double(s.totalSeconds)) }
            store.updateSession(s)
        }
        dismiss()
    }
}

/// Un tramo de la sesión: pieza y tiempo
struct SegmentEditorRow: View {
    @Environment(Store.self) private var store
    @Binding var segment: Segment

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !segment.label.isEmpty {
                Text(segment.label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Picker(L("Pieza"), selection: pieceBinding) {
                Text(L("Práctica libre")).tag(UUID?.none)
                ForEach(pieceOptions) { piece in
                    Text(piece.title).tag(Optional(piece.id))
                }
                if let id = segment.pieceID, store.piece(id) == nil {
                    Text(segment.pieceTitle.isEmpty ? L("Pieza borrada") : segment.pieceTitle).tag(Optional(id))
                }
            }
            Stepper(value: minutesBinding, in: 0...600) {
                HStack {
                    Text(L("Tiempo"))
                    Spacer()
                    Text(Fmt.duration(segment.seconds))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var pieceOptions: [Piece] {
        var list = store.visiblePieces
        if let p = store.piece(segment.pieceID), p.archived { list.append(p) }
        return list
    }

    private var pieceBinding: Binding<UUID?> {
        Binding(get: { segment.pieceID },
                set: { id in
                    segment.pieceID = id
                    segment.pieceTitle = store.piece(id)?.title ?? ""
                })
    }

    private var minutesBinding: Binding<Int> {
        Binding(get: { segment.seconds / 60 },
                set: { minutes in segment.seconds = max(0, minutes * 60 + segment.seconds % 60) })
    }
}
