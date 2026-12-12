import SwiftUI

struct PiecesView: View {
    @Environment(Store.self) private var store
    @State private var search = ""
    @State private var showArchived = false
    @State private var showNew = false
    @State private var toDelete: Piece?

    var body: some View {
        NavigationStack {
            List {
                if search.isEmpty {
                    Section {
                        NavigationLink {
                            LibraryView()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "books.vertical.fill")
                                    .font(.title2)
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 36)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Biblioteca de partituras").font(.headline)
                                    Text("\(LibraryCatalog.all.count) obras clásicas en 4 niveles, con clases")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    } footer: {
                        if store.data.pieces.isEmpty {
                            Text("También puedes añadir tus propias piezas con el botón +.")
                        }
                    }
                }
                ForEach(PieceStatus.allCases) { status in
                    let items = filtered.filter { $0.status == status }
                    if !items.isEmpty {
                        Section {
                            ForEach(items) { piece in
                                NavigationLink {
                                    PieceDetailView(pieceID: piece.id)
                                } label: {
                                    PieceRow(piece: piece)
                                }
                                .swipeActions(edge: .leading) {
                                    let next = nextStatus(piece.status)
                                    Button {
                                        store.setStatus(next, for: piece.id)
                                    } label: {
                                        Label(next.title, systemImage: next.symbol)
                                    }
                                    .tint(next.color)
                                }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        toDelete = piece
                                    } label: {
                                        Label("Borrar", systemImage: "trash")
                                    }
                                    Button {
                                        var p = piece
                                        p.archived.toggle()
                                        store.updatePiece(p)
                                    } label: {
                                        Label(piece.archived ? "Recuperar" : "Archivar", systemImage: "archivebox")
                                    }
                                    .tint(.gray)
                                }
                            }
                        } header: {
                            Label("\(status.title) (\(items.count))", systemImage: status.symbol)
                                .foregroundStyle(status.color)
                        }
                    }
                }
            }
            .overlay {
                if filtered.isEmpty && !search.isEmpty {
                    ContentUnavailableView.search(text: search)
                }
            }
            .searchable(text: $search, prompt: "Buscar pieza o compositor")
            .themedBackground()
            .navigationTitle("Mis piezas")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Toggle("Mostrar archivadas", isOn: $showArchived)
                    } label: {
                        Label("Opciones", systemImage: "line.3.horizontal.decrease.circle")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNew = true
                    } label: {
                        Label("Añadir pieza", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showNew) {
                PieceEditorView(piece: nil)
            }
            .confirmationDialog("¿Borrar esta pieza?", isPresented: deleteBinding, titleVisibility: .visible,
                                presenting: toDelete) { piece in
                Button("Borrar \(piece.title)", role: .destructive) { store.deletePiece(piece.id) }
            } message: { _ in
                Text("Se borran la pieza y sus partituras. Tus sesiones y grabaciones se conservan.")
            }
        }
    }

    private var filtered: [Piece] {
        let base = store.data.pieces
            .filter { showArchived || !$0.archived }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        let q = search.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return base }
        return base.filter {
            $0.title.localizedCaseInsensitiveContains(q) || $0.composer.localizedCaseInsensitiveContains(q)
        }
    }

    private func nextStatus(_ s: PieceStatus) -> PieceStatus {
        switch s {
        case .learning: return .polishing
        case .polishing: return .mastered
        case .mastered: return .learning
        }
    }

    private var deleteBinding: Binding<Bool> {
        Binding(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } })
    }
}

struct PieceRow: View {
    @Environment(Store.self) private var store
    let piece: Piece

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: piece.status.symbol)
                .foregroundStyle(piece.status.color)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(piece.title).lineLimit(1)
                    if piece.archived {
                        Image(systemName: "archivebox").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    private var subtitle: String {
        var parts: [String] = []
        if !piece.composer.isEmpty { parts.append(piece.composer) }
        let total = store.seconds(for: piece.id)
        if total > 0 { parts.append(Fmt.duration(total)) }
        if let last = store.lastPracticed(piece.id) {
            parts.append(Fmt.shortDay(last))
        } else {
            parts.append("Sin practicar")
        }
        return parts.joined(separator: " · ")
    }
}

struct PieceEditorView: View {
    let original: Piece?
    @State private var piece: Piece
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    init(piece: Piece?) {
        original = piece
        _piece = State(initialValue: piece ?? Piece(title: ""))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Título", text: $piece.title)
                    TextField("Compositor", text: $piece.composer)
                }
                Section("Estado") {
                    Picker("Estado", selection: $piece.status) {
                        ForEach(PieceStatus.allCases) { s in
                            Label(s.title, systemImage: s.symbol).tag(s)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section("Notas") {
                    TextField("Digitación, dudas, objetivos…", text: $piece.notes, axis: .vertical)
                        .lineLimit(3...10)
                }
            }
            .navigationTitle(original == nil ? "Nueva pieza" : "Editar pieza")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { save() }
                        .bold()
                        .disabled(piece.title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        var p = piece
        p.title = p.title.trimmingCharacters(in: .whitespacesAndNewlines)
        p.composer = p.composer.trimmingCharacters(in: .whitespacesAndNewlines)
        if original == nil { store.addPiece(p) } else { store.updatePiece(p) }
        dismiss()
    }
}
