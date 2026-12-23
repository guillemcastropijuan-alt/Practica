import Foundation

/// Notas de un archivo MIDI de la biblioteca, repartidas por manos y en fragmentos de 4 compases
struct MIDINotes {
    struct Note {
        let tick: Int
        let length: Int
        let midi: Int
        let track: Int
    }

    let ticksPerQuarter: Int
    let beatsPerBar: Double
    let notes: [Note]
    /// Pistas que toca la mano derecha (el resto, la izquierda)
    let rightTracks: Set<Int>

    var barTicks: Int { max(1, Int(beatsPerBar * Double(ticksPerQuarter))) }
    var lastTick: Int { notes.map { $0.tick + $0.length }.max() ?? 0 }
    var bars: Int { max(1, Int(ceil(Double(lastTick) / Double(barTicks)))) }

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
        notes.sort { ($0.tick, $0.midi) < ($1.tick, $1.midi) }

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
        return MIDINotes(ticksPerQuarter: division, beatsPerBar: beatsPerBar, notes: notes, rightTracks: right)
    }

    // MARK: Fragmentos

    func hand(of note: Note) -> Hand {
        if rightTracks.isEmpty { return note.midi >= 60 ? .right : .left }
        return rightTracks.contains(note.track) ? .right : .left
    }

    /// Compases [desde, hasta) como animación de manos (sin digitación)
    func clip(fromBar first: Int, toBar last: Int, bpm: Double) -> HandClip {
        let start = first * barTicks
        let end = last * barTicks
        let q = Double(ticksPerQuarter)
        let list = notes.filter { $0.tick >= start && $0.tick < end }.map { n in
            HandNote(beat: Double(n.tick - start) / q,
                     duration: Double(min(n.length, end - n.tick)) / q,
                     midi: n.midi, finger: 1, hand: hand(of: n))
        }
        return HandClip(title: "Compases \(first + 1)-\(min(last, bars))", bpm: bpm, notes: list, tips: [])
    }

    /// Fragmentos de 4 compases (o menos al final)
    func fragments(size: Int = 4) -> [(first: Int, last: Int)] {
        stride(from: 0, to: bars, by: size).map { (first: $0, last: min(bars, $0 + size)) }
    }
}
