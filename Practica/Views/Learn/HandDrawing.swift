import SwiftUI

/// Colores de la piel, iguales en las dos vistas de la mano
enum SkinTone {
    static let fill = Color(red: 0.925, green: 0.69, blue: 0.49)
    static let shade = Color(red: 0.865, green: 0.61, blue: 0.41)
    static let deep = Color(red: 0.79, green: 0.53, blue: 0.34)
    static let text = Color(red: 0.36, green: 0.2, blue: 0.1)
}

/// Un dedo (o el brazo): eje curvo con un grosor que cambia y la punta redonda
struct Limb {
    let axis: [CGPoint]
    let outline: Path

    init(axis: [CGPoint], radii: [CGFloat]) {
        self.axis = axis
        var left: [CGPoint] = []
        var right: [CGPoint] = []
        let n = axis.count
        for i in 0..<n {
            let a = axis[max(0, i - 1)]
            let b = axis[min(n - 1, i + 1)]
            let dx = b.x - a.x
            let dy = b.y - a.y
            let length = max(0.001, (dx * dx + dy * dy).squareRoot())
            let nx = -dy / length * radii[i]
            let ny = dx / length * radii[i]
            left.append(CGPoint(x: axis[i].x + nx, y: axis[i].y + ny))
            right.append(CGPoint(x: axis[i].x - nx, y: axis[i].y - ny))
        }
        let end = axis[n - 1]
        let before = axis[n - 2]
        let direction: CGFloat = atan2(end.y - before.y, end.x - before.x)
        let r = radii[n - 1]
        for k in 1..<10 {
            let a: CGFloat = direction + .pi / 2 - .pi * CGFloat(k) / 10
            left.append(CGPoint(x: end.x + r * cos(a), y: end.y + r * sin(a)))
        }
        var path = Path()
        path.addLines(left + right.reversed())
        path.closeSubpath()
        outline = path
    }

    /// Curva suave que pasa por todos los puntos
    static func spline(_ points: [CGPoint], steps n: Int = 8) -> [CGPoint] {
        func value(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ u: CGFloat) -> CGFloat {
            let k1: CGFloat = c - a
            let k2: CGFloat = 2 * a - 5 * b + 4 * c - d
            let k3: CGFloat = 3 * b - a - 3 * c + d
            return 0.5 * (2 * b + k1 * u + k2 * u * u + k3 * u * u * u)
        }
        var result: [CGPoint] = []
        for i in 0..<(points.count - 1) {
            let a = points[max(0, i - 1)]
            let b = points[i]
            let c = points[i + 1]
            let d = points[min(points.count - 1, i + 2)]
            for k in 0..<n {
                let u = CGFloat(k) / CGFloat(n)
                result.append(CGPoint(x: value(a.x, b.x, c.x, d.x, u), y: value(a.y, b.y, c.y, d.y, u)))
            }
        }
        result.append(points[points.count - 1])
        return result
    }

    /// Grosor a lo largo del dedo, a partir de unas pocas medidas
    static func width(_ table: [(CGFloat, CGFloat)], at u: CGFloat) -> CGFloat {
        for i in 1..<table.count where u <= table[i].0 {
            let (a, x) = table[i - 1]
            let (b, y) = table[i]
            let v = max(0, min(1, (u - a) / (b - a)))
            return x + (y - x) * v * v * (3 - 2 * v)
        }
        return table[table.count - 1].1
    }
}

/// La mano vista desde arriba, en dibujo plano: sin contornos, con una cara en sombra
/// a la derecha y la manga del color de la mano. La postura la calcula HandPose.
struct HandDrawing {
    private let right: Bool
    private let fingers: [Limb]     // índice a meñique
    private let thumb: Limb
    private let hiddenThumb: [Path] // la parte del pulgar que va por debajo
    private let thumbRoot: Path
    private let web: Path
    private let palm: Path
    private let palmShade: Path
    private let wrist: Path
    private let sleeve: Path
    private let sleeveShade: Path
    private let cuff: Path
    private let cuffShade: Path
    private let under: Bool
    private let down: Set<Int>
    private let w: CGFloat

    /// `place` pasa de la posición en el teclado (en teclas) a la pantalla
    init(hand: Hand, frame: HandTrack.Frame, unit w: CGFloat, place: (CGPoint) -> CGPoint) {
        self.w = w
        let isRight = hand == .right
        right = isRight
        down = frame.down
        let pose = frame.pose
        let tips = frame.tips
        func screen(_ x: CGFloat, _ y: CGFloat) -> CGPoint { place(pose.world(CGPoint(x: x, y: y))) }
        func polygon(_ points: [CGPoint]) -> Path {
            var path = Path()
            path.addLines(points)
            path.closeSubpath()
            return path
        }

        // Índice a meñique
        let table: [(CGFloat, CGFloat)] = [(0, 0.42), (0.35, 0.415), (0.8, 0.375), (1, 0.335)]
        let sizes: [CGFloat] = [1, 1.03, 1, 0.88]
        var made: [Limb] = []
        for i in 0..<4 {
            let a = HandPose.knuckles[i]
            let b = tips[i + 1]
            let dx: CGFloat = b.x - a.x
            let dy: CGFloat = b.y - a.y
            let trim: CGFloat = 1 - 0.08 / max(0.1, (dx * dx + dy * dy).squareRoot())
            var axis: [CGPoint] = []
            var radii: [CGFloat] = []
            for k in 0...12 {
                let u = CGFloat(k) / 12
                axis.append(screen(a.x + dx * u * trim, a.y + dy * u * trim))
                radii.append(w * sizes[i] * Limb.width(table, at: u))
            }
            made.append(Limb(axis: axis, radii: radii))
        }
        fingers = made

        // Pulgar: dos huesos y una articulación que sale hacia fuera
        let base = HandPose.thumbBase
        let end = tips[0]
        let ex: CGFloat = end.x - base.x
        let ey: CGFloat = end.y - base.y
        let distance = max(0.1, (ex * ex + ey * ey).squareRoot())
        let fold: CGFloat = min(1, max(distance * 1.05 / 4.1, 0.5))
        let l1: CGFloat = 1.65 * fold
        let l2: CGFloat = 2.45 * fold
        let cosine: CGFloat = max(-1, min(1, (l1 * l1 + distance * distance - l2 * l2) / (2 * l1 * distance)))
        let direction: CGFloat = atan2(ey, ex) - acos(cosine)
        let joint = CGPoint(x: base.x + l1 * cos(direction), y: base.y + l1 * sin(direction))
        let fx: CGFloat = end.x - joint.x
        let fy: CGFloat = end.y - joint.y
        let thumbPoints = [
            screen(-0.35, 2.5),
            screen(base.x * 0.6 + joint.x * 0.4 + 0.1, base.y * 0.6 + joint.y * 0.4),
            screen(joint.x, joint.y),
            screen(joint.x + fx * 0.5 + fy * 0.04, joint.y + fy * 0.5),
            screen(joint.x + fx * 0.96, joint.y + fy * 0.96),
        ]
        let thumbTable: [(CGFloat, CGFloat)] = [(0, 0.5), (0.2, 0.72), (0.42, 0.56), (0.6, 0.45), (0.85, 0.42), (1, 0.34)]
        let axis = Limb.spline(thumbPoints)
        let last = CGFloat(axis.count - 1)
        let radii: [CGFloat] = axis.indices.map { w * Limb.width(thumbTable, at: CGFloat($0) / last) }
        thumb = Limb(axis: axis, radii: radii)
        let half = axis.count / 2
        thumbRoot = Limb(axis: Array(axis[..<half]), radii: Array(radii[..<half])).outline
        let cut = Int(CGFloat(axis.count) * 0.55)
        let r = radii[cut]
        hiddenThumb = [Limb(axis: Array(axis[cut...]), radii: Array(radii[cut...])).outline,
                       Path(ellipseIn: CGRect(x: axis[cut].x - r, y: axis[cut].y - r, width: 2 * r, height: 2 * r))]
        under = end.x > -1.2

        // Piel entre pulgar e índice
        let from = axis[cut]
        let to = screen(-1.3, 0.55)
        let mx: CGFloat = from.x * 0.35 + to.x * 0.65
        let my: CGFloat = max(from.y, to.y) + 0.5 * w
        var skin = Path()
        skin.move(to: from)
        skin.addCurve(to: to, control1: CGPoint(x: mx, y: my), control2: CGPoint(x: (mx + to.x) / 2, y: my))
        skin.addLine(to: screen(-0.6, 1.8))
        skin.closeSubpath()
        web = skin

        // Palma: rígida; solo el borde de los dedos los sigue
        func along(_ i: Int, _ forward: CGFloat, _ side: CGFloat) -> CGPoint {
            let a = HandPose.polar(i, tips[i]).angle
            let k = HandPose.knuckles[i - 1]
            return screen(k.x + forward * sin(a) + side * cos(a), k.y - forward * cos(a) + side * sin(a))
        }
        var outline: [CGPoint] = [screen(-0.92, 3.2), screen(-1.05, 2.6), screen(-1.30, 1.6), screen(-1.36, 0.7)]
        outline += [along(1, 0.2, -0.42), along(1, 0.62, -0.41), along(1, 0.74, 0), along(1, 0.62, 0.40)]
        outline += [along(2, 0.70, 0), along(2, 0.60, 0.42), along(3, 0.66, 0), along(3, 0.55, 0.40)]
        outline += [along(4, 0.62, 0), along(4, 0.45, 0.375), along(4, 0, 0.41)]
        outline += [screen(1.93, 1.2), screen(1.55, 2.2), screen(1.18, 2.8), screen(1.08, 3.2)]
        palm = polygon(Limb.spline(outline, steps: 5))
        // La luz viene de la izquierda de la pantalla en las dos manos
        if isRight {
            palmShade = polygon([screen(1.35, 0.2), screen(1.12, 1.3), screen(0.55, 2.4), screen(0.45, 3.3), screen(2.6, 3.3), screen(2.6, 0.2)])
        } else {
            palmShade = polygon([screen(-1.0, 0.4), screen(-0.75, 1.3), screen(-0.45, 2.2), screen(-0.4, 3.3), screen(-2.6, 3.3), screen(-2.6, 0.4)])
        }

        // El antebrazo entra desde fuera y gira menos que la mano
        let centre = pose.world(CGPoint(x: 0.08, y: 2.95))
        let tilt: CGFloat = pose.turn * 0.5 - 0.2
        let ac: CGFloat = cos(tilt)
        let sn: CGFloat = sin(tilt)
        func arm(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            place(CGPoint(x: centre.x + x * ac - y * sn, y: centre.y + x * sn + y * ac))
        }
        let d: CGFloat = isRight ? 1 : -1
        wrist = polygon([arm(-0.98, -0.5), arm(0.98, -0.5), arm(1.02, 1), arm(-1.02, 1)])
        sleeve = polygon([arm(-1.42, 1.3), arm(1.42, 1.3), arm(1.75, 9), arm(-1.75, 9)])
        sleeveShade = polygon([arm(0.1 * d, 1.3), arm(1.42 * d, 1.3), arm(1.75 * d, 9), arm(0.1 * d, 9)])
        cuff = polygon([arm(-1.55, 0.35), arm(1.55, 0.35), arm(1.60, 1.75), arm(-1.60, 1.75)])
        cuffShade = polygon([arm(0.1 * d, 0.2), arm(1.58 * d, 0.2), arm(1.62 * d, 1.9), arm(0.1 * d, 1.9)])
    }

    func draw(in context: GraphicsContext, ink: HandInk) {
        drawShadow(in: context)

        context.fill(thumb.outline, with: .color(under ? SkinTone.shade : SkinTone.fill))
        if !under {
            shade(thumb, offset: 0.10, in: context)
            context.fill(web, with: .color(SkinTone.fill))
        }
        // De derecha a izquierda en pantalla: cada dedo tapa la sombra del siguiente
        for finger in right ? fingers.reversed() : fingers {
            context.fill(finger.outline, with: .color(SkinTone.fill))
            shade(finger, offset: 0.12, in: context)
        }
        for part in [wrist, palm, thumbRoot] { context.fill(part, with: .color(SkinTone.fill)) }
        clipped(palmShade, to: palm, SkinTone.shade, in: context)
        if !right { clipped(palmShade, to: thumbRoot, SkinTone.shade, in: context) }
        if under {
            // Se transparenta por dónde pasa el pulgar
            var ghost = context
            ghost.opacity = 0.45
            ghost.drawLayer { layer in
                for part in hiddenThumb { layer.fill(part, with: .color(SkinTone.deep)) }
            }
        }

        number(1, thumb.axis[Int((CGFloat(thumb.axis.count - 1) * 0.88).rounded())], ink, in: context)
        for i in 0..<4 { number(i + 2, fingers[i].axis[10], ink, in: context) }

        context.fill(sleeve, with: .color(ink.base))
        context.fill(sleeveShade, with: .color(ink.deep))
        context.fill(cuff, with: .color(ink.cuff))
        context.stroke(cuff, with: .color(ink.cuff), style: StrokeStyle(lineWidth: 0.3 * w, lineJoin: .round))
        context.fill(cuffShade, with: .color(ink.cuffShade))
    }

    private func drawShadow(in parent: GraphicsContext) {
        var context = parent
        context.translateBy(x: 0.30 * w, y: 0.10 * w)
        context.opacity = 0.22
        context.drawLayer { layer in
            for part in fingers.map(\.outline) + [thumb.outline, palm, wrist] {
                layer.fill(part, with: .color(Color(red: 0.25, green: 0.28, blue: 0.42)))
            }
        }
    }

    private func clipped(_ shape: Path, to area: Path, _ color: Color, in parent: GraphicsContext) {
        var context = parent
        context.clip(to: area)
        context.fill(shape, with: .color(color))
    }

    /// Cara en sombra: la mitad derecha del dedo
    private func shade(_ finger: Limb, offset: CGFloat, in context: GraphicsContext) {
        let first = finger.axis[0]
        let last = finger.axis[finger.axis.count - 1]
        let dx: CGFloat = offset * w
        var points: [CGPoint] = [CGPoint(x: first.x + dx, y: first.y + w)]
        points += finger.axis.map { CGPoint(x: $0.x + dx, y: $0.y) }
        points.append(CGPoint(x: last.x + dx, y: last.y - w))
        points.append(CGPoint(x: last.x + 2 * w, y: last.y - w))
        points.append(CGPoint(x: first.x + 2 * w, y: first.y + w))
        var area = Path()
        area.addLines(points)
        area.closeSubpath()
        clipped(area, to: finger.outline, SkinTone.shade, in: context)
    }

    private func number(_ finger: Int, _ p: CGPoint, _ ink: HandInk, in context: GraphicsContext) {
        let on = down.contains(finger)
        let r = max(5.5, 0.31 * w)
        if on {
            let circle = Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))
            context.fill(circle, with: .color(ink.base))
            context.stroke(circle, with: .color(.white), lineWidth: 1.4)
        }
        let label = Text("\(finger)").font(.system(size: max(8.5, r * 1.4), weight: .bold, design: .rounded))
        context.draw(label.foregroundColor(on ? Color.white : SkinTone.text), at: p)
    }
}
