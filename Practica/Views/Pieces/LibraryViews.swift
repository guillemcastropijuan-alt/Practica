import SwiftUI

/// Biblioteca de partituras clásicas por niveles
struct LibraryView: View {
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    @State private var paywall: ProFeature?

    var body: some View {
        List {
            Section {
                Text("Obras de dominio público o con licencia libre, cada una con una clase paso a paso: tempo de inicio, tempo objetivo y en qué fijarte.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Section {
                NavigationLink {
                    CompositionsView()
                } label: {
                    ComposeBanner()
                }
                NavigationLink {
                    SongsView()
                } label: {
                    SongsBanner()
                }
            }
            Section {
                ForEach(Foundations.all) { lesson in
                    NavigationLink {
                        FoundationLessonView(lesson: lesson)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: lesson.symbol)
                                .foregroundStyle(Theme.green)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lesson.title)
                                Text(lesson.subtitle).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if store.isFoundationDone(lesson.id) {
                                Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.green)
                            }
                        }
                    }
                }
            } header: {
                Label("Primeros pasos", systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(Theme.green)
                    .textCase(nil)
            } footer: {
                Text("Leer notas en clave de sol y de fa, figuras, compás y ritmo. Gratis.")
            }

            ForEach(Courses.sections) { section in
                Section {
                    ForEach(section.lessons) { lesson in
                        NavigationLink {
                            FoundationLessonView(lesson: lesson)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: lesson.symbol)
                                    .foregroundStyle(Theme.purple)
                                    .frame(width: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lesson.title)
                                    Text(lesson.subtitle).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if store.isFoundationDone(lesson.id) {
                                    StarsBadge(stars: store.stars(lesson.id))
                                }
                            }
                        }
                    }
                } header: {
                    HStack {
                        Label(section.title, systemImage: section.symbol)
                            .font(.headline)
                            .foregroundStyle(Theme.purple)
                        Spacer()
                        Text("\(section.lessons.filter { store.isFoundationDone($0.id) }.count)/\(section.lessons.count)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .textCase(nil)
                } footer: {
                    Text(section.footer)
                }
            }

            ForEach(LibraryLevel.allCases) { level in
                let items = LibraryCatalog.pieces(in: level)
                if !items.isEmpty {
                    Section {
                        ForEach(items) { item in
                            if isLocked(item) {
                                Button {
                                    paywall = .library
                                } label: {
                                    LibraryRow(item: item, locked: true)
                                }
                                .buttonStyle(.plain)
                            } else {
                                NavigationLink {
                                    LessonView(item: item)
                                } label: {
                                    LibraryRow(item: item, locked: false)
                                }
                            }
                        }
                    } header: {
                        Label(level.title, systemImage: level.symbol)
                            .font(.headline)
                            .foregroundStyle(Theme.levelColor(level))
                            .textCase(nil)
                    } footer: {
                        Text(level.subtitle)
                    }
                }
            }
            Section {
                NavigationLink("Créditos y licencias de las partituras") {
                    LibraryCreditsView()
                }
            }
        }
        .themedBackground()
        .navigationTitle("Aprender")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                AskTutorButton().labelStyle(.iconOnly)
            }
        }
        .sheet(item: $paywall) { PaywallView(highlight: $0) }
    }

    /// Iniciación es gratis; el resto, con Pro
    private func isLocked(_ item: LibraryPiece) -> Bool {
        item.level != .beginner && !pro.canUse(.library)
    }
}

struct LibraryRow: View {
    @Environment(Store.self) private var store
    let item: LibraryPiece
    let locked: Bool

    var body: some View {
        let added = store.piece(forLesson: item.id)
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).foregroundStyle(.primary).lineLimit(2)
                Text(item.composer).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if locked {
                Image(systemName: "lock.fill").foregroundStyle(.secondary)
            } else if let added, !added.archived {
                let total = item.steps.count
                let done = min(total, added.lessonDone.count)
                if done == total {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
                } else {
                    Text("\(done)/\(total)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .contentShape(Rectangle())
    }
}

/// La clase de una obra: qué es, tempos, pasos y partitura
struct LessonView: View {
    let item: LibraryPiece
    @Environment(Store.self) private var store
    @Environment(UIState.self) private var ui
    @Environment(MetronomeEngine.self) private var metronome
    @State private var showScore = false

    var body: some View {
        let piece = store.piece(forLesson: item.id)
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Label(item.level.title, systemImage: item.level.symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                    Text(item.title).font(.title2.weight(.bold))
                    Text(item.composer).foregroundStyle(.secondary)
                    Text(item.about).font(.subheadline).padding(.top, 4)
                }
                .padding(.vertical, 4)
                FlowLayout(spacing: 6) {
                    ForEach(item.focus, id: \.self) { TagChip(text: $0) }
                }
                .padding(.vertical, 2)
            }

            if item.hasAudio {
                Section {
                    NavigationLink {
                        PerformanceView(item: item)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "music.note.list")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .frame(width: 50, height: 50)
                                .background(Theme.purple, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Partitura y manos a la vez").font(.headline)
                                Text("La pieza entera: la partitura se ilumina mientras suena y ves qué dedos la tocan")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    NavigationLink {
                        PlayAlongView(item: item)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "pianokeys.inverse")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .frame(width: 50, height: 50)
                                .background(Theme.green, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Apréndela viendo las manos").font(.headline)
                                Text("Qué dedo va en cada nota, cómo se mueve la mano y te espera mientras tocas")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }

            if let guide = PieceGuides.guide(for: item.id) {
                Section {
                    NavigationLink {
                        PieceGuideView(item: item, guide: guide, onStart: start)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "hand.raised.fingers.spread.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .frame(width: 50, height: 50)
                                .background(Theme.purple, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Clase guiada paso a paso").font(.headline)
                                Text("Dónde va cada dedo, las manos animadas, trucos y errores típicos")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } footer: {
                    Text("Empieza por aquí si es la primera vez que la tocas.")
                }
            }

            Section {
                Button {
                    start()
                } label: {
                    Label(piece == nil ? "Empezar la clase" : "Practicar ahora", systemImage: "play.fill")
                }
                .buttonStyle(PillButtonStyle())
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowBackground(Color.clear)
                Button {
                    showScore = true
                } label: {
                    Label("Ver la partitura", systemImage: "doc.richtext")
                }
                .buttonStyle(PillButtonStyle(color: Theme.levelColor(item.level)))
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowBackground(Color.clear)
            } footer: {
                Text(piece == nil ? "Se añade a tus piezas con su partitura y el metrónomo se pone a \(item.startBPM)." : "Ya está en tus piezas.")
            }

            if item.hasAudio {
                Section {
                    ListenControls(item: item)
                } header: {
                    Text("Escuchar")
                } footer: {
                    Text("La toca la app a partir de la partitura. Bájale la velocidad o quita una mano para aprenderla.")
                }
            }

            Section("Plan") {
                LabeledContent("Tempo para empezar", value: "\(item.startBPM) BPM")
                LabeledContent("Tempo objetivo", value: "\(item.targetBPM) BPM")
                LabeledContent("Práctica diaria", value: "\(item.minutesPerDay) min")
                Button {
                    showScore = true
                } label: {
                    Label("Ver la partitura", systemImage: "doc.richtext")
                }
            }

            Section {
                ForEach(Array(item.steps.enumerated()), id: \.offset) { index, step in
                    LessonStepRow(index: index, step: step,
                                  done: piece?.lessonDone.contains(index) ?? false,
                                  enabled: piece != nil) {
                        if let piece { store.toggleLessonStep(index, for: piece.id) }
                    }
                }
            } header: {
                Text("Clase")
            } footer: {
                Text(piece == nil ? "Empieza la clase para ir marcando los pasos." : "Marca cada paso cuando lo tengas. No hace falta hacerlo todo en un día.")
            }

            if let piece {
                Section {
                    NavigationLink("Ver la pieza: sesiones, notas y grabaciones") {
                        PieceDetailView(pieceID: piece.id)
                    }
                }
            }

            Section {
                Text("Partitura de Mutopia Project (\(item.mutopiaID)), licencia \(item.license). Tempos orientativos.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .themedBackground()
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showScore) {
            BundledScoreViewer(url: item.pdfURL, title: item.title)
        }
    }

    private func start() {
        let piece = store.addFromLibrary(item)
        if piece.lessonDone.isEmpty { metronome.setBPM(item.startBPM) }
        if store.activeSession == nil {
            store.startSession(piece: piece)
        } else {
            store.switchPiece(to: piece)
            store.resumeSession()
        }
        ui.showLiveSession = true
    }
}

struct LessonStepRow: View {
    let index: Int
    let step: LessonStep
    let done: Bool
    let enabled: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: done ? "checkmark.circle.fill" : "\(index + 1).circle")
                    .font(.title3)
                    .foregroundStyle(done ? Color.green : Color.accentColor)
                VStack(alignment: .leading, spacing: 3) {
                    Text(step.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .strikethrough(done, color: .secondary)
                    Text(step.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

/// Clase dentro de la ficha de una pieza que viene de la biblioteca
struct LessonProgressSection: View {
    @Environment(Store.self) private var store
    let piece: Piece
    let item: LibraryPiece

    var body: some View {
        let steps = item.steps
        let next = steps.indices.first { !piece.lessonDone.contains($0) }
        Section {
            ProgressView(value: Double(min(piece.lessonDone.count, steps.count)), total: Double(steps.count)) {
                Text("\(min(piece.lessonDone.count, steps.count)) de \(steps.count) pasos")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if item.hasAudio {
                ListenControls(item: item)
            }
            if let next {
                LessonStepRow(index: next, step: steps[next], done: false, enabled: true) {
                    store.toggleLessonStep(next, for: piece.id)
                }
            } else {
                Label("¡Clase completada!", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
            }
            NavigationLink("Ver la clase completa") { LessonView(item: item) }
        } header: {
            Text("Clase · \(item.level.title)")
        }
    }
}

struct BundledScoreViewer: View {
    let url: URL?
    let title: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if let url {
                    PDFKitView(url: url, kind: .pdf).ignoresSafeArea(edges: .bottom)
                } else {
                    ContentUnavailableView("Partitura no disponible", systemImage: "doc")
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

struct LibraryCreditsView: View {
    var body: some View {
        List {
            Section {
                Text("Las partituras de la biblioteca vienen de Mutopia Project (mutopiaproject.org), una biblioteca de partituras libres hecha por voluntarios. Cada una es de dominio público o tiene una licencia Creative Commons Reconocimiento-CompartirIgual (CC BY-SA), que permite copiarlas y distribuirlas citando la fuente. El audio se genera en la app con los archivos MIDI de Mutopia (misma licencia que cada partitura) y el sonido de piano «Upright Piano KW» de FreePats (dominio público, CC0). Las clases y los tempos son de Práctica.")
                    .font(.subheadline)
            }
            ForEach(LibraryLevel.allCases) { level in
                Section(level.title) {
                    ForEach(LibraryCatalog.all.filter { $0.level == level }) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title).font(.subheadline)
                            Text("\(item.composer) · \(item.license) · \(item.mutopiaID)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Section {
                Link("Licencia CC BY-SA 4.0", destination: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/deed.es")!)
                Link("Mutopia Project", destination: URL(string: "https://www.mutopiaproject.org")!)
                Link("FreePats", destination: URL(string: "https://freepats.zenvoid.org")!)
                Link("Fuente musical Bravura (SIL OFL 1.1)", destination: URL(string: "https://github.com/steinbergmedia/bravura")!)
            }
        }
        .navigationTitle("Créditos")
    }
}

/// Reproductor de la obra: play, posición, velocidad y manos
struct ListenControls: View {
    @Environment(ScorePlayer.self) private var player
    let item: LibraryPiece

    var body: some View {
        let current = player.isCurrent(item.id)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                Button {
                    player.toggle(item.id)
                } label: {
                    Image(systemName: current && player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                VStack(alignment: .leading, spacing: 2) {
                    Text(current && player.isPlaying ? "Sonando" : "Escuchar").font(.headline)
                    Text(current ? "\(Fmt.clock(player.position)) / \(Fmt.clock(player.duration))" : "Piano · \(Int(player.rate * 100)) % de velocidad")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if current {
                    Button {
                        player.stop()
                    } label: {
                        Image(systemName: "stop.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            if current && player.duration > 0 {
                Slider(value: Binding(get: { player.position }, set: { player.seek(to: $0) }),
                       in: 0...max(1, player.duration))
            }
            Picker("Velocidad", selection: Binding(get: { player.rate }, set: { player.setRate($0) })) {
                Text("50 %").tag(Float(0.5))
                Text("75 %").tag(Float(0.75))
                Text("100 %").tag(Float(1))
                Text("125 %").tag(Float(1.25))
            }
            .pickerStyle(.segmented)
            if current && player.hasSeparateHands {
                HStack {
                    Toggle("Derecha", isOn: Binding(get: { player.rightHandOn },
                                                     set: { player.setHands(right: $0, left: player.leftHandOn) }))
                    Toggle("Izquierda", isOn: Binding(get: { player.leftHandOn },
                                                       set: { player.setHands(right: player.rightHandOn, left: $0) }))
                }
                .toggleStyle(.button)
                .buttonStyle(.borderless)
                .font(.subheadline)
            }
            if let error = player.errorText, player.currentID == nil || current {
                Text(error).font(.caption).foregroundStyle(.red)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Estrellas pequeñas de una lección superada
struct StarsBadge: View {
    let stars: Int

    var body: some View {
        HStack(spacing: 1) {
            ForEach(1...3, id: \.self) { i in
                Image(systemName: i <= stars ? "star.fill" : "star")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(i <= stars ? Color.yellow : Color.secondary.opacity(0.4))
            }
        }
    }
}

/// Entrada al apartado de composición
struct ComposeBanner: View {
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "pencil.and.scribble")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(LinearGradient(colors: [Theme.purple, Theme.levelColor(.advanced)], startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text("Componer").font(.headline)
                Text("Crea tu propia música: acordes, melodía y consejos del profe")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Entrada a las canciones populares
struct SongsBanner: View {
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "music.mic")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(LinearGradient(colors: [Theme.green, Theme.purple], startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text("Canciones").font(.headline)
                Text("Villancicos y clásicos con las dos manos: Jingle Bells, Noche de paz, Cumpleaños feliz…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
