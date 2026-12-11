import SwiftUI

// MARK: - Tarjeta

struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

extension View {
    func card() -> some View { modifier(CardModifier()) }
}

// MARK: - Anillo del objetivo

struct GoalRing: View {
    var progress: Double
    var lineWidth: CGFloat = 12

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.accentColor.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(Color.accentColor.gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.6), value: progress)
            if progress >= 1 {
                Image(systemName: "checkmark")
                    .font(.system(size: lineWidth * 1.6, weight: .bold))
                    .foregroundStyle(Color.accentColor)
            }
        }
    }
}

// MARK: - Etiquetas en varias líneas

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var usedWidth: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            usedWidth = max(usedWidth, x - spacing)
        }
        return CGSize(width: proposal.width ?? usedWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

struct TagChip: View {
    let text: String
    var selected: Bool = false

    var body: some View {
        Text(text)
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .foregroundStyle(selected ? Color.white : Color.primary)
            .background(selected ? Color.accentColor : Color(.tertiarySystemFill), in: Capsule())
    }
}

// MARK: - Estrellas

struct StarRating: View {
    let rating: Int
    var size: CGFloat = 12

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= rating ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(i <= rating ? Color.yellow : Color.secondary.opacity(0.4))
            }
        }
    }
}

struct RatingPicker: View {
    @Binding var rating: Int

    var body: some View {
        HStack(spacing: 14) {
            ForEach(1...5, id: \.self) { i in
                Button {
                    rating = (rating == i) ? 0 : i
                } label: {
                    Image(systemName: i <= rating ? "star.fill" : "star")
                        .font(.title2)
                        .foregroundStyle(i <= rating ? Color.yellow : Color.secondary)
                }
                .buttonStyle(.plain)
            }
            Spacer()
            Text(ratingText).foregroundStyle(.secondary).font(.subheadline)
        }
        .padding(.vertical, 4)
    }

    private var ratingText: String {
        switch rating {
        case 1: return "Mal"
        case 2: return "Regular"
        case 3: return "Bien"
        case 4: return "Muy bien"
        case 5: return "Genial"
        default: return "Sin valorar"
        }
    }
}

// MARK: - Datos en cuadritos

struct StatTile: View {
    let title: String
    let value: String
    var systemImage: String? = nil
    var tint: Color = .accentColor

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage).foregroundStyle(tint)
                }
                Text(title).font(.caption).foregroundStyle(.secondary)
            }
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .card()
    }
}

// MARK: - Barra horizontal

struct ShareBar: View {
    let title: String
    let seconds: Int
    let maxSeconds: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).lineLimit(1)
                Spacer()
                Text(Fmt.duration(seconds)).foregroundStyle(.secondary).monospacedDigit()
            }
            .font(.subheadline)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.accentColor.opacity(0.15))
                    Capsule().fill(Color.accentColor)
                        .frame(width: max(6, geo.size.width * CGFloat(seconds) / CGFloat(max(1, maxSeconds))))
                }
            }
            .frame(height: 6)
        }
    }
}

// MARK: - Estado de una pieza

extension PieceStatus {
    var color: Color {
        switch self {
        case .learning: return .blue
        case .polishing: return .orange
        case .mastered: return .green
        }
    }
}

struct StatusBadge: View {
    let status: PieceStatus

    var body: some View {
        Label(status.title, systemImage: status.symbol)
            .font(.caption.weight(.medium))
            .foregroundStyle(status.color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(status.color.opacity(0.12), in: Capsule())
    }
}

// MARK: - Bloqueado por Pro

struct ProLockedCard: View {
    let feature: ProFeature
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Práctica Pro", systemImage: "lock.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.accentColor)
            Text(feature.title).font(.headline)
            Text(feature.detail).font(.subheadline).foregroundStyle(.secondary)
            Button("Ver Práctica Pro", action: action)
                .buttonStyle(.borderedProminent)
        }
        .card()
    }
}
