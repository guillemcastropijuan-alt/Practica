import SwiftUI

/// Calentamiento diario: 4 ejercicios cortos con las manos animadas
enum Warmup {
    static let exercises: [(title: String, text: String, clip: HandClip)] = [
        (L("Despertar los dedos"),
         L("Cinco notas arriba y abajo, cada mano sola. Lento y con los dedos redondos."),
         HandClip(L("Cinco dedos"), bpm: 96,
                  right: "do4:0.5:1 re4:0.5:2 mi4:0.5:3 fa4:0.5:4 sol4:0.5:5 fa4:0.5:4 mi4:0.5:3 re4:0.5:2 do4:2:1",
                  left: "-:4 do3:0.5:5 re3:0.5:4 mi3:0.5:3 fa3:0.5:2 sol3:0.5:1 fa3:0.5:2 mi3:0.5:3 re3:0.5:4 do3:2:5",
                  tips: [ClipTip(beat: 0, text: L("Primero la derecha…")), ClipTip(beat: 4, text: L("…y ahora la izquierda."))])),
        (L("Hanon n.º 1"),
         L("El ejercicio de dedos más famoso (Charles-Louis Hanon, 1873). El mismo dibujo sube un escalón cada vez."),
         HandClip(L("Hanon n.º 1 · derecha"), bpm: 80,
                  right: "do4:0.5:1 mi4:0.5:2 fa4:0.5:3 sol4:0.5:4 la4:0.5:5 sol4:0.5:4 fa4:0.5:3 mi4:0.5:2 re4:0.5:1 fa4:0.5:2 sol4:0.5:3 la4:0.5:4 si4:0.5:5 la4:0.5:4 sol4:0.5:3 fa4:0.5:2 mi4:0.5:1 sol4:0.5:2 la4:0.5:3 si4:0.5:4 do5:0.5:5 si4:0.5:4 la4:0.5:3 sol4:0.5:2 fa4:0.5:1 la4:0.5:2 si4:0.5:3 do5:0.5:4 re5:0.5:5 do5:0.5:4 si4:0.5:3 la4:0.5:2 sol4:2:1",
                  tips: [ClipTip(beat: 0, text: L("1-2-3-4-5-4-3-2 y la mano sube un escalón.")),
                         ClipTip(beat: 4, text: L("Todas las notas iguales de fuerza: escucha que ninguna sobresalga."))])),
        (L("Movimiento contrario"),
         L("Las dos manos a la vez, alejándose desde el do y volviendo. Los dos pulgares empiezan en el mismo sitio."),
         HandClip(L("Movimiento contrario"), bpm: 76,
                  right: "do4:1:1 re4:1:2 mi4:1:3 fa4:1:4 sol4:1:5 fa4:1:4 mi4:1:3 re4:1:2 do4:2:1",
                  left: "do3:1:1 si2:1:2 la2:1:3 sol2:1:4 fa2:1:5 sol2:1:4 la2:1:3 si2:1:2 do3:2:1",
                  tips: [ClipTip(beat: 0, text: L("Mismo dedo en las dos manos a la vez: 1-1, 2-2, 3-3…")),
                         ClipTip(beat: 4, text: L("Es como un espejo: fácil para el cerebro."))])),
        (L("La escala de do"),
         L("Con el paso del pulgar. Cada mano sola, despacio."),
         HandClips.thumbUnder),
    ]
}

struct WarmupView: View {
    @Environment(Store.self) private var store
    @State private var done: Set<Int> = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(L("Tres minutos antes de practicar: despierta los dedos, coordina las manos y evita tensiones. Marca cada ejercicio al terminarlo."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ForEach(Warmup.exercises.indices, id: \.self) { i in
                    let ex = Warmup.exercises[i]
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("\(i + 1). \(ex.title)").font(.headline).foregroundStyle(Theme.purpleDark)
                            Spacer()
                            Button {
                                if done.contains(i) { done.remove(i) } else { done.insert(i) }
                                if done.count == Warmup.exercises.count { store.markWarmupDone() }
                            } label: {
                                Image(systemName: done.contains(i) ? "checkmark.circle.fill" : "circle")
                                    .font(.title2)
                                    .foregroundStyle(done.contains(i) ? Theme.green : .secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        Text(ex.text).font(.subheadline)
                        HandGuideView(clip: ex.clip)
                    }
                }
                if done.count == Warmup.exercises.count {
                    Label(L("¡Calentamiento hecho! Ya puedes practicar."), systemImage: "flame.fill")
                        .font(.headline)
                        .foregroundStyle(Theme.green)
                }
            }
            .padding(16)
        }
        .themedBackground()
        .navigationTitle(L("Calentamiento"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// ¿Qué nota estoy tocando? Escucha el piano y la dibuja
struct NoteFinderView: View {
    @State private var listening = false
    @State private var current: Int?
    @State private var history: [Int] = []

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Text(L("Toca una nota en tu piano (o cántala) y te digo cuál es, dónde se escribe y dónde está en el teclado."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                VStack(spacing: 4) {
                    Text(current.map { MusicKey.noteNames[(($0 % 12) + 12) % 12] } ?? "—")
                        .font(.system(size: 72, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.purple)
                        .contentTransition(.numericText())
                    if let m = current {
                        Text(m == 60 ? L("Do central") : L("Octava {0}", m / 12 - 1))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                if let m = current {
                    StaffView(clef: m >= 60 ? .treble : .bass, notes: [WrittenNote(step: writtenStep(for: m))], labels: true, height: 150)
                        .padding(.vertical, 6)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    PianoKeyboard(lowMidi: 12 * (m / 12) - (m % 12 < 5 ? 12 : 0), octaves: 2, labels: true, highlight: [m], height: 130)
                }

                if !history.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L("Últimas notas")).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        FlowLayout(spacing: 6) {
                            ForEach(Array(history.enumerated()), id: \.offset) { _, m in
                                Text(MusicKey.noteNames[((m % 12) + 12) % 12])
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Theme.purple.opacity(0.1), in: Capsule())
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    listening ? stop() : start()
                } label: {
                    Label(listening ? L("Parar") : L("Escuchar mi piano"), systemImage: listening ? "stop.fill" : "mic.fill")
                }
                .buttonStyle(PillButtonStyle(color: listening ? .red : Theme.purple))
            }
            .padding(16)
        }
        .themedBackground()
        .navigationTitle(L("¿Qué nota es?"))
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { stop() }
    }

    private func start() {
        listening = true
        Task {
            await PitchDetector.shared.start { midi in
                withAnimation { current = midi }
                history.append(midi)
                if history.count > 12 { history.removeFirst() }
            }
            if !PitchDetector.shared.isListening { listening = false }
        }
    }

    private func stop() {
        guard listening else { return }
        PitchDetector.shared.stop()
        listening = false
    }
}
