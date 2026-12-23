import SwiftUI

/// Colores de la piel, iguales en las dos vistas de la mano
enum SkinTone {
    static let fill = Color(red: 0.965, green: 0.80, blue: 0.69)
    static let line = Color(red: 0.70, green: 0.47, blue: 0.37)
    static let shadow = Color(red: 0.90, green: 0.68, blue: 0.56)
    static let light = Color(red: 1, green: 0.90, blue: 0.82)
    static let nail = Color(red: 1, green: 0.92, blue: 0.89)
}

/// Un dedo (o el brazo): eje curvo con un grosor que cambia y la punta redonda
struct Limb {
    let axis: [CGPoint]
    let radius: CGFloat         // grosor en la punta
    let angle: CGFloat          // hacia dónde apunta la yema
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
        radius = r
        angle = direction
    }

    static func curve(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint, steps: Int = 16) -> [CGPoint] {
        (0...steps).map { k -> CGPoint in
            let u = CGFloat(k) / CGFloat(steps)
            let v = 1 - u
            let ka: CGFloat = v * v * v
            let kb: CGFloat = 3 * v * v * u
            let kc: CGFloat = 3 * v * u * u
            let kd: CGFloat = u * u * u
            let x: CGFloat = ka * a.x + kb * b.x + kc * c.x + kd * d.x
            let y: CGFloat = ka * a.y + kb * b.y + kc * c.y + kd * d.y
            return CGPoint(x: x, y: y)
        }
    }

    /// Punto del eje a cierta distancia de la yema
    func point(fromTip distance: CGFloat) -> CGPoint {
        var walked: CGFloat = 0
        var last = axis[axis.count - 1]
        for p in axis.dropLast().reversed() {
            let dx = p.x - last.x
            let dy = p.y - last.y
            walked += (dx * dx + dy * dy).squareRoot()
            last = p
            if walked >= distance { break }
        }
        return last
    }
}

/// La mano vista desde arriba, tocando: dedos que se afinan, uñas, nudillos y manga
struct HandDrawing {
    private let fingers: [Limb]     // 0 = pulgar
    private let knuckles: [CGPoint] // del índice al meñique
    private let palm: Path
    private let web: Path           // piel entre pulgar e índice
    private let thumbUnder: Bool
    private let s: CGFloat
    private let centre: CGFloat
    private let wristY: CGFloat
    private let height: CGFloat

    init(tips: [CGPoint], right: Bool, scale s: CGFloat, keysBottom: CGFloat, height: CGFloat) {
        let d: CGFloat = right ? 1 : -1
        let top: CGFloat = keysBottom + 0.55 * s
        let cx: CGFloat = (tips[1].x + tips[2].x + tips[3].x + tips[4].x) / 4
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: cx + d * x * s, y: top + y * s) }

        // Nudillos: siguen un poco a los dedos cuando la mano se abre
        let rest: [CGPoint] = [CGPoint(x: -1.22, y: 0.12), CGPoint(x: -0.42, y: -0.12), CGPoint(x: 0.40, y: -0.02), CGPoint(x: 1.16, y: 0.34)]
        var kn: [CGPoint] = []
        for i in 0..<4 {
            let p = at(rest[i].x, rest[i].y)
            kn.append(CGPoint(x: p.x + 0.22 * (tips[i + 1].x - p.x), y: p.y))
        }

        // Pulgar
        let steps = 16
        let root = at(-0.62, 1.75)
        let tip = tips[0]
        let joint = CGPoint(x: (root.x + tip.x) / 2 - d * 0.34 * s, y: (root.y + tip.y) / 2 + 0.22 * s)
        let c1 = CGPoint(x: root.x + (joint.x - root.x) * 0.9, y: root.y + (joint.y - root.y) * 0.7)
        let c2 = CGPoint(x: joint.x + (tip.x - joint.x) * 0.45 - d * 0.12 * s, y: joint.y + (tip.y - joint.y) * 0.35)
        let thumbAxis = Limb.curve(root, c1, c2, tip, steps: steps)
        let thumbRadii: [CGFloat] = (0...steps).map { k -> CGFloat in
            let u = CGFloat(k) / CGFloat(steps)
            if u < 0.5 { return s * (0.66 - 0.26 * u / 0.5) }
            let bulge: CGFloat = 0.035 * sin((u - 0.5) * 2 * .pi)
            return s * (0.40 + bulge - 0.05 * (u - 0.5) * 2)
        }
        var all = [Limb(axis: thumbAxis, radii: thumbRadii)]

        // Índice a meñique, con la articulación un poco más ancha
        let wide: [CGFloat] = [0.45, 0.46, 0.44, 0.38]
        let thin: [CGFloat] = [0.31, 0.32, 0.31, 0.27]
        for i in 0..<4 {
            let a = CGPoint(x: kn[i].x, y: kn[i].y + 0.5 * s)
            let b = tips[i + 1]
            let q1 = CGPoint(x: a.x + (b.x - a.x) * 0.18, y: a.y + (b.y - a.y) * 0.4)
            let q2 = CGPoint(x: a.x + (b.x - a.x) * 0.92, y: a.y + (b.y - a.y) * 0.62)
            let radii: [CGFloat] = (0...steps).map { k -> CGFloat in
                let u = CGFloat(k) / CGFloat(steps)
                let bump: CGFloat = (u - 0.60) / 0.09
                let dip: CGFloat = (u - 0.42) / 0.12
                let base: CGFloat = wide[i] + (thin[i] - wide[i]) * u
                let detail: CGFloat = 0.028 * exp(-bump * bump) - 0.02 * exp(-dip * dip)
                return s * (base + detail)
            }
            all.append(Limb(axis: Limb.curve(a, q1, q2, b, steps: steps), radii: radii))
        }

        // Palma, hasta la muñeca
        let wrist: CGFloat = min(top + 2.9 * s, height - 15)
        let left = CGPoint(x: kn[0].x - d * 0.42 * s, y: kn[0].y + 0.35 * s)
        let end = CGPoint(x: kn[3].x + d * 0.36 * s, y: kn[3].y + 0.35 * s)
        let wristIn: CGFloat = cx - d * 0.95 * s
        let wristOut: CGFloat = cx + d * 0.95 * s
        var body = Path()
        body.move(to: left)
        for p in kn { body.addLine(to: CGPoint(x: p.x, y: p.y + 0.12 * s)) }
        body.addLine(to: end)
        body.addCurve(to: CGPoint(x: wristOut, y: wrist),
                      control1: CGPoint(x: end.x + d * 0.16 * s, y: top + 1.3 * s), control2: at(1.12, 2))
        body.addLine(to: CGPoint(x: wristOut, y: height + 30))
        body.addLine(to: CGPoint(x: wristIn, y: height + 30))
        body.addLine(to: CGPoint(x: wristIn, y: wrist))
        body.addCurve(to: left, control1: at(-1.15, 2.1), control2: CGPoint(x: left.x - d * 0.05 * s, y: top + 1.3 * s))
        body.closeSubpath()

        // Piel entre el pulgar y el índice
        let m = thumbAxis[9]
        let side = CGPoint(x: kn[0].x - d * 0.30 * s, y: kn[0].y + 0.55 * s)
        let bend = CGPoint(x: m.x * 0.45 + side.x * 0.55, y: m.y * 0.35 + side.y * 0.65 + 0.35 * s)
        var skin = Path()
        skin.move(to: m)
        skin.addCurve(to: side, control1: bend, control2: bend)
        skin.addLine(to: CGPoint(x: kn[0].x + d * 0.2 * s, y: kn[0].y + 1.6 * s))
        skin.addLine(to: at(-0.6, 1.9))
        skin.closeSubpath()

        self.s = s
        self.height = height
        centre = cx
        wristY = wrist
        knuckles = kn
        fingers = all
        palm = body
        web = skin
        thumbUnder = d * (tip.x - left.x) > 0
    }

    func draw(in context: GraphicsContext, ink: HandInk, down: Set<Int>) {
        drawShadow(in: context)
        if thumbUnder {
            // El pulgar pasa por debajo: se dibuja antes y el resto lo tapa
            paint([fingers[0].outline], in: context)
            shade(fingers[0], in: context)
            finish(0, in: context, ink: ink, down: down)
            paint(fingers.dropFirst().map(\.outline) + [palm], in: context)
        } else {
            paint(fingers.map(\.outline) + [palm, web], in: context)
            shade(fingers[0], in: context)
            finish(0, in: context, ink: ink, down: down)
        }
        for finger in fingers.dropFirst() { shade(finger, in: context) }
        drawKnuckles(in: context)
        for i in 1..<5 { finish(i, in: context, ink: ink, down: down) }

        let cuff = CGRect(x: centre - 1.22 * s, y: wristY, width: 2.44 * s, height: height - wristY + 20)
        context.fill(Path(roundedRect: cuff, cornerRadius: 6), with: .color(ink.base))
        let hem = CGRect(x: cuff.minX, y: wristY, width: cuff.width, height: 5)
        context.fill(Path(roundedRect: hem, cornerRadius: 2.5), with: .color(ink.cuff))
    }

    /// Primero todos los bordes y luego la piel: así las partes se funden en una sola mano
    private func paint(_ parts: [Path], in context: GraphicsContext) {
        let style = StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
        for part in parts { context.stroke(part, with: .color(SkinTone.line), style: style) }
        for part in parts { context.fill(part, with: .color(SkinTone.fill)) }
    }

    private func drawShadow(in parent: GraphicsContext) {
        var context = parent
        context.translateBy(x: 1.5, y: 3)
        context.opacity = 0.13
        context.drawLayer { layer in
            for finger in fingers { layer.fill(finger.outline, with: .color(.black)) }
            layer.fill(palm, with: .color(.black))
        }
    }

    private func shade(_ finger: Limb, in context: GraphicsContext) {
        let r = finger.radius
        func side(_ offset: CGFloat, _ width: CGFloat, _ color: Color) {
            var line = Path()
            line.addLines(finger.axis[8..<(finger.axis.count - 1)].map { CGPoint(x: $0.x + offset * r, y: $0.y) })
            context.stroke(line, with: .color(color.opacity(0.5)), style: StrokeStyle(lineWidth: r * width, lineCap: .round, lineJoin: .round))
        }
        side(0.5, 0.42, SkinTone.shadow)
        side(-0.32, 0.22, SkinTone.light)
    }

    private func drawKnuckles(in context: GraphicsContext) {
        for (i, p) in knuckles.enumerated() {
            var arc = Path()
            arc.addArc(center: CGPoint(x: p.x, y: p.y + 0.42 * s), radius: 0.24 * s,
                       startAngle: .degrees(207), endAngle: .degrees(333), clockwise: false)
            context.stroke(arc, with: .color(SkinTone.line.opacity(0.55)), lineWidth: 1.1)
            guard i < 3 else { continue }
            let next = knuckles[i + 1]
            let x = (p.x + next.x) / 2
            let y = (p.y + next.y) / 2
            var crease = Path()
            crease.move(to: CGPoint(x: x, y: y - 0.12 * s))
            crease.addLine(to: CGPoint(x: x * 0.97 + centre * 0.03, y: y + 0.28 * s))
            context.stroke(crease, with: .color(SkinTone.line.opacity(0.7)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        }
    }

    /// Uña y número del dedo
    private func finish(_ i: Int, in parent: GraphicsContext, ink: HandInk, down: Set<Int>) {
        let finger = fingers[i]
        let tip = finger.axis[finger.axis.count - 1]
        let r = finger.radius
        var context = parent
        context.translateBy(x: tip.x, y: tip.y)
        context.rotate(by: .radians(Double(finger.angle) + .pi / 2))
        let nail = Path(roundedRect: CGRect(x: -0.56 * r, y: -0.8 * r, width: 1.12 * r, height: 1.15 * r), cornerRadius: 0.5 * r)
        context.fill(nail, with: .color(SkinTone.nail))
        context.stroke(nail, with: .color(SkinTone.line.opacity(0.55)), lineWidth: 0.8)

        let on = down.contains(i + 1)
        let p = finger.point(fromTip: 0.86 * s)
        let size = max(6.2, 0.29 * s)
        let circle = Path(ellipseIn: CGRect(x: p.x - size, y: p.y - size, width: 2 * size, height: 2 * size))
        parent.fill(circle, with: .color(on ? ink.base : .white))
        parent.stroke(circle, with: .color(on ? .white : ink.base), lineWidth: 1.3)
        let label = Text("\(i + 1)").font(.system(size: size * 1.45, weight: .heavy, design: .rounded)).foregroundColor(on ? .white : ink.edge)
        parent.draw(label, at: p)
    }
}
