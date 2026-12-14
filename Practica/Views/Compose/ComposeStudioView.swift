import SwiftUI
import Observation

/// Toca una composición (melodía y acompañamiento) y dice en qué compás va
@MainActor
@Observable
final class CompositionPlayer {
    private(set) var playing = false
    private(set) var beat: Double = 0
    var loop = false

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastTick = Date()
    @ObservationIgnored private var events: [(beat: Double, midi: Int, beats: Double, velocity: UInt8)] = []
    @ObservationIgnored private var next = 0
    @ObservationIgnored private var length: Double = 0
    @ObservationIgnored private var bpm: Double = 80

    func play(_ c: Composition) {
        stop()
        events = c.events()
        length = c.totalBeats
        bpm = Double(c.bpm)
        beat = 0
        next = 0
        playing = true
        lastTick = Date()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 40, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        playing = false
    }

    private func tick() {
        let now = Date()
        beat += now.timeIntervalSince(lastTick) * bpm / 60
        lastTick = now
        while next < events.count && events[next].beat <= beat {
            let e = events[next]
            NotePlayer.shared.play(e.midi, velocity: e.velocity, duration: max(0.12, e.beats * 60 / bpm))
            next += 1
        }
        if beat >= length {
            if loop {
                beat = 0
                next = 0
            } else {
                stop()
            }
        }
    }
}

/// Paso diatónico para dibujar una nota MIDI en el pentagrama (los sostenidos se dibujan en su línea)
func writtenStep(for midi: Int) -> Int {
    let index = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6][((midi % 12) + 12) % 12]
    let octave = Int(floor(Double(midi) / 12)) - 1
    return (octave - 4) * 7 + index
}

/// Estudio de composición: acordes, melodía, escuchar y consejos
struct ComposeStudioView: View {
    @Environment(Store.self) private var store
    @State private var c: Composition
    @State private var player = CompositionPlayer()
    @State private var duration: Double = 1
    @State private var listening = false
    @State private var aiAdvice: String?
    @State private var askingAI = false
    @State private var challenge: String?
    @State private var exportURL: URL?
    @State private var savedToPieces = false

    init(composition: Composition) {
        _c = State(initialValue: composition)
    }

    private let durations: [(String, Double)] = [("Corchea", 0.5), ("Negra", 1), ("Negra.", 1.5), ("Blanca", 2), ("Redonda", 4)]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                settingsCard
                chordsCard
                melodyCard
                inputCard
                coachCard
                exportCard
            }
            .padding(16)
        }
        .themedBackground()
        .navigationTitle(c.title.isEmpty ? "Composición" : c.title)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { playBar }
        .onChange(of: c) { store.saveComposition(c) }
        .onDisappear {
            player.stop()
            stopListening()
            store.saveComposition(c)
        }
    }

    // MARK: Ajustes

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Título", text: $c.title)
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.purpleDark)
            HStack {
                Menu {
                    ForEach(MusicKey.all) { key in
                        Button(key.name) { c.key = key }
                    }
                } label: {
                    chip("Tonalidad", c.key.name, "key.fill")
                }
                Menu {
                    Button("4/4 (cuatro tiempos)") { c.beatsPerBar = 4 }
                    Button("3/4 (vals)") { c.beatsPerBar = 3 }
                    Button("2/4 (marcha)") { c.beatsPerBar = 2 }
                } label: {
                    chip("Compás", "\(c.beatsPerBar)/4", "metronome")
                }
            }
            HStack {
                Stepper("Tempo: \(c.bpm) BPM", value: $c.bpm, in: 40...180, step: 4)
                    .font(.subheadline)
            }
            Picker("Acompañamiento", selection: $c.pattern) {
                ForEach(AccompanimentPattern.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.menu)
        }
        .softCard()
    }

    private func chip(_ title: String, _ value: String, _ symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: symbol).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.purpleDark)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.purple.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: Acordes

    private var chordsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Acordes", systemImage: "square.stack.3d.up.fill").font(.headline).foregroundStyle(Theme.purpleDark)
                Spacer()
                Menu {
                    ForEach(CompositionCoach.progressions.indices, id: \.self) { i in
                        Button(CompositionCoach.progressions[i].0) { c.chords = CompositionCoach.progressions[i].1 }
                    }
                } label: {
                    Label("Progresiones", systemImage: "wand.and.stars").font(.caption.weight(.semibold))
                }
            }
            Text("Un acorde por compás. Toca uno para cambiarlo.")
                .font(.caption)
                .foregroundStyle(.secondary)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(Array(c.chords.enumerated()), id: \.offset) { bar, degree in
                    Menu {
                        ForEach(0..<7, id: \.self) { d in
                            Button("\(c.key.roman(d)) · \(c.key.chordName(d))") { c.chords[bar] = d }
                        }
                        Divider()
                        Button("Escuchar") {
                            NotePlayer.shared.play(SoundClip(notes: c.key.chordMidis(degree), together: true, length: 1.2))
                        }
                        if c.chords.count > 1 {
                            Button("Quitar compás", role: .destructive) { c.chords.remove(at: bar) }
                        }
                    } label: {
                        VStack(spacing: 2) {
                            Text("\(bar + 1)").font(.caption2).foregroundStyle(.secondary)
                            Text(c.key.roman(degree)).font(.headline)
                            Text(c.key.chordName(degree)).font(.caption2)
                        }
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .foregroundStyle(currentBar == bar && player.playing ? Color.white : Theme.purpleDark)
                        .background(currentBar == bar && player.playing ? Theme.purple : Theme.card,
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                if c.chords.count < 16 {
                    Button { c.chords.append(c.chords.last.map { $0 == 4 ? 0 : 4 } ?? 0) } label: {
                        Image(systemName: "plus")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 64)
                            .background(Theme.purple.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.purple)
                }
            }
        }
        .softCard()
    }

    private var currentBar: Int { Int(player.beat) / max(1, c.beatsPerBar) }

    // MARK: Melodía

    /// Notas de cada compás (para dibujarlas)
    private var melodyBars: [[MelodyNote]] {
        var out: [[MelodyNote]] = []
        var t = 0.0
        for n in c.melody {
            let bar = Int(t) / max(1, c.beatsPerBar)
            while out.count <= bar { out.append([]) }
            out[bar].append(n)
            t += n.beats
        }
        return out
    }

    private var melodyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Melodía", systemImage: "music.note").font(.headline).foregroundStyle(Theme.purpleDark)
            if c.melody.isEmpty {
                Text("Elige una duración y toca el teclado de abajo (o tu piano con el micrófono). Cada nota se añade al final.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(melodyBars.enumerated()), id: \.offset) { bar, notes in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Compás \(bar + 1) · \(c.key.chordName(c.chord(atBar: bar)))")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(currentBar == bar && player.playing ? Theme.purple : .secondary)
                        StaffView(clef: .treble, notes: notes.compactMap { $0.midi.map { WrittenNote(step: writtenStep(for: $0)) } },
                                  height: 90)
                        FlowLayout(spacing: 4) {
                            ForEach(notes) { n in
                                Text(label(n))
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(Theme.purple.opacity(0.1), in: Capsule())
                            }
                        }
                    }
                }
            }
            HStack {
                Text("Llevas \(beatsText(c.melodyBeats)) · compás \(Int(c.melodyBeats) / max(1, c.beatsPerBar) + 1)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if !c.melody.isEmpty {
                    Button("Borrar todo", role: .destructive) { c.melody.removeAll() }
                        .font(.caption)
                }
            }
        }
        .softCard()
    }

    private func label(_ n: MelodyNote) -> String {
        let d = durations.first { $0.1 == n.beats }?.0 ?? "\(n.beats)"
        guard let m = n.midi else { return "silencio · \(d.lowercased())" }
        return "\(MusicKey.noteNames[((m % 12) + 12) % 12]) · \(d.lowercased())"
    }

    private func beatsText(_ b: Double) -> String {
        b == 1 ? "1 tiempo" : "\(b.formatted(.number.precision(.fractionLength(0...1)))) tiempos"
    }

    // MARK: Entrada de notas

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("Duración", selection: $duration) {
                ForEach(durations.indices, id: \.self) { i in
                    Text(durations[i].0).tag(durations[i].1)
                }
            }
            .pickerStyle(.segmented)
            PianoKeyboard(lowMidi: 60, octaves: 2, labels: true,
                          highlight: Set(c.key.scaleMidis(from: 60, to: 84)), height: 150) { midi in
                add(midi)
            }
            Text("En blanco, las notas de \(c.key.name): con ellas casi todo suena bien.")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                Button { c.melody.append(MelodyNote(midi: nil, beats: duration)) } label: {
                    Label("Silencio", systemImage: "pause").font(.caption.weight(.semibold))
                }
                Button { if !c.melody.isEmpty { c.melody.removeLast() } } label: {
                    Label("Deshacer", systemImage: "arrow.uturn.backward").font(.caption.weight(.semibold))
                }
                Spacer()
                Button { listening ? stopListening() : startListening() } label: {
                    Label(listening ? "Te escucho" : "Desde mi piano", systemImage: listening ? "waveform" : "mic.fill")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .foregroundStyle(listening ? Color.white : Theme.purple)
                        .background(listening ? Theme.green : Theme.purple.opacity(0.1), in: Capsule())
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.purple)
        }
        .softCard()
    }

    private func add(_ midi: Int) {
        c.melody.append(MelodyNote(midi: midi, beats: duration))
        if !listening { NotePlayer.shared.play(midi, duration: duration * 60 / Double(c.bpm)) }
    }

    private func startListening() {
        listening = true
        Task {
            await PitchDetector.shared.start { midi in add(midi) }
            if !PitchDetector.shared.isListening { listening = false }
        }
    }

    private func stopListening() {
        guard listening else { return }
        PitchDetector.shared.stop()
        listening = false
    }

    // MARK: Consejos

    private var coachCard: some View {
        let tips = CompositionCoach.analyze(c)
        return VStack(alignment: .leading, spacing: 10) {
            Label("Consejos del profe", systemImage: "lightbulb.fill").font(.headline).foregroundStyle(Theme.purpleDark)
            ForEach(tips) { tip in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: tip.kind == .good ? "checkmark.circle.fill" : tip.kind == .improve ? "arrow.up.circle.fill" : "sparkles")
                        .foregroundStyle(tip.kind == .good ? Theme.green : tip.kind == .improve ? Color.orange : Theme.purple)
                    Text(tip.text).font(.subheadline)
                }
            }
            if TutorAI.status.available {
                Button {
                    askAI(tips)
                } label: {
                    HStack {
                        if askingAI { ProgressView() }
                        Label(askingAI ? "El profe está escuchando…" : "Pedir consejos a la IA", systemImage: "sparkles")
                    }
                }
                .buttonStyle(PillButtonStyle(color: Theme.levelColor(.advanced)))
                .disabled(askingAI)
            } else {
                Text(TutorAI.status.reason.replacingOccurrences(of: "Te respondo con el contenido de las lecciones.", with: "Mientras, tienes los consejos de arriba."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let aiAdvice {
                Text(aiAdvice)
                    .font(.subheadline)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.purple.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .textSelection(.enabled)
            }
            Divider()
            Button {
                challenge = CompositionCoach.challenges.randomElement()
            } label: {
                Label("Dame un reto de composición", systemImage: "dice.fill").font(.subheadline.weight(.semibold))
            }
            if let challenge {
                Text(challenge).font(.subheadline).foregroundStyle(Theme.amberText)
            }
        }
        .softCard()
    }

    private func askAI(_ tips: [CompositionTip]) {
        askingAI = true
        let snapshot = c
        Task {
            do {
                aiAdvice = try await TutorAI.compositionAdvice(snapshot, analysis: tips)
            } catch {
                aiAdvice = "No he podido usar la IA ahora mismo. Los consejos de arriba siguen valiendo."
            }
            askingAI = false
        }
    }

    // MARK: Exportar

    private var exportCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Guardar y compartir", systemImage: "square.and.arrow.up").font(.headline).foregroundStyle(Theme.purpleDark)
            if let exportURL {
                ShareLink(item: exportURL) {
                    Label("Enviar archivo MIDI (MuseScore, GarageBand…)", systemImage: "music.note.list")
                }
            }
            Button {
                exportURL = writeMIDI()
            } label: {
                Label(exportURL == nil ? "Crear archivo MIDI" : "Actualizar archivo MIDI", systemImage: "doc.badge.plus")
            }
            Button {
                saveToPieces()
            } label: {
                Label(savedToPieces ? "Guardada en Mis piezas" : "Guardar partitura en Mis piezas",
                      systemImage: savedToPieces ? "checkmark.circle.fill" : "music.note.house.fill")
            }
            Text("El MIDI se abre en MuseScore con las dos manos: ahí puedes seguir editándola y sacar la partitura bonita.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .softCard()
    }

    private func writeMIDI() -> URL? {
        let name = Paths.sanitize(c.title.isEmpty ? "Composición" : c.title)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name).mid")
        do {
            try MIDIWriter.data(for: c).write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private func saveToPieces() {
        let sheet = CompositionSheet(c: c)
        let renderer = ImageRenderer(content: sheet)
        renderer.proposedSize = ProposedViewSize(width: 560, height: nil)
        let data = NSMutableData()
        renderer.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            guard let consumer = CGDataConsumer(data: data as CFMutableData),
                  let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return }
            context.beginPDFPage(nil)
            draw(context)
            context.endPDFPage()
            context.closePDF()
        }
        let fileName = "Composición \(Paths.sanitize(c.title)) \(c.id.uuidString.prefix(4)).pdf"
        try? (data as Data).write(to: Paths.scores.appendingPathComponent(fileName), options: .atomic)
        let attachment = Attachment(fileName: fileName, displayName: "Partitura", kind: .pdf)
        if var existing = store.data.pieces.first(where: { $0.notes.contains(c.id.uuidString) }) {
            existing.scores = [attachment]
            existing.title = c.title
            store.updatePiece(existing)
        } else {
            var piece = Piece(title: c.title, composer: "Composición propia", status: .learning)
            piece.notes = "Compuesta en el Estudio de Práctica. Ref: \(c.id.uuidString)"
            piece.scores = [attachment]
            store.addPiece(piece)
        }
        savedToPieces = true
    }

    // MARK: Reproducción

    private var playBar: some View {
        HStack(spacing: 14) {
            Button {
                player.playing ? player.stop() : player.play(c)
            } label: {
                Image(systemName: player.playing ? "stop.fill" : "play.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Theme.purple, in: Circle())
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(player.playing ? "Compás \(currentBar + 1) de \(c.bars)" : "Escuchar tu composición")
                    .font(.subheadline.weight(.semibold))
                Text("\(c.bars) compases · \(c.key.name) · \(c.bpm) BPM").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Toggle(isOn: $player.loop) {
                Image(systemName: "repeat")
            }
            .toggleStyle(.button)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

/// Partitura sencilla de una composición (para el PDF de Mis piezas)
struct CompositionSheet: View {
    let c: Composition

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(c.title).font(.title.weight(.bold))
            Text("\(c.key.name) · \(c.beatsPerBar)/4 · \(c.bpm) BPM · Acompañamiento: \(c.pattern.title.lowercased())")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            let bars = barsNotes
            ForEach(0..<max(c.bars, 1), id: \.self) { bar in
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(bar + 1). \(c.key.chordName(c.chord(atBar: bar))) (\(c.key.roman(c.chord(atBar: bar))))")
                        .font(.caption.weight(.semibold))
                    StaffView(clef: .treble,
                              notes: (bar < bars.count ? bars[bar] : []).compactMap { $0.midi.map { WrittenNote(step: writtenStep(for: $0)) } },
                              height: 80)
                    Text((bar < bars.count ? bars[bar] : []).map { n in n.midi.map { MusicKey.noteNames[(($0 % 12) + 12) % 12] } ?? "–" }.joined(separator: "  "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            if !c.notes.isEmpty { Text(c.notes).font(.footnote) }
            Text("Compuesta con Práctica").font(.caption2).foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 560, alignment: .leading)
        .background(Color.white)
        .environment(\.colorScheme, .light)
    }

    private var barsNotes: [[MelodyNote]] {
        var out: [[MelodyNote]] = []
        var t = 0.0
        for n in c.melody {
            let bar = Int(t) / max(1, c.beatsPerBar)
            while out.count <= bar { out.append([]) }
            out[bar].append(n)
            t += n.beats
        }
        return out
    }
}

/// Lista de composiciones y entrada al Estudio
struct CompositionsView: View {
    @Environment(Store.self) private var store
    @State private var openNew: Composition?

    var body: some View {
        List {
            Section {
                Button {
                    var c = Composition()
                    c.title = "Composición \(store.data.compositions.count + 1)"
                    store.saveComposition(c)
                    openNew = c
                } label: {
                    Label("Nueva composición", systemImage: "plus.circle.fill").font(.headline)
                }
                NavigationLink {
                    FoundationCourseList(section: Courses.composeSection)
                } label: {
                    Label("Curso: aprende a componer", systemImage: "graduationcap.fill")
                }
            } footer: {
                Text("Elige acordes, escribe la melodía tocando, escúchala con acompañamiento y pide consejos al profe. Se guarda sola.")
            }
            if !store.data.compositions.isEmpty {
                Section("Tus composiciones") {
                    ForEach(store.data.compositions) { comp in
                        NavigationLink {
                            ComposeStudioView(composition: comp)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(comp.title).font(.headline)
                                Text("\(comp.key.name) · \(comp.bars) compases · \(Fmt.date(comp.updated, "d MMM"))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { offsets in
                        for i in offsets { store.deleteComposition(store.data.compositions[i].id) }
                    }
                }
            }
        }
        .navigationTitle("Componer")
        .navigationDestination(item: $openNew) { ComposeStudioView(composition: $0) }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                AskTutorButton(context: "El alumno está aprendiendo a componer.").labelStyle(.iconOnly)
            }
        }
    }
}

/// Lista de lecciones de un bloque (para el curso de composición)
struct FoundationCourseList: View {
    let section: LessonSection
    @Environment(Store.self) private var store

    var body: some View {
        List {
            Section {
                ForEach(section.lessons) { lesson in
                    NavigationLink {
                        FoundationLessonView(lesson: lesson)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: lesson.symbol).foregroundStyle(Theme.purple).frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lesson.title)
                                Text(lesson.subtitle).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if store.isFoundationDone(lesson.id) { StarsBadge(stars: store.stars(lesson.id)) }
                        }
                    }
                }
            } footer: {
                Text(section.footer)
            }
        }
        .navigationTitle(section.title)
    }
}
