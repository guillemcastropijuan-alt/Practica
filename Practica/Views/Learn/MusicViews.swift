import AVFoundation
import AudioToolbox
import SwiftUI
import UIKit

/// Toca notas sueltas con el mismo piano de la biblioteca (para teclado y ejercicios)
@MainActor
final class NotePlayer {
    static let shared = NotePlayer()

    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private var ready = false
    /// Notas que siguen sonando solo por el pedal, y la última pulsación de cada tecla
    private var held: Set<UInt8> = []
    private var strikes: [UInt8: Int] = [:]
    private var sounding: Set<UInt8> = []
    private(set) var pedalIsDown = false

    private init() {
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
    }

    private func prepare() {
        AudioSessionConfig.activate()
        if !ready, let url = ScorePlayer.soundURL {
            try? sampler.loadSoundBankInstrument(at: url, program: 0,
                                                 bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                                                 bankLSB: UInt8(kAUSampler_DefaultBankLSB))
            ready = true
        }
        if !engine.isRunning { try? engine.start() }
    }

    func play(_ midi: Int, velocity: UInt8 = 90, duration: Double = 0.8) {
        prepare()
        if PitchDetector.shared.isListening { PitchDetector.shared.pause(for: duration + 0.4) }
        let note = UInt8(max(0, min(127, midi)))
        let strike = (strikes[note] ?? 0) + 1
        strikes[note] = strike
        if sounding.contains(note) { sampler.stopNote(note, onChannel: 0) }
        held.remove(note)
        sounding.insert(note)
        sampler.startNote(note, withVelocity: velocity, onChannel: 0)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            MainActor.assumeIsolated { self?.release(note, strike) }
        }
    }

    /// Un dedo de verdad: la nota dura lo que se aguante la tecla
    func press(_ midi: Int, velocity: UInt8) { play(midi, velocity: velocity, duration: 30) }

    func lift(_ midi: Int) {
        let note = UInt8(max(0, min(127, midi)))
        if let strike = strikes[note] { release(note, strike) }
    }

    /// El dedo suelta la tecla: si el pedal está pisado, la nota sigue
    private func release(_ note: UInt8, _ strike: Int) {
        guard strikes[note] == strike else { return }
        if pedalIsDown {
            held.insert(note)
        } else {
            sampler.stopNote(note, onChannel: 0)
            sounding.remove(note)
        }
    }

    /// Pedal de resonancia: al soltarlo se apaga todo lo que no tenga un dedo encima
    func pedal(_ down: Bool) {
        guard down != pedalIsDown else { return }
        pedalIsDown = down
        guard !down else { return }
        for note in held {
            sampler.stopNote(note, onChannel: 0)
            sounding.remove(note)
        }
        held = []
    }

    /// Toca un trocito de teoría: notas a la vez o seguidas
    func play(_ clip: SoundClip) {
        if clip.together {
            for note in clip.notes { play(note, velocity: clip.velocity, duration: clip.length) }
            return
        }
        var times: [Double] = []
        var t = 0.0
        let size = max(1, clip.chordSize)
        for i in clip.notes.indices {
            let group = i / size
            if i % size == 0 && i > 0 {
                t += clip.durations.map { group - 1 < $0.count ? $0[group - 1] : clip.gap } ?? clip.gap
            }
            times.append(t)
        }
        for (i, note) in clip.notes.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + times[i]) {
                MainActor.assumeIsolated { NotePlayer.shared.play(note, velocity: clip.velocity, duration: clip.length) }
            }
        }
    }

    /// Clic del pulso (nota aguda y corta)
    func click(accent: Bool = false) {
        play(accent ? 96 : 91, velocity: accent ? 110 : 70, duration: 0.08)
    }
}

// MARK: - Fuente musical (Bravura, SIL OFL)

enum MusicFont {
    static let name = "Bravura"
    static let gClef = "\u{E050}"
    static let fClef = "\u{E062}"
    static let noteheadBlack = "\u{E0A4}"
    static let barline = "\u{E030}"

    static func timeSig(_ n: Int) -> String {
        String(UnicodeScalar(0xE080 + UInt32(max(0, min(9, n))))!)
    }

    /// Dibuja un glifo con su línea base en `baseline`
    static func draw(_ glyph: String, size: CGFloat, x: CGFloat, baseline: CGFloat,
                     color: UIColor? = nil, in context: GraphicsContext) {
        // Se resuelve con el modo (claro/oscuro) de la vista, no con el del sistema:
        // así una ficha en blanco lleva las notas en negro aunque el iPhone esté en modo oscuro
        let traits = UITraitCollection(userInterfaceStyle: context.environment.colorScheme == .dark ? .dark : .light)
        let ink = (color ?? .label).resolvedColor(with: traits)
        context.withCGContext { cg in
            UIGraphicsPushContext(cg)
            let font = UIFont(name: name, size: size) ?? .systemFont(ofSize: size)
            let text = NSAttributedString(string: glyph, attributes: [.font: font, .foregroundColor: ink])
            text.draw(at: CGPoint(x: x, y: baseline - font.ascender))
            UIGraphicsPopContext()
        }
    }
}

// MARK: - Pentagrama

struct StaffView: View {
    let clef: Clef
    let notes: [WrittenNote]
    var labels: Bool = false
    /// Color de cada nota (por defecto, el del texto)
    var colors: [Int: Color] = [:]
    var height: CGFloat = 150
    /// Todas las notas en la misma vertical (acorde)
    var stacked = false

    var body: some View {
        Canvas { context, size in
            let s = size.height / 10
            let bottomLine = 6.5 * s
            func y(_ pos: Int) -> CGFloat { bottomLine - CGFloat(pos) * s / 2 }
            let left: CGFloat = 8
            let right = size.width - 8

            for i in 0..<5 {
                var line = Path()
                line.move(to: CGPoint(x: left, y: y(i * 2)))
                line.addLine(to: CGPoint(x: right, y: y(i * 2)))
                context.stroke(line, with: .color(.primary.opacity(0.75)), lineWidth: max(1, s * 0.12))
            }

            let font = 4 * s
            if clef == .treble {
                MusicFont.draw(MusicFont.gClef, size: font, x: left + s * 0.5, baseline: y(2), in: context)
            } else {
                MusicFont.draw(MusicFont.fClef, size: font, x: left + s * 0.5, baseline: y(6), in: context)
            }

            guard !notes.isEmpty else { return }
            let startX = left + s * 4.2
            let available = right - startX - s
            let spacing = notes.count > 1 ? min(s * 3.2, available / CGFloat(notes.count - 1)) : 0
            let firstX = notes.count > 1 ? startX + max(0, (available - spacing * CGFloat(notes.count - 1)) / 2)
                                         : startX + available / 2
            let head = s * 1.18

            for (i, note) in notes.enumerated() {
                let pos = note.staffPosition(clef)
                let x = stacked ? startX + available / 2 : firstX + spacing * CGFloat(i)
                let color = colors[i] ?? .primary

                // Líneas adicionales
                var ledgers: [Int] = []
                if pos <= -2 { ledgers = Array(stride(from: -2, through: pos, by: -2)) }
                if pos >= 10 { ledgers = Array(stride(from: 10, through: pos, by: 2)) }
                for p in ledgers {
                    var l = Path()
                    l.move(to: CGPoint(x: x - head * 0.85, y: y(p)))
                    l.addLine(to: CGPoint(x: x + head * 0.85, y: y(p)))
                    context.stroke(l, with: .color(.primary.opacity(0.75)), lineWidth: max(1, s * 0.12))
                }

                MusicFont.draw(MusicFont.noteheadBlack, size: font, x: x - head / 2, baseline: y(pos),
                               color: colors[i].map { UIColor($0) }, in: context)

                if labels {
                    context.draw(Text(note.name).font(.caption.weight(.bold)).foregroundColor(color),
                                 at: CGPoint(x: x, y: 9.3 * s), anchor: .center)
                }
            }
        }
        .frame(height: height)
        .accessibilityLabel(notes.isEmpty ? L("Pentagrama en {0}", clef.name) :
                            L("Notas en {0}: ", clef.name) + notes.map(\.name).joined(separator: ", "))
    }
}

// MARK: - Teclado

struct PianoKeyboard: View {
    var lowMidi: Int = 60
    var octaves: Int = 1
    var labels: Bool = false
    /// Sin nombres, salvo los do (para orientarse)
    var onlyDo: Bool = false
    /// Teclas que se usan: en blanco. El resto de blancas se apagan (gris oscuro). Vacío = todas normales
    var highlight: Set<Int> = []
    /// Colores de respuesta (verde/rojo) por tecla
    var marks: [Int: Color] = [:]
    var height: CGFloat = 150
    /// Número de dedo sobre cada tecla
    var fingers: [Int: Int] = [:]
    /// No suena al tocar (cuando ya se encarga quien la usa)
    var silent: Bool = false
    var onTap: ((Int) -> Void)? = nil

    private static let whiteOffsets = [0, 2, 4, 5, 7, 9, 11]
    private static let blackOffsets: [(offset: Int, afterWhite: Int)] = [(1, 0), (3, 1), (6, 3), (8, 4), (10, 5)]

    private var whites: [Int] {
        (0..<octaves).flatMap { o in Self.whiteOffsets.map { lowMidi + o * 12 + $0 } } + [lowMidi + octaves * 12]
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width / CGFloat(whites.count)
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) {
                    ForEach(whites, id: \.self) { midi in
                        whiteKey(midi, width: w)
                    }
                }
                ForEach(0..<octaves, id: \.self) { o in
                    ForEach(Self.blackOffsets, id: \.offset) { b in
                        let midi = lowMidi + o * 12 + b.offset
                        blackKey(midi, width: w * 0.6)
                            .offset(x: CGFloat(o * 7 + b.afterWhite + 1) * w - w * 0.3)
                    }
                }
            }
        }
        .frame(height: height)
    }

    private func whiteKey(_ midi: Int, width: CGFloat) -> some View {
        let used = highlight.isEmpty || highlight.contains(midi)
        let mark = marks[midi]
        let fill: Color = mark ?? (used ? Color.white : Color(white: 0.32))
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: 9, bottomTrailingRadius: 9, style: .continuous)
        let named = width >= 18 && (labels || (onlyDo && midi % 12 == 0))
        return ZStack(alignment: .bottom) {
            // El canto de la tecla y, encima, la cara
            shape.fill(fill)
            shape.fill(Color.black.opacity(mark == nil ? 0.17 : 0.28))
            shape.fill(fill).padding(.bottom, 8)
            VStack(spacing: 6) {
                if let f = fingers[midi] {
                    Text("\(f)")
                        .font(.system(.callout, design: .rounded, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(Theme.violet, in: Circle())
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                }
                if named {
                    Text(WrittenNote(step: whiteStep(midi)).name.inSentence)
                        .font(.system(width > 34 ? .subheadline : .caption2, design: .rounded, weight: .heavy))
                        .foregroundStyle(mark != nil || !used ? Color.white : Theme.ebony)
                    // El número de octava, debajo de cada do (el central es el 4)
                    if midi % 12 == 0 {
                        Text("\(midi / 12 - 1)")
                            .font(.system(width > 34 ? .subheadline : .caption2, design: .rounded, weight: .black))
                            .foregroundStyle(mark != nil || !used ? Color.white : midi == 60 ? Theme.felt : Theme.grey)
                            .padding(.top, -6)
                    }
                }
            }
            .padding(.bottom, 16)
        }
        .padding(.horizontal, 1.5)
        .frame(width: width)
        .contentShape(Rectangle())
        .onTapGesture { tap(midi) }
        .accessibilityElement()
        .accessibilityLabel(WrittenNote(step: whiteStep(midi)).name)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { tap(midi) }
    }

    private func blackKey(_ midi: Int, width: CGFloat) -> some View {
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: 6, bottomTrailingRadius: 6, style: .continuous)
        return ZStack(alignment: .bottom) {
            shape.fill(Color.black)
            shape.fill(marks[midi] ?? (highlight.contains(midi) ? Theme.violet : Theme.ebony))
                .padding(.bottom, 7)
                .padding(.horizontal, 1.5)
            if let f = fingers[midi] {
                Text("\(f)")
                    .font(.system(.footnote, design: .rounded, weight: .black))
                    .foregroundStyle(.white)
                    .padding(.bottom, 14)
            }
        }
        .frame(width: width, height: height * 0.6)
        .contentShape(Rectangle())
        .onTapGesture { tap(midi) }
    }

    private func whiteStep(_ midi: Int) -> Int {
        let octave = Int(floor(Double(midi - 60) / 12))
        let pc = ((midi - 60) % 12 + 12) % 12
        let index = Self.whiteOffsets.firstIndex(of: pc) ?? 0
        return octave * 7 + index
    }

    private func tap(_ midi: Int) {
        if !silent { NotePlayer.shared.play(midi) }
        onTap?(midi)
    }
}

// MARK: - Figuras

struct FigureGlyph: View {
    let glyph: String
    var size: CGFloat = 54

    var body: some View {
        Canvas { context, canvasSize in
            MusicFont.draw(glyph, size: size, x: canvasSize.width / 2 - size * 0.18,
                           baseline: canvasSize.height * 0.72, in: context)
        }
        .frame(width: size * 0.9, height: size * 1.25)
    }
}

/// Fila de figuras con su duración debajo
struct FiguresRow: View {
    var rests = false

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(NoteFigure.allCases, id: \.self) { f in
                VStack(spacing: 4) {
                    FigureGlyph(glyph: rests ? f.restGlyph : f.glyph, size: 46)
                    Text(f.name).font(.caption.weight(.semibold))
                    Text(f.beatsText).font(.caption2).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

struct TimeSignaturesRow: View {
    var body: some View {
        HStack(spacing: 30) {
            ForEach([(4, "1 · 2 · 3 · 4"), (3, "1 · 2 · 3")], id: \.0) { item in
                VStack(spacing: 6) {
                    Canvas { context, size in
                        let s: CGFloat = 12
                        let bottom: CGFloat = size.height - 14
                        for i in 0..<5 {
                            var l = Path()
                            l.move(to: CGPoint(x: 0, y: bottom - CGFloat(i) * s))
                            l.addLine(to: CGPoint(x: size.width, y: bottom - CGFloat(i) * s))
                            context.stroke(l, with: .color(.primary.opacity(0.6)), lineWidth: 1)
                        }
                        MusicFont.draw(MusicFont.timeSig(item.0), size: 4 * s, x: size.width / 2 - s * 0.8,
                                       baseline: bottom - 3 * s, in: context)
                        MusicFont.draw(MusicFont.timeSig(4), size: 4 * s, x: size.width / 2 - s * 0.8,
                                       baseline: bottom - 1 * s, in: context)
                    }
                    .frame(width: 70, height: 76)
                    Text(item.1).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.purple)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}
