import SwiftUI

/// Colores de la piel, iguales en las dos vistas de la mano
enum SkinTone {
    static let fill = Color(red: 0.93, green: 0.745, blue: 0.62)
    static let line = Color(red: 0.62, green: 0.40, blue: 0.30)
    static let shadow = Color(red: 0.80, green: 0.58, blue: 0.46)
    static let light = Color(red: 0.985, green: 0.845, blue: 0.74)
    static let nail = Color(red: 0.985, green: 0.86, blue: 0.80)
}

/// Un dedo (o el brazo): eje curvo con un grosor que cambia y la punta redonda
struct Limb {
    let axis: [CGPoint]
    let radius: CGFloat         // grosor en la punta
    let angle: CGFloat          // hacia dónde apunta la yema
    let outline: Path
    /// El mismo contorno sin cerrar en la base
    let open: Path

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
        open = path
        path.closeSubpath()
        outline = path
        radius = r
        angle = direction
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

/// La mano vista desde arriba, con proporciones reales: solo dibuja lo que calcula HandPose
struct HandDrawing {
    private struct Finger {
        let limb: Limb
        let size: CGFloat       // grosor respecto al dedo corazón
        let badge: CGPoint
    }

    private let fingers: [Finger]   // índice a meñique
    private let thumb: Finger
    private let hiddenThumb: Path   // la parte del pulgar que va por debajo
    private let thumbRoot: Path
    private let palm: Path
    private let arm: Path
    private let sleeve: Path
    private let hem: Path
    private let webEdge: Path
    private let back: [CGPoint]     // línea central del dorso
    private let knuckles: [CGPoint]
    private let under: Bool
    private let down: Set<Int>
    private let w: CGFloat
    private var line: CGFloat { max(1, 0.055 * w) }

    /// `place` pasa de la posición en el teclado (en teclas) a la pantalla
    init(frame: HandTrack.Frame, unit w: CGFloat, place: (CGPoint) -> CGPoint) {
        self.w = w
        down = frame.down
        let pose = frame.pose
        let tips = frame.tips
        func screen(_ p: CGPoint) -> CGPoint { place(pose.world(p)) }
        func screen(_ x: CGFloat, _ y: CGFloat) -> CGPoint { place(pose.world(CGPoint(x: x, y: y))) }

        // Índice a meñique
        let table: [(CGFloat, CGFloat)] = [(0, 0.40), (0.28, 0.385), (0.44, 0.35), (0.56, 0.375), (0.72, 0.325), (0.84, 0.325), (1, 0.275)]
        let sizes: [CGFloat] = [1, 1.04, 0.99, 0.84]
        let bows: [CGFloat] = [0.03, 0.012, -0.018, -0.042]
        var made: [Finger] = []
        for i in 0..<4 {
            let a = HandPose.knuckles[i]
            let b = tips[i + 1]
            let dx: CGFloat = b.x - a.x
            let dy: CGFloat = b.y - a.y
            let length = max(0.1, (dx * dx + dy * dy).squareRoot())
            let trim: CGFloat = 1 - 0.12 / length      // la yema redonda sobresale
            var axis: [CGPoint] = []
            var radii: [CGFloat] = []
            for k in 0...18 {
                let u = CGFloat(k) / 18
                let bow: CGFloat = bows[i] * sin(.pi * u)
                axis.append(screen(a.x + (dx * u - dy * bow) * trim, a.y + (dy * u + dx * bow) * trim))
                radii.append(w * sizes[i] * Limb.width(table, at: u))
            }
            made.append(Finger(limb: Limb(axis: axis, radii: radii), size: sizes[i], badge: axis[12]))
        }
        fingers = made

        // Pulgar: dos huesos y una articulación que sale hacia fuera
        let base = HandPose.thumbBase
        let end = tips[0]
        let ex: CGFloat = end.x - base.x
        let ey: CGFloat = end.y - base.y
        let distance = max(0.1, (ex * ex + ey * ey).squareRoot())
        let fold: CGFloat = min(1, max(distance * 1.035 / 4.7, 0.5))
        let l1: CGFloat = 1.95 * fold
        let l2: CGFloat = 2.75 * fold
        let cosine: CGFloat = max(-1, min(1, (l1 * l1 + distance * distance - l2 * l2) / (2 * l1 * distance)))
        let direction: CGFloat = atan2(ey, ex) - acos(cosine)
        let joint = CGPoint(x: base.x + l1 * cos(direction), y: base.y + l1 * sin(direction))
        let fx: CGFloat = end.x - joint.x
        let fy: CGFloat = end.y - joint.y
        let thumbPoints = [
            screen(-0.40, 3.3),
            screen(base.x * 0.75 + joint.x * 0.25 + 0.2, base.y * 0.75 + joint.y * 0.25),
            screen(joint),
            screen(joint.x + fx * 0.54 + fy * 0.05, joint.y + fy * 0.54 - fx * 0.05),
            screen(joint.x + fx * 0.96, joint.y + fy * 0.96),
        ]
        let thumbTable: [(CGFloat, CGFloat)] = [(0, 0.55), (0.12, 0.74), (0.25, 0.78), (0.40, 0.60), (0.52, 0.46), (0.62, 0.425), (0.74, 0.44), (0.86, 0.40), (1, 0.31)]
        let axis = Limb.spline(thumbPoints)
        let last = CGFloat(axis.count - 1)
        let radii: [CGFloat] = axis.indices.map { w * Limb.width(thumbTable, at: CGFloat($0) / last) }
        thumb = Finger(limb: Limb(axis: axis, radii: radii), size: 1.13, badge: axis[Int((last * 0.86).rounded())])
        let cut = Int(CGFloat(axis.count) * 0.46)
        hiddenThumb = Limb(axis: Array(axis[cut...]), radii: Array(radii[cut...])).open
        let inset: CGFloat = max(1, 0.055 * w) * 0.55
        thumbRoot = Limb(axis: Array(axis[..<cut]), radii: radii[..<cut].map { max(0.1, $0 - inset) }).outline
        under = end.x > -1.25

        // Piel entre pulgar e índice
        let from = axis[Int(CGFloat(axis.count) * 0.56)]
        let to = screen(-1.32, 0.55)
        let mx: CGFloat = from.x * 0.4 + to.x * 0.6
        let my: CGFloat = max(from.y, to.y) + 0.55 * w
        var web = Path()
        web.move(to: from)
        web.addCurve(to: to, control1: CGPoint(x: mx, y: my), control2: CGPoint(x: (mx + to.x) / 2, y: my))
        web.addLine(to: screen(-0.7, 2.2))
        web.closeSubpath()
        webEdge = web

        // Palma: rígida; solo las comisuras siguen a los dedos
        func along(_ i: Int, _ forward: CGFloat, _ side: CGFloat) -> CGPoint {
            let a = HandPose.polar(i, tips[i]).angle
            let k = HandPose.knuckles[i - 1]
            return CGPoint(x: k.x + forward * sin(a) + side * cos(a), y: k.y - forward * cos(a) + side * sin(a))
        }
        var outline: [CGPoint] = [CGPoint(x: -1.0, y: 3.95), CGPoint(x: -1.08, y: 3.3), CGPoint(x: -1.30, y: 1.9), CGPoint(x: -1.35, y: 0.8),
                                  along(1, 0.25, -0.41), along(1, 0.9, -0.36)]
        for i in 1...3 {
            let p = along(i, 0.86, 0.30)
            let q = along(i + 1, 0.86, -0.30)
            outline.append(along(i, 1, 0))
            outline.append(CGPoint(x: (p.x + q.x) / 2, y: (p.y + q.y) / 2 + 0.05))
        }
        outline += [along(4, 0.95, 0), along(4, 0.7, 0.30), along(4, 0.1, 0.38)]
        outline += [CGPoint(x: 1.98, y: 1.3), CGPoint(x: 1.72, y: 2.5), CGPoint(x: 1.30, y: 3.35), CGPoint(x: 1.14, y: 3.95)]
        var body = Path()
        body.addLines(Limb.spline(outline.map { screen($0) }, steps: 5))
        body.closeSubpath()
        palm = body

        // Antebrazo: gira menos que la mano
        let wrist = pose.world(CGPoint(x: 0.1, y: 3.75))
        let ac = cos(pose.turn * 0.45), sn = sin(pose.turn * 0.45)
        func limbPoint(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            place(CGPoint(x: wrist.x + x * ac - y * sn, y: wrist.y + x * sn + y * ac))
        }
        func polygon(_ points: [CGPoint]) -> Path {
            var path = Path()
            path.addLines(points)
            path.closeSubpath()
            return path
        }
        arm = polygon([limbPoint(-0.95, -0.6), limbPoint(0.95, -0.6), limbPoint(1.1, 0.1), limbPoint(1.2, 1), limbPoint(1.42, 4),
                       limbPoint(-1.42, 4), limbPoint(-1.2, 1), limbPoint(-1.1, 0.1)])
        sleeve = polygon([limbPoint(-1.32, 1.15), limbPoint(1.32, 1.15), limbPoint(1.7, 9), limbPoint(-1.7, 9)])
        hem = polygon([limbPoint(-1.32, 1.12), limbPoint(1.32, 1.12), limbPoint(1.33, 1.3), limbPoint(-1.33, 1.3)])

        back = [screen(0.25, 1.0), screen(0.15, 2.6)]
        knuckles = HandPose.knuckles.map { screen($0.x, $0.y + 0.1) }
    }

    func draw(in context: GraphicsContext, ink: HandInk) {
        drawShadow(in: context)
        let edge = StrokeStyle(lineWidth: 2 * line, lineCap: .round, lineJoin: .round)
        if !under {
            context.stroke(webEdge, with: .color(SkinTone.line), style: edge)
            context.fill(webEdge, with: .color(SkinTone.fill))
        }
        // El pulgar va debajo de la mano, y luego su base se funde con la palma
        context.stroke(thumb.limb.outline, with: .color(SkinTone.line), style: edge)
        context.fill(thumb.limb.outline, with: .color(SkinTone.fill))
        glow(thumb.limb.axis[15..<(thumb.limb.axis.count - 1)], width: 0.42 * w, in: context)
        crease(thumb, at: 0.75, double: true, in: context)
        nail(thumb, radius: 0.31 * w, in: context)

        let parts = fingers.map(\.limb.outline) + [palm, arm]
        for part in parts { context.stroke(part, with: .color(SkinTone.line), style: edge) }
        for part in parts { context.fill(part, with: .color(SkinTone.fill)) }
        context.fill(thumbRoot, with: .color(SkinTone.fill))

        let shine: [(CGFloat, Double)] = [(2.6, 0.16), (1.8, 0.18), (1, 0.2)]
        for (width, alpha) in shine { stroke(back[...], width * w, SkinTone.light.opacity(alpha), in: context) }
        for (i, finger) in fingers.enumerated() {
            let r = 0.36 * w * finger.size
            glow(finger.limb.axis[3..<18], width: r, in: context)
            let shades: [(CGFloat, Double)] = [(0.34, 0.07), (0.24, 0.08), (0.14, 0.09)]
            for (size, alpha) in shades { context.fill(circle(knuckles[i], size * w), with: .color(SkinTone.shadow.opacity(alpha))) }
            crease(finger, at: 0.55, double: true, in: context)
            crease(finger, at: 0.80, double: false, in: context)
            nail(finger, radius: 0.275 * w * finger.size, in: context)
        }
        if under {
            context.stroke(hiddenThumb, with: .color(SkinTone.line.opacity(0.75)),
                           style: StrokeStyle(lineWidth: line, lineCap: .round, dash: [0.16 * w, 0.14 * w]))
        }
        number(1, thumb.badge, ink, in: context)
        for i in 0..<4 { number(i + 2, fingers[i].badge, ink, in: context) }
        context.fill(sleeve, with: .color(ink.base))
        context.fill(hem, with: .color(ink.cuff))
    }

    private func circle(_ p: CGPoint, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))
    }

    private func stroke(_ points: ArraySlice<CGPoint>, _ width: CGFloat, _ color: Color, in context: GraphicsContext) {
        var path = Path()
        path.addLines(Array(points))
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    /// Luz en el centro del dedo, para que se vea redondo
    private func glow(_ points: ArraySlice<CGPoint>, width: CGFloat, in context: GraphicsContext) {
        stroke(points, width * 1.25, SkinTone.light.opacity(0.28), in: context)
        stroke(points, width * 0.8, SkinTone.light.opacity(0.3), in: context)
        stroke(points, width * 0.4, SkinTone.light.opacity(0.35), in: context)
    }

    private func drawShadow(in parent: GraphicsContext) {
        var context = parent
        context.translateBy(x: 0.06 * w, y: 0.16 * w)
        context.opacity = 0.16
        context.drawLayer { layer in
            for part in fingers.map(\.limb.outline) + [thumb.limb.outline, palm, arm] { layer.fill(part, with: .color(.black)) }
        }
    }

    /// Arrugas de las articulaciones
    private func crease(_ finger: Finger, at u: CGFloat, double: Bool, in context: GraphicsContext) {
        let axis = finger.limb.axis
        let k = Int((u * CGFloat(axis.count - 1)).rounded())
        let a = axis[k - 1]
        let b = axis[k + 1]
        let length = max(0.001, hypot(b.x - a.x, b.y - a.y))
        let tx: CGFloat = (b.x - a.x) / length
        let ty: CGFloat = (b.y - a.y) / length
        let half: CGFloat = 0.36 * w * finger.size * (double ? 0.62 : 0.37)
        let offsets: [CGFloat] = double ? [-0.07, 0.07] : [0]
        for offset in offsets {
            let cx: CGFloat = axis[k].x + tx * offset * w
            let cy: CGFloat = axis[k].y + ty * offset * w
            var path = Path()
            path.move(to: CGPoint(x: cx - ty * half, y: cy + tx * half))
            path.addQuadCurve(to: CGPoint(x: cx + ty * half, y: cy - tx * half),
                              control: CGPoint(x: cx + tx * 0.08 * w, y: cy + ty * 0.08 * w))
            context.stroke(path, with: .color(SkinTone.line.opacity(0.42)), style: StrokeStyle(lineWidth: line * 0.7, lineCap: .round))
        }
    }

    private func nail(_ finger: Finger, radius r: CGFloat, in parent: GraphicsContext) {
        let tip = finger.limb.axis[finger.limb.axis.count - 1]
        var context = parent
        context.translateBy(x: tip.x, y: tip.y)
        context.rotate(by: .radians(Double(finger.limb.angle) + .pi / 2))
        let shape = Path(roundedRect: CGRect(x: -0.6 * r, y: -0.72 * r, width: 1.2 * r, height: 1.25 * r), cornerRadius: 0.55 * r)
        context.fill(shape, with: .color(SkinTone.nail))
        context.stroke(shape, with: .color(SkinTone.line.opacity(0.45)), lineWidth: line * 0.6)
    }

    private func number(_ finger: Int, _ p: CGPoint, _ ink: HandInk, in context: GraphicsContext) {
        let on = down.contains(finger)
        let r = max(5.5, 0.30 * w)
        if on || (finger == 1 && under) {
            context.fill(circle(p, r), with: .color(on ? ink.base : Color.white))
            context.stroke(circle(p, r), with: .color(on ? Color.white : SkinTone.line), lineWidth: 1.2)
        }
        let color = on ? Color.white : Color(red: 0.36, green: 0.2, blue: 0.13)
        context.draw(Text("\(finger)").font(.system(size: max(8.5, r * 1.4), weight: .bold, design: .rounded)).foregroundColor(color), at: p)
    }
}
