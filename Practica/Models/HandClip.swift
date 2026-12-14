import Foundation

/// Mano que toca una nota
enum Hand: String, Hashable {
    case right, left
    var name: String { self == .right ? "Mano derecha" : "Mano izquierda" }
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

/// Animación de manos sobre el teclado (posición, digitación y movimiento)
struct HandClip: Hashable {
    let title: String
    let bpm: Double
    let notes: [HandNote]
    var tips: [ClipTip] = []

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
        return copy
    }

    /// Solo la primera nota (o acorde) de cada mano: cómo se colocan al empezar
    func opening(title: String) -> HandClip {
        var first: [HandNote] = []
        for hand in [Hand.right, Hand.left] {
            let mine = notes.filter { $0.hand == hand }
            guard let start = mine.map(\.beat).min() else { continue }
            first += mine.filter { $0.beat == start }
                .map { HandNote(beat: 0, duration: 2, midi: $0.midi, finger: $0.finger, hand: hand) }
        }
        return HandClip(title: title, bpm: bpm, notes: first, tips: [])
    }

    private init(title: String, bpm: Double, notes: [HandNote], tips: [ClipTip]) {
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

    // MARK: Posición de la mano en cada momento

    /// Teclas bajo cada dedo (índice 0 = dedo 1)
    typealias Pose = [Int]

    static func isBlack(_ midi: Int) -> Bool { [1, 3, 6, 8, 10].contains(((midi % 12) + 12) % 12) }

    private static func stepWhite(_ midi: Int, _ dir: Int) -> Int {
        var m = midi + dir
        while isBlack(m) { m += dir }
        return m
    }

    /// Recoloca los dedos que no tocan para que la mano quede natural (en orden y sin huecos raros)
    private static func normalize(_ pose: Pose, anchors: Set<Int>, hand: Hand) -> Pose {
        var p = pose
        let d = hand.direction
        func bad(_ lower: Int, _ upper: Int) -> Bool {
            let gap = d * (upper - lower)
            return gap < 1 || gap > 5
        }
        guard let first = anchors.min() else { return p }
        if first + 1 < 5 {
            for i in (first + 1)..<5 where !anchors.contains(i) && bad(p[i - 1], p[i]) {
                p[i] = stepWhite(p[i - 1], d)
            }
        }
        if first > 0 {
            for i in stride(from: first - 1, through: 0, by: -1) where !anchors.contains(i) && bad(p[i], p[i + 1]) {
                p[i] = stepWhite(p[i + 1], -d)
            }
        }
        return p
    }

    /// Posiciones de una mano, una por cada momento en que toca algo
    func poses(for hand: Hand) -> [(beat: Double, pose: Pose)] {
        let mine = notes.filter { $0.hand == hand }
        guard let first = mine.first else { return [] }
        var pose: Pose = Array(repeating: first.midi, count: 5)
        var out: [(beat: Double, pose: Pose)] = []
        let groups = Dictionary(grouping: mine, by: \.beat).sorted { $0.key < $1.key }
        for (index, group) in groups.enumerated() {
            if index == 0 {
                pose = Array(repeating: group.value[0].midi, count: 5)
            }
            var anchors = Set<Int>()
            for note in group.value {
                pose[note.finger - 1] = note.midi
                anchors.insert(note.finger - 1)
            }
            pose = Self.normalize(pose, anchors: anchors, hand: hand)
            out.append((beat: group.key, pose: pose))
        }
        return out
    }
}
