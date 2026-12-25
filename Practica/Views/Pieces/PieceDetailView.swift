import PDFKit
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct PieceDetailView: View {
    let pieceID: UUID
    @Environment(Store.self) private var store
    @Environment(UIState.self) private var ui
    @Environment(ProStore.self) private var pro
    @Environment(MetronomeEngine.self) private var metronome
    @Environment(\.dismiss) private var dismiss

    @State private var showEdit = false
    @State private var showImporter = false
    @State private var photoItem: PhotosPickerItem?
    @State private var scoreToShow: Attachment?
    @State private var paywall: ProFeature?
    @State private var confirmDelete = false
    @State private var showRecorder = false
    @State private var showMetronome = false
    @State private var showSong = false
    @State private var errorText: String?

    var body: some View {
        if let piece = store.piece(pieceID) {
            content(piece)
        } else {
            ContentUnavailableView(L("Pieza borrada"), systemImage: "music.note")
        }
    }

    private func content(_ piece: Piece) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(piece.title).font(.title.weight(.bold))
                    if !piece.composer.isEmpty {
                        Text(piece.composer).font(.title3).foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
                Picker(L("Estado"), selection: statusBinding(piece)) {
                    ForEach(PieceStatus.allCases) { s in Text(s.title).tag(s) }
                }
                .pickerStyle(.segmented)
                .listRowSeparator(.hidden)
            }

            Section {
                Button {
                    practice(piece)
                } label: {
                    Label(L("Tocar esta pieza"), systemImage: "play.fill")
                }
                .buttonStyle(PillButtonStyle())
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowBackground(Color.clear)
                if let score = piece.scores.first {
                    Button {
                        scoreToShow = score
                    } label: {
                        Label(L("Ver la partitura"), systemImage: "doc.richtext")
                    }
                    .buttonStyle(PillButtonStyle(color: Theme.levelColor(.elementary)))
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    .listRowBackground(Color.clear)
                }
            }

            Section {
                Button {
                    showSong = true
                } label: {
                    Label(OwnScore.exists(piece.id) ? L("Mira, aprende y toca") : L("Leer las notas y ver las manos"), systemImage: "hand.raised.fingers.spread.fill")
                }
                .disabled(piece.scores.isEmpty && !OwnScore.exists(piece.id))
                if OwnScore.exists(piece.id), !piece.scores.isEmpty {
                    Button(L("Volver a leer la partitura")) {
                        OwnScore.delete(piece.id)
                        showSong = true
                    }
                }
            }

            summarySection(piece)
            tempoSection(piece)
            scoresSection(piece)
            recordingsSection(piece)
            sessionsSection(piece)

            Section(L("Notas")) {
                TextField(L("Digitación, dudas, objetivos…"), text: notesBinding(piece), axis: .vertical)
                    .lineLimit(3...12)
            }
        }
        .themedBackground()
        .navigationTitle(piece.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showEdit = true
                    } label: {
                        Label(L("Editar"), systemImage: "pencil")
                    }
                    Button {
                        var p = piece
                        p.archived.toggle()
                        store.updatePiece(p)
                    } label: {
                        Label(piece.archived ? L("Recuperar del archivo") : L("Archivar"), systemImage: "archivebox")
                    }
                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        Label(L("Borrar pieza"), systemImage: "trash")
                    }
                } label: {
                    Label(L("Más"), systemImage: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showEdit) { PieceEditorView(piece: piece) }
        .fullScreenCover(isPresented: $showSong) {
            OwnSongView(pieceID: piece.id) {}.fontDesign(.rounded).tint(Theme.red)
        }
        .sheet(isPresented: $showMetronome) {
            NavigationStack {
                MetronomeControls()
                    .themedBackground()
                    .navigationTitle(L("Metrónomo"))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L("Cerrar")) { showMetronome = false } } }
            }
            .fontDesign(.rounded)
        }
        .sheet(isPresented: $showRecorder) { RecorderSheet(pieceID: piece.id) }
        .sheet(item: $paywall) { PaywallView(highlight: $0) }
        .fullScreenCover(item: $scoreToShow) { ScoreViewer(attachment: $0) }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.pdf, .image],
                      allowsMultipleSelection: true) { result in
            importScores(result, to: piece.id)
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task { await importPhoto(item, to: piece.id) }
        }
        .confirmationDialog(L("¿Borrar {0}?", piece.title), isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(L("Borrar pieza"), role: .destructive) {
                dismiss()
                store.deletePiece(piece.id)
            }
        } message: {
            Text(L("Se borran la pieza y sus partituras. Tus sesiones y grabaciones se conservan."))
        }
        .alert(L("No se ha podido añadir"), isPresented: errorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorText ?? "")
        }
    }

    // MARK: Secciones

    private func summarySection(_ piece: Piece) -> some View {
        let total = store.seconds(for: piece.id)
        let weekSessions = Stats.sessions(store.data.sessions, in: Stats.interval(of: .week, containing: Date()))
        let week = store.seconds(for: piece.id, in: weekSessions)
        let count = store.sessions(for: piece.id).count
        return Section(L("Resumen")) {
            LabeledContent(L("Tiempo total"), value: Fmt.duration(total))
            LabeledContent(L("Esta semana"), value: Fmt.duration(week))
            LabeledContent(L("Sesiones"), value: "\(count)")
            LabeledContent(L("Última vez"), value: store.lastPracticed(piece.id).map { Fmt.dayTitle($0) } ?? L("Nunca"))
            LabeledContent(L("{0} desde", piece.status.title), value: Fmt.dayTitle(piece.statusChangedAt))
        }
    }

    private func tempoSection(_ piece: Piece) -> some View {
        Section {
            if let bpm = piece.targetBPM {
                Stepper(value: tempoBinding(piece), in: MetronomeSettings.bpmRange) {
                    LabeledContent(L("Tempo objetivo"), value: "\(bpm) BPM")
                }
                Button {
                    metronome.setBPM(bpm)
                    showMetronome = true
                } label: {
                    Label(L("Abrir el metrónomo a {0}", bpm), systemImage: "metronome")
                }
                Button(L("Quitar tempo objetivo"), role: .destructive) {
                    var p = piece
                    p.targetBPM = nil
                    store.updatePiece(p)
                }
            } else {
                Button {
                    var p = piece
                    p.targetBPM = metronome.settings.bpm
                    store.updatePiece(p)
                } label: {
                    Label(L("Añadir tempo objetivo"), systemImage: "speedometer")
                }
            }
        } header: {
            Text(L("Tempo"))
        }
    }

    private func scoresSection(_ piece: Piece) -> some View {
        Section {
            ForEach(piece.scores) { att in
                Button {
                    scoreToShow = att
                } label: {
                    Label(att.displayName.isEmpty ? att.fileName : att.displayName,
                          systemImage: att.kind == .pdf ? "doc.richtext" : "photo")
                }
                .swipeActions {
                    Button(role: .destructive) {
                        store.removeScore(att, from: piece.id)
                    } label: {
                        Label(L("Quitar"), systemImage: "trash")
                    }
                }
            }
            if pro.canUse(.scores) {
                Button {
                    showImporter = true
                } label: {
                    Label(L("Añadir PDF o imagen desde Archivos"), systemImage: "folder")
                }
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label(L("Añadir foto de la partitura"), systemImage: "photo.on.rectangle")
                }
            } else {
                Button {
                    paywall = .scores
                } label: {
                    Label(L("Añadir partituras (Pro)"), systemImage: "lock.fill")
                }
            }
        } header: {
            Text(L("Partituras"))
        }
    }

    private func recordingsSection(_ piece: Piece) -> some View {
        Section(L("Grabaciones")) {
            ForEach(store.recordings(for: piece.id)) { RecordingRow(recording: $0) }
            Button {
                if !pro.canUse(.unlimitedRecordings) && store.data.recordings.count >= FreeLimits.recordings {
                    paywall = .unlimitedRecordings
                } else {
                    showRecorder = true
                }
            } label: {
                Label(L("Grabar ahora"), systemImage: "record.circle")
            }
        }
    }

    @ViewBuilder
    private func sessionsSection(_ piece: Piece) -> some View {
        let sessions = store.sessions(for: piece.id)
        if !sessions.isEmpty {
            Section(L("Sesiones")) {
                ForEach(sessions.prefix(15)) { s in
                    NavigationLink {
                        SessionDetailView(sessionID: s.id)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Fmt.dayTitle(s.start))
                                if !s.notes.isEmpty {
                                    Text(s.notes).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                }
                            }
                            Spacer()
                            Text(Fmt.duration(store.seconds(for: piece.id, in: [s])))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                }
            }
        }
    }

    // MARK: Acciones

    private func practice(_ piece: Piece) {
        if store.activeSession == nil {
            store.startSession(piece: piece)
        } else {
            store.switchPiece(to: piece)
            store.resumeSession()
        }
        ui.showLiveSession = true
    }

    private func statusBinding(_ piece: Piece) -> Binding<PieceStatus> {
        Binding(get: { store.piece(pieceID)?.status ?? piece.status },
                set: { store.setStatus($0, for: pieceID) })
    }

    private func notesBinding(_ piece: Piece) -> Binding<String> {
        Binding(get: { store.piece(pieceID)?.notes ?? "" },
                set: { value in
                    guard var p = store.piece(pieceID) else { return }
                    p.notes = value
                    store.updatePiece(p)
                })
    }

    private func tempoBinding(_ piece: Piece) -> Binding<Int> {
        Binding(get: { store.piece(pieceID)?.targetBPM ?? 100 },
                set: { value in
                    guard var p = store.piece(pieceID) else { return }
                    p.targetBPM = value
                    store.updatePiece(p)
                })
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })
    }

    private func importScores(_ result: Result<[URL], Error>, to pieceID: UUID) {
        switch result {
        case .failure(let error):
            errorText = error.localizedDescription
        case .success(let urls):
            for url in urls {
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let isPDF = UTType(filenameExtension: url.pathExtension)?.conforms(to: .pdf) ?? false
                do {
                    try store.addScore(to: pieceID, from: url,
                                       displayName: url.deletingPathExtension().lastPathComponent,
                                       kind: isPDF ? .pdf : .image)
                } catch {
                    errorText = error.localizedDescription
                }
            }
        }
    }

    private func importPhoto(_ item: PhotosPickerItem, to pieceID: UUID) async {
        defer { photoItem = nil }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else { return }
            let jpeg = UIImage(data: data)?.jpegData(compressionQuality: 0.85) ?? data
            let count = (store.piece(pieceID)?.scores.count ?? 0) + 1
            try store.addScore(to: pieceID, imageData: jpeg, displayName: L("Foto {0}", count))
        } catch {
            errorText = error.localizedDescription
        }
    }
}

// MARK: - Visor de partituras

struct ScoreViewer: View {
    let attachment: Attachment
    @Environment(\.dismiss) private var dismiss
    @State private var previousIdle = false

    var body: some View {
        NavigationStack {
            PDFKitView(url: attachment.url, kind: attachment.kind)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(attachment.displayName)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(L("Cerrar")) { dismiss() }
                    }
                }
        }
        .onAppear {
            // La pantalla no se apaga mientras lees la partitura
            previousIdle = UIApplication.shared.isIdleTimerDisabled
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = previousIdle }
    }
}

struct PDFKitView: UIViewRepresentable {
    let url: URL
    let kind: Attachment.Kind

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.backgroundColor = .systemGroupedBackground
        view.document = makeDocument()
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {}

    private func makeDocument() -> PDFDocument? {
        switch kind {
        case .pdf:
            return PDFDocument(url: url)
        case .image:
            guard let image = UIImage(contentsOfFile: url.path), let page = PDFPage(image: image) else { return nil }
            let doc = PDFDocument()
            doc.insert(page, at: 0)
            return doc
        }
    }
}
