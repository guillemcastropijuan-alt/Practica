import SwiftUI
import Combine

/// Entrenadores cortos para hacer cada día (lectura, teclado y oído)
enum Trainer: String, CaseIterable, Identifiable {
    case notes = "notas", keys = "teclas", ear = "oido", chords = "acordes-oido"
    var id: String { rawValue }

    var title: String {
        switch self {
        case .notes: return L("Notas en 60 segundos")
        case .keys: return L("Encuentra la tecla")
        case .ear: return L("Intervalos de oído")
        case .chords: return L("¿Mayor o menor?")
        }
    }

    var subtitle: String {
        switch self {
        case .notes: return L("Lee todas las notas que puedas en un minuto")
        case .keys: return L("Te digo una nota y la buscas en el teclado")
        case .ear: return L("Escucha dos notas y adivina la distancia")
        case .chords: return L("Escucha el acorde: ¿alegre o triste?")
        }
    }

    var symbol: String {
        switch self {
        case .notes: return "timer"
        case .keys: return "pianokeys"
        case .ear: return "ear.fill"
        case .chords: return "face.smiling"
        }
    }

    /// Por tiempo (60 s) o por racha (hasta el primer fallo)
    var timed: Bool { self == .notes || self == .keys }
    var unit: String { timed ? L("aciertos") : L("seguidos") }
}

/// Lista de entrenadores con su récord
struct TrainersView: View {
    @Environment(Store.self) private var store

    var body: some View {
        List {
            Section {
                ForEach(Trainer.allCases) { trainer in
                    NavigationLink {
                        TrainerView(trainer: trainer)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: trainer.symbol)
                                .font(.title3)
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(Theme.purple, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(trainer.title).font(.headline)
                                Text(trainer.subtitle).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if store.trainerBest(trainer.rawValue) > 0 {
                                VStack(spacing: 0) {
                                    Text("\(store.trainerBest(trainer.rawValue))").font(.headline).foregroundStyle(Theme.purple)
                                    Text(L("récord")).font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            } footer: {
                Text(L("Cinco minutos al día de entrenador hacen que leer y oír sea automático. No hace falta piano."))
            }
        }
        .navigationTitle(L("Entrenadores"))
    }
}

/// Un entrenador en marcha
struct TrainerView: View {
    let trainer: Trainer
    @Environment(Store.self) private var store

    private enum Phase { case ready, playing, done(Int, Bool) }

    @State private var phase: Phase = .ready
    @State private var clef: Clef = .treble
    @State private var score = 0
    @State private var endDate = Date()
    @State private var remaining = 60.0
    @State private var step = 0
    @State private var target = 0
    @State private var flash: Color? = nil
    @State private var answer = 0
    @State private var options: [String] = []

    private let ticker = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                switch phase {
                case .ready: readyView
                case .playing: playingView
                case .done(let result, let record): doneView(result, record)
                }
            }
            .padding(20)
        }
        .themedBackground()
        .navigationTitle(trainer.title)
        .navigationBarTitleDisplayMode(.inline)
        .onReceive(ticker) { _ in
            guard case .playing = phase, trainer.timed else { return }
            remaining = max(0, endDate.timeIntervalSinceNow)
            if remaining <= 0 { finish() }
        }
    }

    // MARK: Pantallas

    private var readyView: some View {
        VStack(spacing: 18) {
            Image(systemName: trainer.symbol)
                .font(.system(size: 50, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 110, height: 110)
                .background(Theme.purple, in: Circle())
                .padding(.top, 20)
            Text(trainer.subtitle).font(.title3.weight(.semibold)).multilineTextAlignment(.center)
            if trainer == .notes {
                Picker(L("Clave"), selection: $clef) {
                    Text(L("Clave de sol")).tag(Clef.treble)
                    Text(L("Clave de fa")).tag(Clef.bass)
                }
                .pickerStyle(.segmented)
            }
            if store.trainerBest(trainer.rawValue) > 0 {
                Label(L("Tu récord: {0} {1}", store.trainerBest(trainer.rawValue), trainer.unit), systemImage: "trophy.fill")
                    .foregroundStyle(Theme.amberText)
            }
            Button(L("Empezar")) { start() }
                .buttonStyle(PillButtonStyle())
        }
    }

    private var playingView: some View {
        VStack(spacing: 18) {
            HStack {
                Label("\(score)", systemImage: "checkmark.circle.fill")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.green)
                Spacer()
                if trainer.timed {
                    Label("\(Int(remaining.rounded(.up))) s", systemImage: "timer")
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(remaining < 10 ? .red : Theme.purpleDark)
                }
            }
            if trainer.timed {
                ProgressView(value: remaining, total: 60).tint(Theme.purple)
            }

            Group {
                switch trainer {
                case .notes:
                    StaffView(clef: clef, notes: [WrittenNote(step: step)], height: 170)
                        .padding(.vertical, 8)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    optionGrid(WrittenNote.names) { i in check(i == WrittenNote(step: step).nameIndex) }
                case .keys:
                    Text(WrittenNote.names[((step % 7) + 7) % 7])
                        .font(.system(size: 64, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.purple)
                    PianoKeyboard(lowMidi: 48, octaves: 2, labels: false, height: 170) { midi in
                        check(((midi % 12) + 12) % 12 == target)
                    }
                case .ear, .chords:
                    Button { replay() } label: {
                        Label(L("Escuchar otra vez"), systemImage: "speaker.wave.2.fill")
                            .font(.headline)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(Theme.purple, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, 20)
                    optionGrid(options) { i in check(i == answer) }
                }
            }
            .overlay {
                if let flash {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(flash, lineWidth: 4)
                        .allowsHitTesting(false)
                }
            }
        }
    }

    private func doneView(_ result: Int, _ record: Bool) -> some View {
        VStack(spacing: 16) {
            Image(systemName: record ? "trophy.fill" : "flag.checkered")
                .font(.system(size: 60, weight: .bold))
                .foregroundStyle(record ? Color.yellow : Theme.purple)
                .padding(.top, 20)
            Text("\(result) \(trainer.unit)").font(.largeTitle.weight(.bold)).foregroundStyle(Theme.purpleDark)
            Text(record ? L("¡Nuevo récord!") : L("Tu récord es {0}.", store.trainerBest(trainer.rawValue)))
                .font(.title3)
                .foregroundStyle(.secondary)
            Button(L("Otra vez")) { start() }
                .buttonStyle(PillButtonStyle())
        }
    }

    private func optionGrid(_ items: [String], action: @escaping (Int) -> Void) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { i, item in
                Button { action(i) } label: {
                    Text(item)
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(Theme.purpleDark)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: Lógica

    private func start() {
        score = 0
        endDate = Date().addingTimeInterval(60)
        remaining = 60
        phase = .playing
        next()
    }

    private func next() {
        switch trainer {
        case .notes:
            var s = step
            let range = clef == .treble ? Array(-1...12) : Array(-12...0)
            while s == step { s = range.randomElement() ?? 0 }
            step = s
        case .keys:
            var s = step
            while s == step { s = Int.random(in: 0...6) }
            step = s
            target = [0, 2, 4, 5, 7, 9, 11][s]
        case .ear:
            let intervals: [(String, Int)] = [("2ª", 2), ("3ª", 4), ("4ª", 5), ("5ª", 7), ("6ª", 9), ("8ª", 12)]
            options = intervals.map(\.0)
            answer = Int.random(in: 0..<intervals.count)
            target = intervals[answer].1
            step = Int.random(in: 55...67)
            replay()
        case .chords:
            options = [L("Mayor"), L("Menor")]
            answer = Int.random(in: 0...1)
            step = Int.random(in: 53...64)
            replay()
        }
    }

    private func replay() {
        switch trainer {
        case .ear:
            NotePlayer.shared.play(SoundClip(notes: [step, step + target], length: 0.7, gap: 0.75))
        case .chords:
            let third = answer == 0 ? 4 : 3
            NotePlayer.shared.play(SoundClip(notes: [step, step + third, step + 7], together: true, length: 1.4))
        default:
            break
        }
    }

    private func check(_ ok: Bool) {
        withAnimation(.easeOut(duration: 0.15)) { flash = ok ? Theme.green : .red }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            MainActor.assumeIsolated { withAnimation { flash = nil } }
        }
        UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .error)
        if ok {
            score += 1
            if trainer == .ear || trainer == .chords {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    MainActor.assumeIsolated { next() }
                }
            } else {
                next()
            }
        } else if !trainer.timed {
            finish()
        }
    }

    private func finish() {
        guard case .playing = phase else { return }
        let record = store.recordTrainer(trainer.rawValue, score: score)
        phase = .done(score, record)
    }
}
