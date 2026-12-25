import QuartzCore
import SwiftUI

/// La app toca unos acordes y tú pones el pie: pisar, soltar justo al cambiar y volver a pisar
struct PedalTrainer: View {
    let drill: PedalDrill
    let onResult: (Bool) -> Void

    private enum Mode { case idle, example, playing, done }
    private enum Mark { case good, late, early, missing }

    @State private var mode: Mode = .idle
    @State private var beat = -2.0
    @State private var began: CFTimeInterval = 0
    @State private var pressed = false
    @State private var nextNote = 0
    @State private var timer: Timer?
    /// Cuándo ha bajado y subido el pie, en pulsos
    @State private var moves: [(beat: Double, down: Bool)] = []
    @State private var marks: [Mark] = []

    private var perBeat: Double { 60 / drill.bpm }
    private var starts: [Double] {
        var t = 0.0
        return drill.chords.map { c in defer { t += c.beats }; return t }
    }
    private var end: Double { drill.chords.map(\.beats).reduce(0, +) }
    private var spans: [PedalSpan] { zip(starts, drill.chords).map { PedalSpan(down: $0, up: $0 + $1.beats) } }
    private var sounds: [(beat: Double, midi: Int, length: Double)] {
        zip(starts, drill.chords).flatMap { start, chord -> [(beat: Double, midi: Int, length: Double)] in
            guard chord.broken else { return chord.midis.map { (beat: start, midi: $0, length: 0.7) } }
            let step = chord.beats / Double(max(1, chord.midis.count))
            return chord.midis.enumerated().map { (beat: start + Double($0) * step, midi: $1, length: step * 0.9) }
        }
    }
    private var busy: Bool { mode == .example || mode == .playing }

    private var message: String {
        switch mode {
        case .idle: return L("Mantén pulsada la tecla grande: es tu pedal")
        case .example: return L("Mira cuándo sube y baja")
        case .playing: return beat < 0 ? L("Prepárate…") : L("Suelta justo con cada acorde nuevo y vuelve a pisar")
        case .done:
            if marks.allSatisfy({ $0 == .good }) { return L("¡Limpio como el cristal!") }
            if marks.contains(.late) { return L("Has soltado tarde: se han mezclado dos acordes") }
            if marks.contains(.missing) { return L("Te ha faltado volver a pisar después del cambio") }
            return L("Has soltado pronto: se ha quedado un hueco")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text(L("Pon el pedal")).heavy(.title).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { run(example: true) } label: { Label(L("Verlo"), systemImage: "eye.fill") }
                    .strong(.headline)
                    .foregroundStyle(Theme.purple)
                    .frame(minHeight: 44)
                    .disabled(busy)
            }
            HStack(spacing: 8) {
                ForEach(Array(drill.chords.enumerated()), id: \.offset) { i, chord in
                    let current = busy && beat >= starts[i] && beat < starts[i] + chord.beats
                    VStack(spacing: 5) {
                        Text(chord.name)
                            .heavy(.title3)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .foregroundStyle(current ? Theme.ebony : Theme.ink)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .keyShape(current ? .yellow : .white, radius: 12, flatTop: true)
                        Image(systemName: i < marks.count ? symbol(marks[i]) : "circle")
                            .font(.footnote.weight(.black))
                            .foregroundStyle(i < marks.count ? (marks[i] == .good ? Theme.leaf : Theme.felt) : Color.clear)
                    }
                }
            }
            PedalStrip(spans: spans, beat: beat, down: pressed, height: 44)
                .padding(10)
                .background(Theme.ebony, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            Text(message)
                .strong(.headline)
                .foregroundStyle(Theme.greenText)
                .fixedSize(horizontal: false, vertical: true)
            pad
        }
        .onAppear {
            // Con un teclado conectado vale el pedal de verdad
            MIDIKeyboard.shared.onPedal = { down in
                if mode == .playing { foot(down) } else if down, !busy { run(example: false) }
            }
        }
        .onDisappear {
            MIDIKeyboard.shared.onPedal = nil
            stop()
        }
    }

    private func symbol(_ mark: Mark) -> String {
        switch mark {
        case .good: return "checkmark"
        case .late: return "arrow.right"
        case .early: return "arrow.left"
        case .missing: return "xmark"
        }
    }

    private var padTitle: String {
        switch mode {
        case .idle: return L("Empezar")
        case .example: return L("Mira…")
        case .playing: return L("Pedal")
        case .done: return L("Otra vez")
        }
    }

    private var pad: some View {
        VStack(spacing: 8) {
            Image(systemName: "shoe.fill").font(.system(size: 34, weight: .black))
            Text(padTitle).heavy(.largeTitle)
        }
        .foregroundStyle(Theme.ebony)
        .frame(maxWidth: .infinity, minHeight: 120, maxHeight: .infinity)
        .keyShape(.yellow, radius: 30, edge: 10, pressed: pressed)
        .opacity(mode == .example ? 0.7 : 1)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in
                guard mode == .playing, !pressed else { return }
                foot(true)
            }
            .onEnded { _ in
                if mode == .playing { foot(false) } else if !busy { run(example: false) }
            })
        .accessibilityElement()
        .accessibilityLabel(padTitle)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { if !busy { run(example: false) } }
    }

    private func foot(_ down: Bool) {
        guard down != pressed else { return }
        pressed = down
        NotePlayer.shared.pedal(down)
        moves.append((beat, down))
        if down { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    }

    private func run(example: Bool) {
        stop()
        mode = example ? .example : .playing
        marks = []
        moves = []
        nextNote = 0
        beat = -2
        began = CACurrentMediaTime() + 2 * perBeat
        NotePlayer.shared.click(accent: true)
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60, repeats: true) { _ in
            MainActor.assumeIsolated { tick() }
        }
    }

    private func tick() {
        let before = beat
        beat = (CACurrentMediaTime() - began) / perBeat
        if before < -1, beat >= -1 { NotePlayer.shared.click() }
        if mode == .example {
            // El pie de la app: suelta con el acorde y pisa un poco después
            foot(spans.contains { beat >= $0.down + 0.25 && beat < $0.up })
        }
        while nextNote < sounds.count, beat >= sounds[nextNote].beat {
            NotePlayer.shared.play(sounds[nextNote].midi, velocity: 80, duration: perBeat * sounds[nextNote].length)
            nextNote += 1
        }
        if beat >= end + 0.3 { finish() }
    }

    private func finish() {
        let example = mode == .example
        if !example { marks = judge() }
        stop()
        mode = example ? .idle : .done
        beat = -2
        guard !example else { return }
        let good = marks.filter { $0 == .good }.count
        let ok = Double(good) >= Double(marks.count) * 0.75
        UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .warning)
        onResult(ok)
    }

    /// Un acorde está bien si el anterior se apaga al llegar él (ni antes ni después) y el pie vuelve a bajar
    private func judge() -> [Mark] {
        func isDown(_ b: Double) -> Bool { moves.last { $0.beat <= b }?.down ?? false }
        let slack = 0.3 / perBeat       // tres décimas, sea cual sea el tempo
        return starts.indices.map { i in
            let t = starts[i]
            let pressedLater = isDown(t + drill.chords[i].beats * 0.75)
            guard i > 0 else { return pressedLater ? .good : .missing }
            if !isDown(t - slack * 0.75) { return .early }
            guard moves.contains(where: { !$0.down && $0.beat >= t - slack * 0.75 && $0.beat <= t + slack }) else { return .late }
            return pressedLater ? .good : .missing
        }
    }

    private func stop() {
        timer?.invalidate()
        timer = nil
        pressed = false
        NotePlayer.shared.pedal(false)
    }
}
