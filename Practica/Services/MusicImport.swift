import Compression
import Foundation

/// Archivos que ya traen las notas dentro: MIDI y MusicXML (MuseScore, Sibelius, Finale…). Se leen sin ningún fallo.
enum MusicImport {
    static let extensions = ["mid", "midi", "musicxml", "xml", "mxl"]

    static func read(_ url: URL) -> ScoreReading? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        switch url.pathExtension.lowercased() {
        case "mid", "midi": return midi([UInt8](data))
        case "mxl": return unzipXML([UInt8](data)).flatMap(MusicXML.parse)
        default: return MusicXML.parse(data)
        }
    }

    private static func midi(_ bytes: [UInt8]) -> ScoreReading? {
        guard let file = MIDINotes.parse(bytes), !file.notes.isEmpty else { return nil }
        let q = Double(file.ticksPerQuarter)
        var reading = ScoreReading()
        reading.notes = file.notes.map {
            ScoreReading.Note(beat: Double($0.tick) / q, duration: Double($0.length) / q, midi: $0.midi, left: file.hand(of: $0) == .left)
        }
        reading.beats = max(1, Int(file.beatsPerBar.rounded()))
        let end = Double(file.lastTick) / q
        reading.bars = stride(from: 0, to: end, by: max(1, file.beatsPerBar)).map { ScoreReading.Bar(beat: $0, length: file.beatsPerBar, ok: true) }
        if let bpm = midiTempo(bytes) {
            reading.bpm = bpm
            reading.bpmFound = true
        }
        return reading
    }

    /// Primer cambio de tempo del archivo (FF 51 03)
    private static func midiTempo(_ b: [UInt8]) -> Double? {
        guard b.count > 6 else { return nil }
        for i in 0..<(b.count - 6) where b[i] == 0xFF && b[i + 1] == 0x51 && b[i + 2] == 3 {
            let us = Int(b[i + 3]) << 16 | Int(b[i + 4]) << 8 | Int(b[i + 5])
            let bpm = us > 0 ? 60_000_000 / Double(us) : 0
            if bpm >= 20, bpm <= 400 { return bpm.rounded() }
        }
        return nil
    }

    /// Un .mxl es un zip con el MusicXML dentro
    private static func unzipXML(_ b: [UInt8]) -> Data? {
        func u16(_ i: Int) -> Int { Int(b[i]) | Int(b[i + 1]) << 8 }
        func u32(_ i: Int) -> Int { u16(i) | u16(i + 2) << 16 }
        // Índice al final del archivo
        guard b.count > 22, let end = stride(from: b.count - 22, through: max(0, b.count - 65_600), by: -1).first(where: { u32($0) == 0x0605_4B50 }) else { return nil }
        var entry = u32(end + 16)
        for _ in 0..<u16(end + 10) {
            guard entry + 46 <= b.count, u32(entry) == 0x0201_4B50 else { return nil }
            let method = u16(entry + 10), packed = u32(entry + 20), size = u32(entry + 24)
            let nameLength = u16(entry + 28), local = u32(entry + 42)
            guard entry + 46 + nameLength <= b.count else { return nil }
            let name = String(decoding: b[(entry + 46)..<(entry + 46 + nameLength)], as: UTF8.self)
            if !name.hasPrefix("META-INF"), name.hasSuffix(".xml") || name.hasSuffix(".musicxml"), local + 30 <= b.count {
                let start = local + 30 + u16(local + 26) + u16(local + 28)
                guard start + packed <= b.count, size > 0, size < 80_000_000 else { return nil }
                let body = Array(b[start..<(start + packed)])
                if method == 0 { return Data(body) }
                var out = [UInt8](repeating: 0, count: size)
                let count = compression_decode_buffer(&out, size, body, packed, nil, COMPRESSION_ZLIB)
                return count > 0 ? Data(out[0..<count]) : nil
            }
            entry += 46 + nameLength + u16(entry + 30) + u16(entry + 32)
        }
        return nil
    }
}

/// Lector de MusicXML (score-partwise): la primera parte con dos pentagramas o, si no, las dos primeras partes
final class MusicXML: NSObject, XMLParserDelegate {
    static func parse(_ data: Data) -> ScoreReading? {
        let reader = MusicXML()
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = reader
        guard parser.parse() else { return nil }
        return reader.result()
    }

    private struct Raw {
        var beat: Double, duration: Double, midi: Int, staff: Int, tieStop: Bool
    }

    private struct Part {
        var notes: [Raw] = []
        var staves = 1
        var bars: [(beat: Double, length: Double)] = []
    }

    private var parts: [Part] = []
    private var text = ""
    private var divisions = 1.0
    private var beats = 4, unit = 4, fifths = 0, bpm: Double?
    private var firstTime: (Int, Int)?
    // Compás en marcha
    private var barStart = 0.0, cursor = 0.0, barEnd = 0.0, lastOnset = 0.0
    // Nota en marcha
    private var step = "", alter = 0, octave = 4, duration = 0.0, staff = 1
    private var isRest = false, isChord = false, isGrace = false, tieStop = false, hasPitch = false
    private var inNote = false, inBackup = false, inForward = false

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
        text = ""
        switch name {
        case "part":
            parts.append(Part())
            barStart = 0
        case "measure":
            cursor = 0
            barEnd = 0
        case "note":
            inNote = true
            step = ""; alter = 0; octave = 4; duration = 0; staff = 1
            isRest = false; isChord = false; isGrace = false; tieStop = false; hasPitch = false
        case "backup": inBackup = true; duration = 0
        case "forward": inForward = true; duration = 0
        case "chord": isChord = true
        case "rest": isRest = true
        case "grace": isGrace = true
        case "pitch": hasPitch = true
        case "tie": if attributes["type"] == "stop" { tieStop = true }
        case "sound": if bpm == nil, let value = attributes["tempo"].flatMap(Double.init), value >= 20, value <= 400 { bpm = value }
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch name {
        case "divisions": divisions = max(1, Double(value) ?? 1)
        case "staves": if !parts.isEmpty { parts[parts.count - 1].staves = Int(value) ?? 1 }
        case "beats": beats = max(1, Int(value) ?? 4)
        case "beat-type":
            unit = max(1, Int(value) ?? 4)
            if firstTime == nil { firstTime = (beats, unit) }
        case "fifths": if fifths == 0 { fifths = Int(value) ?? 0 }
        case "step": if inNote { step = value }
        case "alter": if inNote { alter = Int(Double(value) ?? 0) }
        case "octave": if inNote { octave = Int(value) ?? 4 }
        case "staff": if inNote { staff = Int(value) ?? 1 }
        case "duration": duration = (Double(value) ?? 0) / divisions
        case "backup":
            cursor = max(0, cursor - duration)
            inBackup = false
        case "forward":
            cursor += duration
            barEnd = max(barEnd, cursor)
            inForward = false
        case "note": endNote()
        case "measure":
            let full = Double(beats) * 4 / Double(unit)
            let length = barEnd > 0 ? barEnd : full
            if !parts.isEmpty { parts[parts.count - 1].bars.append((barStart, length)) }
            barStart += length
        default: break
        }
        text = ""
    }

    private func endNote() {
        inNote = false
        guard !isGrace else { return }
        let onset = isChord ? lastOnset : cursor
        if !isChord {
            lastOnset = cursor
            cursor += duration
            barEnd = max(barEnd, cursor)
        }
        guard hasPitch, !isRest, let base = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11][step], !parts.isEmpty else { return }
        parts[parts.count - 1].notes.append(Raw(beat: barStart + onset, duration: duration, midi: (octave + 1) * 12 + base + alter, staff: staff, tieStop: tieStop))
    }

    private func result() -> ScoreReading? {
        let sounding = parts.filter { !$0.notes.isEmpty }
        guard let first = sounding.first else { return nil }
        let piano = sounding.first { $0.staves >= 2 }
        let main = piano ?? first
        var all = main.notes.map { ($0, $0.staff >= 2) }
        if piano == nil, sounding.count >= 2 { all += sounding[1].notes.map { ($0, true) } }
        all.sort { ($0.0.beat, $0.0.midi) < ($1.0.beat, $1.0.midi) }
        var reading = ScoreReading()
        for (note, left) in all {
            if note.tieStop, let i = reading.notes.lastIndex(where: { $0.midi == note.midi && $0.left == left && abs($0.beat + $0.duration - note.beat) < 0.02 }) {
                reading.notes[i].duration += note.duration
            } else {
                reading.notes.append(ScoreReading.Note(beat: note.beat, duration: max(0.05, note.duration), midi: note.midi, left: left))
            }
        }
        reading.bars = main.bars.map { ScoreReading.Bar(beat: $0.beat, length: $0.length, ok: true) }
        reading.beats = firstTime?.0 ?? 4
        reading.unit = firstTime?.1 ?? 4
        reading.fifths = fifths
        if let bpm {
            reading.bpm = bpm
            reading.bpmFound = true
        }
        return reading
    }
}
