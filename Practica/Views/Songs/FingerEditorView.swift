import SwiftUI

/// Cambiar los dedos de una canción: tocas una nota en la partitura y eliges con qué dedo la quieres
struct FingerEditorView: View {
    let title: String
    let data: PlayableData
    /// Dedos ya cambiados
    let custom: [String: Int]
    /// Los dedos cambiados y la canción con ellos
    let onSave: ([String: Int], PlayableData) -> Void
    var demoBeat: Double? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var map: [String: Int] = [:]
    /// Dedo de cada nota ahora mismo
    @State private var now: [String: Int] = [:]
    @State private var picked: ScoreFollow.Note?
    @State private var askReset = false
    @Environment(\.verticalSizeClass) private var vertical

    private var note: HandNote? { picked.flatMap { find($0) } }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                RoundIconButton(symbol: "xmark", label: L("Salir sin guardar"), onDark: true) { dismiss() }
                VStack(spacing: 1) {
                    Text(L("Cambiar los dedos")).heavy(.headline)
                    Text(title).strong(.subheadline).foregroundStyle(Theme.onEbony).lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                Button(L("Guardar")) {
                    onSave(map, data.refingered(now))
                    dismiss()
                }
                .buttonStyle(KeyButtonStyle(tone: .yellow, height: 40, radius: 12, edge: 4, font: .callout, fill: false))
                .disabled(map == custom)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            let wide = vertical == .compact
            let stack = wide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            stack {
            if let score = data.score {
                ScoreLinesView(score: score, beat: picked?.beat ?? demoBeat ?? 0, range: 0...max(0.1, data.clip.length), selected: picked,
                               onNote: { pick($0) }, digit: { find($0).flatMap { now[$0.key] } })
                    .padding(.horizontal, 14)
            }
            panel.padding(14).frame(maxWidth: wide ? 340 : .infinity)
            }
        }
        .foregroundStyle(.white)
        .background(Theme.ebony.ignoresSafeArea())
        .onAppear {
            guard now.isEmpty else { return }
            map = custom
            now = Dictionary(data.clip.notes.map { ($0.key, $0.finger) }, uniquingKeysWith: { a, _ in a })
            if let demoBeat { picked = data.score?.visits.flatMap(\.notes).first { $0.beat >= demoBeat && $0.hand == .right } }
        }
        .confirmationDialog(L("¿Quitar todos tus cambios de esta canción?"), isPresented: $askReset, titleVisibility: .visible) {
            Button(L("Volver a los dedos de la app"), role: .destructive) {
                onSave([:], data)
                dismiss()
            }
        }
    }

    @ViewBuilder
    private var panel: some View {
        VStack(spacing: 12) {
            if let note {
                Text("\(NoteNames.name(note.midi).capitalized), \(note.hand == .right ? L("mano derecha") : L("mano izquierda"))").heavy(.title3)
                HandStage(clip: near(note), beat: min(note.beat, 2) + 0.01, filter: note.hand == .right ? .right : .left, height: vertical == .compact ? 110 : 175, showFalling: false)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                HStack(spacing: 8) {
                    ForEach(1...5, id: \.self) { finger in
                        Button("\(finger)") { set(finger, note) }
                            .buttonStyle(KeyButtonStyle(tone: now[note.key] == finger ? .yellow : .ivory, height: 52, radius: 14, font: .title2, flatTop: true))
                            .accessibilityLabel(L("Dedo {0}", finger))
                            .accessibilityAddTraits(now[note.key] == finger ? .isSelected : [])
                    }
                }
                Text(crossed(note) ? L("Ojo: en este acorde los dedos se cruzan") : L("1 es el pulgar y 5 el meñique"))
                    .strong(.subheadline)
                    .foregroundStyle(crossed(note) ? Theme.gold : Theme.onEbony)
            } else {
                Text(L("Toca una nota y elige el dedo que te vaya mejor")).strong(.headline).multilineTextAlignment(.center)
                if !custom.isEmpty {
                    Button(L("Volver a los dedos de la app")) { askReset = true }
                        .buttonStyle(KeyButtonStyle(tone: .dark, height: 46, radius: 14, font: .callout))
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Notas

    /// La nota de la canción que corresponde a la de la partitura
    private func find(_ n: ScoreFollow.Note) -> HandNote? {
        let notes = data.clip.notes
        var low = 0, high = notes.count
        while low < high {
            let mid = (low + high) / 2
            if notes[mid].beat < n.beat - 0.012 { low = mid + 1 } else { high = mid }
        }
        while low < notes.count, notes[low].beat <= n.beat + 0.012 {
            if notes[low].midi == n.midi { return notes[low] }
            low += 1
        }
        return nil
    }

    private func pick(_ n: ScoreFollow.Note) {
        guard let note = find(n) else { return }
        picked = n
        NotePlayer.shared.play(note.midi, duration: 0.6)
    }

    /// Las mismas notas del papel: si el trozo se repite, el dedo cambia en todas
    private func twins(_ note: HandNote) -> [HandNote] {
        guard let picked, let score = data.score else { return [note] }
        let page = score.visits.first { v in v.notes.contains { $0.beat == picked.beat && $0.head == picked.head } }.map { score.lines[$0.line].page }
        var out = [note]
        for visit in score.visits where score.lines[visit.line].page == page {
            for n in visit.notes where n.head == picked.head && n.midi == picked.midi && n.beat != picked.beat {
                if let twin = find(n) { out.append(twin) }
            }
        }
        return out
    }

    private func chord(_ note: HandNote) -> [HandNote] {
        data.clip.notes.filter { $0.hand == note.hand && abs($0.beat - note.beat) < 0.001 }.sorted { $0.midi < $1.midi }
    }

    private func set(_ finger: Int, _ note: HandNote) {
        for n in twins(note) {
            let old = now[n.key] ?? n.finger
            // Si otra nota del acorde ya usaba ese dedo, se cambian entre ellas
            if let other = chord(n).first(where: { $0.midi != n.midi && now[$0.key] == finger }) { write(old, other) }
            write(finger, n)
        }
        NotePlayer.shared.play(note.midi, duration: 0.6)
    }

    private func write(_ finger: Int, _ n: HandNote) {
        now[n.key] = finger
        map[n.key] = finger
    }

    private func crossed(_ note: HandNote) -> Bool {
        let fingers = chord(note).map { (now[$0.key] ?? $0.finger) * note.hand.direction }
        return zip(fingers, fingers.dropFirst()).contains { $0 >= $1 }
    }

    /// Un par de tiempos alrededor, para ver cómo queda la mano
    private func near(_ note: HandNote) -> HandClip {
        let start = max(0, note.beat - 2)
        let list = data.clip.notes.filter { $0.hand == note.hand && $0.beat >= start && $0.beat <= note.beat + 2 }.map {
            HandNote(beat: note.beat < 2 ? $0.beat : $0.beat - start, duration: $0.duration, midi: $0.midi, finger: now[$0.key] ?? $0.finger, hand: $0.hand)
        }
        return HandClip(title: "", bpm: data.clip.bpm, notes: list, tips: [])
    }
}
