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
    @State private var showMore = false
    @State private var bar: Int?
    @State private var high = false
    @State private var tipIndex = 0
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    init(composition: Composition) {
        _c = State(initialValue: composition)
    }

    private let durations: [(String, Double)] = [("Corchea", 0.5), ("Negra", 1), ("Negra.", 1.5), ("Blanca", 2), ("Redonda", 4)]

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        melodyCard
                        chordKeys
                        tipCard
                        Color.clear.frame(height: 1).id("final")
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                }
                .onChange(of: c.melody.count) { if melodyBars.count > 2 { withAnimation { proxy.scrollTo("final", anchor: .bottom) } } }
            }
            inputBar
            KeyboardDock {
                PianoKeyboard(lowMidi: high ? 72 : 60, octaves: 1, labels: true,
                              highlight: Set(c.key.scaleMidis(from: 60, to: 84)), height: 170) { midi in
                    add(midi)
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar, .tabBar)
        .sheet(isPresented: $showMore) { moreSheet }
        .onChange(of: c) { store.saveComposition(c) }
        .onDisappear {
            player.stop()
            stopListening()
            store.saveComposition(c)
        }
    }

    // MARK: Pantalla principal

    private var topBar: some View {
        HStack(spacing: 6) {
            RoundIconButton(symbol: "chevron.left", label: "Volver") { dismiss() }
            TextField("Ponle nombre", text: $c.title)
                .heavy(.title3)
                .multilineTextAlignment(.center)
                .submitLabel(.done)
            RoundIconButton(symbol: "ellipsis", label: "Tono, tempo y guardar") { showMore = true }
            Button { player.playing ? player.stop() : player.play(c) } label: {
                Image(systemName: player.playing ? "stop.fill" : "play.fill")
            }
            .buttonStyle(KeyButtonStyle(tone: .red, height: 46, radius: 16, font: .headline, fill: false))
            .frame(width: 60)
            .accessibilityLabel(player.playing ? "Parar" : "Escuchar tu canción")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    /// Compás al que se le está poniendo acorde
    private var chosenBar: Int {
        let writing = Int(c.melodyBeats) / max(1, c.beatsPerBar)
        let full = c.melodyBeats > 0 && c.melodyBeats.truncatingRemainder(dividingBy: Double(c.beatsPerBar)) == 0
        return min(max(0, c.bars - 1), bar ?? (full ? writing - 1 : writing))
    }

    private var chordKeys: some View {
        let now = c.chord(atBar: chosenBar)
        return VStack(alignment: .leading, spacing: 10) {
            Text("Acorde del compás \(chosenBar + 1)").heavy(.headline)
            HStack(spacing: 10) {
                ForEach([0, 3, 4, 5], id: \.self) { degree in
                    Button(c.key.chordName(degree)) { setChord(degree) }
                        .buttonStyle(KeyButtonStyle(tone: now == degree ? .green : .white, height: 52, radius: 16, font: .headline))
                        .accessibilityAddTraits(now == degree ? .isSelected : [])
                }
                Menu {
                    ForEach([1, 2, 6], id: \.self) { degree in
                        Button(c.key.chordName(degree)) { setChord(degree) }
                    }
                } label: {
                    Image(systemName: [1, 2, 6].contains(now) ? "checkmark" : "plus")
                        .font(.headline.weight(.black))
                        .foregroundStyle([1, 2, 6].contains(now) ? Color.white : Theme.ink)
                        .frame(width: 46, height: 52)
                        .keyShape([1, 2, 6].contains(now) ? .green : .white, radius: 16)
                }
                .accessibilityLabel("Más acordes")
            }
        }
    }

    private func setChord(_ degree: Int) {
        let index = chosenBar
        while c.chords.count <= index { c.chords.append(c.chord(atBar: c.chords.count)) }
        c.chords[index] = degree
        NotePlayer.shared.play(SoundClip(notes: c.key.chordMidis(degree), together: true, length: 1.2))
    }

    private var tipCard: some View {
        let all = CompositionCoach.analyze(c)
        let useful = all.filter { $0.kind != .good }
        let tips = useful.isEmpty ? all : useful
        return Group {
            if !tips.isEmpty {
                Button { tipIndex += 1 } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Consejo del profe").heavy(.subheadline)
                            Spacer()
                            if tips.count > 1 { Text("Otro").strong(.subheadline).underline() }
                        }
                        Text(tips[tipIndex % tips.count].text).strong(.headline).multilineTextAlignment(.leading)
                    }
                    .foregroundStyle(Theme.ebony)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.gold, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(tips.count < 2)
            }
        }
    }

    /// Cuánto dura la próxima nota, silencio y borrar
    private var inputBar: some View {
        HStack(spacing: 7) {
            ForEach(durations.indices, id: \.self) { i in
                Button { duration = durations[i].1 } label: {
                    FigureGlyph(glyph: glyph(durations[i].1), size: 30).frame(height: 36)
                }
                .buttonStyle(KeyButtonStyle(tone: duration == durations[i].1 ? .yellow : .white, height: 44, radius: 12, edge: 4))
                .environment(\.colorScheme, duration == durations[i].1 ? .light : scheme)
                .accessibilityLabel(durations[i].0)
                .accessibilityAddTraits(duration == durations[i].1 ? .isSelected : [])
            }
            Button { high.toggle() } label: { Image(systemName: high ? "arrow.down" : "arrow.up") }
                .buttonStyle(KeyButtonStyle(tone: .white, height: 44, radius: 12, edge: 4, font: .callout))
                .accessibilityLabel(high ? "Octava grave" : "Octava aguda")
            Button { if !c.melody.isEmpty { c.melody.removeLast() } } label: { Image(systemName: "delete.left.fill") }
                .buttonStyle(KeyButtonStyle(tone: .white, height: 44, radius: 12, edge: 4, font: .callout))
                .disabled(c.melody.isEmpty)
                .accessibilityLabel("Borrar la última nota")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private func glyph(_ beats: Double) -> String {
        beats == 1.5 ? Glyph.dottedQuarter : (NoteFigure.allCases.first { $0.beats == beats } ?? .quarter).glyph
    }

    private var moreSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    settingsCard
                    Button { c.melody.append(MelodyNote(midi: nil, beats: duration)) } label: { Label("Añadir un silencio", systemImage: "pause.fill") }
                        .buttonStyle(KeyButtonStyle(tone: .white, font: .headline))
                    Button { listening ? stopListening() : startListening() } label: {
                        Label(listening ? "Te escucho: cierra y toca" : "Escribir tocando en mi piano", systemImage: listening ? "waveform" : "mic.fill")
                    }
                    .buttonStyle(KeyButtonStyle(tone: listening ? .green : .white, font: .headline))
                    chordsCard
                    coachCard
                    exportCard
                    if !c.melody.isEmpty {
                        Button("Borrar toda la melodía", role: .destructive) { c.melody.removeAll() }
                            .strong(.headline)
                            .foregroundStyle(Theme.red)
                            .frame(minHeight: 44)
                    }
                }
                .padding(20)
            }
            .themedBackground()
            .navigationTitle("Tu canción")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { showMore = false } } }
        }
        .fontDesign(.rounded)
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
        VStack(alignment: .leading, spacing: 6) {
            if c.melody.isEmpty {
                StaffView(clef: .treble, notes: [], height: 110)
                Text("Toca el teclado y se escribe sola").strong(.headline).foregroundStyle(Theme.grey)
            } else {
                ForEach(Array(melodyBars.enumerated()), id: \.offset) { i, notes in
                    let playing = player.playing && currentBar == i
                    Button { bar = i } label: {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("\(i + 1) · \(c.key.chordName(c.chord(atBar: i)))")
                                .heavy(.subheadline)
                                .foregroundStyle(playing ? Theme.red : chosenBar == i ? Theme.greenText : Theme.grey)
                            StaffView(clef: .treble, notes: notes.compactMap { $0.midi.map { WrittenNote(step: writtenStep(for: $0)) } },
                                      height: 92)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Compás \(i + 1), acorde \(c.key.chordName(c.chord(atBar: i)))")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 14)
    }

    // MARK: Entrada de notas

    private func add(_ midi: Int) {
        c.melody.append(MelodyNote(midi: midi, beats: duration))
        bar = nil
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
                Label(savedToPieces ? "Guardada en Canciones, en «Mías»" : "Guardar la partitura en Canciones",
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

/// Cómo quiere que suene: elige por él tono, acordes y velocidad
enum Mood: String, CaseIterable, Identifiable {
    case happy = "Alegre", sad = "Triste", mystery = "Misteriosa", adventure = "Aventura"
    var id: String { rawValue }

    var hint: String {
        switch self {
        case .happy: return "Te pongo acordes mayores y un ritmo animado. Tú inventas la melodía."
        case .sad: return "Te pongo acordes menores y un acompañamiento lento. Tú inventas la melodía."
        case .mystery: return "Te pongo un tono menor y notas que flotan. Tú inventas la melodía."
        case .adventure: return "Te pongo una progresión de película y pulso rápido. Tú inventas la melodía."
        }
    }

    func start(_ title: String) -> Composition {
        var c = Composition()
        c.title = title
        switch self {
        case .happy:
            c.key = MusicKey(tonic: 0, minor: false)
            c.chords = [0, 3, 4, 0, 5, 3, 4, 0]
            c.bpm = 112
            c.pattern = .bassChord
        case .sad:
            c.key = MusicKey(tonic: 9, minor: true)
            c.chords = [0, 3, 0, 4, 5, 3, 4, 0]
            c.bpm = 66
            c.pattern = .arpeggio
        case .mystery:
            c.key = MusicKey(tonic: 2, minor: true)
            c.chords = [0, 5, 0, 5, 3, 0, 4, 0]
            c.bpm = 76
            c.pattern = .alberti
        case .adventure:
            c.key = MusicKey(tonic: 0, minor: false)
            c.chords = [5, 3, 0, 4, 5, 3, 4, 0]
            c.bpm = 126
            c.pattern = .bassChord
        }
        return c
    }
}

/// Crear: elegir cómo suena, empezar, y las canciones propias
struct CreateView: View {
    @Environment(Store.self) private var store
    @State private var mood: Mood = .happy
    @State private var open: Composition?
    @State private var toDelete: Composition?
    @State private var player = CompositionPlayer()
    @State private var playingID: UUID?

    var body: some View {
        VStack(spacing: 0) {
            EbonyHeader {
                Text("Crea tu propia música").heavy(.title).accessibilityAddTraits(.isHeader)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    starter
                    if !store.data.compositions.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Tus canciones").heavy(.title3).accessibilityAddTraits(.isHeader)
                            ForEach(store.data.compositions) { row($0) }
                        }
                    }
                }
                .padding(20)
            }
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.background.ignoresSafeArea())
        .onDisappear { player.stop() }
        .fullScreenCover(item: $open) { c in
            ComposeStudioView(composition: c).fontDesign(.rounded).tint(Theme.red)
        }
        .confirmationDialog("¿Borrar «\(toDelete?.title ?? "")»?", isPresented: Binding(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } }),
                            titleVisibility: .visible, presenting: toDelete) { c in
            Button("Borrar", role: .destructive) { store.deleteComposition(c.id) }
        } message: { _ in
            Text("No se puede deshacer.")
        }
    }

    private var starter: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("¿Cómo quieres que suene?").heavy(.title2)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(Mood.allCases) { m in
                    Button(m.rawValue) { mood = m }
                        .buttonStyle(KeyButtonStyle(tone: mood == m ? .purple : .white, height: 60, font: .headline))
                        .accessibilityAddTraits(mood == m ? .isSelected : [])
                }
            }
            Text(mood.hint).strong(.callout).foregroundStyle(Theme.grey).fixedSize(horizontal: false, vertical: true)
            Button("Empezar a componer") {
                player.stop()
                let count = store.data.compositions.count
                let c = mood.start(count == 0 ? "Mi primera canción" : "Canción \(count + 1)")
                store.saveComposition(c)
                open = c
            }
            .buttonStyle(KeyButtonStyle(tone: .red))
        }
        .softCard()
    }

    private func row(_ c: Composition) -> some View {
        let playing = player.playing && playingID == c.id
        return HStack(spacing: 14) {
            Button {
                if playing {
                    player.stop()
                } else {
                    player.play(c)
                    playingID = c.id
                }
            } label: {
                Image(systemName: playing ? "stop.fill" : "play.fill")
            }
            .buttonStyle(KeyButtonStyle(tone: .purple, height: 50, radius: 16, font: .headline))
            .frame(width: 54)
            .accessibilityLabel(playing ? "Parar" : "Escuchar \(c.title)")
            Button {
                player.stop()
                open = c
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.title.isEmpty ? "Sin nombre" : c.title).heavy(.headline).multilineTextAlignment(.leading)
                    Text("\(c.bars) compases en \(c.key.name.lowercased())").strong(.subheadline).foregroundStyle(Theme.grey)
                }
                .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Menu {
                Button("Borrar", systemImage: "trash", role: .destructive) { toDelete = c }
            } label: {
                RoundIcon(symbol: "ellipsis")
            }
            .accessibilityLabel("Opciones de \(c.title)")
        }
        .padding(12)
        .keyShape(.white, radius: 20)
    }
}
