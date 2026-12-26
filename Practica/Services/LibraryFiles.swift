import Foundation
import Compression

/// Partituras, MIDI y textos, guardados en paquetes comprimidos (los hace herramientas/empaquetar.py).
/// Cada partitura se saca de su paquete la primera vez que se abre y se queda en Caches, que el iPhone vacía si hace falta.
enum LibraryFiles {
    private struct Entry { let pack: String, offset: Int, length: Int }

    private static let index: (version: String, files: [String: Entry]) = {
        guard let data = packed("indice"), let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let files = root["files"] as? [String: [Any]] else { return ("", [:]) }
        return (root["version"] as? String ?? "", files.compactMapValues { v in
            guard v.count == 3, let pack = v[0] as? String, let offset = v[1] as? Int, let length = v[2] as? Int else { return nil }
            return Entry(pack: pack, offset: offset, length: length)
        })
    }()

    static func has(_ name: String) -> Bool { index.files[name] != nil }

    static func data(_ name: String) -> Data? {
        guard let e = index.files[name] else { return nil }
        return unpack(e.pack, from: e.offset, count: e.length)
    }

    /// Un paquete entero (catálogo, idiomas)
    static func packed(_ name: String) -> Data? { unpack(name, from: 0, count: nil) }

    /// El archivo suelto, para lo que necesita abrirlo del disco (PDF, MIDI)
    static func url(_ name: String) -> URL? {
        guard has(name) else { return nil }
        let url = folder.appendingPathComponent(name)
        if FileManager.default.fileExists(atPath: url.path) { return url }
        guard let data = data(name) else { return nil }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        do { try data.write(to: url, options: .atomic) } catch { return nil }
        return url
    }

    private static let root = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("Biblioteca")
    private static let folder = root.appendingPathComponent(index.version)

    /// Al abrir la app: fuera lo de versiones anteriores, y si se han juntado muchas, se empieza de cero
    static func cleanUp() {
        let fm = FileManager.default
        for old in (try? fm.contentsOfDirectory(atPath: root.path)) ?? [] where old != index.version {
            try? fm.removeItem(at: root.appendingPathComponent(old))
        }
        if let files = try? fm.contentsOfDirectory(atPath: folder.path), files.count > 60 { try? fm.removeItem(at: folder) }
    }

    /// Descomprime solo hasta donde hace falta
    private static func unpack(_ pack: String, from offset: Int, count: Int?) -> Data? {
        guard let url = Bundle.main.url(forResource: pack, withExtension: "xz"),
              let input = try? Data(contentsOf: url, options: .mappedIfSafe), !input.isEmpty else { return nil }
        var out = Data()
        if let count { out.reserveCapacity(count) }
        let size = 1 << 18
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: size)
        defer { buffer.deallocate() }
        let ok = input.withUnsafeBytes { (raw: UnsafeRawBufferPointer) -> Bool in
            let source = raw.bindMemory(to: UInt8.self).baseAddress!
            var stream = compression_stream(dst_ptr: buffer, dst_size: size, src_ptr: source, src_size: raw.count, state: nil)
            guard compression_stream_init(&stream, COMPRESSION_STREAM_DECODE, COMPRESSION_LZMA) == COMPRESSION_STATUS_OK else { return false }
            defer { compression_stream_destroy(&stream) }
            stream.src_ptr = source
            stream.src_size = raw.count
            var position = 0
            while true {
                stream.dst_ptr = buffer
                stream.dst_size = size
                let status = compression_stream_process(&stream, Int32(COMPRESSION_STREAM_FINALIZE.rawValue))
                guard status != COMPRESSION_STATUS_ERROR else { return false }
                let got = size - stream.dst_size
                let first = max(0, offset - position), last = min(got, count.map { offset + $0 - position } ?? got)
                if first < last { out.append(buffer + first, count: last - first) }
                position += got
                if let count, out.count == count { return true }
                if status == COMPRESSION_STATUS_END { return count == nil }
                if got == 0 { return false }
            }
        }
        return ok ? out : nil
    }
}
