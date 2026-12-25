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

    private let durations: [(String, Double)] = [(L("Corchea"), 0.5), (L("Negra"), 1), (L("Negra."), 1.5), (L("Blanca"), 2), (L("Redonda"), 4)]

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        melodyCard
                        chordKeys
                        tipCard
                        Color.clear.frame(height: 1).id(L("final"))
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                }
                .onChange(of: c.melody.count) { if melodyBars.count > 2 { withAnimation { proxy.scrollTo(L("final"), anchor: .bottom) } } }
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
            RoundIconButton(symbol: "chevron.left", label: L("Volver")) { dismiss() }
            TextField(L("Ponle nombre"), text: $c.title)
                .heavy(.title3)
                .multilineTextAlignment(.center)
                .submitLabel(.done)
            RoundIconButton(symbol: "ellipsis", label: L("Tono, tempo y guardar")) { showMore = true }
            Button { player.playing ? player.stop() : player.play(c) } label: {
                Image(systemName: player.playing ? "stop.fill" : "play.fill")
            }
            .buttonStyle(KeyButtonStyle(tone: .red, height: 46, radius: 16, font: .headline, fill: false))
            .frame(width: 60)
            .accessibilityLabel(player.playing ? L("Parar") : L("Escuchar tu canción"))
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
            Text(L("Acorde del compás {0}", chosenBar + 1)).heavy(.headline)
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
                .accessibilityLabel(L("Más acordes"))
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
                            Text(L("Consejo del profe")).heavy(.subheadline)
                            Spacer()
                            if tips.count > 1 { Text(L("Otro")).strong(.subheadline).underline() }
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
                .accessibilityLabel(high ? L("Octava grave") : L("Octava aguda"))
            Button { if !c.melody.isEmpty { c.melody.removeLast() } } label: { Image(systemName: "delete.left.fill") }
                .buttonStyle(KeyButtonStyle(tone: .white, height: 44, radius: 12, edge: 4, font: .callout))
                .disabled(c.melody.isEmpty)
                .accessibilityLabel(L("Borrar la última nota"))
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
                    Button { c.melody.append(MelodyNote(midi: nil, beats: duration)) } label: { Label(L("Añadir un silencio"), systemImage: "pause.fill") }
                        .buttonStyle(KeyButtonStyle(tone: .white, font: .headline))
                    Button { listening ? stopListening() : startListening() } label: {
                        Label(listening ? L("Te escucho: cierra y toca") : L("Escribir tocando en mi piano"), systemImage: PianoEar.symbol(listening))
                    }
                    .buttonStyle(KeyButtonStyle(tone: listening ? .green : .white, font: .headline))
                    chordsCard
                    coachCard
                    exportCard
                    if !c.melody.isEmpty {
                        Button(L("Borrar toda la melodía"), role: .destructive) { c.melody.removeAll() }
                            .strong(.headline)
                            .foregroundStyle(Theme.red)
                            .frame(minHeight: 44)
                    }
                }
                .padding(20)
            }
            .themedBackground()
            .navigationTitle(L("Tu canción"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(L("Listo")) { showMore = false } } }
        }
        .fontDesign(.rounded)
    }

    // MARK: Ajustes

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField(L("Título"), text: $c.title)
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.purpleDark)
            HStack {
                Menu {
                    ForEach(MusicKey.all) { key in
                        Button(key.name) { c.key = key }
                    }
                } label: {
                    chip(L("Tonalidad"), c.key.name, "key.fill")
                }
                Menu {
                    Button(L("4/4 (cuatro tiempos)")) { c.beatsPerBar = 4 }
                    Button(L("3/4 (vals)")) { c.beatsPerBar = 3 }
                    Button(L("2/4 (marcha)")) { c.beatsPerBar = 2 }
                } label: {
                    chip(L("Compás"), "\(c.beatsPerBar)/4", "metronome")
                }
            }
            HStack {
                Stepper(L("Tempo: {0} BPM", c.bpm), value: $c.bpm, in: 40...180, step: 4)
                    .font(.subheadline)
            }
            Picker(L("Acompañamiento"), selection: $c.pattern) {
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
                Label(L("Acordes"), systemImage: "square.stack.3d.up.fill").font(.headline).foregroundStyle(Theme.purpleDark)
                Spacer()
                Menu {
                    ForEach(CompositionCoach.progressions.indices, id: \.self) { i in
                        Button(CompositionCoach.progressions[i].0) { c.chords = CompositionCoach.progressions[i].1 }
                    }
                } label: {
                    Label(L("Progresiones"), systemImage: "wand.and.stars").font(.caption.weight(.semibold))
                }
            }
            Text(L("Un acorde por compás. Toca uno para cambiarlo."))
                .font(.caption)
                .foregroundStyle(.secondary)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(Array(c.chords.enumerated()), id: \.offset) { bar, degree in
                    Menu {
                        ForEach(0..<7, id: \.self) { d in
                            Button("\(c.key.roman(d)) · \(c.key.chordName(d))") { c.chords[bar] = d }
                        }
                        Divider()
                        Button(L("Escuchar")) {
                            NotePlayer.shared.play(SoundClip(notes: c.key.chordMidis(degree), together: true, length: 1.2))
                        }
                        if c.chords.count > 1 {
                            Button(L("Quitar compás"), role: .destructive) { c.chords.remove(at: bar) }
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
                Text(L("Toca el teclado y se escribe sola")).strong(.headline).foregroundStyle(Theme.grey)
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
                    .accessibilityLabel(L("Compás {0}, acorde {1}", i + 1, c.key.chordName(c.chord(atBar: i))))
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
            Label(L("Consejos del profe"), systemImage: "lightbulb.fill").font(.headline).foregroundStyle(Theme.purpleDark)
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
                        Label(askingAI ? L("El profe está escuchando…") : L("Pedir consejos a la IA"), systemImage: "sparkles")
                    }
                }
                .buttonStyle(PillButtonStyle(color: Theme.levelColor(.advanced)))
                .disabled(askingAI)
            } else {
                Text(TutorAI.status.reason.replacingOccurrences(of: L("Te respondo con el contenido de las lecciones."), with: L("Mientras, tienes los consejos de arriba.")))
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
                Label(L("Dame un reto de composición"), systemImage: "dice.fill").font(.subheadline.weight(.semibold))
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
                aiAdvice = L("No he podido usar la IA ahora mismo. Los consejos de arriba siguen valiendo.")
            }
            askingAI = false
        }
    }

    // MARK: Exportar

    private var exportCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(L("Guardar y compartir"), systemImage: "square.and.arrow.up").font(.headline).foregroundStyle(Theme.purpleDark)
            if let exportURL {
                ShareLink(item: exportURL) {
                    Label(L("Enviar archivo MIDI (MuseScore, GarageBand…)"), systemImage: "music.note.list")
                }
            }
            Button {
                exportURL = writeMIDI()
            } label: {
                Label(exportURL == nil ? L("Crear archivo MIDI") : L("Actualizar archivo MIDI"), systemImage: "doc.badge.plus")
            }
            Button {
                saveToPieces()
            } label: {
                Label(savedToPieces ? L("Guardada en Canciones, en «Mías»") : L("Guardar la partitura en Canciones"),
                      systemImage: savedToPieces ? "checkmark.circle.fill" : "music.note.house.fill")
            }
            Text(L("El MIDI se abre en MuseScore con las dos manos: ahí puedes seguir editándola y sacar la partitura bonita."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .softCard()
    }

    private func writeMIDI() -> URL? {
        let name = Paths.sanitize(c.title.isEmpty ? L("Composición") : c.title)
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
        let attachment = Attachment(fileName: fileName, displayName: L("Partitura"), kind: .pdf)
        if var existing = store.data.pieces.first(where: { $0.notes.contains(c.id.uuidString) }) {
            existing.scores = [attachment]
            existing.title = c.title
            store.updatePiece(existing)
        } else {
            var piece = Piece(title: c.title, composer: L("Composición propia"), status: .learning)
            piece.notes = L("Compuesta en el Estudio de Práctica. Ref: {0}", c.id.uuidString)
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
            Text(L("{0} · {1}/4 · {2} BPM · Acompañamiento: {3}", c.key.name, c.beatsPerBar, c.bpm, c.pattern.title.inSentence))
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
            Text(L("Compuesta con Práctica")).font(.caption2).foregroundStyle(.secondary)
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
        case .happy: return L("Te pongo acordes mayores y un ritmo animado. Tú inventas la melodía.")
        case .sad: return L("Te pongo acordes menores y un acompañamiento lento. Tú inventas la melodía.")
        case .mystery: return L("Te pongo un tono menor y notas que flotan. Tú inventas la melodía.")
        case .adventure: return L("Te pongo una progresión de película y pulso rápido. Tú inventas la melodía.")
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
                Text(L("Crea tu propia música")).heavy(.title).accessibilityAddTraits(.isHeader)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    starter
                    if !store.data.compositions.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            Text(L("Tus canciones")).heavy(.title3).accessibilityAddTraits(.isHeader)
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
        .confirmationDialog(L("¿Borrar «{0}»?", toDelete?.title ?? ""), isPresented: Binding(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } }),
                            titleVisibility: .visible, presenting: toDelete) { c in
            Button(L("Borrar"), role: .destructive) { store.deleteComposition(c.id) }
        } message: { _ in
            Text(L("No se puede deshacer."))
        }
    }

    private var starter: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(L("¿Cómo quieres que suene?")).heavy(.title2)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(Mood.allCases) { m in
                    Button(L(m.rawValue)) { mood = m }
                        .buttonStyle(KeyButtonStyle(tone: mood == m ? .purple : .soft, height: 60, font: .headline))
                        .accessibilityAddTraits(mood == m ? .isSelected : [])
                }
            }
            Text(mood.hint).strong(.callout).foregroundStyle(Theme.grey).fixedSize(horizontal: false, vertical: true)
            Button(L("Empezar a componer")) {
                player.stop()
                let count = store.data.compositions.count
                let c = mood.start(count == 0 ? L("Mi primera canción") : L("Canción {0}", count + 1))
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
            .accessibilityLabel(playing ? L("Parar") : L("Escuchar {0}", c.title))
            Button {
                player.stop()
                open = c
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.title.isEmpty ? L("Sin nombre") : c.title).heavy(.headline).multilineTextAlignment(.leading)
                    Text(L("{0} compases en {1}", c.bars, c.key.name.inSentence)).strong(.subheadline).foregroundStyle(Theme.grey)
                }
                .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Menu {
                Button(L("Borrar"), systemImage: "trash", role: .destructive) { toDelete = c }
            } label: {
                RoundIcon(symbol: "ellipsis")
            }
            .accessibilityLabel(L("Opciones de {0}", c.title))
        }
        .padding(12)
        .keyShape(.white, radius: 20)
    }
}
