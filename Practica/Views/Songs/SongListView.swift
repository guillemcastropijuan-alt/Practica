import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import VisionKit

/// Todas las canciones, por dificultad, y las partituras propias
struct SongListView: View {
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    @State private var level: Level = .easy
    @State private var search = ""
    @State private var open: Playable?
    @State private var mine: Piece?
    @State private var paywall: ProFeature?
    @State private var importing = false
    @State private var pickingPhoto = false
    @State private var photo: PhotosPickerItem?
    @State private var asking = false
    @State private var scanning = false
    @State private var playing: OwnPiece?
    @State private var errorText: String?

    private struct OwnPiece: Identifiable { let id: UUID }

    private enum Level: String, CaseIterable, Identifiable {
        case easy = "Fácil", medium = "Medio", hard = "Difícil", mine = "Mías"
        var id: String { rawValue }
    }

    /// Fiestas de ahora (desde un mes antes)
    @State private var festivals = Festival.current()

    private var query: String { search.trimmingCharacters(in: .whitespaces) }

    /// Buscando salen las de todos los niveles; si no, las del nivel elegido
    private var songs: [Playable] {
        let simple = Songs.all.filter { $0.festival == nil }.sorted { $0.level < $1.level }.map(Playable.init)
        let pieces = LibraryCatalog.all.filter { $0.festival == nil }
        guard query.isEmpty else {
            let now = festivals.flatMap { festive($0, level: nil) }
            return (now + simple + pieces.map(Playable.init)).filter(matches)
        }
        let popular = pieces.filter { $0.family != nil }, classics = pieces.filter { $0.family == nil }
        switch level {
        case .easy:
            return simple + mix(popular.filter { $0.level == .beginner }, classics.filter { $0.level == .beginner })
        case .medium:
            return mix(popular.filter { $0.level == .elementary }, classics.filter { $0.level == .elementary })
        case .hard:
            return mix(popular.filter { $0.level == .intermediate }, classics.filter { $0.level == .intermediate })
                + classics.filter { $0.level == .advanced }.map(Playable.init)
        case .mine: return []
        }
    }

    /// Populares y clásicas alternadas, para que no salgan todas seguidas
    private func mix(_ a: [LibraryPiece], _ b: [LibraryPiece]) -> [Playable] {
        guard !a.isEmpty, !b.isEmpty else { return (a + b).map(Playable.init) }
        var out: [LibraryPiece] = []
        var i = 0, j = 0
        while i < a.count || j < b.count {
            if j >= b.count || (i < a.count && i * b.count <= j * a.count) {
                out.append(a[i])
                i += 1
            } else {
                out.append(b[j])
                j += 1
            }
        }
        return out.map(Playable.init)
    }

    private func festive(_ festival: Festival, level: Level?) -> [Playable] {
        let simple = level == nil || level == .easy ? Songs.all.filter { $0.festival == festival }.map(Playable.init) : []
        let pieces = LibraryCatalog.all.filter { piece in
            guard piece.festival == festival else { return false }
            switch level {
            case nil: return true
            case .easy: return piece.level == .beginner
            case .medium: return piece.level == .elementary
            case .hard: return piece.level.rawValue >= LibraryLevel.intermediate.rawValue
            case .mine: return false
            }
        }
        return simple + pieces.map(Playable.init)
    }

    private func matches(_ song: Playable) -> Bool {
        song.title.localizedStandardContains(query) || song.author.localizedStandardContains(query)
            || (song.item?.composer.localizedStandardContains(query) ?? false)
            || (song.item?.title.localizedStandardContains(query) ?? false)
            || (song.item?.festival?.title.localizedStandardContains(query) ?? song.song?.festival?.title.localizedStandardContains(query) ?? false)
    }

    /// Solo lo que ha añadido él: ni obras de la biblioteca ni resúmenes de lecciones
    private var own: [Piece] {
        guard level == .mine || !query.isEmpty else { return [] }
        return store.visiblePieces.filter { $0.lessonID == nil }
            .filter { query.isEmpty || $0.title.localizedStandardContains(query) || $0.composer.localizedStandardContains(query) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                EbonyHeader {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("¿Qué te apetece tocar?").heavy(.title).accessibilityAddTraits(.isHeader)
                        searchField
                    }
                }
                ScrollView {
                    LazyVStack(spacing: 14) {
                        if search.isEmpty {
                            levels
                            ForEach(festivals) { festival in
                                let list = festive(festival, level: level)
                                if !list.isEmpty {
                                    sectionTitle(festival.title, festival.symbol)
                                    ForEach(list) { song in
                                        Button { tap(song) } label: { row(song) }.buttonStyle(.plain)
                                    }
                                }
                            }
                            if level != .mine, festivals.contains(where: { !festive($0, level: level).isEmpty }) {
                                sectionTitle("Todo el año", "music.note")
                            }
                        }
                        ForEach(songs) { song in
                            Button { tap(song) } label: { row(song) }.buttonStyle(.plain)
                        }
                        ForEach(own) { piece in
                            Button { tap(piece) } label: { row(piece) }.buttonStyle(.plain)
                        }
                        if level == .mine && own.isEmpty && search.isEmpty {
                            Text("Añade el PDF, una foto o el archivo de MuseScore. La app lee las notas y te enseña a tocarla con las manos, como las demás.")
                                .strong(.headline)
                                .foregroundStyle(Theme.grey)
                                .multilineTextAlignment(.center)
                                .padding(.vertical, 24)
                        }
                        if songs.isEmpty && own.isEmpty && !search.isEmpty {
                            Text("No encuentro «\(search)». Prueba con el autor.")
                                .strong(.headline)
                                .foregroundStyle(Theme.grey)
                                .padding(.vertical, 24)
                        }
                        addButton
                    }
                    .padding(20)
                }
                .scrollDismissesKeyboard(.immediately)
            }
            .foregroundStyle(Theme.ink)
            .background(Theme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $mine) { PieceDetailView(pieceID: $0.id) }
        }
        .onAppear { festivals = Festival.current() }
        .fullScreenCover(item: $open) { song in
            SongScreen(song: song).fontDesign(.rounded).tint(Theme.red)
        }
        .fullScreenCover(item: $playing) { own in
            OwnSongView(pieceID: own.id) { mine = store.piece(own.id) }.fontDesign(.rounded).tint(Theme.red)
        }
        .fullScreenCover(isPresented: $scanning) {
            DocumentScanner { images in
                scanning = false
                add(images)
            }
            .ignoresSafeArea()
        }
        .sheet(item: $paywall) { PaywallView(highlight: $0) }
        .confirmationDialog("¿De dónde la sacas?", isPresented: $asking, titleVisibility: .visible) {
            if VNDocumentCameraViewController.isSupported { Button("Escanear el papel con la cámara") { scanning = true } }
            Button("PDF, MIDI o MusicXML de Archivos") { importing = true }
            Button("Una foto que ya tengo") { pickingPhoto = true }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: Self.types) { result in
            switch result {
            case .success(let url): add(url)
            case .failure(let error): errorText = error.localizedDescription
            }
        }
        .photosPicker(isPresented: $pickingPhoto, selection: $photo, matching: .images)
        .onChange(of: photo) { _, item in
            guard let item else { return }
            Task { await add(item) }
        }
        .alert("No se ha podido añadir", isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorText ?? "")
        }
    }

    // MARK: Partes

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").font(.headline.weight(.black)).foregroundStyle(Theme.lock)
            TextField("", text: $search, prompt: Text("Busca una canción o un autor").foregroundStyle(Color.gray))
                .strong(.callout)
                .foregroundStyle(Theme.ebony)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .accessibilityLabel("Buscar canción o autor")
            if !search.isEmpty {
                Button { search = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.lock).frame(width: 32, height: 44) }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Borrar la búsqueda")
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .environment(\.colorScheme, .light)
    }

    private var levels: some View {
        HStack(spacing: 8) {
            ForEach(Level.allCases) { l in
                Button { level = l } label: { Text(l.rawValue).lineLimit(1).fixedSize(horizontal: true, vertical: false) }
                    .buttonStyle(KeyButtonStyle(tone: level == l ? .selected : .white, height: 46, radius: 14, edge: 4, font: .callout))
                    .accessibilityAddTraits(level == l ? .isSelected : [])
            }
        }
        .padding(.bottom, 4)
    }

    private func sectionTitle(_ text: String, _ symbol: String) -> some View {
        Label(text, systemImage: symbol)
            .heavy(.title3)
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
            .accessibilityAddTraits(.isHeader)
    }

    private func levelName(_ song: Playable) -> String {
        guard let item = song.item else { return "Fácil" }
        switch item.level {
        case .beginner: return "Fácil"
        case .elementary: return "Medio"
        case .intermediate, .advanced: return "Difícil"
        }
    }

    private func row(_ song: Playable) -> some View {
        let done = store.isPlayed(song.id)
        let blocked = isLocked(song)
        let festival = song.item?.festival ?? song.song?.festival
        return rowBody(title: song.title,
                       subtitle: query.isEmpty ? song.author : "\(levelName(song)) · \(song.author)",
                       icon: blocked ? "lock.fill" : done ? "checkmark" : festival?.symbol ?? "music.note",
                       tone: done ? .green : festival != nil ? .red : .purple,
                       stars: done ? store.stars(song.id) : 0)
    }

    private func row(_ piece: Piece) -> some View {
        rowBody(title: piece.title, subtitle: piece.composer.isEmpty ? "Añadida por ti" : piece.composer,
                icon: "doc.richtext.fill", tone: .purple, stars: 0)
    }

    private func rowBody(title: String, subtitle: String, icon: String, tone: KeyTone, stars: Int) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(tone.face, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).heavy(.headline).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                Text(subtitle).strong(.subheadline).foregroundStyle(Theme.grey).lineLimit(1)
            }
            Spacer(minLength: 4)
            if stars > 0 { StarRow(stars: stars, size: 13) }
            Image(systemName: "chevron.right").font(.headline.weight(.black)).foregroundStyle(Theme.lock)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .keyShape(.white, radius: 20)
        .contentShape(Rectangle())
    }

    private var addButton: some View {
        Button { pro.canUse(.scores) ? (asking = true) : (paywall = .scores) } label: {
            Label("Añadir una partitura mía", systemImage: "plus")
                .strong(.headline)
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 54)
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Theme.lock, style: StrokeStyle(lineWidth: 2, dash: [7, 6])))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
    }

    // MARK: Acciones

    private static let types: [UTType] = [.pdf, .image, .midi] + ["musicxml", "mxl", "xml"].compactMap { UTType(filenameExtension: $0) }

    /// Con partitura o ya leída, a tocar; si no, a su ficha
    private func tap(_ piece: Piece) {
        if OwnScore.exists(piece.id) || !piece.scores.isEmpty { playing = OwnPiece(id: piece.id) } else { mine = piece }
    }

    private func open(_ piece: Piece) {
        level = .mine
        // Que se cierre antes el selector de archivos
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { MainActor.assumeIsolated { playing = OwnPiece(id: piece.id) } }
    }

    private func add(_ images: [UIImage]) {
        guard !images.isEmpty else { return }
        let piece = Piece(title: "Partitura del \(Fmt.date(Date(), "d MMM"))")
        store.addPiece(piece)
        do {
            for (i, image) in images.enumerated() {
                guard let jpeg = image.jpegData(compressionQuality: 0.9) else { continue }
                try store.addScore(to: piece.id, imageData: jpeg, displayName: "Página \(i + 1)")
            }
            open(piece)
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func isLocked(_ song: Playable) -> Bool {
        guard let item = song.item else { return false }
        return item.level != .beginner && !pro.canUse(.library)
    }

    private func tap(_ song: Playable) {
        if isLocked(song) { paywall = .library } else { open = song }
    }

    private func add(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let name = url.deletingPathExtension().lastPathComponent
        if MusicImport.extensions.contains(url.pathExtension.lowercased()) {
            guard let reading = MusicImport.read(url), !reading.notes.isEmpty else {
                errorText = "Este archivo no tiene notas que pueda leer."
                return
            }
            let piece = Piece(title: name)
            do {
                try OwnScore(pieceID: piece.id, reading: reading).save()
                store.addPiece(piece)
                open(piece)
            } catch {
                errorText = error.localizedDescription
            }
            return
        }
        let isPDF = UTType(filenameExtension: url.pathExtension)?.conforms(to: .pdf) ?? false
        let piece = Piece(title: name)
        store.addPiece(piece)
        do {
            try store.addScore(to: piece.id, from: url, displayName: name, kind: isPDF ? .pdf : .image)
            open(piece)
        } catch {
            store.deletePiece(piece.id)
            errorText = error.localizedDescription
        }
    }

    private func add(_ item: PhotosPickerItem) async {
        defer { photo = nil }
        do {
            guard let raw = try await item.loadTransferable(type: Data.self) else { return }
            let jpeg = UIImage(data: raw)?.jpegData(compressionQuality: 0.85) ?? raw
            let piece = Piece(title: "Partitura del \(Fmt.date(Date(), "d MMM"))")
            store.addPiece(piece)
            try store.addScore(to: piece.id, imageData: jpeg, displayName: "Foto 1")
            open(piece)
        } catch {
            errorText = error.localizedDescription
        }
    }
}
