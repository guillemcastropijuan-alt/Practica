import SwiftUI

struct MetronomeView: View {
    var body: some View {
        NavigationStack {
            MetronomeControls()
                .background(Color(.systemGroupedBackground))
                .navigationTitle(L("Metrónomo"))
        }
    }
}

struct MetronomeControls: View {
    @Environment(MetronomeEngine.self) private var metronome

    var body: some View {
        let s = metronome.settings
        ScrollView {
            VStack(spacing: 22) {
                BeatDots(beats: s.beatsPerBar, current: metronome.currentBeat, accent: s.accentFirstBeat)
                    .padding(.top, 8)

                VStack(spacing: 0) {
                    Text("\(s.bpm)")
                        .font(.system(size: 96, weight: .thin, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(s.bpm)))
                        .animation(.snappy, value: s.bpm)
                    Text("BPM · \(Fmt.tempoName(s.bpm))")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    StepButton(label: "−5") { metronome.setBPM(s.bpm - 5) }
                    StepButton(label: "−1") { metronome.setBPM(s.bpm - 1) }
                    StepButton(label: "+1") { metronome.setBPM(s.bpm + 1) }
                    StepButton(label: "+5") { metronome.setBPM(s.bpm + 5) }
                }

                Slider(value: bpmBinding,
                       in: Double(MetronomeSettings.bpmRange.lowerBound)...Double(MetronomeSettings.bpmRange.upperBound),
                       step: 1)
                    .padding(.horizontal)

                HStack(spacing: 28) {
                    Button {
                        metronome.tap()
                    } label: {
                        Text(L("Marcar"))
                            .font(.headline)
                            .frame(width: 84, height: 84)
                            .background(Color(.tertiarySystemFill), in: Circle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        metronome.toggle()
                    } label: {
                        Image(systemName: metronome.isPlaying ? "stop.fill" : "play.fill")
                            .font(.system(size: 38, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 110, height: 110)
                            .background(metronome.isPlaying ? Color.red : Color.accentColor, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.impact, trigger: metronome.isPlaying)

                    Color.clear.frame(width: 84, height: 84)
                }

                VStack(spacing: 0) {
                    Stepper(value: binding(\.beatsPerBar), in: 1...12) {
                        LabeledContent(L("Tiempos por compás"), value: "\(s.beatsPerBar)")
                    }
                    .padding(.vertical, 10)
                    Divider()
                    Picker(L("Subdivisión"), selection: binding(\.subdivision)) {
                        Text(L("Negras")).tag(1)
                        Text(L("Corcheas")).tag(2)
                        Text(L("Tresillos")).tag(3)
                        Text(L("Semicorcheas")).tag(4)
                    }
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                    Divider()
                    Toggle(L("Acentuar el primer tiempo"), isOn: binding(\.accentFirstBeat))
                        .padding(.vertical, 10)
                    Divider()
                    Picker(L("Sonido"), selection: binding(\.sound)) {
                        ForEach(ClickSound.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.vertical, 10)
                    Divider()
                    HStack {
                        Image(systemName: "speaker.fill").foregroundStyle(.secondary)
                        Slider(value: binding(\.volume), in: 0...1)
                        Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 10)
                }
                .padding(.horizontal, 16)
                .background(Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                Text(L("Sigue sonando con la pantalla bloqueada. Si grabas a la vez, se oirá en la grabación: usa auriculares si no lo quieres."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
        }
    }

    private var bpmBinding: Binding<Double> {
        Binding(get: { Double(metronome.settings.bpm) },
                set: { metronome.setBPM(Int($0.rounded())) })
    }

    private func binding<T>(_ keyPath: WritableKeyPath<MetronomeSettings, T>) -> Binding<T> {
        Binding(get: { metronome.settings[keyPath: keyPath] },
                set: { value in
                    var s = metronome.settings
                    s[keyPath: keyPath] = value
                    metronome.update(s)
                })
    }
}

private struct StepButton: View {
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.headline.monospacedDigit())
                .frame(width: 58, height: 40)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
    }
}

struct BeatDots: View {
    let beats: Int
    let current: Int
    let accent: Bool

    var body: some View {
        HStack(spacing: beats > 8 ? 8 : 12) {
            ForEach(0..<beats, id: \.self) { i in
                let size: CGFloat = (i == 0 && accent && beats > 1) ? 26 : 20
                Circle()
                    .fill(i == current ? (i == 0 && accent ? Color.orange : Color.accentColor) : Color(.tertiarySystemFill))
                    .frame(width: size, height: size)
                    .scaleEffect(i == current ? 1.15 : 1)
                    .animation(.easeOut(duration: 0.08), value: current)
            }
        }
        .frame(height: 34)
    }
}
