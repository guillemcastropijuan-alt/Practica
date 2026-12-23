import SwiftUI

/// La mano de perfil: una bien colocada y los dos errores más típicos
struct PostureCard: View {
    private struct Pose: Identifiable {
        let id: Int
        let title: String
        let text: String
        let good: Bool
        /// Codo, muñeca, nudillos, segunda falange y yema
        let points: [CGPoint]
    }

    private let poses: [Pose] = [
        Pose(id: 0, title: "Así", text: "Dedos redondos, tocan con la yema. Muñeca a la altura de las teclas, en línea con el brazo.", good: true,
             points: [CGPoint(x: 104, y: 36), CGPoint(x: 74, y: 37), CGPoint(x: 50, y: 27), CGPoint(x: 35, y: 29), CGPoint(x: 30, y: 49)]),
        Pose(id: 1, title: "Muñeca hundida", text: "Si cae por debajo del teclado, los dedos hacen toda la fuerza y se cansan.", good: false,
             points: [CGPoint(x: 104, y: 50), CGPoint(x: 76, y: 62), CGPoint(x: 52, y: 45), CGPoint(x: 36, y: 37), CGPoint(x: 30, y: 49)]),
        Pose(id: 2, title: "Dedos planos", text: "Estirados pierdes control y el pulgar no puede pasar por debajo.", good: false,
             points: [CGPoint(x: 104, y: 38), CGPoint(x: 74, y: 42), CGPoint(x: 52, y: 42), CGPoint(x: 36, y: 45), CGPoint(x: 20, y: 49)]),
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
        let white = Path(roundedRect: CGRect(x: 4, y: 52, width: 58, height: 9), cornerRadius: 2)
        context.fill(white, with: .color(Color(white: 0.97)))
        context.stroke(white, with: .color(Color(white: 0.6)), lineWidth: 0.8)
        context.fill(Path(roundedRect: CGRect(x: 4, y: 45, width: 24, height: 7), cornerRadius: 1.5), with: .color(Color(white: 0.14)))
        let ink = HandInk.of(.right)
        let widths: [CGFloat] = [12, 11, 7.5, 6.5]
        for (extra, color) in [(CGFloat(1.6), ink.edge), (CGFloat(0), ink.skin)] {
            for i in 0..<4 {
                var line = Path()
                line.move(to: pose.points[i])
                line.addLine(to: pose.points[i + 1])
                context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: widths[i] + extra, lineCap: .round))
            }
        }
    }
}
