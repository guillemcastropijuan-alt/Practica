import SwiftUI

/// Un ejercicio para tocar con las manos a la vista: la app espera cada nota y, si tocas en tu piano,
/// mide cuánto tardas entre una y otra para decirte dónde te frenas
struct TravelTrainer: View {
    let clip: HandClip
    let onDone: (Bool) -> Void

    @AppStorage("escucharPiano") private var prefersPiano = false
    @State private var player: HandGuidePlayer
    @State private var listening = false
    @State private var fluency: Fluency?
    @State private var passed: Bool?
    /// Practicando solo el sitio donde se ha frenado
    @State private var isPart = false

    init(clip: HandClip, onDone: @escaping (Bool) -> Void) {
        self.clip = clip
        self.onDone = onDone
        _player = State(initialValue: HandGuidePlayer(clip: clip))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(isPart ? L("Solo ese trozo") : clip.title)
                    .heavy(.title)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(isPart ? L("Tres veces seguidas, lento. Luego vuelves al ejercicio entero.") : clip.tips.first?.text ?? "")
                    .strong(.headline)
                    .foregroundStyle(Theme.grey)
                    .fixedSize(horizontal: false, vertical: true)
                // Al acabar se quita, para que el consejo y los botones quepan sin bajar
                if passed == nil { VStack(spacing: 6) {
                    ForEach(stages) { stage in
                        HandStage(clip: player.clip, beat: player.beat, filter: stage, height: stages.count > 1 ? 180 : 250, showFalling: false,
                                  tracks: player.tracks, targets: player.targets, wrongKey: player.wrongKey, showsOther: stages.count > 1) { midi in
                            player.input(midi, fromScreen: true)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                } }
                if let passed { result(passed) } else {
                    now
                    helpers
                }
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
        }
        .onAppear {
            set(clip)
            if prefersPiano || MIDIKeyboard.shared.isConnected { listen() }
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onKeyboardPlugged { if !listening { listen() } }
        .onDisappear {
            player.pause()
            PitchDetector.shared.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    private var stages: [HandFilter] {
        guard let r = player.tracks[.right], let l = player.tracks[.left] else { return [.both] }
        return max(r.maxX, l.maxX) - min(r.minX, l.minX) > 21 ? [.left, .right] : [.both]
    }

    // MARK: Mientras toca

    private var now: some View {
        let notes = player.targets.sorted { $0.midi < $1.midi }
        return HStack(spacing: 8) {
            Text(player.waitMode ? L("Ahora, {0}", notes.map { NoteNames.name($0.midi) }.joined(separator: " + ")) : L("Así suena"))
                .heavy(.title2)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Spacer(minLength: 0)
            ForEach(Array(notes.enumerated()), id: \.offset) { _, note in
                Text("\(note.finger)")
                    .heavy(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(HandInk.of(note.hand).base, in: Circle())
            }
        }
        .frame(minHeight: 40)
        .accessibilityElement(children: .combine)
    }

    private var helpers: some View {
        HStack(spacing: 10) {
            Button { hear(1) } label: {
                Label(player.playing ? L("Parar") : L("Oír"), systemImage: player.playing ? "stop.fill" : "speaker.wave.2.fill")
            }
            Button { hear(0.5) } label: { Label(L("Lento"), systemImage: "tortoise.fill") }
            Button { listening ? mute() : listen() } label: {
                Label(listening ? L("Te oigo") : L("Piano"), systemImage: PianoEar.symbol(listening))
            }
            .accessibilityLabel(listening ? L("Dejar de escuchar mi piano") : L("Tocar en mi piano"))
        }
        .buttonStyle(KeyButtonStyle(tone: .white, height: 46, radius: 14, edge: 4, font: .callout))
    }

    // MARK: Al acabar

    @ViewBuilder
    private func result(_ ok: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(headline(ok), systemImage: ok && fluency?.bump == nil ? "checkmark.circle.fill" : "arrow.counterclockwise.circle.fill")
                .heavy(.title3)
                .foregroundStyle(ok ? Theme.greenText : Theme.red)
            if let fluency {
                chart(fluency)
                Text(advice(fluency)).strong(.headline).fixedSize(horizontal: false, vertical: true)
            } else {
                Text(L("En la pantalla no se nota si va seguido. Hazlo en tu piano con el botón «Piano» y te digo dónde te frenas."))
                    .strong(.headline)
                    .foregroundStyle(Theme.grey)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 10) {
                if isPart {
                    Button(L("Ejercicio entero")) { set(clip) }
                } else if let bump = fluency?.bump {
                    Button(L("Solo ese trozo")) { set(part(around: bump.beat), isPart: true) }
                }
                Button(L("Repetir")) { set(player.clip, isPart: isPart) }
            }
            .buttonStyle(KeyButtonStyle(tone: .white, height: 48, radius: 14, edge: 4, font: .callout))
        }
    }

    private func headline(_ ok: Bool) -> String {
        if !ok { return L("Las notas aún bailan un poco") }
        guard let fluency else { return L("¡Todas las notas!") }
        return fluency.bump == nil ? L("¡Sin baches!") : L("Notas bien, con un bache")
    }

    private func advice(_ f: Fluency) -> String {
        guard let bump = f.bump else { return L("Ha sonado seguido, a {0} notas por minuto. La próxima vez, un pelín más rápido.", f.perMinute) }
        let notes = player.clip.notes
        let to = notes.first { abs($0.beat - bump.beat) < 0.001 }.map { NoteNames.name($0.midi) } ?? ""
        let from = notes.last { $0.beat < bump.beat - 0.001 }.map { NoteNames.name($0.midi) } ?? ""
        let times = String(format: "%.1f", locale: Language.locale, bump.ratio)
        return bump.isMove
            ? L("Te frenas del {0} al {1}, justo al mover la mano: {2} veces más lento que el resto. Prepáralo antes.", from, to, times)
            : L("Te frenas del {0} al {1}: {2} veces más lento que el resto.", from, to, times)
    }

    /// Una barra por nota: cuanto más alta, más has tardado en llegar a ella
    private func chart(_ f: Fluency) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(f.gaps) { gap in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(gap.ratio >= 1.6 ? Theme.red : gap.isMove ? Theme.gold : Theme.violet)
                        .frame(height: max(6, min(3, gap.ratio) * 24))
                        .frame(maxWidth: 16)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .bottomLeading)
            Text(L("Cada barra es una nota: más alta, más has tardado. En amarillo, los pases."))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.grey)
        }
        .padding(14)
        .keyShape(.white, radius: 20, edge: 5)
        .accessibilityHidden(true)
    }

    // MARK: Lógica

    private func set(_ new: HandClip, isPart: Bool = false) {
        player.pause()
        self.isPart = isPart
        passed = nil
        fluency = nil
        let next = HandGuidePlayer(clip: new)
        next.onWaitFinished = { mistakes, total in finish(mistakes, total) }
        next.onWatched = {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                MainActor.assumeIsolated { if !next.playing && !next.waitMode { next.setWaitMode(true) } }
            }
        }
        player = next
        next.setWaitMode(true)
    }

    private func finish(_ mistakes: Int, _ total: Int) {
        let ok = mistakes <= max(1, total / 10)
        if player.stampsFromPiano { fluency = Fluency(stamps: player.stamps, moves: Set(player.moves.map(\.beat))) }
        UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .warning)
        withAnimation { passed = ok }
        if !isPart { onDone(ok) }
    }

    /// Dos notas antes y una después del bache, tres veces
    private func part(around beat: Double) -> HandClip {
        let beats = Array(Set(clip.notes.map(\.beat))).sorted()
        let i = beats.firstIndex { abs($0 - beat) < 0.001 } ?? 0
        let chosen = beats[max(0, i - 2)...min(beats.count - 1, i + 1)]
        var notes: [HandNote] = []
        for turn in 0..<3 {
            for (k, b) in chosen.enumerated() {
                for n in clip.notes where abs(n.beat - b) < 0.001 {
                    notes.append(HandNote(beat: Double(turn * (chosen.count + 1) + k), duration: k == chosen.count - 1 ? 1.6 : 1,
                                          midi: n.midi, finger: n.finger, hand: n.hand))
                }
            }
        }
        return HandClip(title: clip.title, bpm: clip.bpm, notes: notes, tips: [])
    }

    private func hear(_ speed: Double) {
        if player.playing {
            player.setWaitMode(true)
            return
        }
        player.speed = speed
        player.setWaitMode(false)
        player.play()
    }

    private func listen() {
        listening = true
        Task {
            await PitchDetector.shared.start { midi in player.input(midi, fromScreen: false) }
            listening = PitchDetector.shared.isListening
            if !PitchDetector.shared.isExact { prefersPiano = listening }
        }
    }

    private func mute() {
        PitchDetector.shared.stop()
        listening = false
        prefersPiano = false
    }
}

/// El pase del pulgar visto desde arriba: bien, tarde y con la mano girada
struct ThumbPassCard: View {
    private let clip = TravelLessons.twoOctavesR

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            pose(true, L("Así"), L("Suena el sol y el pulgar ya está debajo, cerca del do. La mano sigue recta."), 2.6, nil)
            pose(false, L("Pulgar tarde"), L("Sigue fuera cuando el 3 va a soltar. Llegará de un tirón y sonará un golpe."), 2.0, nil)
            pose(false, L("Mano girada"), L("Si tuerces la muñeca para llegar, pierdes los otros dedos. El que se mueve es el brazo."), 2.6) { frame in
                // Gira la mano alrededor del dedo que está tocando
                var turned = frame
                let fixed = frame.pose.world(frame.tips[2])
                turned.pose.turn += 0.55
                let moved = turned.pose.world(frame.tips[2])
                turned.pose.x += fixed.x - moved.x
                turned.pose.y += fixed.y - moved.y
                return turned
            }
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func pose(_ good: Bool, _ title: String, _ text: String, _ beat: Double,
                      _ adjust: ((HandTrack.Frame) -> HandTrack.Frame)?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HandStage(clip: clip, beat: beat, height: 185, showFalling: false, adjust: adjust)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .allowsHitTesting(false)
            Label(title, systemImage: good ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.headline)
                .foregroundStyle(good ? Theme.green : Color.red)
            Text(text).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Todas las clases de arpegios y escalas largas, para ir directo sin esperar a que salgan en el camino
struct TravelListView: View {
    @Environment(Store.self) private var store
    @State private var open: FoundationLesson?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text(TravelLessons.section.footer)
                    .strong(.headline)
                    .foregroundStyle(Theme.grey)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(Array(TravelLessons.lessons.enumerated()), id: \.element.id) { i, lesson in
                    Button { open = lesson } label: { row(i + 1, lesson) }
                }
            }
            .buttonStyle(.plain)
            .padding(20)
        }
        .foregroundStyle(Theme.ink)
        .themedBackground()
        .navigationTitle(TravelLessons.section.title)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $open) { FoundationLessonView(lesson: $0).fontDesign(.rounded) }
    }

    private func row(_ number: Int, _ lesson: FoundationLesson) -> some View {
        let done = store.isFoundationDone(lesson.id)
        return HStack(spacing: 14) {
            Group {
                if done { Image(systemName: "checkmark").font(.system(size: 20, weight: .black)) } else { Text("\(number)").heavy(.title3) }
            }
            .foregroundStyle(.white)
            .frame(width: 48, height: 48)
            .background(done ? Theme.green : Theme.violet, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(lesson.title).heavy(.headline)
                Text(lesson.subtitle).strong(.subheadline).foregroundStyle(Theme.grey)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.headline.weight(.black)).foregroundStyle(Theme.lock)
        }
        .padding(12)
        .keyShape(.white, radius: 20)
    }
}
