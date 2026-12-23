import SwiftUI

/// Colores de cada mano (fijos: el teclado siempre es claro)
struct HandInk {
    let base: Color
    let edge: Color
    let deep: Color
    let key: Color
    let cuff: Color

    private init(_ r: Double, _ g: Double, _ b: Double) {
        func tint(_ k: Double) -> Color { Color(red: 1 - (1 - r) * k, green: 1 - (1 - g) * k, blue: 1 - (1 - b) * k) }
        func shade(_ k: Double) -> Color { Color(red: r * k, green: g * k, blue: b * k) }
        base = tint(1)
        edge = shade(0.75)
        deep = shade(0.8)
        key = tint(0.4)
        cuff = tint(0.7)
    }

    private static let right = HandInk(0.498, 0.467, 0.867)
    private static let left = HandInk(0.114, 0.62, 0.459)
    static func of(_ hand: Hand) -> HandInk { hand == .right ? right : left }
}

/// Teclado visto desde arriba con las manos encima en un instante concreto.
/// Arriba caen las próximas notas con el número del dedo que las toca.
struct HandStage: View {
    let clip: HandClip
    let beat: Double
    var filter: HandFilter = .both
    var height: CGFloat = 285
    var showFalling = true
    /// Recorridos ya calculados (si no, se calculan al dibujar)
    var tracks: [Hand: HandTrack]? = nil
    /// Modo espera: teclas que tocan ahora y la última equivocada
    var targets: [HandNote] = []
    var wrongKey: Int? = nil
    var onTap: ((Int) -> Void)? = nil

    var body: some View {
        let list = visibleTracks
        GeometryReader { geo in
            let layout = StageLayout(tracks: list, beat: beat, size: geo.size, falling: showFalling)
            Canvas { context, _ in
                draw(list, layout, in: &context)
            }
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { tap in
                if let midi = layout.key(at: tap.location) { onTap?(midi) }
            })
        }
        .frame(height: height)
        .background(Color.white)
        .environment(\.colorScheme, .light)
        .accessibilityLabel("Teclado con las manos")
    }

    private var visibleTracks: [HandTrack] {
        // La izquierda primero: si se cruzan, la derecha queda encima
        [Hand.left, .right].filter { filter.allows($0) }.compactMap { (hand: Hand) -> HandTrack? in
            if let tracks { return tracks[hand] }
            return HandTrack(clip: clip, hand: hand)
        }
    }

    // MARK: Dibujo

    private func draw(_ list: [HandTrack], _ l: StageLayout, in context: inout GraphicsContext) {
        if l.rain > 0 { drawFalling(list, l, in: context) }
        drawKeys(list, l, in: context)
        for track in list { drawHand(track, l, in: context) }
    }

    private func drawFalling(_ list: [HandTrack], _ l: StageLayout, in parent: GraphicsContext) {
        var context = parent
        let area = CGRect(x: 0, y: 0, width: l.size.width, height: l.rain)
        context.clip(to: Path(area))
        context.fill(Path(area), with: .color(Color(red: 0.96, green: 0.95, blue: 1)))
        for track in list {
            let ink = HandInk.of(track.hand)
            for note in track.notes {
                let bottom = l.rain * CGFloat(1 - (note.beat - beat) / l.look)
                let tall = max(17, CGFloat(note.duration / l.look) * l.rain - 2)
                guard bottom > 0, bottom - tall < l.rain - 12 else { continue }
                let black = HandClip.isBlack(note.midi)
                let width = l.white * (black ? 0.62 : 0.84)
                let x = l.x(HandTrack.unit(note.midi))
                context.fill(Path(roundedRect: CGRect(x: x - width / 2, y: bottom - tall, width: width, height: tall), cornerRadius: 5),
                             with: .color(black ? ink.deep : ink.base))
                context.draw(Text("\(note.finger)").font(.system(size: 13, weight: .heavy, design: .rounded)).foregroundColor(.white),
                             at: CGPoint(x: x, y: min(bottom, l.rain) - 8.5))
            }
        }
    }

    private func drawKeys(_ list: [HandTrack], _ l: StageLayout, in context: GraphicsContext) {
        var pressed: [Int: Hand] = [:]
        for track in list {
            for note in track.notes where note.beat <= beat + 0.0001 && beat < note.beat + note.duration * 0.92 {
                pressed[note.midi] = track.hand
            }
        }
        let line = Color(white: 0.72)
        for midi in l.keys where !HandClip.isBlack(midi) {
            let rect = l.rect(midi)
            var fill = Color.white
            if let hand = pressed[midi] { fill = HandInk.of(hand).key }
            if wrongKey == midi { fill = Color(red: 1, green: 0.6, blue: 0.6) }
            let path = Path(roundedRect: rect, cornerRadius: 4)
            context.fill(path, with: .color(fill))
            context.stroke(path, with: .color(line), lineWidth: 1)
        }
        for midi in l.keys where HandClip.isBlack(midi) {
            var fill = Color(white: 0.14)
            if let hand = pressed[midi] { fill = HandInk.of(hand).base }
            if wrongKey == midi { fill = .red }
            context.fill(Path(roundedRect: l.rect(midi), cornerRadius: 3), with: .color(fill))
        }
        // Nombre de los do, en la parte de arriba para que la mano no los tape
        for midi in l.keys where midi % 12 == 0 {
            context.draw(Text(midi == 60 ? "do\ncentral" : "do").font(.system(size: 7.5, weight: .bold)).foregroundColor(Color(white: 0.45)),
                         at: CGPoint(x: l.rect(midi).midX - l.white * 0.12, y: l.rain + 10))
        }
        // Lo que hay que tocar ahora
        for note in targets where filter.allows(note.hand) {
            let rect = l.rect(note.midi).insetBy(dx: 1.5, dy: 1.5)
            context.stroke(Path(roundedRect: rect, cornerRadius: 4), with: .color(HandInk.of(note.hand).edge), lineWidth: 3)
        }
    }

    private func drawHand(_ track: HandTrack, _ l: StageLayout, in parent: GraphicsContext) {
        let frame = track.frame(at: beat)
        let onWhite: [CGFloat] = [0.86, 0.70, 0.65, 0.69, 0.78]
        let onBlack: [CGFloat] = [0.56, 0.50, 0.47, 0.49, 0.53]
        var tips: [CGPoint] = []
        for i in 0..<5 {
            let depth = onWhite[i] + (onBlack[i] - onWhite[i]) * CGFloat(frame.black[i])
            let press: CGFloat = frame.down.contains(i + 1) ? 2 : 0
            tips.append(CGPoint(x: l.x(frame.x[i]), y: l.rain + l.keyHeight * depth + press))
        }
        let drawing = HandDrawing(tips: tips, right: track.hand == .right, scale: min(l.white, 30),
                                  keysBottom: l.rain + l.keyHeight, height: l.size.height)
        drawing.draw(in: parent, ink: HandInk.of(track.hand), down: frame.down)
    }
}

/// Medidas del teclado: qué trozo se ve y dónde cae cada tecla
struct StageLayout {
    let size: CGSize
    let rain: CGFloat           // alto de la zona de notas que caen
    let keyHeight: CGFloat
    let white: CGFloat          // ancho de una tecla blanca
    let origin: Double          // primera tecla visible, en teclas blancas
    let look: Double            // cuántos tiempos se ven venir

    init(tracks: [HandTrack], beat: Double, size: CGSize, falling: Bool) {
        self.size = size
        rain = falling ? size.height * 0.26 : 0
        keyHeight = (size.height - rain) * 0.56
        let low = (tracks.map(\.minX).min() ?? 28).rounded(.down) - 1
        var high = (tracks.map(\.maxX).max() ?? 36).rounded(.up) + 1
        high = max(high, low + 12)
        let visible = min(high - low, tracks.count == 1 ? 15 : 24)
        white = max(1, size.width) / CGFloat(visible)
        if high - low > visible {
            // El teclado se desliza con la mano, sin perderla de vista
            var sum = 0.0, count = 0.0, minX = Double.infinity, maxX = -Double.infinity
            for track in tracks {
                for offset in -3...3 {
                    sum += track.center(at: beat + Double(offset) * 0.5)
                    count += 1
                }
                let now = track.frame(at: beat).x
                minX = min(minX, now.min() ?? 0)
                maxX = max(maxX, now.max() ?? 0)
            }
            var start = max(low, min(high - visible, sum / max(1, count) - visible / 2))
            start = min(start, minX - 1)
            start = max(start, maxX + 1 - visible)
            origin = start
        } else {
            origin = low
        }
        let gap = tracks.map(\.typicalGap).min() ?? 1
        look = max(1, min(3, gap * Double(rain) / 19))
    }

    func x(_ unit: Double) -> CGFloat { CGFloat(unit - origin) * white }

    /// Teclas que se ven
    var keys: [Int] {
        let last = origin + Double(size.width / white)
        return (0...127).filter {
            let u = HandTrack.unit($0)
            return u > origin - 0.6 && u < last + 0.6
        }
    }

    func rect(_ midi: Int) -> CGRect {
        let center = x(HandTrack.unit(midi))
        if HandClip.isBlack(midi) {
            return CGRect(x: center - white * 0.3, y: rain, width: white * 0.6, height: keyHeight * 0.6)
        }
        return CGRect(x: center - white / 2 + 0.5, y: rain, width: max(1, white - 1), height: keyHeight)
    }

    func key(at point: CGPoint) -> Int? {
        guard point.y >= rain else { return nil }
        let visible = keys
        // Debajo del teclado (sobre la mano) también cuenta, como tecla blanca
        let spot = CGPoint(x: point.x, y: min(point.y, rain + keyHeight - 1))
        return visible.first { HandClip.isBlack($0) && rect($0).contains(spot) }
            ?? visible.first { !HandClip.isBlack($0) && rect($0).insetBy(dx: -0.5, dy: 0).contains(spot) }
    }
}
