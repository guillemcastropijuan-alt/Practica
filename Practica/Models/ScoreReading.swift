import Foundation

/// Lo que la app ha leído en una partitura: notas, tiempos y dónde está cada cosa en la página
struct ScoreReading: Codable, Equatable {
    struct Note: Codable, Equatable {
        var beat: Double
        var duration: Double
        var midi: Int
        var left: Bool
        /// Trozo de partitura en el que está y sitio de la cabeza (en puntos del PDF)
        var line = 0
        var x = 0.0, y = 0.0, w = 0.0, h = 0.0
    }

    /// Un trozo que cabe a lo ancho del móvil
    struct Line: Codable, Equatable {
        var page: Int
        var x0: Double, y0: Double, x1: Double, y1: Double
        /// Clave y armadura, que se repiten si el trozo empieza a mitad de sistema
        var p0 = 0.0, p1 = 0.0
        var beat: Double
    }

    struct Bar: Codable, Equatable {
        var beat: Double
        var length: Double
        /// Las figuras suman lo que toca
        var ok: Bool
    }

    var notes: [Note] = []
    var lines: [Line] = []
    var bars: [Bar] = []
    var bpm = 90.0
    /// El tempo venía escrito en la partitura
    var bpmFound = false
    var beats = 4
    var unit = 4
    var fifths = 0
    /// Separación entre líneas del pentagrama
    var space = 6.0
    /// Cambia al corregir algo, para no usar dibujos viejos
    var revision = 0

    var doubtful: [Int] { bars.indices.filter { !bars[$0].ok } }
}

/// Partitura propia ya leída: la lectura y el PDF que se va iluminando
struct OwnScore: Equatable {
    let pieceID: UUID
    var reading: ScoreReading

    var id: String { "propia-\(pieceID.uuidString)" }
    var pdf: URL { Self.pdf(pieceID) }

    private static func file(_ id: UUID) -> URL { Paths.appSupport.appendingPathComponent("Lecturas", isDirectory: true).appendingPathComponent("\(id.uuidString).json") }
    static func pdf(_ id: UUID) -> URL { file(id).deletingPathExtension().appendingPathExtension("pdf") }

    static func exists(_ id: UUID) -> Bool { FileManager.default.fileExists(atPath: file(id).path) }

    static func load(_ id: UUID) -> OwnScore? {
        guard let data = try? Data(contentsOf: file(id)), let reading = try? JSONDecoder().decode(ScoreReading.self, from: data) else { return nil }
        return OwnScore(pieceID: id, reading: reading)
    }

    func save() throws {
        let url = Self.file(pieceID)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(reading).write(to: url, options: .atomic)
    }

    static func prepareFolder() throws {
        try FileManager.default.createDirectory(at: file(UUID()).deletingLastPathComponent(), withIntermediateDirectories: true)
    }

    static func delete(_ id: UUID) {
        try? FileManager.default.removeItem(at: file(id))
        try? FileManager.default.removeItem(at: pdf(id))
    }
}
