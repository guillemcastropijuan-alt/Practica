import SwiftUI

/// Colores de cada mano (fijos: el teclado siempre es claro)
struct HandInk {
    let base: Color
    let skin: Color
    let edge: Color
    let tip: Color
    let deep: Color
    let key: Color

    private init(_ r: Double, _ g: Double, _ b: Double) {
        func tint(_ k: Double) -> Color { Color(red: 1 - (1 - r) * k, green: 1 - (1 - g) * k, blue: 1 - (1 - b) * k) }
        func shade(_ k: Double) -> Color { Color(red: r * k, green: g * k, blue: b * k) }
        base = tint(1)
        skin = tint(0.38)
        edge = shade(0.75)
        tip = tint(0.68)
        deep = shade(0.8)
        key = tint(0.4)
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
        let ink = HandInk.of(track.hand)
        let frame = track.frame(at: beat)
        let d: CGFloat = track.hand == .right ? 1 : -1
        let w = l.white
        let wide = max(9, min(20, w * 0.64))
        let knuckles = l.rain + l.keyHeight + 0.35 * w
        let xs = frame.x.map { l.x($0) }
        let cx = (xs[1] + xs[2] + xs[3] + xs[4]) / 4
        func point(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: cx + d * dx * w, y: knuckles + dy * w) }

        let onWhite: [CGFloat] = [0.83, 0.70, 0.66, 0.69, 0.76]
        let onBlack: [CGFloat] = [0.56, 0.50, 0.47, 0.49, 0.53]
        let tips: [CGPoint] = (0..<5).map { i in
            let depth = onWhite[i] + (onBlack[i] - onWhite[i]) * CGFloat(frame.black[i])
            return CGPoint(x: xs[i], y: l.rain + l.keyHeight * depth + (frame.down.contains(i + 1) ? 2 : 0))
        }
        let roots = [point(-1.75, 1.9), point(-1.25, 0.1), point(-0.42, -0.08), point(0.42, 0.02), point(1.2, 0.3)]

        func finger(_ i: Int) -> Path {
            let a = roots[i], b = tips[i]
            let mid = i == 0
                ? CGPoint(x: (a.x + b.x) / 2 - d * 0.55 * w, y: (a.y + b.y) / 2 + 0.1 * w)
                : CGPoint(x: a.x * 0.45 + b.x * 0.55, y: (a.y + b.y) / 2)
            var path = Path()
            path.move(to: a)
            path.addCurve(to: b, control1: CGPoint(x: a.x + (mid.x - a.x) * 0.7, y: a.y + (mid.y - a.y) * 0.7),
                          control2: CGPoint(x: mid.x + (b.x - mid.x) * 0.3, y: mid.y + (b.y - mid.y) * 0.3))
            return path
        }

        let bottom = l.size.height + 20
        let left = CGPoint(x: roots[1].x - d * 0.38 * w, y: knuckles + 0.1 * w)
        let right = CGPoint(x: roots[4].x + d * 0.38 * w, y: knuckles + 0.35 * w)
        var palm = Path()
        palm.move(to: left)
        palm.addCurve(to: right, control1: CGPoint(x: left.x + d * 0.4 * w, y: knuckles - 0.35 * w),
                      control2: CGPoint(x: right.x - d * 0.6 * w, y: knuckles - 0.35 * w))
        palm.addCurve(to: CGPoint(x: cx + d * 1.05 * w, y: bottom),
                      control1: CGPoint(x: right.x + d * 0.25 * w, y: knuckles + 2 * w), control2: point(1.15, 2.8))
        palm.addLine(to: CGPoint(x: cx - d * 1.15 * w, y: bottom))
        palm.addCurve(to: point(-1.95, 1.7), control1: point(-1.2, 3.2), control2: point(-2.2, 2.6))
        palm.addCurve(to: left, control1: point(-1.8, 1), control2: CGPoint(x: left.x - d * 0.1 * w, y: knuckles + 0.9 * w))
        palm.closeSubpath()

        func style(_ width: CGFloat) -> StrokeStyle { StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round) }
        func number(_ i: Int, _ context: GraphicsContext) {
            let on = frame.down.contains(i + 1)
            let r = wide * 0.5
            let circle = Path(ellipseIn: CGRect(x: tips[i].x - r, y: tips[i].y - r, width: 2 * r, height: 2 * r))
            context.fill(circle, with: .color(on ? ink.base : ink.tip))
            if on { context.stroke(circle, with: .color(.white), lineWidth: 1.6) }
            context.draw(Text("\(i + 1)").font(.system(size: wide * 0.72, weight: .heavy, design: .rounded)).foregroundColor(.white), at: tips[i])
        }

        var context = parent
        context.opacity = 0.93
        context.drawLayer { layer in
            // El pulgar va debajo: así se ve cómo pasa por debajo de la mano
            layer.stroke(finger(0), with: .color(ink.edge), style: style(wide * 1.15 + 2.4))
            layer.stroke(finger(0), with: .color(ink.skin), style: style(wide * 1.15))
            number(0, layer)
            for i in 1..<5 { layer.stroke(finger(i), with: .color(ink.edge), style: style(wide + 2.4)) }
            layer.stroke(palm, with: .color(ink.edge), style: style(2.4))
            for i in 1..<5 { layer.stroke(finger(i), with: .color(ink.skin), style: style(wide)) }
            layer.fill(palm, with: .color(ink.skin))
            for i in 1..<5 { number(i, layer) }
        }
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
