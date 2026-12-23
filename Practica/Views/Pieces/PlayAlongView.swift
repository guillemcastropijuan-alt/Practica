import SwiftUI

/// Los cuatro pasos para aprender un fragmento
enum FragmentStep: String, CaseIterable, Identifiable {
    case watch = "Mira", right = "Derecha", left = "Izquierda", both = "Juntas"
    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .watch: return "eye.fill"
        case .right: return "hand.raised.fill"
        case .left: return "hand.raised.fill"
        case .both: return "hands.clap.fill"
        }
    }

    var filter: HandFilter {
        switch self {
        case .right: return .right
        case .left: return .left
        case .watch, .both: return .both
        }
    }

    var help: String {
        switch self {
        case .watch: return "Dale a ▶︎ y mira entero cómo se mueven las manos. Las notas caen con el número del dedo que las toca."
        case .right: return "Solo la derecha. Mírala, coloca los dedos igual y pulsa «Tócala tú»: la app te espera en cada nota y toca la izquierda por ti."
        case .left: return "Ahora la izquierda sola, igual de lento. La app toca la derecha."
        case .both: return "Las dos a la vez, muy lento. Fíjate en qué notas caen juntas y pulsa «Tócala tú»."
        }
    }
}

/// Aprender una pieza de la biblioteca con la app: fragmento a fragmento, viendo las manos
struct PlayAlongView: View {
    let item: LibraryPiece
    @Environment(Store.self) private var store
    @State private var midi: MIDINotes?
    @State private var loaded = false
    @State private var fragment = 0
    @State private var step: FragmentStep = .watch
    @State private var clip: HandClip?
    @State private var message: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let midi, let clip {
                    let parts = midi.fragments()
                    fragmentBar(parts)
                    stepBar(clip)
                    Text(step.help).font(.subheadline).foregroundStyle(.secondary)
                    HandGuideView(clip: clip, filter: step.filter,
                                  onWaitFinished: { mistakes, total in finished(mistakes, total) },
                                  onWatched: { if step == .watch { complete() } })
                        .id("\(fragment)-\(step.rawValue)")
                    if let message {
                        Label(message, systemImage: isDone(step) ? "checkmark.seal.fill" : "arrow.counterclockwise")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(isDone(step) ? Theme.green : Theme.amberText)
                    }
                    if isDone(step) {
                        Button(nextTitle(parts.count)) { goNext(parts.count) }
                            .buttonStyle(PillButtonStyle(color: Theme.green))
                    }
                    Text("La digitación la calcula la app buscando la más cómoda\(PieceGuides.guide(for: item.id) == nil ? "" : "; en los primeros compases es la de la clase guiada"). Si tu partitura o tu profesor marcan otros dedos, usa esos.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if loaded {
                    Text("Esta pieza no tiene archivo de notas, así que no se puede tocar con la app.")
                        .foregroundStyle(.secondary)
                } else {
                    ProgressView("Preparando las manos…")
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(16)
        }
        .themedBackground()
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    // MARK: Partes de la pantalla

    private func fragmentBar(_ parts: [(first: Int, last: Int)]) -> some View {
        let done = parts.indices.filter { store.isFragmentDone(item.id, $0) }.count
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button { open(fragment - 1) } label: { Image(systemName: "chevron.left").frame(width: 40, height: 40) }
                    .disabled(fragment == 0)
                    .accessibilityLabel("Fragmento anterior")
                Menu {
                    ForEach(parts.indices, id: \.self) { i in
                        Button {
                            open(i)
                        } label: {
                            if store.isFragmentDone(item.id, i) {
                                Label("Compases \(parts[i].first + 1)-\(parts[i].last)", systemImage: "checkmark")
                            } else {
                                Text("Compases \(parts[i].first + 1)-\(parts[i].last)")
                            }
                        }
                    }
                } label: {
                    VStack(spacing: 1) {
                        Text("Compases \(parts[fragment].first + 1)-\(parts[fragment].last)")
                            .font(.headline)
                            .foregroundStyle(Theme.purpleDark)
                        Text("Fragmento \(fragment + 1) de \(parts.count)").font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                Button { open(fragment + 1) } label: { Image(systemName: "chevron.right").frame(width: 40, height: 40) }
                    .disabled(fragment >= parts.count - 1)
                    .accessibilityLabel("Fragmento siguiente")
            }
            ProgressView(value: Double(done), total: Double(max(1, parts.count))).tint(Theme.green)
            Text("\(done) de \(parts.count) fragmentos aprendidos").font(.caption).foregroundStyle(.secondary)
        }
    }

    private func stepBar(_ clip: HandClip) -> some View {
        HStack(spacing: 8) {
            ForEach(steps(clip)) { s in
                Button {
                    step = s
                    message = nil
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: isDone(s) ? "checkmark" : s.symbol)
                            .font(.subheadline.weight(.bold))
                            .scaleEffect(x: s == .left && !isDone(s) ? -1 : 1)
                            .foregroundStyle(isDone(s) || step == s ? Color.white : Theme.purple)
                            .frame(width: 40, height: 40)
                            .background(isDone(s) ? Theme.green : step == s ? Theme.purple : Theme.purpleSoft, in: Circle())
                        Text(s.rawValue)
                            .font(.caption.weight(step == s ? .bold : .regular))
                            .foregroundStyle(step == s ? Theme.purpleDark : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: Pasos

    /// Si en el fragmento solo toca una mano, sobran los otros pasos
    private func steps(_ clip: HandClip) -> [FragmentStep] {
        if clip.hands.count == 2 { return FragmentStep.allCases }
        return clip.hands.contains(.right) ? [.watch, .right] : [.watch, .left]
    }

    private func isDone(_ s: FragmentStep) -> Bool { store.isStepDone(item.id, fragment, s.rawValue) }

    private func complete() {
        store.markStepDone(item.id, fragment, step.rawValue)
        if let clip, steps(clip).allSatisfy({ isDone($0) }) { store.markFragmentDone(item.id, fragment) }
    }

    private func finished(_ mistakes: Int, _ total: Int) {
        guard step != .watch else { return }
        let allowed = max(1, total / 10)
        if mistakes <= allowed {
            complete()
            message = mistakes == 0 ? "¡Perfecto! Paso superado." : "¡Bien! Paso superado."
        } else {
            message = "Casi: repítelo con \(allowed) \(allowed == 1 ? "fallo" : "fallos") como mucho."
        }
    }

    private func nextStep() -> FragmentStep? {
        guard let clip else { return nil }
        return steps(clip).first { !isDone($0) }
    }

    private func nextTitle(_ count: Int) -> String {
        if let next = nextStep() { return next == .both ? "Siguiente: manos juntas" : "Siguiente: \(next.rawValue.lowercased())" }
        return fragment < count - 1 ? "Siguiente fragmento" : "¡Pieza completa! Repasar desde el principio"
    }

    private func goNext(_ count: Int) {
        if let next = nextStep() {
            step = next
            message = nil
        } else {
            open(fragment < count - 1 ? fragment + 1 : 0)
        }
    }

    private func open(_ index: Int) {
        guard let midi else { return }
        let parts = midi.fragments()
        fragment = max(0, min(parts.count - 1, index))
        let part = parts[fragment]
        clip = midi.clip(fromBar: part.first, toBar: part.last, bpm: Double(item.startBPM))
        step = nextStep() ?? .watch
        message = nil
    }

    private func load() async {
        guard !loaded else { return }
        let id = item.id
        midi = await Task.detached { () -> MIDINotes? in
            guard let url = ScorePlayer.midiURL(for: id) else { return nil }
            return MIDINotes.piece(id, url: url)
        }.value
        if let midi {
            // Seguir por donde se dejó
            open(midi.fragments().indices.first { !store.isFragmentDone(id, $0) } ?? 0)
        }
        loaded = true
    }
}
