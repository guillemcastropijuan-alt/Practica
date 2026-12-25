import SwiftUI

/// El pedal de resonancia en el tiempo: mientras la barra dorada pasa por la raya, el pie abajo
struct PedalStrip: View {
    let spans: [PedalSpan]
    let beat: Double
    let down: Bool
    /// Negras que se ven por delante
    var ahead = 6.0
    var height: CGFloat = 34

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "shoe.fill")
                .font(.system(size: 15, weight: .black))
                .foregroundStyle(down ? Theme.ebony : Theme.onEbony)
                .frame(width: 44, height: height - 5)
                .offset(y: down ? 3 : 0)
                .background(alignment: .top) {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(down ? Theme.gold : Theme.ebonyKey)
                        .frame(height: height - 5)
                        .offset(y: down ? 3 : 0)
                }
                .frame(height: height, alignment: .top)
                .animation(.easeOut(duration: 0.08), value: down)
            Canvas { context, size in
                let line: CGFloat = 16
                let perBeat = (size.width - line) / ahead
                func x(_ b: Double) -> CGFloat { line + CGFloat(b - beat) * perBeat }
                for span in spans where span.up > beat - 1 && span.down < beat + ahead {
                    let from = max(-6, x(span.down) + 3), to = min(size.width + 6, x(span.up) - 3)
                    guard to > from else { continue }
                    let bar = CGRect(x: from, y: size.height / 2 - 6, width: to - from, height: 12)
                    let now = span.down <= beat && beat < span.up
                    context.fill(Path(roundedRect: bar, cornerRadius: 6), with: .color(Theme.gold.opacity(now ? 1 : 0.55)))
                }
                context.fill(Path(roundedRect: CGRect(x: line - 1.5, y: 4, width: 3, height: size.height - 8), cornerRadius: 1.5), with: .color(.white))
            }
            .background(Theme.ebonyKey)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(down ? L("Pedal pisado") : L("Pedal suelto"))
    }
}
