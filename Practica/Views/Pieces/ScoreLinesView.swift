import SwiftUI

/// Cómo ha salido una canción: lo que se ha tocado bien, en verde; lo demás, en rojo y con un círculo
struct ScoreMarks: Equatable {
    /// Momentos fallados, en milésimas de negra
    let wrong: Set<Int>

    init(_ beats: some Sequence<Double>) { wrong = Set(beats.map { Int(($0 * 1000).rounded()) }) }

    func isWrong(_ beat: Double) -> Bool {
        let here = Int((beat * 1000).rounded())
        return (-3...3).contains { wrong.contains(here + $0) }
    }
}

/// La partitura de verdad, línea a línea, que se va iluminando mientras suena.
/// Como la letra de una canción: la línea de ahora, entera; las demás, atenuadas.
struct ScoreLinesView: View {
    let score: ScoreFollow
    /// Momento de la pieza, en negras
    let beat: Double
    /// Trozo que se está tocando
    let range: ClosedRange<Double>
    var filter: HandFilter = .both
    /// Para enseñar el resultado en vez de seguir la música
    var marks: ScoreMarks? = nil
    /// Compases que conviene revisar (en negras) y nota elegida, al corregir una lectura
    var doubts: [ClosedRange<Double>] = []
    var selected: ScoreFollow.Note? = nil
    var onNote: ((ScoreFollow.Note) -> Void)? = nil
    /// Número que se escribe en cada nota (para cambiar los dedos)
    var digit: ((ScoreFollow.Note) -> Int?)? = nil
    /// Al tocar una línea, saltar a ella
    var onSelect: ((Double) -> Void)? = nil

    private var current: Int { score.visit(at: max(range.lowerBound, beat)) }

    private var shown: [Int] {
        let first = score.visit(at: range.lowerBound)
        let last = score.visit(at: max(range.lowerBound, range.upperBound - 0.02))
        return Array(first...max(first, last))
    }

    var body: some View {
        let now = current
        GeometryReader { geo in
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 6) {
                        ForEach(shown, id: \.self) { i in
                            ScoreRow(score: score, visit: i, width: geo.size.width - 12,
                                     beat: marks != nil || onNote != nil ? .infinity : i == now ? beat : i < now ? .infinity : -.infinity,
                                     active: marks != nil || onNote != nil || i == now, start: range.lowerBound, end: range.upperBound,
                                     filter: filter, marks: marks, doubts: doubts, selected: selected, onNote: onNote, digit: digit)
                                .contentShape(Rectangle())
                                .onTapGesture { onSelect?(max(range.lowerBound, score.visits[i].beat)) }
                                .id(i)
                        }
                        // Para que la última línea también pueda subir arriba
                        Color.clear.frame(height: max(0, geo.size.height - 120))
                    }
                    .padding(6)
                }
                .onAppear { proxy.scrollTo(now, anchor: .top) }
                .onChange(of: now) { _, line in
                    withAnimation(.easeInOut(duration: 0.35)) { proxy.scrollTo(line, anchor: .top) }
                }
            }
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .environment(\.colorScheme, .light)
        .accessibilityLabel(L("Partitura"))
    }
}

/// Una línea de la partitura con sus notas iluminadas
private struct ScoreRow: View {
    let score: ScoreFollow
    let visit: Int
    let width: CGFloat
    let beat: Double
    let active: Bool
    let start: Double
    let end: Double
    let filter: HandFilter
    let marks: ScoreMarks?
    let doubts: [ClosedRange<Double>]
    let selected: ScoreFollow.Note?
    let onNote: ((ScoreFollow.Note) -> Void)?
    let digit: ((ScoreFollow.Note) -> Int?)?
    @State private var image: UIImage?

    private var line: ScoreFollow.Line { score.lines[score.visits[visit].line] }
    private var scale: CGFloat { max(0.1, min(width / line.width, 8.75 / score.space)) }
    private var inset: CGFloat { (width - line.width * scale) / 2 }

    var body: some View {
        let height = ScoreImages.height(line, scale)
        ZStack {
            if let image {
                Image(uiImage: image).resizable()
            }
            Canvas { context, _ in light(in: context) }
        }
        .frame(width: width, height: height)
        .simultaneousGesture(SpatialTapGesture().onEnded { pick($0.location) }, including: onNote == nil ? .subviews : .all)
        .opacity(active ? 1 : 0.38)
        .animation(.easeInOut(duration: 0.3), value: active)
        .task(id: width) {
            guard width > 20 else { return }
            image = await ScoreImages.shared.image(score, line: score.visits[visit].line, width: width, scale: scale, inset: inset)
        }
    }

    private func rect(_ head: CGRect) -> CGRect {
        CGRect(x: inset + line.prefixWidth * scale + (head.minX - line.rect.minX) * scale, y: (head.minY - line.rect.minY) * scale,
               width: head.width * scale, height: head.height * scale)
    }

    /// La nota más cercana al dedo
    private func pick(_ point: CGPoint) {
        func far(_ note: ScoreFollow.Note) -> CGFloat {
            let r = rect(note.head)
            return hypot(r.midX - point.x, (r.midY - point.y) * 1.4)
        }
        guard let near = score.visits[visit].notes.min(by: { far($0) < far($1) }), far(near) < 34 else { return }
        onNote?(near)
    }

    private func light(in context: GraphicsContext) {
        guard beat > -.infinity else { return }
        let line = line
        let k = scale
        let left = inset + line.prefixWidth * k
        // Compases dudosos, con fondo amarillo
        for doubt in doubts {
            let inside = score.visits[visit].notes.filter { $0.beat >= doubt.lowerBound - 0.01 && $0.beat < doubt.upperBound - 0.01 }.map { rect($0.head) }
            guard let first = inside.first else { continue }
            let box = inside.dropFirst().reduce(first) { $0.union($1) }
            context.fill(Path(roundedRect: CGRect(x: box.minX - 10, y: 2, width: box.width + 20, height: line.rect.height * k - 4), cornerRadius: 8),
                         with: .color(Theme.gold.opacity(0.35)))
        }
        // Primero los halos de lo que suena; encima, las cabezas de color
        var sounding: [(CGRect, Color)] = []
        for note in score.visits[visit].notes where note.beat <= beat + 0.002 && note.beat >= start - 0.01 && note.beat < end && filter.allows(note.hand) {
            let ink = HandInk.of(note.hand)
            let head = CGRect(x: left + (note.head.minX - line.rect.minX) * k, y: (note.head.minY - line.rect.minY) * k,
                              width: note.head.width * k, height: note.head.height * k)
            if onNote != nil {
                let chosen = selected.map { $0.head == note.head && $0.beat == note.beat } ?? false
                if chosen { context.fill(Path(ellipseIn: head.insetBy(dx: -head.width * 0.7, dy: -head.height * 0.9)), with: .color(Theme.felt.opacity(0.35))) }
                if let number = digit?(note) {
                    let r = max(6.5, head.width * 0.6)
                    context.fill(Path(ellipseIn: CGRect(x: head.midX - r, y: head.midY - r, width: 2 * r, height: 2 * r)), with: .color(chosen ? Theme.felt : ink.base))
                    context.draw(Text("\(number)").font(.system(size: r * 1.5, weight: .black, design: .rounded)).foregroundColor(.white),
                                 at: CGPoint(x: head.midX, y: head.midY))
                    continue
                }
                context.fill(Path(ellipseIn: head), with: .color(chosen ? Theme.felt : ink.base))
                continue
            }
            if let marks {
                let wrong = marks.isWrong(note.beat)
                context.fill(Path(ellipseIn: head), with: .color(wrong ? Theme.felt : Theme.leaf))
                if wrong {
                    let r = head.width * 1.25
                    context.stroke(Path(ellipseIn: CGRect(x: head.midX - r, y: head.midY - r, width: 2 * r, height: 2 * r)),
                                   with: .color(Theme.felt), lineWidth: 2.5)
                }
                continue
            }
            if beat < note.beat + max(0.12, note.duration * 0.95) {
                let halo = head.insetBy(dx: -0.45 * head.width, dy: -0.6 * head.height)
                context.fill(Path(ellipseIn: halo), with: .color(ink.base.opacity(0.35)))
                sounding.append((head.insetBy(dx: -0.06 * head.width, dy: -0.06 * head.height), ink.base))
            } else {
                context.fill(Path(ellipseIn: head), with: .color(ink.base))
            }
        }
        for (head, color) in sounding { context.fill(Path(ellipseIn: head), with: .color(color)) }
    }
}

/// Dibuja los trozos del PDF una sola vez, fuera del hilo principal, y los guarda
actor ScoreImages {
    static let shared = ScoreImages()
    private let cache = NSCache<NSString, UIImage>()
    private var documents: [URL: CGPDFDocument] = [:]

    init() { cache.countLimit = 40 }

    /// Alto en píxeles enteros, para que no quede una raya al final
    static func height(_ line: ScoreFollow.Line, _ scale: CGFloat) -> CGFloat {
        (line.rect.height * scale).rounded(.down)
    }

    func image(_ score: ScoreFollow, line index: Int, width: CGFloat, scale: CGFloat, inset: CGFloat) -> UIImage? {
        let key = "\(score.id)-\(index)-\(Int(width))" as NSString
        if let ready = cache.object(forKey: key) { return ready }
        let line = score.lines[index]
        if documents[score.pdfURL] == nil {
            if documents.count > 3 { documents.removeAll() }
            documents[score.pdfURL] = CGPDFDocument(score.pdfURL as CFURL)
        }
        guard let page = documents[score.pdfURL]?.page(at: line.page + 1) else { return nil }
        let box = page.getBoxRect(.cropBox)
        let size = CGSize(width: width, height: Self.height(line, scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            let cg = renderer.cgContext
            cg.setFillColor(gray: 1, alpha: 1)
            cg.fill(CGRect(origin: .zero, size: size))
            func draw(from a: CGFloat, to b: CGFloat, at x: CGFloat) {
                cg.saveGState()
                cg.clip(to: CGRect(x: x, y: 0, width: (b - a) * scale, height: size.height))
                cg.translateBy(x: x - a * scale, y: -line.rect.minY * scale)
                cg.scaleBy(x: scale, y: scale)
                cg.translateBy(x: 0, y: box.height)
                cg.scaleBy(x: 1, y: -1)
                cg.translateBy(x: -box.minX, y: -box.minY)
                cg.drawPDFPage(page)
                cg.restoreGState()
            }
            if let prefix = line.prefix { draw(from: prefix.lowerBound, to: prefix.upperBound, at: inset) }
            draw(from: line.rect.minX, to: line.rect.maxX, at: inset + line.prefixWidth * scale)
        }
        cache.setObject(image, forKey: key)
        return image
    }
}
