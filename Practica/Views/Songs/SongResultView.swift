import SwiftUI

/// Cómo ha salido: la partitura en verde, los fallos en rojo y qué repasar
struct SongResultView: View {
    let song: Playable
    let data: PlayableData
    let result: SongResult
    let hasNext: Bool
    let onReview: (Int) -> Void
    let onAgain: () -> Void
    let onClose: () -> Void
    let onNext: (JourneyStep) -> Void

    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro

    @Environment(\.verticalSizeClass) private var vertical

    private var firstError: Double? { result.errors.keys.min() }

    var body: some View {
        let next = hasNext && result.ratio >= 0.7 ? store.nextStep(after: song.id, pro: pro.canUse(.library)) : nil
        VStack(spacing: 0) {
            LessonTopBar(progress: 1, context: L("Acaba de tocar «{0}».", song.title), onClose: onClose)
            let stack = vertical == .compact ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            stack {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text(title).heavy(.title).minimumScaleFactor(0.7).lineLimit(1).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    StarRow(stars: result.stars, size: 28)
                }
                if let score = data.score {
                    ScoreLinesView(score: score, beat: firstError ?? 0, range: 0...max(0.1, data.clip.length),
                                   filter: result.filter, marks: ScoreMarks(result.errors.keys))
                        .frame(maxHeight: .infinity)
                        .padding(8)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .keyShape(.white, radius: 26, edge: 6)
                } else {
                    Spacer(minLength: 0)
                }
                Text(explanation)
                    .strong(.title3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 24)
            .padding(.top, 18)

            VStack(spacing: 12) {
                if let next {
                    Button(L("Seguir el camino")) { onNext(next) }.buttonStyle(KeyButtonStyle(tone: .red))
                }
                if let beat = firstError {
                    Button(L("Repasar ese trozo")) { onReview(data.chunk(at: beat)) }
                        .buttonStyle(KeyButtonStyle(tone: next == nil ? .red : .white))
                }
                Button(L("Tocarla otra vez"), action: onAgain)
                    .buttonStyle(KeyButtonStyle(tone: next == nil && firstError == nil ? .red : .white))
            }
            .padding(24)
            .frame(maxWidth: vertical == .compact ? 300 : .infinity)
            }
        }
        .background(Theme.background.ignoresSafeArea())
    }

    private var title: String {
        if result.errors.isEmpty { return L("¡Perfecta!") }
        if result.ratio >= 0.85 { return L("¡Casi perfecta!") }
        return result.ratio >= 0.7 ? L("¡Muy bien!") : L("¡Vas por buen camino!")
    }

    private var explanation: String {
        let score = L("{0} de {1} notas bien.", result.good, result.total)
        guard let beat = firstError, let played = result.errors[beat] else { return score }
        guard result.errors.count == 1 else { return score + L(" Las rojas son las que hay que repasar.") }
        let right = data.clip.notes.filter { abs($0.beat - beat) < 0.001 && result.filter.allows($0.hand) }
            .map { NoteNames.name($0.midi) }.joined(separator: " y ")
        return score + L(" En la que está en rojo tocaste {0} y era {1}.", NoteNames.name(played), right)
    }
}
