import Foundation

/// Notas de un archivo MIDI de la biblioteca, repartidas por manos y en fragmentos de 4 compases
struct MIDINotes {
    struct Note {
        let tick: Int
        let length: Int
        let midi: Int
        let track: Int
        /// Si se sabe con seguridad qué mano la toca
        var hand: Hand? = nil
    }

    let ticksPerQuarter: Int
    var beatsPerBar: Double
    var notes: [Note]
    /// Pistas que toca la mano derecha (el resto, la izquierda)
    let rightTracks: Set<Int>
    /// Dedo de cada nota (mismo orden que `notes`)
    var fingers: [Int] = []
    /// Negras de anacrusa antes del primer compás completo
    var pickup: Double = 0
    /// Pieza de la biblioteca (para seguir su partitura)
    var id: String?
    var pedal: [PedalSpan] = []
    /// Compás de subdivisión ternaria (6/8, 9/8, 12/8)
    var compound = false

    var barTicks: Int { max(1, Int(beatsPerBar * Double(ticksPerQuarter))) }
    var lastTick: Int { notes.map { $0.tick + $0.length }.max() ?? 0 }
    private var pickupTicks: Int { Int(pickup * Double(ticksPerQuarter)) }
    var bars: Int { max(1, Int(ceil(Double(lastTick - pickupTicks) / Double(barTicks)))) }

    /// Piezas que empiezan con anacrusa (en negras)
    private static let pickups: [String: Double] = [
        "beethoven-claro-de-luna-1": 1, "beethoven-minueto-woo82": 1, "beethoven-para-elisa": 0.5,
        "burgmuller-pastoral": 1.5, "chopin-nocturno-9-2": 0.5, "chopin-preludio-4": 1, "chopin-preludio-7": 1,
        "grieg-hoja-album": 0.5, "mozart-marcha-turca": 1, "schumann-campesino": 0.5, "schumann-ensueno": 1,
        "schumann-jinete": 0.5,
    ]

    /// Pieza de la biblioteca lista para enseñar: notas, manos, compases y dedos
    static func piece(_ id: String, url: URL) -> MIDINotes? {
        guard var piece = load(url) else { return nil }
        piece.pickup = pickups[id] ?? 0
        piece.id = id
        let guide = PieceGuides.guide(for: id)
        if let score = ScoreFollow.load(id), score.fingers.count == piece.notes.count, score.hands.count == piece.notes.count {
            piece.beatsPerBar = score.bar ?? piece.beatsPerBar
            piece.pickup = score.pickup ?? piece.pickup
            piece.pedal = score.pedal
            for i in piece.notes.indices { piece.notes[i].hand = score.hands[i] }
            piece.fingers = score.fingers
            piece.applyGuide(guide)
        } else {
            piece.assignFingers(guide: guide)
        }
        return piece
    }

    /// En los compases que se explican en una clase guiada, los dedos de la clase
    private mutating func applyGuide(_ guide: PieceGuide?) {
        let written = guide?.steps.compactMap(\.clip).filter { $0.hands.count == 1 }.flatMap(\.notes) ?? []
        guard let end = written.map(\.beat).max() else { return }
        let q = Double(ticksPerQuarter)
        for (i, note) in notes.enumerated() where Double(note.tick) / q <= end + 0.02 {
            if let match = written.first(where: { $0.hand == hand(of: note) && $0.midi == note.midi && abs($0.beat - Double(note.tick) / q) < 0.02 }) {
                fingers[i] = match.finger
            }
        }
    }

    /// Digitación automática; donde hay clase guiada, manda la de la clase
    private mutating func assignFingers(guide: PieceGuide?) {
        let q = Double(ticksPerQuarter)
        let written = guide?.steps.compactMap(\.clip).filter { $0.hands.count == 1 }.flatMap(\.notes) ?? []
        var result = [Int](repeating: 1, count: notes.count)
        for hand in [Hand.right, .left] {
            let mine = notes.indices.filter { self.hand(of: notes[$0]) == hand }
            let list = mine.map { Fingering.Note(start: Double(notes[$0].tick) / q, duration: Double(notes[$0].length) / q, midi: notes[$0].midi) }
            let model = written.filter { $0.hand == hand }
            var locked: [Int: Int] = [:]
            if let end = model.map(\.beat).max() {
                for (k, note) in list.enumerated() where note.start <= end + 0.02 {
                    if let match = model.first(where: { $0.midi == note.midi && abs($0.beat - note.start) < 0.02 }) {
                        locked[k] = match.finger
                    }
                }
            }
            for (k, finger) in Fingering.assign(list, hand: hand, locked: locked).enumerated() { result[mine[k]] = finger }
        }
        fingers = result
    }

    /// Notas leídas de una partitura propia (tiempos en negras), con dedos calculados
    static func fingered(_ list: [HandNote]) -> [HandNote] {
        let q = 960.0
        var midi = MIDINotes(ticksPerQuarter: Int(q), beatsPerBar: 4,
                             notes: list.map { Note(tick: Int(($0.beat * q).rounded()), length: max(1, Int(($0.duration * q).rounded())),
                                                    midi: $0.midi, track: $0.hand == .right ? 0 : 1) },
                             rightTracks: [0])
        midi.assignFingers(guide: nil)
        return zip(list, midi.fingers).map { HandNote(beat: $0.beat, duration: $0.duration, midi: $0.midi, finger: $1, hand: $0.hand) }
    }

    // MARK: Lectura del archivo

    static func load(_ url: URL) -> MIDINotes? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return parse([UInt8](data))
    }

    static func parse(_ b: [UInt8]) -> MIDINotes? {
        var p = 0
        func u16() -> Int {
            guard p + 2 <= b.count else { return 0 }
            defer { p += 2 }
            return Int(b[p]) << 8 | Int(b[p + 1])
        }
        func u32() -> Int {
            guard p + 4 <= b.count else { return 0 }
            defer { p += 4 }
            return Int(b[p]) << 24 | Int(b[p + 1]) << 16 | Int(b[p + 2]) << 8 | Int(b[p + 3])
        }
        func vlq() -> Int {
            var value = 0
            while p < b.count {
                let byte = b[p]
                p += 1
                value = (value << 7) | Int(byte & 0x7F)
                if byte & 0x80 == 0 { break }
            }
            return value
        }
        func tag() -> String {
            guard p + 4 <= b.count else { return "" }
            defer { p += 4 }
            return String(bytes: b[p..<(p + 4)], encoding: .ascii) ?? ""
        }

        guard tag() == "MThd" else { return nil }
        let headerLength = u32()
        let headerStart = p
        _ = u16()                       // formato
        let trackCount = u16()
        let division = u16()
        guard division & 0x8000 == 0, division > 0 else { return nil }
        p = headerStart + headerLength

        var notes: [Note] = []
        var beatsPerBar = 4.0
        var compound = false
        var timeFound = false
        for track in 0..<trackCount {
            guard p + 8 <= b.count else { break }
            let name = tag()
            let length = u32()
            let end = min(b.count, p + length)
            guard name == "MTrk" else {
                p = end
                continue
            }
            var tick = 0
            var running: UInt8 = 0
            var open: [Int: Int] = [:]
            while p < end {
                tick += vlq()
                guard p < end else { break }
                var status = b[p]
                if status < 0x80 {
                    status = running            // estado continuo: el byte ya es un dato
                } else {
                    p += 1
                    if status < 0xF0 { running = status }
                }
                if status == 0xFF {
                    guard p < end else { break }
                    let type = b[p]
                    p += 1
                    let len = vlq()
                    if type == 0x58, len >= 2, p + 1 < end, beatsPerBar == 4.0 {
                        let numerator = Double(b[p])
                        let denominator = Double(1 << Int(min(b[p + 1], 6)))
                        if !timeFound, numerator > 0 {
                            timeFound = true
                            compound = denominator == 8 && numerator >= 6 && Int(numerator) % 3 == 0
                        }
                        if numerator > 0 { beatsPerBar = numerator * 4 / denominator }
                    }
                    p += len
                } else if status == 0xF0 || status == 0xF7 {
                    p += vlq()
                } else {
                    let kind = status & 0xF0
                    let channel = Int(status & 0x0F)
                    let count = (kind == 0xC0 || kind == 0xD0) ? 1 : 2
                    guard p + count <= end else { break }
                    let d1 = Int(b[p])
                    let d2 = count == 2 ? Int(b[p + 1]) : 0
                    p += count
                    let key = channel * 128 + d1
                    if kind == 0x90 && d2 > 0 {
                        open[key] = tick
                    } else if kind == 0x80 || (kind == 0x90 && d2 == 0) {
                        if let start = open.removeValue(forKey: key) {
                            notes.append(Note(tick: start, length: max(1, tick - start), midi: d1, track: track))
                        }
                    }
                }
            }
            p = end
        }
        guard !notes.isEmpty else { return nil }
        notes.sort { ($0.tick, $0.midi, $0.track) < ($1.tick, $1.midi, $1.track) }

        // ¿Qué pista es cada mano? La de notas más agudas, la derecha
        let tracks = Dictionary(grouping: notes, by: \.track)
        let average = tracks.mapValues { list in Double(list.map(\.midi).reduce(0, +)) / Double(list.count) }
        var right = Set(average.filter { $0.value >= 60 }.map(\.key))
        if tracks.count >= 2 {
            if right.count == tracks.count, let lowest = average.min(by: { $0.value < $1.value })?.key {
                right.remove(lowest)
            }
            if right.isEmpty, let highest = average.max(by: { $0.value < $1.value })?.key {
                right.insert(highest)
            }
        } else {
            right = []      // una sola pista: se reparte por altura
        }
        var out = MIDINotes(ticksPerQuarter: division, beatsPerBar: beatsPerBar, notes: notes, rightTracks: right)
        out.compound = compound
        return out
    }

    // MARK: Fragmentos

    func hand(of note: Note) -> Hand {
        if let hand = note.hand { return hand }
        if rightTracks.isEmpty { return note.midi >= 60 ? .right : .left }
        return rightTracks.contains(note.track) ? .right : .left
    }

    /// Compases [desde, hasta) como animación de manos con su digitación
    func clip(fromBar first: Int, toBar last: Int, bpm: Double) -> HandClip {
        let start = first == 0 ? 0 : pickupTicks + first * barTicks
        let end = pickupTicks + last * barTicks
        let q = Double(ticksPerQuarter)
        var list: [HandNote] = []
        for (i, n) in notes.enumerated() where n.tick >= start && n.tick < end {
            list.append(HandNote(beat: Double(n.tick - start) / q,
                                 duration: Double(min(n.length, end - n.tick)) / q,
                                 midi: n.midi, finger: i < fingers.count ? fingers[i] : 1, hand: hand(of: n)))
        }
        var clip = HandClip(title: "Compases \(first + 1)-\(min(last, bars))", bpm: bpm, notes: list, tips: [])
        clip.bars = ClipBars(first: first + 1, beats: beatsPerBar, pickup: first == 0 ? pickup : 0)
        clip.score = id.map { ClipScore(id: $0, start: Double(start) / q) }
        let from = Double(start) / q, to = Double(end) / q
        clip.pedal = pedal.filter { $0.up > from + 0.05 && $0.down < to - 0.05 }.map {
            PedalSpan(down: max(0, $0.down - from), up: min($0.up, to) - from)
        }
        return clip
    }

    /// Fragmentos de 4 compases (o menos al final)
    func fragments(size: Int = 4) -> [(first: Int, last: Int)] {
        stride(from: 0, to: bars, by: size).map { (first: $0, last: min(bars, $0 + size)) }
    }
}
