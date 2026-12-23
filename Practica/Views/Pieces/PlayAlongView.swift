import SwiftUI

/// Tocar una pieza de la biblioteca con la app: fragmento a fragmento, con su MIDI
struct PlayAlongView: View {
    let item: LibraryPiece
    @State private var midi: MIDINotes?
    @State private var loaded = false
    @State private var fragment = 0
    @State private var hands: HandFilter = .right

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let midi {
                    let parts = midi.fragments()
                    Text("La pieza está dividida en fragmentos de 4 compases. Elige uno, escúchalo, y luego pulsa «Tócala tú»: la app te marca cada nota y te espera. Si practicas una mano, la app toca la otra.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    HStack {
                        Menu {
                            ForEach(parts.indices, id: \.self) { i in
                                Button("Compases \(parts[i].first + 1)-\(parts[i].last)") { fragment = i }
                            }
                        } label: {
                            Label("Compases \(parts[min(fragment, parts.count - 1)].first + 1)-\(parts[min(fragment, parts.count - 1)].last)",
                                  systemImage: "list.number")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Theme.card, in: Capsule())
                        }
                        Spacer()
                        Picker("Mano", selection: $hands) {
                            ForEach(HandFilter.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.menu)
                    }
                    let part = parts[min(fragment, parts.count - 1)]
                    HandGuideView(clip: midi.clip(fromBar: part.first, toBar: part.last, bpm: Double(item.startBPM)),
                                  height: 200, showHands: false, filter: hands)
                        .id("\(fragment)-\(hands.rawValue)")
                    HStack {
                        Button {
                            if fragment > 0 { fragment -= 1 }
                        } label: {
                            Label("Anterior", systemImage: "chevron.left")
                        }
                        .disabled(fragment == 0)
                        Spacer()
                        Text("\(fragment + 1) de \(parts.count)").font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            if fragment < parts.count - 1 { fragment += 1 }
                        } label: {
                            Label("Siguiente", systemImage: "chevron.right")
                        }
                        .disabled(fragment >= parts.count - 1)
                    }
                    .font(.subheadline.weight(.semibold))
                    Label("Truco: domina un fragmento a «Muy lento» antes de pasar al siguiente. Luego únelos de dos en dos.",
                          systemImage: "lightbulb.fill")
                        .font(.footnote)
                        .foregroundStyle(Theme.amberText)
                } else if loaded {
                    Text("Esta pieza no tiene archivo de notas, así que no se puede tocar con la app.")
                        .foregroundStyle(.secondary)
                } else {
                    ProgressView("Preparando la pieza…")
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(16)
        }
        .themedBackground()
        .navigationTitle("Tócala con la app")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard !loaded else { return }
            let id = item.id
            let notes = await Task.detached { () -> MIDINotes? in
                guard let url = ScorePlayer.midiURL(for: id) else { return nil }
                return MIDINotes.load(url)
            }.value
            midi = notes
            loaded = true
        }
    }
}
