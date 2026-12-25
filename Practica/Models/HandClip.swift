import Foundation

/// Mano que toca una nota
enum Hand: String, Hashable {
    case right, left
    var name: String { self == .right ? L("Mano derecha") : L("Mano izquierda") }
    /// +1: en la derecha el dedo 1 (pulgar) es el más grave; en la izquierda, el más agudo
    var direction: Int { self == .right ? 1 : -1 }
}

/// Una nota de una animación de manos: cuándo, cuánto, qué tecla y con qué dedo
struct HandNote: Hashable {
    let beat: Double
    let duration: Double
    let midi: Int
    let finger: Int
    let hand: Hand
}

/// Un consejo que aparece en un momento de la animación
struct ClipTip: Hashable {
    let beat: Double
    let text: String
}

/// De qué compases de la pieza sale una animación
struct ClipBars: Hashable {
    let first: Int          // número del primer compás
    let beats: Double       // negras por compás
    let pickup: Double      // negras de anacrusa al empezar
}

/// Un rato con el pedal de resonancia pisado (en negras)
struct PedalSpan: Hashable {
    let down: Double
    let up: Double
}

extension HandNote {
    /// Para recordar un dedo cambiado
    var key: String { "\(Int((beat * 1000).rounded()))-\(midi)" }
}

/// Animación de manos sobre el teclado (posición, digitación y movimiento)
struct HandClip: Hashable {
    let title: String
    let bpm: Double
    let notes: [HandNote]
    var tips: [ClipTip] = []
    var bars: ClipBars? = nil
    /// Partitura que acompaña a la animación, si la hay
    var score: ClipScore? = nil
    /// Cuándo se pisa y se suelta el pedal derecho, en orden
    var pedal: [PedalSpan] = []

    /// Construye la animación a partir de una o dos líneas de texto.
    /// Formato de cada nota: `nombre:duración:dedo`, por ejemplo `mi5:1:3`.
    /// Acordes: `do4+mi4+sol4:2:1+3+5`. Silencio: `-:1`. Duración en tiempos (negra = 1).
    init(_ title: String, bpm: Double = 80, right: String = "", left: String = "", tips: [ClipTip] = []) {
        self.title = title
        self.bpm = bpm
        self.notes = (HandClip.parse(right, hand: .right) + HandClip.parse(left, hand: .left))
            .sorted { ($0.beat, $0.midi) < ($1.beat, $1.midi) }
        self.tips = tips
    }

    var length: Double { notes.map { $0.beat + $0.duration }.max() ?? 0 }
    var hands: Set<Hand> { Set(notes.map(\.hand)) }

    /// Solo los primeros tiempos (para «manos juntas» de un fragmento)
    func prefix(beats: Double, title: String? = nil) -> HandClip {
        var copy = self
        copy = HandClip(title: title ?? self.title, bpm: bpm, notes: notes.filter { $0.beat < beats },
                        tips: tips.filter { $0.beat < beats })
        copy.score = score
        copy.pedal = pedal.filter { $0.down < beats }.map { PedalSpan(down: $0.down, up: min($0.up, beats)) }
        return copy
    }

    /// ¿Está pisado el pedal? Al cambiar de acorde se suelta con la nota nueva y se vuelve a pisar un poco después
    func pedalDown(at beat: Double) -> Bool {
        guard let i = pedal.lastIndex(where: { $0.down <= beat }), beat < pedal[i].up else { return false }
        guard i > 0, pedal[i].down - pedal[i - 1].up < 0.06 else { return true }
        return beat >= pedal[i].down + min(0.2, (pedal[i].up - pedal[i].down) * 0.3)
    }

    /// Un trozo, contado desde cero
    func slice(from start: Double, to end: Double, title: String) -> HandClip {
        let inside = notes.filter { $0.beat >= start - 0.001 && $0.beat < end - 0.001 }.map {
            HandNote(beat: $0.beat - start, duration: min($0.duration, end - $0.beat), midi: $0.midi, finger: $0.finger, hand: $0.hand)
        }
        var copy = HandClip(title: title, bpm: bpm, notes: inside, tips: [])
        copy.score = score.map { ClipScore(id: $0.id, start: $0.start + start) }
        copy.pedal = pedal.filter { $0.up > start + 0.05 && $0.down < end - 0.05 }.map {
            PedalSpan(down: max(0, $0.down - start), up: min($0.up, end) - start)
        }
        return copy
    }

    /// La misma, con los dedos que ha cambiado él
    func refingered(_ map: [String: Int]) -> HandClip {
        guard !map.isEmpty else { return self }
        var copy = HandClip(title: title, bpm: bpm, notes: notes.map { n in
            guard let finger = map[n.key], (1...5).contains(finger) else { return n }
            return HandNote(beat: n.beat, duration: n.duration, midi: n.midi, finger: finger, hand: n.hand)
        }, tips: tips)
        copy.bars = bars
        copy.score = score
        copy.pedal = pedal
        return copy
    }

    init(title: String, bpm: Double, notes: [HandNote], tips: [ClipTip]) {
        self.title = title
        self.bpm = bpm
        self.notes = notes
        self.tips = tips
    }

    // MARK: Lectura del texto

    static func parse(_ text: String, hand: Hand) -> [HandNote] {
        var beat = 0.0
        var out: [HandNote] = []
        for token in text.split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "|" }) {
            let parts = token.split(separator: ":").map(String.init)
            guard parts.count >= 2, let dur = Double(parts[1]) else { continue }
            if parts[0] != "-" {
                let names = parts[0].split(separator: "+").map(String.init)
                let fingers = parts.count > 2 ? parts[2].split(separator: "+").compactMap { Int($0) } : []
                for (i, name) in names.enumerated() {
                    guard let midi = midi(name) else { continue }
                    let finger = i < fingers.count ? fingers[i] : (fingers.last ?? 1)
                    out.append(HandNote(beat: beat, duration: dur, midi: midi, finger: max(1, min(5, finger)), hand: hand))
                }
            }
            beat += dur
        }
        return out
    }

    /// «do4» = 60 (do central), «fa#4» = 66, «sib3» = 58
    static func midi(_ name: String) -> Int? {
        let n = name.lowercased()
        let bases: [(String, Int)] = [("sol", 7), ("do", 0), ("re", 2), ("mi", 4), ("fa", 5), ("la", 9), ("si", 11)]
        guard let (base, pc) = bases.first(where: { n.hasPrefix($0.0) }) else { return nil }
        var rest = n.dropFirst(base.count)
        var alter = 0
        if rest.first == "#" { alter = 1; rest = rest.dropFirst() }
        else if rest.first == "b" { alter = -1; rest = rest.dropFirst() }
        guard let octave = Int(rest) else { return nil }
        return (octave + 1) * 12 + pc + alter
    }

    static func isBlack(_ midi: Int) -> Bool { [1, 3, 6, 8, 10].contains(((midi % 12) + 12) % 12) }

    /// «Compás 3» para un momento de la animación (si se sabe de qué compás sale)
    func barText(at beat: Double) -> String? {
        guard let bars else { return nil }
        let inside = beat - bars.pickup
        if inside < -0.001 { return L("Anacrusa") }
        return L("Compás {0}", bars.first + Int((inside + 0.001) / bars.beats))
    }
}
