import SwiftUI

/// Cuando el trozo viene del repaso de hoy
struct LearnReview {
    let hand: HandFilter
    let position: Int
    let total: Int
    let onDone: (Bool) -> Void
}

/// Aprender una canción a trozos: derecha, izquierda y juntas. La app espera en cada nota.
struct LearnView: View {
    let song: Playable
    let data: PlayableData
    var review: LearnReview? = nil
    /// true = se la sabe entera y quiere tocarla
    let onClose: (Bool) -> Void

    @Environment(Store.self) private var store
    @AppStorage("escucharPiano") private var prefersPiano = false
    @AppStorage("conPedal") private var withPedal = true
    @State private var chunk: Int
    @State private var step: HandFilter = .right
    @State private var player: HandGuidePlayer?
    @State private var listening = false
    @State private var showHands = false
    @State private var passed: Bool?
    @State private var showTutor = false
    @Environment(\.verticalSizeClass) private var vertical
    @State private var turnID = UUID().uuidString

    init(song: Playable, data: PlayableData, chunk: Int, review: LearnReview? = nil, onClose: @escaping (Bool) -> Void) {
        self.song = song
        self.data = data
        self.review = review
        self.onClose = onClose
        _chunk = State(initialValue: chunk)
    }

    var body: some View {
        VStack(spacing: 0) {
            if wide, let player {
                wideContent(player)
            } else {
                header
            }
            if let player, !wide {
                if review == nil { stepKeys(player) }
                if let place = player.clip.score, let score = data.score {
                    ScoreLinesView(score: score, beat: place.start + max(0, player.beat),
                                   range: place.start...(place.start + max(0.1, player.clip.length)), filter: player.filter)
                        .frame(minHeight: 110, maxHeight: 190)
                        .padding(.horizontal, 16)
                        .padding(.top, 14)
                }
                Spacer(minLength: 8)
                if let passed { finished(passed) } else { now(player) }
                Spacer(minLength: 8)
                if passed == nil {
                    // Primero los dedos; el pie, cuando ya van las dos manos
                    if step == .both, withPedal, !player.clip.pedal.isEmpty {
                        PedalStrip(spans: player.clip.pedal, beat: player.beat, down: player.clip.pedalDown(at: player.beat))
                            .padding(.horizontal, 16)
                            .padding(.bottom, 10)
                    }
                    helpers(player)
                    keyboard(player)
                }
            }
        }
        .foregroundStyle(.white)
        .background(Theme.ebony.ignoresSafeArea())
        .onAppear {
            Turn.allow(turnID)
            if player == nil { open(chunk) }
        }
        .onKeyboardPlugged { if !listening { startListening() } }
        .onDisappear {
            Turn.end(turnID)
            player?.pause()
            stopListening()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .sheet(isPresented: $showTutor) { TutorView(context: L("Está aprendiendo «{0}» de {1}.", song.title, song.author)) }
    }

    private var wide: Bool { vertical == .compact }

    /// iPhone en horizontal: partitura y mandos arriba, y el teclado entero abajo
    private func wideContent(_ player: HandGuidePlayer) -> some View {
        GeometryReader { geo in
            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    header
                    if review == nil { stepKeys(player).frame(width: 330) }
                }
                .frame(height: 50)
                .padding(.horizontal, 46)
                if let passed {
                    ScrollView { finished(passed).frame(maxWidth: 420).frame(maxWidth: .infinity).padding(.bottom, 24) }
                } else {
                    HStack(spacing: 12) {
                        if let place = player.clip.score, let score = data.score {
                            VStack(spacing: 6) {
                                ScoreLinesView(score: score, beat: place.start + max(0, player.beat),
                                               range: place.start...(place.start + max(0.1, player.clip.length)), filter: player.filter)
                                if step == .both, withPedal, !player.clip.pedal.isEmpty {
                                    PedalStrip(spans: player.clip.pedal, beat: player.beat, down: player.clip.pedalDown(at: player.beat), ahead: 10, height: 26)
                                }
                            }
                        }
                        VStack(spacing: 6) {
                            now(player)
                            helpers(player)
                        }
                        .frame(width: 300)
                    }
                    .padding(.horizontal, 58)
                    if showHands || step == .both {
                        HandStage(clip: player.clip, beat: player.beat, filter: player.filter, height: geo.size.height * 0.5,
                                  showFalling: false, tracks: player.tracks, targets: player.targets, wrongKey: player.wrongKey, wide: true) { midi in
                            player.input(midi, fromScreen: true)
                        }
                    } else {
                        keyboard(player)
                    }
                }
            }
            .padding(.top, 4)
        }
        .ignoresSafeArea(edges: [.horizontal, .bottom])
    }

    // MARK: Arriba

    private var header: some View {
        HStack(spacing: 4) {
            RoundIconButton(symbol: "chevron.left", label: L("Volver"), onDark: true) { onClose(false) }
            Menu {
                Button { Turn.to(landscape: !wide) } label: { Label(wide ? L("Poner en vertical") : L("Poner en horizontal"), systemImage: "rotate.right") }
                if review == nil { ForEach(data.chunks.indices, id: \.self) { i in
                    Button { open(i) } label: {
                        if store.isFragmentDone(song.id, i) {
                            Label(L("Trozo {0}", i + 1), systemImage: "checkmark")
                        } else {
                            Text(L("Trozo {0}", i + 1))
                        }
                    }
                } }
            } label: {
                VStack(spacing: 1) {
                    Text(song.title).heavy(.headline).lineLimit(1)
                    HStack(spacing: 4) {
                        Text(review.map { L("Repaso {0} de {1}", $0.position, $0.total) } ?? L("Trozo {0} de {1}", chunk + 1, data.chunks.count))
                        Image(systemName: "chevron.down").font(.caption2.weight(.black))
                    }
                    .strong(.subheadline)
                    .foregroundStyle(Theme.onEbony)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
            }
            .accessibilityLabel(L("Trozo {0} de {1}. Cambiar de trozo", chunk + 1, data.chunks.count))
            RoundIconButton(symbol: "questionmark", label: L("Preguntar al profe"), filled: true, onDark: true) { showTutor = true }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    private func stepKeys(_ player: HandGuidePlayer) -> some View {
        HStack(spacing: 10) {
            ForEach(steps(player.clip)) { s in
                Button {
                    choose(s)
                } label: {
                    HStack(spacing: 5) {
                        if isDone(s), !wide { Image(systemName: "checkmark") }
                        Text(name(s)).lineLimit(1)
                    }
                }
                .buttonStyle(KeyButtonStyle(tone: step == s ? .yellow : isDone(s) ? .green : .dark, height: wide ? 40 : 46, radius: 14, font: wide ? .footnote : .callout))
                .accessibilityAddTraits(step == s ? .isSelected : [])
            }
        }
        .padding(.horizontal, wide ? 4 : 16)
    }

    // MARK: En medio

    private func now(_ player: HandGuidePlayer) -> some View {
        let notes = player.targets.sorted { $0.midi < $1.midi }
        return VStack(spacing: wide ? 4 : 10) {
            if player.waitMode {
                Text(L("Ahora, {0}", list(notes.map { NoteNames.name($0.midi) })))
                    .heavy(wide ? .title2 : .largeTitle)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.center)
                HStack(spacing: 8) {
                    Text(notes.count > 1 ? L("con los dedos") : L("con el dedo")).strong(.title3).foregroundStyle(Theme.onEbony)
                    ForEach(Array(notes.enumerated()), id: \.offset) { _, note in
                        Text("\(note.finger)")
                            .heavy(.title3)
                            .frame(width: wide ? 30 : 38, height: wide ? 30 : 38)
                            .background(HandInk.of(note.hand).base, in: Circle())
                            .overlay(Circle().stroke(Color.white, lineWidth: 3))
                    }
                }
                if !wide { Text(player.mistakes == 0 ? L("No corro: espero a que la toques") : L("Sin prisa. Mira la tecla marcada"))
                    .strong(.callout)
                    .foregroundStyle(Theme.onEbony) }
            } else {
                Text(player.playing ? L("Así suena") : L("¿Lista la mano?")).heavy(wide ? .title2 : .largeTitle)
                Text(L("Cuando acabe, te toca a ti")).strong(.callout).foregroundStyle(Theme.onEbony)
            }
        }
        .padding(.horizontal, 20)
        .accessibilityElement(children: .combine)
    }

    private func list(_ names: [String]) -> String {
        guard names.count > 1 else { return names.first ?? "" }
        return names.dropLast().joined(separator: ", ") + " y " + (names.last ?? "")
    }

    private func finished(_ ok: Bool) -> some View {
        let next = nextStep()
        let last = chunk >= data.chunks.count - 1
        return VStack(spacing: 16) {
            Image(systemName: ok ? "checkmark" : "arrow.counterclockwise")
                .font(.system(size: 38, weight: .black))
                .frame(width: 84, height: 78)
                .keyShape(ok ? .green : .yellow, radius: 24, edge: 7)
            Text(ok ? (player?.mistakes == 0 ? L("¡Perfecto!") : L("¡Bien!")) : L("¡Casi!")).heavy(.largeTitle)
            Text(review != nil ? (ok ? L("Tardaré unos días en volver a sacártelo") : L("Prueba otra vez o déjalo para mañana")) : ok ? (next == nil ? L("Este trozo ya es tuyo") : L("Ahora, {0}", name(next ?? .both).inSentence))
                    : L("Repítelo con algún fallo menos y pasamos"))
                .strong(.title3)
                .foregroundStyle(Theme.onEbony)
                .multilineTextAlignment(.center)
            VStack(spacing: 12) {
                if let review {
                    Button(ok ? L("Seguir") : L("Dejarlo para mañana")) { review.onDone(ok) }
                        .buttonStyle(KeyButtonStyle(tone: ok ? .red : .dark))
                } else if ok {
                    Button(next != nil ? L("Seguir") : last ? L("Tocarla entera") : L("Siguiente trozo")) {
                        if let next {
                            choose(next)
                        } else if last {
                            onClose(true)
                        } else {
                            open(chunk + 1)
                        }
                    }
                    .buttonStyle(KeyButtonStyle(tone: .red))
                }
                Button(L("Repetir")) { choose(step) }
                    .buttonStyle(KeyButtonStyle(tone: ok ? .dark : .red))
            }
            .padding(.top, 10)
        }
        .padding(.horizontal, 24)
    }

    // MARK: Abajo

    private func helpers(_ player: HandGuidePlayer) -> some View {
        HStack(spacing: wide ? 6 : 10) {
            Button {
                if player.playing { wait(player) } else { hear(player) }
            } label: {
                Label(player.playing ? L("Parar") : L("Oír"), systemImage: player.playing ? "stop.fill" : "speaker.wave.2.fill")
            }
            Button { showHands.toggle() } label: {
                Label(showHands ? L("Teclas") : L("Manos"), systemImage: showHands ? "pianokeys" : "hand.raised.fill").lineLimit(1)
            }
            .opacity(step == .both ? 0.4 : 1)
            .disabled(step == .both)
            Button { listening ? turnOffPiano() : startListening() } label: {
                Label(listening ? L("Te oigo") : L("Piano"), systemImage: PianoEar.symbol(listening))
            }
            .accessibilityLabel(listening ? L("Dejar de escuchar mi piano") : L("Tocar en mi piano"))
        }
        .lineLimit(1)
        .buttonStyle(KeyButtonStyle(tone: .dark, height: wide ? 38 : 44, radius: 14, edge: 4, font: wide ? .footnote : .callout))
        .padding(.horizontal, wide ? 0 : 16)
        .padding(.bottom, wide ? 2 : 14)
    }

    @ViewBuilder
    private func keyboard(_ player: HandGuidePlayer) -> some View {
        if showHands || step == .both {
            let stages = stages(player)
            VStack(spacing: 6) {
                ForEach(stages) { stage in
                    HandStage(clip: player.clip, beat: player.beat, filter: stage, height: stages.count > 1 ? 150 : 215,
                              showFalling: false, tracks: player.tracks,
                              targets: player.targets, wrongKey: player.wrongKey, showsOther: stages.count > 1) { midi in
                        player.input(midi, fromScreen: true)
                    }
                }
            }
        } else {
            let range = keys(player)
            KeyboardDock {
                PianoKeyboard(lowMidi: range.low, octaves: range.octaves, labels: true,
                              marks: marks(player), height: wide ? 150 : range.octaves > 1 ? 165 : 185, fingers: fingers(player),
                              silent: true) { midi in
                    player.input(midi, fromScreen: true)
                }
            }
        }
    }

    private func stages(_ player: HandGuidePlayer) -> [HandFilter] {
        guard player.filter == .both else { return [player.filter] }
        guard let r = player.tracks[.right], let l = player.tracks[.left] else { return [.both] }
        return max(r.maxX, l.maxX) - min(r.minX, l.minX) > 21 ? [.left, .right] : [.both]
    }

    /// Octavas enteras: las del trozo si caben dos como mucho; si no, las de la nota que toca
    private func keys(_ player: HandGuidePlayer) -> (low: Int, octaves: Int) {
        func span(_ midis: [Int]) -> (low: Int, octaves: Int) {
            let low = (midis.min() ?? 60) / 12 * 12
            return (low, max(1, Int((Double((midis.max() ?? 72) - low) / 12).rounded(.up))))
        }
        let all = span(player.clip.notes.filter { player.filter.allows($0.hand) }.map(\.midi))
        if all.octaves <= 2 { return all }
        let here = player.targets.isEmpty
            ? player.clip.notes.filter { player.filter.allows($0.hand) && $0.beat >= player.beat - 0.01 }.prefix(1).map(\.midi)
            : player.targets.map(\.midi)
        let near = span(here)
        return (near.low, min(2, max(2, near.octaves)))
    }

    private func marks(_ player: HandGuidePlayer) -> [Int: Color] {
        var out: [Int: Color] = [:]
        for note in player.targets { out[note.midi] = HandInk.of(note.hand).base }
        if player.playing {
            for note in player.clip.notes where player.filter.allows(note.hand) && note.beat <= player.beat && player.beat < note.beat + note.duration * 0.9 {
                out[note.midi] = HandInk.of(note.hand).base
            }
        }
        if let wrong = player.wrongKey { out[wrong] = Theme.felt }
        return out
    }

    private func fingers(_ player: HandGuidePlayer) -> [Int: Int] {
        Dictionary(player.targets.map { ($0.midi, $0.finger) }, uniquingKeysWith: { a, _ in a })
    }

    // MARK: Pasos

    private func steps(_ clip: HandClip) -> [HandFilter] {
        if clip.hands.count == 2 { return [.right, .left, .both] }
        return clip.hands.contains(.left) ? [.left] : [.right]
    }

    /// Con lo que se guarda: igual en todos los idiomas
    private func stepKey(_ s: HandFilter) -> String { s == .right ? "Derecha" : s == .left ? "Izquierda" : "Juntas" }

    private func name(_ s: HandFilter) -> String {
        switch s {
        case .right: return L("Derecha")
        case .left: return L("Izquierda")
        case .both: return L("Juntas")
        }
    }

    private func isDone(_ s: HandFilter) -> Bool { store.isStepDone(song.id, chunk, stepKey(s)) }

    private func nextStep() -> HandFilter? {
        guard let player else { return nil }
        return steps(player.clip).first { !isDone($0) }
    }

    private func open(_ index: Int) {
        player?.pause()
        chunk = max(0, min(data.chunks.count - 1, index))
        let new = HandGuidePlayer(clip: data.part(chunk, bpm: song.slowBPM))
        new.speed = 1
        new.onWaitFinished = { mistakes, total in done(mistakes, total) }
        new.onWatched = { after(0.4) { if player?.playing == false && player?.waitMode == false { wait(new) } } }
        player = new
        let order = steps(new.clip)
        if let hand = review?.hand {
            choose(order.contains(hand) ? hand : order[order.count - 1])
        } else {
            choose(order.first { !isDone($0) } ?? order[0])
        }
        if prefersPiano || MIDIKeyboard.shared.isConnected { startListening() }
        UIApplication.shared.isIdleTimerDisabled = true
    }

    private func choose(_ s: HandFilter) {
        guard let player else { return }
        step = s
        passed = nil
        player.filter = s
        wait(player)
    }

    private func wait(_ player: HandGuidePlayer) { player.setWaitMode(true) }

    private func hear(_ player: HandGuidePlayer) {
        player.setWaitMode(false)
        player.play()
    }

    private func done(_ mistakes: Int, _ total: Int) {
        let ok = mistakes <= max(1, total / 10)
        if ok {
            store.markStepDone(song.id, chunk, stepKey(step))
            if nextStep() == nil { store.markFragmentDone(song.id, chunk) }
        } else if review == nil {
            store.addWeakSpots(song.id, chunks: [chunk: mistakes], hand: step.rawValue)
        }
        UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .warning)
        after(0.6) { passed = ok }
    }

    private func after(_ seconds: Double, _ action: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { MainActor.assumeIsolated { action() } }
    }

    private func startListening() {
        listening = true
        Task {
            await PitchDetector.shared.start { midi in player?.input(midi, fromScreen: false) }
            listening = PitchDetector.shared.isListening
            if !PitchDetector.shared.isExact { prefersPiano = listening }
        }
    }

    private func turnOffPiano() {
        prefersPiano = false
        stopListening()
    }

    private func stopListening() {
        guard listening else { return }
        PitchDetector.shared.stop()
        listening = false
    }
}
