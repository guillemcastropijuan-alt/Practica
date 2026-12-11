import Foundation

struct BackupFile: Identifiable, Hashable {
    var url: URL
    var date: Date
    var size: Int64
    var id: URL { url }
}

/// Copia preparada para restaurar (ya leída y comprobada)
struct ImportCandidate: Identifiable {
    let id = UUID()
    let data: AppData
    /// Carpeta temporal con Grabaciones/ y Partituras/ (si la copia era completa)
    let mediaFolder: URL?
    let sourceName: String
}

enum BackupError: LocalizedError {
    case noDataFile
    case unreadable(String)

    var errorDescription: String? {
        switch self {
        case .noDataFile: return "No se ha encontrado datos.json en la carpeta elegida."
        case .unreadable(let detail): return "No se ha podido leer la copia: \(detail)"
        }
    }
}

enum BackupManager {
    static let keepAutomatic = 30

    private static func stamp(_ date: Date, withTime: Bool) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.dateFormat = withTime ? "yyyy-MM-dd HH.mm.ss" : "yyyy-MM-dd"
        return f.string(from: date)
    }

    /// Una copia al día de datos.json (se guardan las últimas 30)
    static func makeDailyBackupIfNeeded() {
        let fm = FileManager.default
        guard fm.fileExists(atPath: Paths.dataFile.path) else { return }
        let name = "datos \(stamp(Date(), withTime: false)).json"
        let dest = Paths.backups.appendingPathComponent(name)
        if fm.fileExists(atPath: dest.path) { return }
        try? fm.copyItem(at: Paths.dataFile, to: dest)
        prune()
    }

    /// Copia en el momento (antes de restaurar, o cuando la pides)
    @discardableResult
    static func makeBackupNow(label: String = "") -> URL? {
        let fm = FileManager.default
        guard fm.fileExists(atPath: Paths.dataFile.path) else { return nil }
        let suffix = label.isEmpty ? "" : " (\(label))"
        let dest = Paths.backups.appendingPathComponent("datos \(stamp(Date(), withTime: true))\(suffix).json")
        do {
            try fm.copyItem(at: Paths.dataFile, to: dest)
            prune()
            return dest
        } catch {
            return nil
        }
    }

    static func list() -> [BackupFile] {
        let fm = FileManager.default
        let keys: [URLResourceKey] = [.contentModificationDateKey, .fileSizeKey]
        let urls = (try? fm.contentsOfDirectory(at: Paths.backups, includingPropertiesForKeys: keys)) ?? []
        return urls
            .filter { $0.pathExtension.lowercased() == "json" }
            .map { url in
                let v = try? url.resourceValues(forKeys: Set(keys))
                return BackupFile(url: url,
                                  date: v?.contentModificationDate ?? .distantPast,
                                  size: Int64(v?.fileSize ?? 0))
            }
            .sorted { $0.date > $1.date }
    }

    private static func prune() {
        let all = list()
        guard all.count > keepAutomatic else { return }
        for old in all.dropFirst(keepAutomatic) {
            try? FileManager.default.removeItem(at: old.url)
        }
    }

    // MARK: Exportar copia completa

    /// Crea una carpeta temporal con datos.json + Grabaciones + Partituras para guardarla donde quieras.
    static func makeFullExport(of data: AppData) throws -> URL {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("export", isDirectory: true)
        try? fm.removeItem(at: root)
        let folder = root.appendingPathComponent("Práctica copia \(stamp(Date(), withTime: false))", isDirectory: true)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        try DataCoding.encode(data).write(to: folder.appendingPathComponent("datos.json"), options: .atomic)
        for source in [Paths.recordings, Paths.scores] {
            let dest = folder.appendingPathComponent(source.lastPathComponent, isDirectory: true)
            if fm.fileExists(atPath: source.path) {
                try fm.copyItem(at: source, to: dest)
            }
        }
        return folder
    }

    // MARK: Exportar a hoja de cálculo

    /// Todas las sesiones en un CSV (separado por ";" para que Excel en español lo abra bien)
    static func makeCSV(of data: AppData, title: (Segment) -> String) throws -> URL {
        func field(_ s: String) -> String {
            "\"" + s.replacingOccurrences(of: "\"", with: "\"\"").replacingOccurrences(of: "\n", with: " ") + "\""
        }
        let day = DateFormatter()
        day.locale = Locale(identifier: "es_ES")
        day.dateFormat = "yyyy-MM-dd"
        let hour = DateFormatter()
        hour.locale = Locale(identifier: "es_ES")
        hour.dateFormat = "HH:mm"
        var lines = ["Fecha;Inicio;Minutos;Pieza o bloque;Minutos en la pieza;Qué has trabajado;Valoración;Rutina;Notas"]
        for s in data.sessions.sorted(by: { $0.start < $1.start }) {
            let segments = s.segments.isEmpty ? [Segment()] : s.segments
            for seg in segments {
                lines.append([
                    day.string(from: s.start), hour.string(from: s.start), String(s.totalSeconds / 60),
                    field(title(seg)), String(seg.seconds / 60), field(s.focus.joined(separator: ", ")),
                    s.rating > 0 ? String(s.rating) : "", field(s.routineName ?? ""), field(s.notes),
                ].joined(separator: ";"))
            }
        }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("csv", isDirectory: true)
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("Práctica sesiones \(stamp(Date(), withTime: false)).csv")
        // BOM para que Excel reconozca los acentos
        try ("\u{FEFF}" + lines.joined(separator: "\n")).write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    // MARK: Restaurar

    /// Lee una copia: una carpeta (copia completa) o un archivo .json.
    static func prepareImport(from url: URL) throws -> ImportCandidate {
        let fm = FileManager.default
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        var isDir: ObjCBool = false
        _ = fm.fileExists(atPath: url.path, isDirectory: &isDir)

        let jsonURL: URL
        var mediaFolder: URL? = nil
        if isDir.boolValue {
            jsonURL = url.appendingPathComponent("datos.json")
            guard fm.fileExists(atPath: jsonURL.path) else { throw BackupError.noDataFile }
            // Copia las grabaciones y partituras a una carpeta temporal mientras tenemos permiso
            let staging = fm.temporaryDirectory.appendingPathComponent("import-\(UUID().uuidString)", isDirectory: true)
            try fm.createDirectory(at: staging, withIntermediateDirectories: true)
            for sub in ["Grabaciones", "Partituras"] {
                let src = url.appendingPathComponent(sub, isDirectory: true)
                if fm.fileExists(atPath: src.path) {
                    try? fm.copyItem(at: src, to: staging.appendingPathComponent(sub, isDirectory: true))
                }
            }
            mediaFolder = staging
        } else {
            jsonURL = url
        }

        do {
            let bytes = try Data(contentsOf: jsonURL)
            let data = try DataCoding.decode(bytes)
            return ImportCandidate(data: data, mediaFolder: mediaFolder, sourceName: url.lastPathComponent)
        } catch {
            throw BackupError.unreadable(error.localizedDescription)
        }
    }

    /// Copia las grabaciones y partituras de la copia que no tengas ya
    static func copyMedia(from staging: URL) {
        let fm = FileManager.default
        for (sub, dest) in [("Grabaciones", Paths.recordings), ("Partituras", Paths.scores)] {
            let src = staging.appendingPathComponent(sub, isDirectory: true)
            let files = (try? fm.contentsOfDirectory(at: src, includingPropertiesForKeys: nil)) ?? []
            for file in files {
                let target = dest.appendingPathComponent(file.lastPathComponent)
                if !fm.fileExists(atPath: target.path) {
                    try? fm.copyItem(at: file, to: target)
                }
            }
        }
        try? fm.removeItem(at: staging)
    }
}
