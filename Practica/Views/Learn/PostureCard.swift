import SwiftUI

/// La mano de perfil: una bien colocada y los dos errores más típicos
struct PostureCard: View {
    private struct Pose: Identifiable {
        let id: Int
        let title: String
        let text: String
        let good: Bool
        /// Antebrazo, muñeca, nudillos, las dos articulaciones del dedo y la yema
        let points: [CGPoint]
    }

    private let poses: [Pose] = [
        Pose(id: 0, title: "Así", text: "Dedos redondos, tocan con la yema. Muñeca a la altura de las teclas, en línea con el brazo.", good: true,
             points: [CGPoint(x: 118, y: 33), CGPoint(x: 80, y: 35), CGPoint(x: 56, y: 25), CGPoint(x: 38, y: 24), CGPoint(x: 31, y: 37), CGPoint(x: 29, y: 49)]),
        Pose(id: 1, title: "Muñeca hundida", text: "Si cae por debajo del teclado, los dedos hacen toda la fuerza y se cansan.", good: false,
             points: [CGPoint(x: 118, y: 40), CGPoint(x: 82, y: 56), CGPoint(x: 57, y: 43), CGPoint(x: 41, y: 33), CGPoint(x: 32, y: 39), CGPoint(x: 29, y: 49)]),
        Pose(id: 2, title: "Dedos planos", text: "Estirados pierdes control y el pulgar no puede pasar por debajo.", good: false,
             points: [CGPoint(x: 118, y: 38), CGPoint(x: 80, y: 42), CGPoint(x: 58, y: 41), CGPoint(x: 42, y: 43), CGPoint(x: 28, y: 47), CGPoint(x: 17, y: 49)]),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(poses) { pose in
                HStack(spacing: 12) {
                    Canvas { context, size in draw(pose, in: context, size: size) }
                        .frame(width: 130, height: 84)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        Label(pose.title, systemImage: pose.good ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(pose.good ? Theme.green : Color.red)
                        Text(pose.text).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func draw(_ pose: Pose, in parent: GraphicsContext, size: CGSize) {
        var context = parent
        let scale = min(size.width / 106, size.height / 68)
        context.scaleBy(x: scale, y: scale)
        let white = Path(roundedRect: CGRect(x: 2, y: 52, width: 62, height: 10), cornerRadius: 2)
        context.fill(white, with: .color(Color(white: 0.97)))
        context.stroke(white, with: .color(Color(white: 0.6)), lineWidth: 0.8)
        context.fill(Path(roundedRect: CGRect(x: 2, y: 44.5, width: 16, height: 7.5), cornerRadius: 1.5), with: .color(Color(white: 0.14)))

        let p = pose.points
        let radii: [CGFloat] = [8.5, 8, 9, 5.2, 4.2, 3.2]
        let index = limb(p, radii)
        // Otro dedo detrás, un poco más oscuro
        let behind = limb([p[0], p[1], CGPoint(x: p[2].x + 3, y: p[2].y + 1), CGPoint(x: p[3].x + 5, y: p[3].y + 1),
                           CGPoint(x: p[4].x + 6, y: p[4].y + 1), CGPoint(x: p[5].x + 6.5, y: p[5].y)], radii)
        let base = CGPoint(x: p[1].x * 0.7 + p[2].x * 0.3, y: p[1].y * 0.7 + p[2].y * 0.3 + 2)
        let thumb = limb([base, CGPoint(x: p[2].x + 4, y: p[2].y * 0.45 + 25.95), CGPoint(x: p[2].x - 9, y: 47.5)], [6, 4.6, 3.4])

        for (part, color) in [(behind, SkinTone.shadow), (index, SkinTone.fill), (thumb, SkinTone.fill)] {
            context.stroke(part.outline, with: .color(SkinTone.line), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
            context.fill(part.outline, with: .color(color))
        }
        // La base del pulgar se funde con la mano
        context.fill(Path(ellipseIn: CGRect(x: base.x - 6, y: base.y - 6, width: 12, height: 12)), with: .color(SkinTone.fill))

        let tip = index.axis[index.axis.count - 1]
        context.translateBy(x: tip.x, y: tip.y)
        context.rotate(by: .radians(Double(index.angle)))
        let nail = Path(roundedRect: CGRect(x: -3.4, y: 0.6, width: 5.4, height: 2.6), cornerRadius: 1.2)
        context.fill(nail, with: .color(SkinTone.nail))
        context.stroke(nail, with: .color(SkinTone.line.opacity(0.6)), lineWidth: 0.5)
    }

    /// Curva suave que pasa por todos los puntos, con su grosor
    private func limb(_ points: [CGPoint], _ radii: [CGFloat]) -> Limb {
        let n = 8
        var axis: [CGPoint] = []
        var widths: [CGFloat] = []
        func spline(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ u: CGFloat) -> CGFloat {
            let k1: CGFloat = c - a
            let k2: CGFloat = 2 * a - 5 * b + 4 * c - d
            let k3: CGFloat = 3 * b - a - 3 * c + d
            return 0.5 * (2 * b + k1 * u + k2 * u * u + k3 * u * u * u)
        }
        for i in 0..<(points.count - 1) {
            let a = points[max(0, i - 1)], b = points[i], c = points[i + 1], d = points[min(points.count - 1, i + 2)]
            for k in 0..<n {
                let u = CGFloat(k) / CGFloat(n)
                axis.append(CGPoint(x: spline(a.x, b.x, c.x, d.x, u), y: spline(a.y, b.y, c.y, d.y, u)))
                widths.append(radii[i] + (radii[i + 1] - radii[i]) * u)
            }
        }
        axis.append(points[points.count - 1])
        widths.append(radii[radii.count - 1])
        return Limb(axis: axis, radii: widths)
    }
}
