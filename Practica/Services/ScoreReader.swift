import Foundation
import PDFKit
import UIKit
import Vision

/// Lee partituras (PDF o fotos) dentro del iPhone: una red propia reconoce los símbolos y el resto son reglas de música.
/// El trabajo pesado está en Lector/omr.c
enum ScoreReader {
    enum Failure: LocalizedError {
        case noModel, noPages, noStaves

        var errorDescription: String? {
            switch self {
            case .noModel: return L("Falta el lector de partituras en esta versión de la app.")
            case .noPages: return L("No he podido abrir ninguna página.")
            case .noStaves: return L("No encuentro pentagramas. Prueba con un PDF, o con una foto recta, con luz y que ocupe toda la hoja.")
            }
        }
    }

    /// Páginas ya convertidas a gris, con su escala
    private struct Gray {
        var pixels: [UInt8]
        let width: Int
        let height: Int
        /// Píxeles por punto del PDF
        let scale: Double
    }

    /// Junta los archivos en un PDF, lo lee entero y lo guarda
    static func read(_ attachments: [Attachment], pieceID: UUID, progress: @escaping @Sendable (Int, Int) -> Void) throws -> OwnScore {
        guard let modelURL = Bundle.main.url(forResource: "omr", withExtension: "bin"), let model = try? Data(contentsOf: modelURL),
              model.count == Int(omr_weight_count()) * 2 else { throw Failure.noModel }
        try OwnScore.prepareFolder()
        let pdfURL = OwnScore.pdf(pieceID)
        try merge(attachments, to: pdfURL)
        guard let document = CGPDFDocument(pdfURL as CFURL), document.numberOfPages > 0 else { throw Failure.noPages }

        var reading = ScoreReading()
        var state = OmrState(num: 0, den: 0, fifths: 0, started: 0)
        var beat = 0.0
        var spaces: [Double] = []
        for number in 1...document.numberOfPages {
            progress(number, document.numberOfPages)
            guard !Task.isCancelled else { throw CancellationError() }
            guard let page = document.page(at: number), let gray = sharp(page) else { continue }
            let result = model.withUnsafeBytes { raw in
                gray.pixels.withUnsafeBufferPointer { omr_read($0.baseAddress, Int32(gray.width), Int32(gray.height), raw.bindMemory(to: UInt16.self).baseAddress, &state) }
            }
            guard let result else { continue }
            defer { omr_free(result) }
            append(result.pointee, page: number - 1, scale: gray.scale, beat: &beat, to: &reading, spaces: &spaces)
            if number == 1, result.pointee.barCount > 0 {
                reading.beats = Int(result.pointee.num)
                reading.unit = Int(result.pointee.den)
                reading.fifths = Int(result.pointee.fifths)
            }
        }
        guard !reading.notes.isEmpty else { throw Failure.noStaves }
        reading.space = spaces.isEmpty ? 6 : spaces.reduce(0, +) / Double(spaces.count)
        if let found = tempo(document, url: pdfURL, beats: reading.beats, unit: reading.unit) {
            reading.bpm = found.bpm
            reading.bpmFound = found.exact
        }
        let own = OwnScore(pieceID: pieceID, reading: reading)
        try own.save()
        return own
    }

    // MARK: Imágenes

    private static func merge(_ attachments: [Attachment], to url: URL) throws {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842))
        var pages = 0
        let data = renderer.pdfData { context in
            for attachment in attachments {
                if attachment.kind == .pdf {
                    guard let source = CGPDFDocument(attachment.url as CFURL), source.numberOfPages > 0 else { continue }
                    for i in 1...source.numberOfPages {
                        guard let page = source.page(at: i) else { continue }
                        let box = page.getBoxRect(.cropBox)
                        let turned = page.rotationAngle % 180 != 0
                        let size = turned ? CGSize(width: box.height, height: box.width) : box.size
                        context.beginPage(withBounds: CGRect(origin: .zero, size: size), pageInfo: [:])
                        let cg = context.cgContext
                        cg.translateBy(x: 0, y: size.height)
                        cg.scaleBy(x: 1, y: -1)
                        cg.concatenate(page.getDrawingTransform(.cropBox, rect: CGRect(origin: .zero, size: size), rotate: 0, preserveAspectRatio: true))
                        cg.drawPDFPage(page)
                        pages += 1
                    }
                } else if let image = UIImage(contentsOfFile: attachment.url.path) {
                    let size = CGSize(width: 595, height: 595 * image.size.height / max(1, image.size.width))
                    context.beginPage(withBounds: CGRect(origin: .zero, size: size), pageInfo: [:])
                    image.draw(in: CGRect(origin: .zero, size: size))
                    pages += 1
                }
            }
        }
        guard pages > 0 else { throw Failure.noPages }
        try data.write(to: url, options: .atomic)
    }

    private static func render(_ page: CGPDFPage, width: Int) -> Gray? {
        let box = page.getBoxRect(.cropBox)
        guard box.width > 10, box.height > 10 else { return nil }
        let scale = Double(width) / box.width
        let height = Int((box.height * scale).rounded())
        guard height > 10, height < 12_000 else { return nil }
        var pixels = [UInt8](repeating: 255, count: width * height)
        let ok = pixels.withUnsafeMutableBytes { raw -> Bool in
            guard let cg = CGContext(data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                                     space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            cg.setFillColor(gray: 1, alpha: 1)
            cg.fill(CGRect(x: 0, y: 0, width: width, height: height))
            cg.interpolationQuality = .high
            cg.scaleBy(x: scale, y: scale)
            cg.translateBy(x: -box.minX, y: -box.minY)
            cg.drawPDFPage(page)
            return true
        }
        return ok ? Gray(pixels: pixels, width: width, height: height, scale: scale) : nil
    }

    /// La página a un tamaño en el que el pentagrama se lee bien (unos 13 píxeles entre líneas)
    private static func sharp(_ page: CGPDFPage) -> Gray? {
        guard let first = render(page, width: 1700) else { return nil }
        let pitch = Double(first.pixels.withUnsafeBufferPointer { omr_line_pitch($0.baseAddress, Int32(first.width), Int32(first.height)) })
        guard pitch > 4, pitch < 10.5 || pitch > 22 else { return first }
        return render(page, width: min(3400, max(900, Int(1700 * 13 / pitch)))) ?? first
    }

    // MARK: De la página a la lectura

    private static func append(_ page: OmrPage, page number: Int, scale: Double, beat: inout Double,
                               to reading: inout ScoreReading, spaces: inout [Double]) {
        guard page.barCount > 0, page.lineCount > 0 else { return }
        let bars = UnsafeBufferPointer(start: page.bars, count: Int(page.barCount))
        let systems = UnsafeBufferPointer(start: page.lines, count: Int(page.lineCount))
        let notes = UnsafeBufferPointer(start: page.notes, count: Int(page.noteCount))
        var lineOfBar = [Int](repeating: 0, count: bars.count)
        for system in systems {
            let space = Double(system.space)
            spaces.append(space / scale)
            // Se parte en trozos por las barras para que en el móvil se vea grande
            let mine = Array(Int(system.firstBar)..<Int(system.firstBar + system.bars))
            let total = Double(system.x1 - system.x0)
            let pieces = min(mine.count, max(1, Int((total / (62 * space) + 0.15).rounded())))
            var from = Double(system.x0)
            var index = 0
            for piece in 0..<pieces where index < mine.count {
                let goal = Double(system.x0) + total * Double(piece + 1) / Double(pieces)
                var last = index
                if piece == pieces - 1 {
                    last = mine.count - 1
                } else {
                    while last + 1 < mine.count - (pieces - piece - 1), abs(Double(bars[mine[last + 1]].x1) - goal) < abs(Double(bars[mine[last]].x1) - goal) { last += 1 }
                }
                let end = last == mine.count - 1 ? Double(system.x1) : Double(bars[mine[last]].x1) + space * 0.3
                let line = ScoreReading.Line(page: number, x0: from / scale, y0: Double(system.y0) / scale, x1: end / scale, y1: Double(system.y1) / scale,
                                             p0: piece == 0 ? 0 : Double(system.prefix0) / scale, p1: piece == 0 ? 0 : Double(system.prefix1) / scale,
                                             beat: beat + Double(bars[mine[index]].beat))
                for i in index...last { lineOfBar[mine[i]] = reading.lines.count }
                reading.lines.append(line)
                from = end - space * 0.4
                index = last + 1
            }
        }
        for note in notes {
            reading.notes.append(ScoreReading.Note(beat: beat + Double(note.beat), duration: Double(note.dur), midi: min(108, max(21, Int(note.midi))),
                                                   left: note.hand == 1, line: lineOfBar[min(max(0, Int(note.bar)), bars.count - 1)],
                                                   x: Double(note.x) / scale, y: Double(note.y) / scale, w: Double(note.w) / scale, h: Double(note.h) / scale))
        }
        for bar in bars { reading.bars.append(ScoreReading.Bar(beat: beat + Double(bar.beat), length: Double(bar.length), ok: bar.ok == 1)) }
        if let last = bars.last { beat += Double(last.beat + last.length) }
    }

    // MARK: Tempo

    /// «♩ = 120» o, si no hay número, la palabra (Allegro, Andante…)
    private static func tempo(_ document: CGPDFDocument, url: URL, beats: Int, unit: Int) -> (bpm: Double, exact: Bool)? {
        var text = PDFDocument(url: url)?.page(at: 0)?.string ?? ""
        if !text.contains("="), let page = document.page(at: 1), let image = image(page) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            try? VNImageRequestHandler(cgImage: image).perform([request])
            text += "\n" + (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
        }
        if let match = text.range(of: #"[=＝]\s*(ca?\.?\s*)?\d{2,3}"#, options: .regularExpression),
           let value = Double(text[match].filter(\.isNumber)), value >= 30, value <= 260 {
            // En 6/8 el número suele ir por negras con puntillo; en 2/2, por blancas
            let factor = unit == 8 && beats % 3 == 0 && beats > 3 ? 1.5 : unit == 2 ? 2 : 1
            return (min(300, value * factor), true)
        }
        let words: [(String, Double)] = [
            ("prestissimo", 190), ("presto", 170), ("vivace", 150), ("allegretto", 108), ("allegro", 126), ("moderato", 100),
            ("andantino", 84), ("andante", 76), ("adagietto", 70), ("adagio", 64), ("larghetto", 60), ("largo", 48), ("lento", 54), ("grave", 42),
        ]
        let lower = text.lowercased()
        return words.first { lower.contains($0.0) }.map { ($0.1, false) }
    }

    private static func image(_ page: CGPDFPage) -> CGImage? {
        guard var gray = render(page, width: 1700) else { return nil }
        let (width, height) = (gray.width, gray.height)
        return gray.pixels.withUnsafeMutableBytes { raw in
            CGContext(data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)?.makeImage()
        }
    }
}
