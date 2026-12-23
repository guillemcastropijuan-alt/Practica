import SwiftUI
import Observation

/// Qué manos se ven y suenan
enum HandFilter: String, CaseIterable, Identifiable {
    case both = "Las dos", right = "Derecha", left = "Izquierda"
    var id: String { rawValue }
    func allows(_ hand: Hand) -> Bool {
        switch self {
        case .both: return true
        case .right: return hand == .right
        case .left: return hand == .left
        }
    }
}

/// Reproduce una animación de manos: avanza el tiempo y hace sonar cada nota
@MainActor
@Observable
final class HandGuidePlayer {
    let clip: HandClip
    var beat: Double = 0
    private(set) var playing = false
    var speed: Double = 0.6
    var filter: HandFilter = .both {
        didSet {
            cachedGroups = nil
            if waitMode { setWaitMode(true) }
        }
    }
    var loop = false
    /// La app toca la mano que no estás practicando
    var accompany = true

    // Modo espera: la animación se para en cada nota hasta que la tocas
    private(set) var waitMode = false
    private(set) var waitIndex = 0
    private(set) var found: Set<Int> = []
    private(set) var mistakes = 0
    private(set) var wrongKey: Int? = nil
    private(set) var waitFinished = false

    @ObservationIgnored private var cachedGroups: [Double]?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastTick = Date()
    @ObservationIgnored private var nextIndex = 0

    init(clip: HandClip) {
        self.clip = clip
    }

    private var bpm: Double { clip.bpm * speed }

    func toggle() { playing ? pause() : play() }

    func play() {
        if waitMode { setWaitMode(false) }
        if beat >= clip.length - 0.01 { restart() }
        playing = true
        lastTick = Date()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 40, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    func pause() {
        playing = false
        timer?.invalidate()
        timer = nil
    }

    func restart() {
        beat = 0
        nextIndex = 0
    }

    /// Va a la siguiente nota (o acorde) y la toca: para aprender nota a nota
    func step() {
        pause()
        let upcoming = clip.notes.filter { $0.beat > beat + 0.001 && filter.allows($0.hand) }
        guard let next = upcoming.map(\.beat).min() else {
            restart()
            return
        }
        beat = next
        for note in clip.notes where note.beat == next && audible(note) {
            sound(note)
        }
        nextIndex = clip.notes.firstIndex { $0.beat > next } ?? clip.notes.count
        beat = next + 0.001
    }

    // MARK: Modo espera

    /// Momentos (tiempos) con alguna nota de las manos visibles
    var groupBeats: [Double] {
        if let cachedGroups { return cachedGroups }
        let groups = Array(Set(clip.notes.filter { filter.allows($0.hand) }.map(\.beat))).sorted()
        cachedGroups = groups
        return groups
    }

    /// ¿Suena esta nota? Las de tu mano siempre; las de la otra, si la app acompaña
    private func audible(_ note: HandNote) -> Bool {
        filter.allows(note.hand) || accompany
    }

    /// En modo espera: la otra mano suena sola entre tu nota y la siguiente
    private func accompanyBetween(_ from: Double, _ to: Double) {
        guard accompany, filter != .both else { return }
        let others = clip.notes.filter { !filter.allows($0.hand) && $0.beat >= from && $0.beat < to }
        for note in others {
            let delay = max(0, (note.beat - from) * 60 / bpm)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                MainActor.assumeIsolated { self.sound(note) }
            }
        }
    }

    /// Teclas que hay que tocar ahora
    var targets: [HandNote] {
        guard waitMode, !waitFinished, waitIndex < groupBeats.count else { return [] }
        let b = groupBeats[waitIndex]
        return clip.notes.filter { $0.beat == b && filter.allows($0.hand) }
    }

    func setWaitMode(_ on: Bool) {
        pause()
        waitMode = on
        waitIndex = 0
        found = []
        mistakes = 0
        waitFinished = false
        nextIndex = 0
        beat = max(0, (groupBeats.first ?? 0) - 0.001)
    }

    /// Una nota tocada (en la pantalla o en el piano de verdad)
    func input(_ midi: Int, fromScreen: Bool) {
        guard waitMode, !waitFinished else {
            if fromScreen { NotePlayer.shared.play(midi, duration: 0.5) }
            return
        }
        let pc = ((midi % 12) + 12) % 12
        let wanted = Set(targets.map { (($0.midi % 12) + 12) % 12 })
        guard wanted.contains(pc) else {
            mistakes += 1
            wrongKey = midi
            if fromScreen { NotePlayer.shared.play(midi, velocity: 50, duration: 0.3) }
            let key = midi
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                MainActor.assumeIsolated { if self.wrongKey == key { self.wrongKey = nil } }
            }
            return
        }
        found.insert(pc)
        guard found == wanted else { return }
        // Grupo completo: se ve la mano tocando y suena
        let group = targets
        if fromScreen { group.forEach(sound) }
        let here = groupBeats[waitIndex]
        let after = waitIndex + 1 < groupBeats.count ? groupBeats[waitIndex + 1] : clip.length
        accompanyBetween(here, after)
        beat = here + 0.001
        found = []
        let next = waitIndex + 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            MainActor.assumeIsolated {
                guard self.waitMode else { return }
                if next >= self.groupBeats.count {
                    self.waitFinished = true
                } else {
                    self.waitIndex = next
                    self.beat = self.groupBeats[next] - 0.001
                }
            }
        }
    }

    private func tick() {
        let now = Date()
        let dt = now.timeIntervalSince(lastTick)
        lastTick = now
        beat += dt * bpm / 60
        while nextIndex < clip.notes.count && clip.notes[nextIndex].beat <= beat {
            let note = clip.notes[nextIndex]
            if audible(note) { sound(note) }
            nextIndex += 1
        }
        if beat >= clip.length + 0.4 {
            if loop {
                restart()
            } else {
                beat = clip.length
                pause()
            }
        }
    }

    private func sound(_ note: HandNote) {
        let mine = filter.allows(note.hand)
        NotePlayer.shared.play(note.midi, velocity: mine ? (note.hand == .left ? 72 : 88) : 55,
                               duration: max(0.15, note.duration * 60 / bpm * 0.95))
    }
}

// MARK: - Dibujo del teclado

/// Medidas del teclado: dónde cae cada tecla
struct KeyLayout {
    let low: Int
    let high: Int
    let width: CGFloat

    init(notes: [Int], width: CGFloat) {
        let lo = (notes.min() ?? 60) - 2
        let hi = (notes.max() ?? 72) + 2
        var l = lo
        while ((l % 12) + 12) % 12 != 0 && ((l % 12) + 12) % 12 != 5 { l -= 1 }   // empezar en do o fa
        var h = hi
        while HandClip.isBlack(h) { h += 1 }
        // Como mínimo una octava y media para que se vea la mano entera
        while h - l < 17 { h += 1; while HandClip.isBlack(h) { h += 1 } }
        low = l
        high = h
        self.width = width
    }

    var whites: [Int] { (low...high).filter { !HandClip.isBlack($0) } }
    var whiteWidth: CGFloat { width / CGFloat(max(1, whites.count)) }

    func x(_ midi: Int) -> CGFloat {
        let m = min(max(midi, low), high)
        let before = (low..<m).filter { !HandClip.isBlack($0) }.count
        if HandClip.isBlack(m) { return CGFloat(before) * whiteWidth }
        return (CGFloat(before) + 0.5) * whiteWidth
    }
}

/// Teclado con las manos encima en un instante concreto
struct HandStage: View {
    let clip: HandClip
    let beat: Double
    var filter: HandFilter = .both
    var height: CGFloat = 230
    /// Modo espera: teclas que tocan ahora (parpadean) y la última equivocada
    var targets: [HandNote] = []
    var wrongKey: Int? = nil
    /// Dibujar las manos (en las piezas completas no hay digitación, solo se ven las teclas)
    var showHands: Bool = true
    var onTap: ((Int) -> Void)? = nil

    private var handArea: CGFloat { height * 0.36 }
    private var keysHeight: CGFloat { height - handArea }

    var body: some View {
        GeometryReader { geo in
            let layout = KeyLayout(notes: clip.notes.map(\.midi), width: geo.size.width)
            let sounding = clip.notes.filter { filter.allows($0.hand) && $0.beat <= beat && beat < $0.beat + $0.duration * 0.92 }
            ZStack(alignment: .topLeading) {
                keyboard(layout, pressed: sounding)
                ForEach([Hand.left, Hand.right], id: \.self) { hand in
                    if showHands, filter.allows(hand), let pose = pose(hand) {
                        handShape(hand, pose: pose, pressed: sounding.filter { $0.hand == hand }, layout: layout)
                            .allowsHitTesting(false)
                            .opacity(targets.isEmpty ? 1 : 0.75)
                    }
                }
            }
        }
        .frame(height: height)
    }

    private func pose(_ hand: Hand) -> HandClip.Pose? {
        let list = clip.poses(for: hand)
        guard let first = list.first else { return nil }
        return list.last(where: { $0.beat <= beat + 0.0001 })?.pose ?? first.pose
    }

    private func color(_ hand: Hand) -> Color { hand == .right ? Theme.purple : Theme.green }

    private func whiteFill(_ midi: Int, note: HandNote?, target: HandNote?) -> Color {
        if wrongKey == midi { return Color.red.opacity(0.5) }
        if let note { return color(note.hand).opacity(0.35) }
        if let target { return color(target.hand).opacity(0.18) }
        return Color.white
    }

    private func blackFill(_ midi: Int, note: HandNote?) -> Color {
        if wrongKey == midi { return Color.red }
        if let note { return color(note.hand) }
        return Color(white: 0.12)
    }

    private func edge(_ target: HandNote?, fallback: Color) -> Color {
        guard let target else { return fallback }
        return color(target.hand)
    }

    // Teclas
    private func keyboard(_ layout: KeyLayout, pressed: [HandNote]) -> some View {
        let w = layout.whiteWidth
        return ZStack(alignment: .topLeading) {
            ForEach(layout.whites, id: \.self) { midi in
                let note = pressed.first { $0.midi == midi }
                let target = targets.first { $0.midi == midi }
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(whiteFill(midi, note: note, target: target))
                    .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(edge(target, fallback: Color.black.opacity(0.25)), lineWidth: target == nil ? 1 : 3))
                    .overlay(alignment: .bottom) {
                        if midi % 12 == 0 {
                            Text(midi == 60 ? "Do central" : "Do")
                                .font(.system(size: 8, weight: .semibold))
                                .foregroundStyle(.black.opacity(0.45))
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .padding(.bottom, 4)
                        }
                    }
                    .frame(width: w - 1, height: keysHeight)
                    .contentShape(Rectangle())
                    .onTapGesture { onTap?(midi) }
                    .offset(x: layout.x(midi) - w / 2, y: handArea)
            }
            ForEach((layout.low...layout.high).filter(HandClip.isBlack), id: \.self) { midi in
                let note = pressed.first { $0.midi == midi }
                let target = targets.first { $0.midi == midi }
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(blackFill(midi, note: note))
                    .overlay(RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .stroke(edge(target, fallback: Color.clear), lineWidth: 3))
                    .frame(width: w * 0.6, height: keysHeight * 0.6)
                    .contentShape(Rectangle())
                    .onTapGesture { onTap?(midi) }
                    .offset(x: layout.x(midi) - w * 0.3, y: handArea)
            }
        }
        .environment(\.colorScheme, .light)
    }

    // La mano: palma y cinco dedos con su número
    private func handShape(_ hand: Hand, pose: HandClip.Pose, pressed: [HandNote], layout: KeyLayout) -> some View {
        let w = layout.whiteWidth
        let fingerWidth = min(26, w * 0.62)
        let xs = pose.map { layout.x($0) }
        let left = (xs.min() ?? 0) - fingerWidth * 0.8
        let right = (xs.max() ?? 0) + fingerWidth * 0.8
        let palmTop = handArea * 0.08
        let palmHeight = handArea * 0.5
        let c = color(hand)
        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(c.opacity(0.22))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(c.opacity(0.5), lineWidth: 1.5))
                .overlay {
                    Text(hand == .right ? "Derecha" : "Izquierda")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(c)
                }
                .frame(width: max(40, right - left), height: palmHeight)
                .offset(x: left, y: palmTop)

            ForEach(0..<5, id: \.self) { i in
                let midi = pose[i]
                let down = pressed.contains { $0.finger == i + 1 }
                let black = HandClip.isBlack(midi)
                // Punta del dedo: sobre la tecla; si toca, baja hasta el fondo de la tecla
                let restTip = handArea + (black ? keysHeight * 0.18 : keysHeight * 0.3)
                let downTip = handArea + (black ? keysHeight * 0.5 : keysHeight * 0.78)
                let thumbShorter: CGFloat = i == 0 ? keysHeight * 0.12 : 0
                let tip = (down ? downTip : restTip) - thumbShorter
                let top = palmTop + palmHeight * 0.6
                ZStack(alignment: .bottom) {
                    Capsule()
                        .fill(down ? c : c.opacity(0.45))
                        .overlay(Capsule().stroke(Color.white.opacity(0.8), lineWidth: 1))
                    Text("\(i + 1)")
                        .font(.system(size: min(14, fingerWidth * 0.55), weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.bottom, 4)
                }
                .frame(width: fingerWidth, height: max(20, tip - top))
                .offset(x: xs[i] - fingerWidth / 2, y: top)
                .shadow(color: down ? c.opacity(0.5) : .clear, radius: 4)
            }
        }
        .animation(.spring(response: 0.22, dampingFraction: 0.8), value: pose)
        .animation(.easeOut(duration: 0.08), value: pressed.map(\.finger))
    }
}

/// Animación completa con controles: reproducir, nota a nota, lento y manos
struct HandGuideView: View {
    let clip: HandClip
    var height: CGFloat = 230
    @State private var player: HandGuidePlayer
    @State private var listening = false

    private let showHands: Bool

    init(clip: HandClip, height: CGFloat = 230, showHands: Bool = true, filter: HandFilter = .both) {
        self.clip = clip
        self.height = height
        self.showHands = showHands
        let player = HandGuidePlayer(clip: clip)
        player.filter = filter
        #if DEBUG
        // En las capturas, enseñar la mano a media animación
        if DemoData.requestedScreen != nil { player.beat = min(clip.length * 0.3, 2.3) }
        #endif
        _player = State(initialValue: player)
    }

    private var currentTip: String? {
        clip.tips.last { $0.beat <= player.beat + 0.001 }?.text
    }

    private var lastPressed: [HandNote] {
        let started = clip.notes.filter { $0.beat <= player.beat + 0.001 && player.filter.allows($0.hand) }
        guard let beat = started.map(\.beat).max() else { return [] }
        return started.filter { $0.beat == beat }
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Label(clip.title, systemImage: "hand.raised.fingers.spread.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.purpleDark)
                    .lineLimit(1)
                Spacer()
                if clip.hands.count > 1 {
                    Menu {
                        Picker("Manos", selection: $player.filter) {
                            ForEach(HandFilter.allCases) { Text($0.rawValue).tag($0) }
                        }
                    } label: {
                        Label(player.filter.rawValue, systemImage: "hands.sparkles")
                            .font(.caption.weight(.semibold))
                    }
                }
            }

            HandStage(clip: clip, beat: player.beat, filter: player.accompany ? .both : player.filter, height: height,
                      targets: player.targets, wrongKey: player.wrongKey, showHands: showHands) { midi in
                player.input(midi, fromScreen: true)
            }

            if player.waitMode {
                waitPanel
            }

            // Qué dedo y qué nota está tocando ahora
            Text(nowPlaying)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .contentTransition(.opacity)

            if let tip = currentTip {
                Label(tip, systemImage: "lightbulb.fill")
                    .font(.footnote)
                    .foregroundStyle(Theme.amberText)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.amberSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .transition(.opacity)
            }

            ProgressView(value: min(player.beat, clip.length), total: max(0.01, clip.length))
                .tint(Theme.purple)

            HStack(spacing: 12) {
                Button { player.restart() } label: {
                    Image(systemName: "backward.end.fill").frame(width: 40, height: 40)
                }
                Button { player.toggle() } label: {
                    Image(systemName: player.playing ? "pause.fill" : "play.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(Theme.purple, in: Circle())
                }
                Button { player.step() } label: {
                    Image(systemName: "forward.frame.fill")
                        .frame(width: 40, height: 40)
                        .background(Theme.card, in: Circle())
                }
                .accessibilityLabel("Nota a nota")
                Button {
                    player.setWaitMode(!player.waitMode)
                    if !player.waitMode { stopListening() }
                } label: {
                    Label("Tócala tú", systemImage: "hand.tap.fill")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .frame(height: 40)
                        .foregroundStyle(player.waitMode ? Color.white : Theme.purple)
                        .background(player.waitMode ? Theme.green : Theme.card, in: Capsule())
                }
                Spacer(minLength: 0)
                Menu {
                    Picker("Velocidad", selection: $player.speed) {
                        Text("Muy lento").tag(0.4)
                        Text("Lento").tag(0.6)
                        Text("Normal").tag(1.0)
                    }
                    Toggle("Repetir", isOn: $player.loop)
                    if clip.hands.count > 1 {
                        Toggle("La app toca la otra mano", isOn: $player.accompany)
                    }
                } label: {
                    Image(systemName: "tortoise.fill").frame(width: 40, height: 40)
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.purple)
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .onDisappear {
            player.pause()
            stopListening()
        }
    }

    /// Panel del modo espera: progreso, fallos y micrófono
    private var waitPanel: some View {
        VStack(spacing: 8) {
            if player.waitFinished {
                Label(player.mistakes == 0 ? "¡Perfecto, sin fallos!" : "¡Hecho! \(player.mistakes) \(player.mistakes == 1 ? "fallo" : "fallos")",
                      systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.green)
                Button("Otra vez") { player.setWaitMode(true) }
                    .font(.subheadline.weight(.semibold))
            } else {
                Text("Toca la tecla marcada: en la pantalla o en tu piano. La app te espera.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                HStack {
                    Text("Nota \(min(player.waitIndex + 1, player.groupBeats.count)) de \(player.groupBeats.count)")
                    Spacer()
                    Text("\(player.mistakes) fallos").foregroundStyle(player.mistakes == 0 ? Color.secondary : Color.red)
                }
                .font(.caption.weight(.semibold))
                Button { listening ? stopListening() : startListening() } label: {
                    Label(listening ? "Te escucho (toca en tu piano)" : "Escuchar mi piano", systemImage: listening ? "waveform" : "mic.fill")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .foregroundStyle(listening ? Color.white : Theme.purple)
                        .background(listening ? Theme.green : Theme.card, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(Theme.greenSoft.opacity(0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func startListening() {
        listening = true
        let p = player
        Task {
            await PitchDetector.shared.start { midi in p.input(midi, fromScreen: false) }
            if !PitchDetector.shared.isListening { listening = false }
        }
    }

    private func stopListening() {
        guard listening else { return }
        PitchDetector.shared.stop()
        listening = false
    }

    private var nowPlaying: String {
        let notes = lastPressed
        guard !notes.isEmpty else { return "Pulsa ▶︎ o «Nota a nota». Los números son los dedos (1 = pulgar)." }
        return notes.sorted { $0.midi < $1.midi }.map {
            showHands
                ? "\($0.hand == .right ? "D" : "I") dedo \($0.finger) → \(ExerciseViewNames.name($0.midi))"
                : "\($0.hand == .right ? "Derecha" : "Izquierda"): \(ExerciseViewNames.name($0.midi))"
        }.joined(separator: " · ")
    }
}

/// Nombres de nota para los textos de las animaciones
enum ExerciseViewNames {
    static func name(_ midi: Int) -> String {
        let names = ["do", "do♯", "re", "mi♭", "mi", "fa", "fa♯", "sol", "la♭", "la", "si♭", "si"]
        return names[((midi % 12) + 12) % 12]
    }
}
