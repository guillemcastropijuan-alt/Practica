import CoreGraphics
import Foundation

/// De qué partitura sale una animación y en qué momento empieza (en negras)
struct ClipScore: Hashable {
    let id: String
    let start: Double
}

/// Partitura que se puede seguir: dónde está cada nota en el PDF y cuándo suena.
/// Los datos se preparan fuera de la app, emparejando cada nota del MIDI con su cabeza en la página.
final class ScoreFollow {
    /// Un trozo de sistema que cabe bien a lo ancho del móvil
    struct Line {
        let page: Int
        let rect: CGRect
        /// Clave y armadura, que se repiten al principio si el trozo empieza a mitad de sistema
        let prefix: ClosedRange<CGFloat>?
        var prefixWidth: CGFloat { prefix.map { $0.upperBound - $0.lowerBound } ?? 0 }
        var width: CGFloat { rect.width + prefixWidth }
    }

    /// Cada vez que se pasa por una línea (con las repeticiones, más de una)
    struct Visit {
        let beat: Double
        let line: Int
        var notes: [Note] = []
    }

    struct Note {
        let beat: Double
        let duration: Double
        let midi: Int
        let hand: Hand
        let head: CGRect        // la cabeza de la nota en la página
    }

    let id: String
    private let pdfName: String
    private let ownPDF: URL?
    /// La primera vez lo saca de su paquete: mejor pedirlo fuera del hilo principal
    var pdfURL: URL { ownPDF ?? LibraryFiles.url(pdfName) ?? URL(fileURLWithPath: "/dev/null") }
    /// Separación entre líneas del pentagrama
    let space: CGFloat
    let lines: [Line]
    let visits: [Visit]
    /// Dedo y mano de cada nota del MIDI, en su orden. Mandan los dedos que puso el editor de la partitura
    private(set) var fingers: [Int] = []
    private(set) var hands: [Hand] = []
    private(set) var pedal: [PedalSpan] = []
    /// Negras por compás y de anacrusa
    private(set) var bar: Double?
    private(set) var pickup: Double?

    private struct File: Decodable {
        let sp: Double
        let pdf: String?
        let lines: [[Int]]
        let visits: [[Int]]
        let notes: [[Int]]
        let dedos: String?
        let manos: String?
        let pedal: [[Int]]?
        let compas: Double?
        let anacrusa: Double?
    }

    private init?(id: String) {
        guard let data = LibraryFiles.data("\(id).score.json"),
              let file = try? JSONDecoder().decode(File.self, from: data),
              file.notes.count == 8, file.visits.count == 2, LibraryFiles.has((file.pdf ?? id) + ".pdf") else { return nil }
        self.id = id
        pdfName = (file.pdf ?? id) + ".pdf"
        ownPDF = nil
        let staffSpace = CGFloat(file.sp)
        space = staffSpace
        lines = file.lines.filter { $0.count >= 5 }.map { v in
            let n = v.map { CGFloat($0) / 10 }
            return Line(page: v[0], rect: CGRect(x: n[1], y: n[2], width: n[3] - n[1], height: n[4] - n[2]),
                        prefix: n.count >= 7 && n[6] > n[5] ? n[5]...n[6] : nil)
        }
        // Vienen por columnas, y las que crecen poco a poco, en diferencias
        func sums(_ column: [Int]) -> [Int] {
            var total = 0
            return column.map { total += $0; return total }
        }
        let beats = sums(file.visits[0]), places = sums(file.visits[1])
        var list = zip(beats, places).map { Visit(beat: Double($0) / 1000, line: $1) }
        let columns = file.notes.enumerated().map { [0, 4, 5, 6].contains($0) ? sums($1) : $1 }
        let total = columns.map(\.count).min() ?? 0
        for i in 0..<total {
            let v = columns.map { $0[i] }
            guard list.indices.contains(v[4]) else { continue }
            let width = CGFloat(v[7]) / 10
            let head = CGRect(x: CGFloat(v[5]) / 10, y: CGFloat(v[6]) / 10 - staffSpace / 2, width: width, height: staffSpace)
            list[v[4]].notes.append(Note(beat: Double(v[0]) / 1000, duration: Double(v[1]) / 1000, midi: v[2],
                                         hand: v[3] == 0 ? .right : .left, head: head))
        }
        visits = list
        fingers = file.dedos?.compactMap(\.wholeNumberValue) ?? []
        hands = file.manos?.map { $0 == "i" ? .left : .right } ?? []
        pedal = file.pedal?.filter { $0.count == 2 }.map { PedalSpan(down: Double($0[0]) / 1000, up: Double($0[1]) / 1000) } ?? []
        bar = file.compas
        pickup = file.anacrusa
        guard !lines.isEmpty, !visits.isEmpty, visits.allSatisfy({ lines.indices.contains($0.line) }) else { return nil }
    }

    /// Partitura propia, ya leída por la app
    init?(reading: ScoreReading, id: String, pdf: URL) {
        guard !reading.lines.isEmpty else { return nil }
        self.id = id
        pdfName = ""
        ownPDF = pdf
        space = CGFloat(reading.space)
        lines = reading.lines.map { l in
            Line(page: l.page, rect: CGRect(x: l.x0, y: l.y0, width: l.x1 - l.x0, height: l.y1 - l.y0),
                 prefix: l.p1 > l.p0 ? CGFloat(l.p0)...CGFloat(l.p1) : nil)
        }
        var list = reading.lines.enumerated().map { Visit(beat: $1.beat, line: $0) }
        for n in reading.notes where list.indices.contains(n.line) {
            list[n.line].notes.append(Note(beat: n.beat, duration: n.duration, midi: n.midi, hand: n.left ? .left : .right,
                                           head: CGRect(x: n.x, y: n.y, width: n.w, height: n.h)))
        }
        visits = list
    }

    private static let lock = NSLock()
    private static var cache: [String: ScoreFollow] = [:]

    static func load(_ id: String) -> ScoreFollow? {
        lock.lock()
        defer { lock.unlock() }
        if let ready = cache[id] { return ready }
        let score = ScoreFollow(id: id)
        cache[id] = score
        return score
    }

    /// Línea por la que va la música
    func visit(at beat: Double) -> Int {
        var low = 0
        var high = visits.count - 1
        while low < high {
            let mid = (low + high + 1) / 2
            if visits[mid].beat <= beat + 0.002 { low = mid } else { high = mid - 1 }
        }
        return low
    }

    /// ¿Son estas las notas de la animación? (por si una clase usa una versión simplificada)
    func matches(_ clip: HandClip, from start: Double) -> Bool {
        let range = visit(at: start)...max(visit(at: start), visit(at: start + clip.length))
        var known: Set<Int> = []
        for v in range {
            for note in visits[v].notes { known.insert(Int((note.beat * 20).rounded()) * 128 + note.midi) }
        }
        let hits = clip.notes.filter { note in
            let slot = Int(((note.beat + start) * 20).rounded())
            return (-1...1).contains { known.contains((slot + $0) * 128 + note.midi) }
        }
        return Double(hits.count) >= 0.75 * Double(max(1, clip.notes.count))
    }
}
