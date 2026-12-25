import Foundation

/// Una tonalidad para componer
struct MusicKey: Hashable, Codable, Identifiable {
    let tonic: Int      // clase de nota: 0 = do … 11 = si
    let minor: Bool
    var id: String { "\(tonic)\(minor ? "m" : "")" }

    static let all: [MusicKey] = [
        MusicKey(tonic: 0, minor: false), MusicKey(tonic: 7, minor: false), MusicKey(tonic: 5, minor: false),
        MusicKey(tonic: 2, minor: false), MusicKey(tonic: 9, minor: true), MusicKey(tonic: 4, minor: true),
        MusicKey(tonic: 2, minor: true),
    ]

    static let noteNames = [L("Do"), L("Do♯"), L("Re"), L("Mi♭"), L("Mi"), L("Fa"), L("Fa♯"), L("Sol"), L("La♭"), L("La"), L("Si♭"), L("Si")]

    var name: String { "\(Self.noteNames[tonic]) \(minor ? L("menor") : L("mayor"))" }

    /// Escala (clases de nota). En menor se usa la armónica para que el V sea mayor
    var scale: [Int] {
        let steps = minor ? [0, 2, 3, 5, 7, 8, 11] : [0, 2, 4, 5, 7, 9, 11]
        return steps.map { (tonic + $0) % 12 }
    }

    /// Notas (MIDI) de la escala entre dos alturas, para el teclado
    func scaleMidis(from low: Int, to high: Int) -> [Int] {
        (low...high).filter { scale.contains((($0 % 12) + 12) % 12) }
    }

    /// Acorde de un grado (0 = I … 6 = VII): clases de nota de la tríada
    func triad(_ degree: Int) -> [Int] {
        let s = scale
        return [s[degree % 7], s[(degree + 2) % 7], s[(degree + 4) % 7]]
    }

    enum Quality { case major, minor, diminished, augmented }

    func quality(_ degree: Int) -> Quality {
        let t = triad(degree)
        let third = (t[1] - t[0] + 12) % 12
        let fifth = (t[2] - t[0] + 12) % 12
        switch (third, fifth) {
        case (4, 7): return .major
        case (3, 7): return .minor
        case (3, 6): return .diminished
        default: return .augmented
        }
    }

    /// I, ii, iii, IV, V, vi, vii°
    func roman(_ degree: Int) -> String {
        let numerals = ["I", "II", "III", "IV", "V", "VI", "VII"]
        let base = numerals[degree % 7]
        switch quality(degree) {
        case .major: return base
        case .minor: return base.lowercased()
        case .diminished: return base.lowercased() + "°"
        case .augmented: return base + "+"
        }
    }

    /// «Re m», «Sol», «Si dim»
    func chordName(_ degree: Int) -> String {
        let root = Self.noteNames[triad(degree)[0]]
        switch quality(degree) {
        case .major: return root
        case .minor: return root + " m"
        case .diminished: return root + L(" dim")
        case .augmented: return root + L(" aum")
        }
    }

    /// Acorde en posición cerrada alrededor del do central (para la mano izquierda)
    func chordMidis(_ degree: Int, around center: Int = 52) -> [Int] {
        let t = triad(degree)
        var root = center - 12 + t[0]
        while root < center - 7 { root += 12 }
        while root > center + 4 { root -= 12 }
        let third = root + (t[1] - t[0] + 12) % 12
        let fifth = root + (t[2] - t[0] + 12) % 12
        return [root, third, fifth]
    }
}

/// Una nota de la melodía (midi nil = silencio)
struct MelodyNote: Hashable, Codable, Identifiable {
    var id = UUID()
    var midi: Int?
    var beats: Double
}

/// Cómo acompaña la mano izquierda
enum AccompanimentPattern: String, Codable, CaseIterable, Identifiable {
    case block, bassChord, alberti, arpeggio
    var id: String { rawValue }
    var title: String {
        switch self {
        case .block: return L("Acorde largo")
        case .bassChord: return L("Bajo y acorde")
        case .alberti: return L("Bajo Alberti")
        case .arpeggio: return L("Arpegio")
        }
    }
}

/// Una composición del alumno
struct Composition: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String = L("Mi composición")
    var key: MusicKey = MusicKey(tonic: 0, minor: false)
    var beatsPerBar: Int = 4
    var bpm: Int = 80
    /// Un grado (0-6) por compás
    var chords: [Int] = [0, 4, 5, 3]
    var melody: [MelodyNote] = []
    var pattern: AccompanimentPattern = .bassChord
    var notes: String = ""
    var created = Date()
    var updated = Date()

    init() {}

    var melodyBeats: Double { melody.reduce(0) { $0 + $1.beats } }
    var bars: Int { max(chords.count, Int(ceil(melodyBeats / Double(beatsPerBar)))) }
    var totalBeats: Double { Double(bars * beatsPerBar) }

    func chord(atBar bar: Int) -> Int { chords.isEmpty ? 0 : chords[bar % chords.count] }

    /// Todos los sonidos (melodía y acompañamiento) con su tiempo de inicio
    func events() -> [(beat: Double, midi: Int, beats: Double, velocity: UInt8)] {
        var out: [(Double, Int, Double, UInt8)] = []
        var t = 0.0
        for note in melody {
            if let m = note.midi { out.append((t, m, note.beats, 90)) }
            t += note.beats
        }
        let b = Double(beatsPerBar)
        for bar in 0..<bars {
            let start = Double(bar) * b
            let c = key.chordMidis(chord(atBar: bar))
            let bass = c[0] - 12
            switch pattern {
            case .block:
                for m in [bass] + c { out.append((start, m, b * 0.95, 60)) }
            case .bassChord:
                out.append((start, bass, 1, 66))
                for beat in 1..<beatsPerBar {
                    for m in c { out.append((start + Double(beat), m, 0.9, 52)) }
                }
            case .alberti:
                let order = [bass, c[2], c[1], c[2]]
                for i in 0..<(beatsPerBar * 2) {
                    out.append((start + Double(i) * 0.5, order[i % 4], 0.45, 56))
                }
            case .arpeggio:
                let order = [bass, c[0], c[1], c[2], c[0] + 12, c[2], c[1], c[0]]
                for i in 0..<(beatsPerBar * 2) {
                    out.append((start + Double(i) * 0.5, order[i % order.count], 0.8, 54))
                }
            }
        }
        return out.map { (beat: $0.0, midi: $0.1, beats: $0.2, velocity: $0.3) }.sorted { $0.beat < $1.beat }
    }

    /// Resumen en texto (para la IA y para compartir)
    var summary: String {
        let prog = (0..<bars).map { key.chordName(chord(atBar: $0)) }.joined(separator: " | ")
        let mel = melody.map { n -> String in
            let dur: String
            switch n.beats {
            case 0.5: dur = L("corchea")
            case 1: dur = L("negra")
            case 1.5: dur = L("negra con puntillo")
            case 2: dur = L("blanca")
            case 3: dur = L("blanca con puntillo")
            case 4: dur = L("redonda")
            default: dur = L("{0} tiempos", n.beats)
            }
            guard let m = n.midi else { return L("silencio de {0}", dur) }
            return "\(MusicKey.noteNames[((m % 12) + 12) % 12])\(m / 12 - 1) (\(dur))"
        }.joined(separator: ", ")
        return L("Tonalidad: {0}. Compás: {1}/4. Tempo: {2} BPM. Acordes por compás: {3}. Melodía: {4}.", key.name, beatsPerBar, bpm, prog, mel.isEmpty ? L("todavía vacía") : mel)
    }
}

// MARK: - Análisis (funciona siempre, sin IA)

struct CompositionTip: Identifiable, Hashable {
    enum Kind { case good, improve, idea }
    let id = UUID()
    let kind: Kind
    let text: String
}

enum CompositionCoach {
    static func analyze(_ c: Composition) -> [CompositionTip] {
        var tips: [CompositionTip] = []
        let notes = c.melody.compactMap(\.midi)
        let tonicName = MusicKey.noteNames[c.key.tonic]
        let pc: (Int) -> Int = { (($0 % 12) + 12) % 12 }

        // Acordes
        let degrees = (0..<c.bars).map { c.chord(atBar: $0) }
        if Set(degrees).count == 1 {
            tips.append(.init(kind: .improve, text: L("Todos los compases tienen el mismo acorde. Prueba a cambiar: I – V – vi – IV es una progresión que funciona casi siempre.")))
        }
        if let last = degrees.last {
            if last == 0 {
                if degrees.count >= 2 && degrees[degrees.count - 2] == 4 {
                    tips.append(.init(kind: .good, text: L("Terminas con V → I (cadencia perfecta): suena a final de verdad.")))
                } else {
                    tips.append(.init(kind: .good, text: L("Terminas en el acorde de {0}: la pieza suena cerrada. Si pones el V justo antes, el final será aún más rotundo.", tonicName)))
                }
            } else if last == 4 {
                tips.append(.init(kind: .idea, text: L("Acabas en el V: suena a pregunta, como un final abierto. Perfecto si luego viene otra frase; para terminar, añade un compás con el I.")))
            } else {
                tips.append(.init(kind: .improve, text: L("El último acorde no es el de {0}. Para que suene a final, termina con V → I.", tonicName)))
            }
        }
        if !degrees.contains(4) && degrees.count >= 4 {
            tips.append(.init(kind: .idea, text: L("No usas el acorde V ({0}). Es el que crea tensión y empuja a volver a casa: pruébalo antes del final.", c.key.chordName(4))))
        }

        // Melodía
        guard !notes.isEmpty else {
            tips.append(.init(kind: .idea, text: L("Empieza por un motivo corto: 3 o 4 notas con un ritmo que te guste. Luego repítelo y cámbialo un poco.")))
            return tips
        }
        if let lastNote = notes.last {
            if pc(lastNote) == c.key.tonic {
                tips.append(.init(kind: .good, text: L("La melodía acaba en {0}, la tónica: da sensación de reposo.", tonicName)))
            } else {
                tips.append(.init(kind: .improve, text: L("La melodía no termina en {0}. Si quieres que suene a final, acaba en esa nota (sobre el acorde I).", tonicName)))
            }
        }
        // Notas del acorde en el primer tiempo de cada compás
        var t = 0.0, onBeat = 0, inChord = 0
        for n in c.melody {
            if let m = n.midi, t.truncatingRemainder(dividingBy: Double(c.beatsPerBar)) == 0 {
                onBeat += 1
                let bar = Int(t) / c.beatsPerBar
                if c.key.triad(c.chord(atBar: bar)).contains(pc(m)) { inChord += 1 }
            }
            t += n.beats
        }
        if onBeat >= 2 {
            if Double(inChord) / Double(onBeat) >= 0.7 {
                tips.append(.init(kind: .good, text: L("En los tiempos fuertes usas notas del acorde: melodía y armonía encajan.")))
            } else {
                tips.append(.init(kind: .improve, text: L("En varios primeros tiempos la nota no es del acorde y puede chocar. Truco: en el tiempo 1 pon una nota del acorde y entre medias, notas de paso.")))
            }
        }
        // Saltos y ámbito
        let leaps = zip(notes, notes.dropFirst()).map { abs($1 - $0) }
        let big = leaps.filter { $0 > 7 }.count
        if big > max(1, notes.count / 5) {
            tips.append(.init(kind: .improve, text: L("Hay muchos saltos grandes. Las melodías fáciles de cantar van sobre todo por grados conjuntos; después de un salto, vuelve por pasos en dirección contraria.")))
        } else if leaps.allSatisfy({ $0 <= 2 }) && notes.count >= 6 {
            tips.append(.init(kind: .idea, text: L("Todo va por pasos. Un salto (de 3ª, 4ª o 5ª) en el punto culminante le dará más interés.")))
        }
        if let lo = notes.min(), let hi = notes.max() {
            if hi - lo > 16 {
                tips.append(.init(kind: .improve, text: L("La melodía abarca más de una octava y media: cuesta cantarla. Intenta mantenerla en una octava.")))
            } else if hi - lo < 5 && notes.count >= 6 {
                tips.append(.init(kind: .idea, text: L("La melodía se mueve en muy pocas notas. Dale un punto más agudo (el clímax), mejor hacia el final de la frase.")))
            }
        }
        // Ritmo
        let durations = Set(c.melody.map(\.beats))
        if durations.count == 1 && c.melody.count >= 6 {
            tips.append(.init(kind: .improve, text: L("Todas las notas duran lo mismo. Mezcla negras con corcheas y una nota larga al final de cada frase: sonará mucho más viva.")))
        } else if durations.count >= 3 {
            tips.append(.init(kind: .good, text: L("Buen contraste de ritmos.")))
        }
        // Repetición del motivo
        if c.melody.count >= 8 {
            let first = c.melody.prefix(4).map(\.beats)
            let reused = stride(from: 4, to: c.melody.count - 3, by: 1).contains { i in
                Array(c.melody[i..<(i + 4)].map(\.beats)) == first
            }
            if reused {
                tips.append(.init(kind: .good, text: L("Repites el ritmo del motivo inicial: eso da unidad. Las melodías que se recuerdan repiten y varían.")))
            } else {
                tips.append(.init(kind: .idea, text: L("Prueba a repetir el ritmo de tus primeras 4 notas más adelante (pregunta y respuesta). Es el truco número uno para que una melodía se recuerde.")))
            }
        }
        // Longitud
        if c.bars % 4 != 0 {
            tips.append(.init(kind: .idea, text: L("Tienes {0} compases. Las frases suelen ser de 4 u 8: completar hasta {1} hará que suene más redonda.", c.bars, ((c.bars / 4) + 1) * 4)))
        }
        return tips
    }

    /// Progresiones famosas (grados)
    static let progressions: [(String, [Int])] = [
        (L("Pop (I–V–vi–IV)"), [0, 4, 5, 3]),
        (L("Clásica (I–IV–V–I)"), [0, 3, 4, 0]),
        (L("Melancólica (vi–IV–I–V)"), [5, 3, 0, 4]),
        (L("Canon de Pachelbel"), [0, 4, 5, 2, 3, 0, 3, 4]),
        (L("Años 50 (I–vi–IV–V)"), [0, 5, 3, 4]),
        (L("Jazz (ii–V–I–I)"), [1, 4, 0, 0]),
    ]

    /// Retos para empezar cuando no sabes qué componer
    static let challenges: [String] = [
        L("Compón 4 compases en Do mayor que empiecen con un salto de 5ª hacia arriba."),
        L("Una melodía de 8 compases: los 4 primeros son la pregunta (acaban en el V) y los 4 últimos la respuesta (acaban en el I)."),
        L("Usa solo 5 notas (do-re-mi-fa-sol) y haz que suene a canción de cuna."),
        L("Escribe una melodía triste en La menor con el acorde de Mi al final de la primera frase."),
        L("Un vals: compás de 3/4, bajo y acorde, y una melodía con negras y blancas."),
        L("Toma el motivo «sol-sol-la-sol» y repítelo tres veces cambiando una nota cada vez."),
        L("Compón la música de un videojuego de aventuras: tempo rápido, saltos hacia arriba y final en el I."),
        L("Haz una melodía donde la nota más aguda llegue en el compás 6 de 8."),
        L("Usa la progresión del Canon de Pachelbel y crea una melodía nueva encima."),
        L("Escribe 4 compases solo con negras y luego reescríbelos cambiando el ritmo: ¿cuál suena mejor?"),
    ]
}

// MARK: - Exportar a MIDI (para abrir en MuseScore u otro editor)

enum MIDIWriter {
    static func data(for c: Composition) -> Data {
        let tpq = 480
        func vlq(_ value: Int) -> [UInt8] {
            var v = value
            var bytes = [UInt8(v & 0x7F)]
            v >>= 7
            while v > 0 {
                bytes.insert(UInt8((v & 0x7F) | 0x80), at: 0)
                v >>= 7
            }
            return bytes
        }
        func track(_ notes: [(beat: Double, midi: Int, beats: Double, velocity: UInt8)], channel: UInt8, name: String, meta: Bool) -> [UInt8] {
            var events: [(tick: Int, bytes: [UInt8])] = []
            if meta {
                let usPerQuarter = 60_000_000 / max(20, c.bpm)
                events.append((0, [0xFF, 0x51, 0x03, UInt8((usPerQuarter >> 16) & 0xFF), UInt8((usPerQuarter >> 8) & 0xFF), UInt8(usPerQuarter & 0xFF)]))
                events.append((0, [0xFF, 0x58, 0x04, UInt8(c.beatsPerBar), 2, 24, 8]))
                // Armadura: sostenidos (+) o bemoles (−)
                let sharps: [Int: Int] = [0: 0, 7: 1, 2: 2, 5: -1, 9: 3]
                let majorTonic = c.key.minor ? (c.key.tonic + 3) % 12 : c.key.tonic
                let sf = sharps[majorTonic] ?? 0
                events.append((0, [0xFF, 0x59, 0x02, UInt8(bitPattern: Int8(sf)), c.key.minor ? 1 : 0]))
            }
            let nameBytes = Array(name.utf8)
            events.append((0, [0xFF, 0x03] + vlq(nameBytes.count) + nameBytes))
            events.append((0, [0xC0 | channel, 0]))
            for n in notes {
                let on = Int(n.beat * Double(tpq))
                let off = Int((n.beat + n.beats) * Double(tpq))
                events.append((on, [0x90 | channel, UInt8(max(0, min(127, n.midi))), n.velocity]))
                events.append((off, [0x80 | channel, UInt8(max(0, min(127, n.midi))), 0]))
            }
            events.sort { $0.tick == $1.tick ? ($0.bytes.first ?? 0) < ($1.bytes.first ?? 0) : $0.tick < $1.tick }
            var body: [UInt8] = []
            var last = 0
            for e in events {
                body += vlq(e.tick - last) + e.bytes
                last = e.tick
            }
            body += [0x00, 0xFF, 0x2F, 0x00]
            let len = body.count
            return Array("MTrk".utf8) + [UInt8((len >> 24) & 0xFF), UInt8((len >> 16) & 0xFF), UInt8((len >> 8) & 0xFF), UInt8(len & 0xFF)] + body
        }

        var t = 0.0
        var melody: [(beat: Double, midi: Int, beats: Double, velocity: UInt8)] = []
        for n in c.melody {
            if let m = n.midi { melody.append((beat: t, midi: m, beats: n.beats, velocity: 90)) }
            t += n.beats
        }
        // La melodía va con velocidad 90; el acompañamiento, más suave
        let accompaniment = c.events().filter { $0.velocity != 90 }
        let header: [UInt8] = Array("MThd".utf8) + [0, 0, 0, 6, 0, 1, 0, 2, UInt8(tpq >> 8), UInt8(tpq & 0xFF)]
        let bytes = header + track(melody, channel: 0, name: L("Mano derecha"), meta: true)
            + track(accompaniment, channel: 1, name: L("Mano izquierda"), meta: false)
        return Data(bytes)
    }
}
