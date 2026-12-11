import Foundation

/// Dónde se guarda cada cosa.
/// - Los datos (datos.json) van en Application Support: no se ven en Archivos y no se pueden borrar sin querer.
/// - Grabaciones, partituras y copias de seguridad van en Documentos: se ven en
///   Archivos › En mi iPhone › Práctica, y desde el ordenador.
enum Paths {
    static var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var appSupport: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Practica", isDirectory: true)
    }

    static var dataFile: URL { appSupport.appendingPathComponent("datos.json") }
    static var recordings: URL { documents.appendingPathComponent("Grabaciones", isDirectory: true) }
    static var scores: URL { documents.appendingPathComponent("Partituras", isDirectory: true) }
    static var backups: URL { documents.appendingPathComponent("Copias de seguridad", isDirectory: true) }

    static func ensureDirectories() {
        for url in [appSupport, recordings, scores, backups] {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }

    /// Nombre de archivo que no choca con otro que ya exista en la carpeta
    static func uniqueFileName(in folder: URL, base: String, ext: String) -> String {
        let clean = sanitize(base)
        var name = "\(clean).\(ext)"
        var n = 2
        while FileManager.default.fileExists(atPath: folder.appendingPathComponent(name).path) {
            name = "\(clean) \(n).\(ext)"
            n += 1
        }
        return name
    }

    static func sanitize(_ s: String) -> String {
        let bad = CharacterSet(charactersIn: "/\\:?%*|\"<>#&'")
        let cleaned = s.components(separatedBy: bad).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "archivo" : String(cleaned.prefix(80))
    }

    static func folderSize(_ url: URL) -> Int64 {
        guard let e = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        var total: Int64 = 0
        for case let file as URL in e {
            total += Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        return total
    }
}

/// Codificación de los datos (JSON legible, con fechas ISO)
enum DataCoding {
    static func encoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return e
    }

    static func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    static func decode(_ data: Data) throws -> AppData {
        try decoder().decode(AppData.self, from: data)
    }

    static func encode(_ appData: AppData) throws -> Data {
        try encoder().encode(appData)
    }
}
