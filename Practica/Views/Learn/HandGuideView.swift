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
    let tracks: [Hand: HandTrack]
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
    /// Que suene el pedal de resonancia, si la pieza lo lleva
    var usesPedal = true {
        didSet { if !usesPedal { NotePlayer.shared.pedal(false) } }
    }

    /// Tocar con la banda: no espera, y tu mano la tocas tú
    private(set) var withBand = false
    var band: Band?
    @ObservationIgnored private var bandIndex = 0
    @ObservationIgnored var onBandFinished: (() -> Void)?

    /// Pulsos que faltan para entrar (0 = ya suena)
    var countLeft: Int {
        guard withBand, beat < -0.001, let band else { return 0 }
        return Int((-beat / band.meter.beat).rounded(.up))
    }

    func playWithBand() {
        guard let band else { return }
        if waitMode { setWaitMode(false) }
        BandPlayer.shared.prepare()
        seek(0)
        beat = -band.countIn - 0.05
        lastSounded = -1
        bandIndex = 0
        withBand = true
        run()
        nextIndex = 0
    }

    // Modo espera: la animación se para en cada nota hasta que la tocas
    private(set) var waitMode = false
    private(set) var waitIndex = 0
    private(set) var found: Set<Int> = []
    @ObservationIgnored private var played: Set<Int> = []
    /// Teclas del acorde que se acaba de completar y que aún están llegando (octavas dobladas)
    @ObservationIgnored private var late: Set<Int> = []
    @ObservationIgnored private var lateUntil = Date.distantPast
    /// Cuándo se completó cada nota en el modo espera, para medir si va seguido
    @ObservationIgnored private(set) var stamps: [(beat: Double, time: TimeInterval)] = []
    @ObservationIgnored private(set) var stampsFromPiano = true
    private(set) var mistakes = 0
    private(set) var wrongKey: Int? = nil
    private(set) var waitFinished = false
    /// Notas falladas: en qué momento de la pieza y qué tecla se tocó (la primera equivocada)
    private(set) var errors: [Double: Int] = [:]

    /// Al acabar el modo espera: fallos y número de notas
    @ObservationIgnored var onWaitFinished: ((Int, Int) -> Void)?
    /// Al llegar al final escuchándola entera
    @ObservationIgnored var onWatched: (() -> Void)?

    @ObservationIgnored private var cachedGroups: [Double]?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastTick = Date()
    @ObservationIgnored private var nextIndex = 0
    /// Tiempo de la última nota que ha sonado
    @ObservationIgnored private var lastSounded = -1.0
    @ObservationIgnored private var stopAt: Double?
    @ObservationIgnored private var demoFactor = 1.0
    @ObservationIgnored private var glideTarget = 0.0
    @ObservationIgnored private var afterGlide: (() -> Void)?

    init(clip: HandClip, tracks: [Hand: HandTrack]) {
        self.clip = clip
        self.tracks = tracks
    }

    init(clip: HandClip) {
        self.clip = clip
        var tracks: [Hand: HandTrack] = [:]
        for hand in clip.hands { tracks[hand] = HandTrack(clip: clip, hand: hand) }
        self.tracks = tracks
    }

    private var bpm: Double { clip.bpm * speed * demoFactor }

    /// Movimientos que hay que aprender, de las manos que se ven
    var moves: [HandMove] {
        [Hand.right, .left].filter { filter.allows($0) }.compactMap { tracks[$0]?.moves }.flatMap { $0 }
            .sorted { $0.beat < $1.beat }
    }

    func toggle() { playing ? pause() : play() }

    func play() {
        if waitMode { setWaitMode(false) }
        if beat >= clip.length - 0.01 { restart() }
        run()
    }

    private func run() {
        timer?.invalidate()
        afterGlide = nil
        nextIndex = clip.notes.firstIndex { $0.beat > lastSounded + 0.0005 } ?? clip.notes.count
        playing = true
        lastTick = Date()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    /// El pie: pisa y suelta donde toca. Con el micrófono puesto no, que se oiría la app a sí misma
    private func movePedal() {
        NotePlayer.shared.pedal(usesPedal && !PitchDetector.shared.isListening && clip.pedalDown(at: beat))
    }

    func pause() {
        if !clip.pedal.isEmpty { NotePlayer.shared.pedal(false) }
        if withBand { BandPlayer.shared.stop() }
        withBand = false
        playing = false
        stopAt = nil
        demoFactor = 1
        afterGlide = nil
        timer?.invalidate()
        timer = nil
    }

    func restart() {
        beat = 0
        lastSounded = -1
        nextIndex = 0
    }

    private func seek(_ target: Double) {
        pause()
        beat = max(0, target)
        lastSounded = beat - 0.001
    }

    /// Va a otro momento y sigue sonando si ya sonaba
    func jump(to target: Double) {
        let resume = playing
        if waitMode { setWaitMode(false) }
        seek(target)
        if resume { run() }
    }

    /// Enseña un movimiento muy despacio: un poco antes y un poco después
    func demo(_ move: HandMove) {
        if waitMode { setWaitMode(false) }
        let before = tracks[move.hand]?.notes.last { $0.beat < move.beat - 0.001 }?.beat ?? move.beat
        seek(max(before, move.beat - 2))
        demoFactor = 0.35 / speed
        stopAt = min(clip.length, move.beat + 0.9)
        run()
    }

    /// Va a la siguiente nota (o acorde): la mano se desplaza y la toca
    func step() {
        if afterGlide != nil {
            finishGlide()
            return
        }
        pause()
        guard let next = clip.notes.first(where: { $0.beat > lastSounded + 0.0005 && filter.allows($0.hand) })?.beat else {
            restart()
            return
        }
        glide(to: next - 0.001) { [weak self] in
            guard let self else { return }
            for note in self.clip.notes where note.beat > self.lastSounded + 0.0005 && note.beat <= next + 0.0001 && self.audible(note) {
                self.sound(note)
            }
            self.lastSounded = next
            self.beat = next + 0.001
        }
    }

    /// Mueve la animación suavemente hasta un momento, sin sonido
    private func glide(to target: Double, then: @escaping () -> Void) {
        timer?.invalidate()
        let from = beat
        let start = Date()
        glideTarget = target
        afterGlide = then
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let u = min(1, Date().timeIntervalSince(start) / 0.35)
                self.beat = from + (target - from) * u
                if u >= 1 { self.finishGlide() }
            }
        }
    }

    private func finishGlide() {
        timer?.invalidate()
        timer = nil
        beat = glideTarget
        let then = afterGlide
        afterGlide = nil
        then?()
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
        if withBand { return !filter.allows(note.hand) }
        return filter.allows(note.hand) || accompany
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
        played = []
        late = []
        stamps = []
        stampsFromPiano = true
        mistakes = 0
        errors = [:]
        waitFinished = false
        restart()
        if on { beat = (groupBeats.first ?? 0) - 0.001 }
    }

    /// Una nota tocada (en la pantalla o en el piano de verdad)
    func input(_ midi: Int, fromScreen: Bool) {
        guard waitMode, !waitFinished else {
            if fromScreen { NotePlayer.shared.play(midi, duration: 0.5) }
            return
        }
        let pc = ((midi % 12) + 12) % 12
        let group = targets
        let wanted = Set(group.map { (($0.midi % 12) + 12) % 12 })
        if !late.isEmpty, Date() < lateUntil, late.contains(midi) || (!wanted.contains(pc) && late.contains { $0 % 12 == pc }) {
            late.remove(midi)
            return
        }
        guard wanted.contains(pc) else {
            mistakes += 1
            if waitIndex < groupBeats.count, errors[groupBeats[waitIndex]] == nil { errors[groupBeats[waitIndex]] = midi }
            wrongKey = midi
            if fromScreen { NotePlayer.shared.play(midi, velocity: 50, duration: 0.3) }
            let key = midi
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                MainActor.assumeIsolated { if self.wrongKey == key { self.wrongKey = nil } }
            }
            return
        }
        // Por micrófono, el acorde anterior sigue resonando: que no cuente como el siguiente
        if !fromScreen, !PitchDetector.shared.isExact, group.count > 1, let last = stamps.last,
           ProcessInfo.processInfo.systemUptime - last.time < 0.45 { return }
        found.insert(pc)
        played.insert(midi)
        // El micrófono solo distingue una nota a la vez: en un acorde basta con oír una de las suyas
        guard found == wanted || !(fromScreen || PitchDetector.shared.isExact) else { return }
        // Grupo completo: se ve la mano tocando, suena, y viaja a la posición siguiente
        let groups = groupBeats
        let here = groups[waitIndex]
        stamps.append((here, ProcessInfo.processInfo.systemUptime))
        if fromScreen { stampsFromPiano = false }
        if fromScreen {
            // Como el pie de verdad: suelta con el acorde nuevo y vuelve a pisar enseguida
            if usesPedal, !clip.pedal.isEmpty, clip.pedalDown(at: here - 0.02) != clip.pedalDown(at: here + 0.01) || !clip.pedalDown(at: here + 0.01) {
                NotePlayer.shared.pedal(false)
            }
            group.forEach(sound)
            if usesPedal, clip.pedalDown(at: here + 0.21) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    MainActor.assumeIsolated { if self.waitMode { NotePlayer.shared.pedal(true) } }
                }
            }
        }
        let next = waitIndex + 1
        accompanyBetween(here, next < groups.count ? groups[next] : clip.length)
        timer?.invalidate()
        afterGlide = nil
        beat = here + 0.001
        found = []
        late = fromScreen || PitchDetector.shared.isExact ? Set(group.map(\.midi)).subtracting(played) : []
        lateUntil = Date().addingTimeInterval(0.3)
        played = []
        guard next < groups.count else {
            waitFinished = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { MainActor.assumeIsolated { NotePlayer.shared.pedal(false) } }
            onWaitFinished?(mistakes, groups.count)
            return
        }
        waitIndex = next
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            MainActor.assumeIsolated {
                guard self.waitMode, self.waitIndex == next, !self.waitFinished else { return }
                self.glide(to: groups[next] - 0.001) {}
            }
        }
    }

    private func tick() {
        let now = Date()
        let dt = now.timeIntervalSince(lastTick)
        lastTick = now
        beat += dt * bpm / 60
        if !clip.pedal.isEmpty { movePedal() }
        if withBand, let band {
            while bandIndex < band.events.count, band.events[bandIndex].beat <= beat {
                let event = band.events[bandIndex]
                BandPlayer.shared.play(event, seconds: event.duration * 60 / bpm)
                bandIndex += 1
            }
        }
        while nextIndex < clip.notes.count && clip.notes[nextIndex].beat <= beat {
            let note = clip.notes[nextIndex]
            if audible(note) { sound(note) }
            lastSounded = note.beat
            nextIndex += 1
        }
        if let stopAt, beat >= stopAt {
            pause()
            return
        }
        if beat >= clip.length + 0.4 {
            let played = withBand
            if loop && !played {
                restart()
            } else {
                beat = clip.length
                pause()
            }
            if played { onBandFinished?() } else { onWatched?() }
        }
    }

    private func sound(_ note: HandNote) {
        let mine = filter.allows(note.hand)
        NotePlayer.shared.play(note.midi, velocity: mine ? (note.hand == .left ? 72 : 88) : 55,
                               duration: max(0.15, note.duration * 60 / bpm * 0.95))
    }
}

/// Animación completa con controles: reproducir, nota a nota, lento, manos y movimientos
struct HandGuideView: View {
    let clip: HandClip
    var onWaitFinished: ((Int, Int) -> Void)?
    var onWatched: (() -> Void)?
    @State private var player: HandGuidePlayer
    @State private var listening = false
    @State private var showFalling = true
    @State private var showAllMoves = false
    @State private var score: ScoreFollow?
    @AppStorage("partituraConManos") private var showScore = true

    init(clip: HandClip, filter: HandFilter = .both,
         onWaitFinished: ((Int, Int) -> Void)? = nil, onWatched: (() -> Void)? = nil) {
        self.clip = clip
        self.onWaitFinished = onWaitFinished
        self.onWatched = onWatched
        let player = HandGuidePlayer(clip: clip)
        player.filter = filter
        #if DEBUG
        // En las capturas, enseñar la mano a media animación
        if DemoData.requestedScreen != nil { player.beat = min(clip.length * 0.3, 2.3) }
        #endif
        _player = State(initialValue: player)
    }

    private var scoreVisible: Bool { score != nil && showScore }

    private var visibleHands: [Hand] {
        [Hand.right, .left].filter { player.filter.allows($0) && player.tracks[$0] != nil }
    }

    /// Las dos manos en un solo teclado si caben; si están muy separadas, un teclado para cada una
    private var stages: [HandFilter] {
        guard player.filter == .both, let r = player.tracks[.right], let l = player.tracks[.left] else { return [player.filter] }
        let width = max(r.maxX, l.maxX) - min(r.minX, l.minX)
        return width > 21 ? [.left, .right] : [.both]
    }

    /// Movimiento que toca hacer ahora
    private var currentMove: HandMove? {
        player.moves.first { $0.beat > player.beat - 0.5 && $0.beat < player.beat + 1.2 }
    }

    private var currentTip: String? {
        clip.tips.last { $0.beat <= player.beat + 0.001 }?.text
    }

    private var lastPressed: [HandNote] {
        let started = clip.notes.filter { $0.beat <= player.beat + 0.0005 && player.filter.allows($0.hand) }
        guard let beat = started.map(\.beat).max() else { return [] }
        return started.filter { $0.beat == beat }
    }

    var body: some View {
        VStack(spacing: 10) {
            header

            if let score, let place = clip.score, showScore {
                ScoreLinesView(score: score, beat: place.start + max(0, player.beat),
                               range: place.start...(place.start + max(0.1, clip.length)), filter: player.filter) { beat in
                    player.jump(to: beat - place.start)
                }
                .frame(height: 190)
            }

            ForEach(stages) { stage in
                HandStage(clip: clip, beat: player.beat, filter: stage, height: stages.count > 1 ? (scoreVisible ? 190 : 265) : (scoreVisible ? 290 : 325),
                          showFalling: showFalling && !(scoreVisible && stages.count > 1), tracks: player.tracks,
                          targets: player.targets, wrongKey: player.wrongKey, showsOther: stages.count > 1) { midi in
                    player.input(midi, fromScreen: true)
                }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if player.waitMode {
                waitPanel
            }

            // Qué dedo y qué nota está tocando ahora
            Text(nowPlaying)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)

            if !clip.tips.isEmpty || !player.moves.isEmpty {
                hint.frame(minHeight: 44, alignment: .top)
            }

            ProgressView(value: max(0, min(player.beat, clip.length)), total: max(0.01, clip.length))
                .tint(Theme.purple)

            controls
            movesList
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .task {
            guard score == nil, let place = clip.score else { return }
            let clip = clip
            score = await Task.detached { () -> ScoreFollow? in
                guard let score = ScoreFollow.load(place.id), score.matches(clip, from: place.start) else { return nil }
                _ = score.pdfURL
                return score
            }.value
        }
        .onAppear {
            player.onWaitFinished = onWaitFinished
            player.onWatched = onWatched
        }
        .onDisappear {
            player.pause()
            stopListening()
        }
    }

    private var header: some View {
        HStack {
            Label(clip.title, systemImage: "hand.raised.fingers.spread.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.purpleDark)
                .lineLimit(1)
            Spacer()
            if clip.hands.count > 1 {
                Menu {
                    Picker(L("Manos"), selection: $player.filter) {
                        ForEach(HandFilter.allCases) { Text(L($0.rawValue)).tag($0) }
                    }
                } label: {
                    Label(L(player.filter.rawValue), systemImage: "hands.sparkles")
                        .font(.caption.weight(.semibold))
                }
            }
        }
    }

    /// Lo que hay que hacer ahora con la mano o, si no hay movimiento, el consejo del momento
    @ViewBuilder
    private var hint: some View {
        if let move = currentMove {
            hintBox(move.text, symbol: move.symbol, ink: move.hand == .right ? Theme.purpleDark : Theme.greenText,
                    fill: move.hand == .right ? Theme.purpleSoft : Theme.greenSoft)
        } else if let tip = currentTip {
            hintBox(tip, symbol: "lightbulb.fill", ink: Theme.amberText, fill: Theme.amberSoft)
        } else {
            Color.clear
        }
    }

    private func hintBox(_ text: String, symbol: String, ink: Color, fill: Color) -> some View {
        Label(text, systemImage: symbol)
            .font(.footnote.weight(.medium))
            .foregroundStyle(ink)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                player.pause()
                player.restart()
            } label: {
                Image(systemName: "backward.end.fill").frame(width: 40, height: 40)
            }
            .accessibilityLabel(L("Volver al principio"))
            Button { player.toggle() } label: {
                Image(systemName: player.playing ? "pause.fill" : "play.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Theme.purple, in: Circle())
            }
            .accessibilityLabel(player.playing ? L("Pausa") : L("Ver la animación"))
            Button { player.step() } label: {
                Image(systemName: "forward.frame.fill").frame(width: 40, height: 40)
            }
            .accessibilityLabel(L("Nota a nota"))
            Button {
                player.setWaitMode(!player.waitMode)
                if !player.waitMode { stopListening() }
            } label: {
                Label(L("Tócala tú"), systemImage: "hand.tap.fill")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .frame(height: 40)
                    .foregroundStyle(player.waitMode ? Color.white : Theme.purple)
                    .background(player.waitMode ? Theme.green : Theme.purpleSoft, in: Capsule())
            }
            Spacer(minLength: 0)
            Menu {
                Picker(L("Velocidad"), selection: $player.speed) {
                    Text(L("Muy lento")).tag(0.4)
                    Text(L("Lento")).tag(0.6)
                    Text(L("Normal")).tag(1.0)
                }
                Toggle(L("Repetir"), isOn: $player.loop)
                Toggle(L("Notas que caen"), isOn: $showFalling)
                if score != nil { Toggle(L("Partitura"), isOn: $showScore) }
                if clip.hands.count > 1 {
                    Toggle(L("La app toca la otra mano"), isOn: $player.accompany)
                }
            } label: {
                Image(systemName: "tortoise.fill").frame(width: 40, height: 40)
            }
            .accessibilityLabel(L("Velocidad y opciones"))
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.purple)
    }

    /// Cómo se coloca cada mano y qué movimientos hace; al tocar uno, se ve a cámara lenta
    private var movesList: some View {
        let moves = player.moves
        let shown = showAllMoves ? moves : Array(moves.prefix(3))
        return VStack(alignment: .leading, spacing: 10) {
            Divider()
            ForEach(visibleHands, id: \.self) { hand in
                HStack(alignment: .top, spacing: 8) {
                    Circle().fill(HandInk.of(hand).base).frame(width: 10, height: 10).padding(.top, 4)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(L("Coloca la {0}", hand == .right ? L("derecha") : L("izquierda"))).font(.footnote.weight(.semibold))
                        Text(player.tracks[hand]?.startText ?? "").font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            if !moves.isEmpty {
                Text(L("Movimientos: toca uno para verlo a cámara lenta"))
                    .font(.footnote.weight(.semibold))
                ForEach(shown) { move in
                    Button { player.demo(move) } label: {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: move.symbol)
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(HandInk.of(move.hand).base)
                                .frame(width: 20)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(move.text).font(.footnote).foregroundStyle(.primary).multilineTextAlignment(.leading)
                                if let bar = clip.barText(at: move.beat) {
                                    Text(bar).font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "play.circle").foregroundStyle(Theme.purple)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                if moves.count > 3 {
                    Button(showAllMoves ? L("Ver menos") : L("Ver los {0} movimientos", moves.count)) { showAllMoves.toggle() }
                        .font(.footnote.weight(.semibold))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Panel del modo espera: progreso, fallos y micrófono
    private var waitPanel: some View {
        VStack(spacing: 8) {
            if player.waitFinished {
                Label(player.mistakes == 0 ? L("¡Perfecto, sin fallos!") : L("¡Hecho! {0} {1}", player.mistakes, player.mistakes == 1 ? L("fallo") : L("fallos")),
                      systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.green)
                Button(L("Otra vez")) { player.setWaitMode(true) }
                    .font(.subheadline.weight(.semibold))
            } else {
                Text(L("Toca la tecla marcada: en la pantalla o en tu piano. La app te espera."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                HStack {
                    Text(L("Nota {0} de {1}", min(player.waitIndex + 1, player.groupBeats.count), player.groupBeats.count))
                    Spacer()
                    Text(L("{0} fallos", player.mistakes)).foregroundStyle(player.mistakes == 0 ? Color.secondary : Color.red)
                }
                .font(.caption.weight(.semibold))
                Button { listening ? stopListening() : startListening() } label: {
                    Label(listening ? L("Te escucho (toca en tu piano)") : L("Escuchar mi piano"), systemImage: PianoEar.symbol(listening))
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
        guard !notes.isEmpty else { return L("Los números son los dedos: 1 es el pulgar y 5 el meñique.") }
        let both = visibleHands.count > 1
        return notes.sorted { $0.midi < $1.midi }.map {
            L("{0}dedo {1} → {2}", both ? ($0.hand == .right ? L("Der. ") : L("Izq. ")) : "", $0.finger, NoteNames.name($0.midi))
        }.joined(separator: " · ")
    }
}
