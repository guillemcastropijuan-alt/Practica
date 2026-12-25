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
        Pose(id: 0, title: L("Así"), text: L("Dedos redondos, tocan con la yema. Muñeca a la altura de las teclas, en línea con el brazo."), good: true,
             points: [CGPoint(x: 118, y: 33), CGPoint(x: 80, y: 34), CGPoint(x: 56, y: 25), CGPoint(x: 39, y: 25), CGPoint(x: 32, y: 37), CGPoint(x: 30, y: 48)]),
        Pose(id: 1, title: L("Muñeca hundida"), text: L("Si cae por debajo del teclado, los dedos hacen toda la fuerza y se cansan."), good: false,
             points: [CGPoint(x: 118, y: 38), CGPoint(x: 82, y: 54), CGPoint(x: 57, y: 43), CGPoint(x: 41, y: 34), CGPoint(x: 33, y: 40), CGPoint(x: 30, y: 48)]),
        Pose(id: 2, title: L("Dedos planos"), text: L("Estirados pierdes control y el pulgar no puede pasar por debajo."), good: false,
             points: [CGPoint(x: 118, y: 38), CGPoint(x: 80, y: 41), CGPoint(x: 58, y: 40), CGPoint(x: 42, y: 42), CGPoint(x: 29, y: 46), CGPoint(x: 18, y: 48)]),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(poses) { pose in
                HStack(spacing: 12) {
                    Canvas { context, size in draw(pose, in: context, size: size) }
                        .frame(width: 130, height: 84)
                        .background(PianoInk.body)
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
        context.fill(Path(roundedRect: CGRect(x: -4, y: 52.5, width: 68, height: 22), cornerRadius: 2), with: .color(PianoInk.ivory))
        context.fill(Path(roundedRect: CGRect(x: -4, y: 43.5, width: 20, height: 9), cornerRadius: 1.5), with: .color(Color(white: 0.36)))

        let p = pose.points
        let radii: [CGFloat] = [8.5, 8, 9, 5.4, 4.7, 4.2]
        // Otro dedo detrás, más oscuro
        let behind = limb([p[0], p[1], CGPoint(x: p[2].x + 3, y: p[2].y + 1), CGPoint(x: p[3].x + 6, y: p[3].y + 1),
                           CGPoint(x: p[4].x + 8, y: p[4].y + 1), CGPoint(x: p[5].x + 9, y: p[5].y)], radii)
        context.fill(behind.outline, with: .color(SkinTone.deep))
        let main = limb(p, radii)
        context.fill(main.outline, with: .color(SkinTone.fill))

        // La parte de abajo, en sombra
        let upper = main.axis.prefix(20).map { CGPoint(x: $0.x + 1, y: $0.y + 2.5) }
        var low = Path()
        low.addLines(upper + [CGPoint(x: main.axis[19].x + 12, y: 95), CGPoint(x: 130, y: 95)])
        low.closeSubpath()
        var inside = context
        inside.clip(to: main.outline)
        inside.fill(low, with: .color(SkinTone.shade))

        let base = CGPoint(x: p[1].x * 0.7 + p[2].x * 0.3, y: p[1].y * 0.7 + p[2].y * 0.3 + 1)
        let thumb = limb([base, CGPoint(x: p[2].x + 4, y: p[2].y * 0.45 + 25.5), CGPoint(x: p[2].x - 8, y: 47.8)], [6.5, 5.2, 4.2])
        context.fill(thumb.outline, with: .color(SkinTone.fill))

        // Manga
        let ink = HandInk.of(.right)
        let slope: CGFloat = (p[0].y - p[1].y) / (p[0].x - p[1].x)
        context.translateBy(x: p[1].x + 14, y: p[1].y + 14 * slope)
        context.rotate(by: .radians(Double(atan(slope))))
        context.fill(Path(roundedRect: CGRect(x: 6, y: -11, width: 60, height: 22), cornerRadius: 2), with: .color(ink.base))
        context.fill(Path(roundedRect: CGRect(x: 0, y: -12.5, width: 13, height: 25), cornerRadius: 2.5), with: .color(ink.cuff))
    }

    /// Curva suave que pasa por todos los puntos, con su grosor
    private func limb(_ points: [CGPoint], _ radii: [CGFloat]) -> Limb {
        let n = 8
        var widths: [CGFloat] = []
        for i in 0..<(points.count - 1) {
            for k in 0..<n { widths.append(radii[i] + (radii[i + 1] - radii[i]) * CGFloat(k) / CGFloat(n)) }
        }
        widths.append(radii[radii.count - 1])
        return Limb(axis: Limb.spline(points, steps: n), radii: widths)
    }
}
