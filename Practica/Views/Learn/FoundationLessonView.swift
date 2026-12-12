import QuartzCore
import SwiftUI

/// Una lección de «Primeros pasos»: explicación por páginas y ejercicio al final
struct FoundationLessonView: View {
    let lesson: FoundationLesson
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    private enum Phase: Equatable { case intro(Int), exercise, result(Int) }
    @State private var phase: Phase = .intro(0)
    @State private var attempt = 0

    var body: some View {
        VStack(spacing: 0) {
            progressBar
            switch phase {
            case .intro(let index):
                introPage(index)
            case .exercise:
                ExerciseView(kind: lesson.exercise, total: lesson.questions) { score in
                    withAnimation { phase = .result(score) }
                }
                .id(attempt)
            case .result(let score):
                resultView(score)
            }
        }
        .background(Theme.background)
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var progressBar: some View {
        let total = Double(lesson.pages.count + 1)
        let value: Double
        switch phase {
        case .intro(let i): value = Double(i + 1) / total
        case .exercise: value = Double(lesson.pages.count) / total + 0.5 / total
        case .result: value = 1
        }
        return ProgressView(value: value)
            .tint(Theme.purple)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
    }

    private func introPage(_ index: Int) -> some View {
        let page = lesson.pages[index]
        return VStack(alignment: .leading, spacing: 18) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(page.title)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(Theme.purpleDark)
                    IntroVisualView(visual: page.visual)
                    Text(page.text)
                        .font(.body)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
            }
            Button(index + 1 < lesson.pages.count ? "Siguiente" : "¡A practicar!") {
                withAnimation {
                    phase = index + 1 < lesson.pages.count ? .intro(index + 1) : .exercise
                }
            }
            .buttonStyle(PillButtonStyle())
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    private func resultView(_ score: Int) -> some View {
        let passed = score >= lesson.passMark
        return VStack(spacing: 18) {
            Spacer()
            ZStack {
                Circle().fill(passed ? Theme.greenSoft : Theme.amberSoft).frame(width: 150, height: 150)
                Image(systemName: passed ? "star.fill" : "arrow.clockwise")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(passed ? Theme.green : Theme.amberText)
            }
            Text(passed ? "¡Lección superada!" : "¡Casi!")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.purpleDark)
            Text("\(score) de \(lesson.questions) bien")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text(passed ? "+50 notas. Sigue con la siguiente lección del camino."
                        : "Necesitas \(lesson.passMark) para pasar. Repasa la explicación si quieres y vuelve a intentarlo.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 30)
            Spacer()
            if passed {
                Button("Continuar") { dismiss() }
                    .buttonStyle(PillButtonStyle(color: Theme.green))
            } else {
                Button("Intentarlo otra vez") {
                    attempt += 1
                    withAnimation { phase = .exercise }
                }
                .buttonStyle(PillButtonStyle())
                Button("Ver la explicación") { withAnimation { phase = .intro(0) } }
                    .font(.headline)
                    .foregroundStyle(Theme.purple)
            }
        }
        .padding(20)
        .onAppear {
            if passed {
                store.markFoundationDone(lesson.id)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
    }
}

struct IntroVisualView: View {
    let visual: IntroVisual

    var body: some View {
        switch visual {
        case .keyboard(let highlight, let labels):
            PianoKeyboard(lowMidi: 60, octaves: 1, labels: labels, highlight: Set(highlight), height: 140)
                .padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        case .staff(let clef, let notes, let labels):
            StaffView(clef: clef, notes: notes, labels: labels, height: 150)
                .padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .onTapGesture {
                    // Toca las notas una detrás de otra
                    for (i, n) in notes.enumerated() {
                        DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.45) {
                            MainActor.assumeIsolated { NotePlayer.shared.play(n.midi, duration: 0.5) }
                        }
                    }
                }
        case .figures:
            FiguresRow().padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        case .rests:
            FiguresRow(rests: true).padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        case .timeSignatures:
            TimeSignaturesRow().padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        case .none:
            Image(systemName: "metronome.fill")
                .font(.system(size: 60))
                .foregroundStyle(Theme.purple)
                .frame(maxWidth: .infinity)
                .padding(30)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }
}

// MARK: - Ejercicios

/// Una pregunta del ejercicio
private struct Question: Equatable {
    var note: WrittenNote? = nil
    var clef: Clef = .treble
    var figure: NoteFigure? = nil
    var isRest = false
    var bar: [NoteFigure] = []
    var targetName: Int? = nil
    var options: [String] = []
    var correctOption: Int? = nil
    var rhythm: [Double] = []
}

struct ExerciseView: View {
    let kind: ExerciseKind
    let total: Int
    let onFinish: (Int) -> Void

    @State private var number = 0
    @State private var score = 0
    @State private var question = Question()
    @State private var answered: Bool? = nil
    @State private var chosenOption: Int? = nil
    @State private var keyMarks: [Int: Color] = [:]
    @State private var previous: Int? = nil

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("Pregunta \(min(number + 1, total)) de \(total)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.purple)
                Spacer()
                Label("\(score)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.green)
            }
            .padding(.horizontal, 20)

            ScrollView {
                VStack(spacing: 20) {
                    prompt
                    answerArea
                    feedback
                }
                .padding(.horizontal, 20)
            }

            if answered != nil {
                Button(number + 1 < total ? "Siguiente" : "Ver resultado") { next() }
                    .buttonStyle(PillButtonStyle(color: answered == true ? Theme.green : Theme.purple))
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
            }
        }
        .padding(.top, 4)
        .onAppear { makeQuestion() }
    }

    // MARK: Lo que se pregunta

    @ViewBuilder
    private var prompt: some View {
        switch kind {
        case .findKey:
            Text("Toca el **\(WrittenNote.names[question.targetName ?? 0].lowercased())**")
                .font(.title.weight(.bold))
                .foregroundStyle(Theme.purpleDark)
                .padding(.top, 20)
        case .readNote, .noteToKey:
            VStack(spacing: 8) {
                Text(kindIsKey ? "Toca esta nota en el teclado" : "¿Qué nota es?")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.purpleDark)
                if let note = question.note {
                    StaffView(clef: question.clef, notes: [note], labels: answered != nil,
                              colors: answered == nil ? [:] : [0: answered == true ? Theme.green : .red],
                              height: 170)
                        .padding(12)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            }
        case .figureBeats:
            VStack(spacing: 8) {
                Text(question.isRest ? "¿Cuánto dura este silencio?" : "¿Cuánto dura esta figura?")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.purpleDark)
                if let f = question.figure {
                    FigureGlyph(glyph: question.isRest ? f.restGlyph : f.glyph, size: 90)
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            }
        case .barBeats:
            VStack(spacing: 8) {
                Text("¿Cuántos tiempos suman?")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.purpleDark)
                HStack(spacing: 4) {
                    ForEach(Array(question.bar.enumerated()), id: \.offset) { _, f in
                        FigureGlyph(glyph: f.glyph, size: 64)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
        case .tapRhythm:
            RhythmTapper(pattern: question.rhythm) { ok in
                // Puedes repetirlo: cuenta en cuanto te salga bien
                guard answered != true else { return }
                if ok { score += 1 }
                answered = ok
            }
            .id(number)
        }
    }

    private var kindIsKey: Bool {
        if case .noteToKey = kind { return true }
        return false
    }

    // MARK: Dónde se responde

    @ViewBuilder
    private var answerArea: some View {
        switch kind {
        case .findKey, .noteToKey:
            PianoKeyboard(lowMidi: 60, octaves: 1, labels: answered != nil, marks: keyMarks, height: 160) { midi in
                answerKey(midi)
            }
        case .readNote, .figureBeats, .barBeats:
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(Array(question.options.enumerated()), id: \.offset) { i, option in
                    Button {
                        answerOption(i)
                    } label: {
                        Text(option)
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .foregroundStyle(optionForeground(i))
                            .background(optionBackground(i), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(answered != nil)
                }
            }
        case .tapRhythm:
            EmptyView()
        }
    }

    @ViewBuilder
    private var feedback: some View {
        if let ok = answered {
            Label(ok ? "¡Bien!" : feedbackText, systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.headline)
                .foregroundStyle(ok ? Theme.green : .red)
        }
    }

    private var feedbackText: String {
        switch kind {
        case .findKey: return "Era el \(WrittenNote.names[question.targetName ?? 0].lowercased())"
        case .readNote, .noteToKey: return "Era un \(question.note?.name.lowercased() ?? "")"
        case .figureBeats, .barBeats: return "Era: \(question.options[question.correctOption ?? 0].lowercased())"
        case .tapRhythm: return "Casi: escúchalo otra vez y cuenta en voz alta"
        }
    }

    private func optionBackground(_ i: Int) -> Color {
        guard answered != nil else { return Theme.card }
        if i == question.correctOption { return Theme.green }
        if i == chosenOption { return .red }
        return Theme.card
    }

    private func optionForeground(_ i: Int) -> Color {
        guard answered != nil else { return Theme.purpleDark }
        return (i == question.correctOption || i == chosenOption) ? .white : .secondary
    }

    // MARK: Lógica

    private func answerOption(_ i: Int) {
        guard answered == nil else { return }
        chosenOption = i
        let ok = i == question.correctOption
        answered = ok
        if ok { score += 1 }
        if let note = question.note { NotePlayer.shared.play(note.midi) }
        UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .error)
    }

    private func answerKey(_ midi: Int) {
        guard answered == nil else { return }
        let target: Int
        if case .findKey = kind {
            target = WrittenNote(step: question.targetName ?? 0).midi
        } else {
            target = question.note?.midi ?? 60
        }
        let ok = midi == target
        keyMarks = ok ? [midi: Theme.green] : [midi: .red, target: Theme.green]
        answered = ok
        if ok { score += 1 }
        UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .error)
    }

    private func next() {
        if number + 1 >= total {
            onFinish(score)
            return
        }
        number += 1
        makeQuestion()
    }

    private func makeQuestion() {
        answered = nil
        chosenOption = nil
        keyMarks = [:]
        var q = Question()
        switch kind {
        case .findKey:
            q.targetName = randomAvoidingRepeat(0..<7)
        case .readNote(let clef, let range):
            let step = randomAvoidingRepeat(range)
            q.clef = clef
            q.note = WrittenNote(step: step)
            q.options = WrittenNote.names
            q.correctOption = WrittenNote(step: step).nameIndex
        case .noteToKey(let clef, let range):
            let step = randomAvoidingRepeat(range)
            q.clef = clef
            q.note = WrittenNote(step: step)
        case .figureBeats:
            let figures = NoteFigure.allCases
            let i = randomAvoidingRepeat(0..<(figures.count * 2))
            q.figure = figures[i % figures.count]
            q.isRest = i >= figures.count
            q.options = figures.map(\.beatsText)
            q.correctOption = i % figures.count
        case .barBeats:
            let bars: [[NoteFigure]] = [
                [.quarter, .quarter, .quarter, .quarter], [.half, .quarter, .quarter], [.half, .half],
                [.quarter, .quarter, .half], [.whole], [.half, .quarter], [.quarter, .quarter, .quarter],
                [.eighth, .eighth, .quarter, .half], [.quarter, .eighth, .eighth, .quarter],
                [.eighth, .eighth, .eighth, .eighth], [.half, .eighth, .eighth],
            ]
            let bar = bars[randomAvoidingRepeat(0..<bars.count)]
            q.bar = bar
            let beats = bar.reduce(0) { $0 + $1.beats }
            let choices: [Double] = [2, 3, 4, 5]
            q.options = choices.map { $0 == 1 ? "1 tiempo" : "\(Int($0)) tiempos" }
            q.correctOption = choices.firstIndex(of: beats)
        case .tapRhythm:
            let patterns: [[Double]] = [
                [1, 1, 1, 1], [2, 1, 1], [1, 1, 2], [2, 2], [1, 0.5, 0.5, 1, 1],
                [0.5, 0.5, 1, 2], [1, 2, 1], [0.5, 0.5, 0.5, 0.5, 2],
            ]
            q.rhythm = patterns[min(patterns.count - 1, number + randomAvoidingRepeat(0..<3))]
        }
        question = q
    }

    /// Número al azar sin repetir el anterior
    private func randomAvoidingRepeat(_ range: Range<Int>) -> Int {
        guard range.count > 1 else { return range.lowerBound }
        var value = Int.random(in: range)
        while value == previous { value = Int.random(in: range) }
        previous = value
        return value
    }

    private func randomAvoidingRepeat(_ range: ClosedRange<Int>) -> Int {
        randomAvoidingRepeat(range.lowerBound..<(range.upperBound + 1))
    }
}

// MARK: - Ritmo: escuchar y repetir

struct RhythmTapper: View {
    let pattern: [Double]
    let onResult: (Bool) -> Void

    private let bpm = 70.0
    private var beat: Double { 60 / bpm }

    private enum Mode: Equatable { case idle, listening, countIn, recording, done }
    @State private var mode: Mode = .idle
    @State private var startTime: CFTimeInterval = 0
    @State private var taps: [CFTimeInterval] = []
    @State private var countText = ""
    @State private var hits: [Bool] = []
    @State private var pulse = false

    private var onsets: [Double] {
        var t = 0.0
        return pattern.map { d in defer { t += d }; return t }
    }

    var body: some View {
        VStack(spacing: 18) {
            Text(mode == .done ? "Así ha ido" : "Escucha el ritmo y repítelo")
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.purpleDark)

            HStack(spacing: 6) {
                ForEach(Array(pattern.enumerated()), id: \.offset) { i, d in
                    VStack(spacing: 4) {
                        FigureGlyph(glyph: figure(for: d).glyph, size: 60)
                        Circle()
                            .fill(hits.count > i ? (hits[i] ? Theme.green : Color.red) : Color.clear)
                            .frame(width: 10, height: 10)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            Text(countText)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.purple)
                .frame(height: 48)

            Button {
                tap()
            } label: {
                ZStack {
                    Circle()
                        .fill(mode == .recording ? Theme.purple : Theme.purpleSoft)
                        .frame(width: 150, height: 150)
                        .scaleEffect(pulse ? 0.92 : 1)
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 50))
                        .foregroundStyle(mode == .recording ? Color.white : Theme.purple)
                }
            }
            .buttonStyle(.plain)
            .disabled(mode != .recording)

            HStack(spacing: 10) {
                Button {
                    listen()
                } label: {
                    Label("Escuchar", systemImage: "speaker.wave.2.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(Theme.purpleDark)
                        .background(Theme.card, in: Capsule())
                }
                .buttonStyle(.plain)
                Button {
                    record()
                } label: {
                    Label(mode == .done ? "Repetir" : "Mi turno", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(.white)
                        .background(Theme.purple, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .disabled(mode == .listening || mode == .countIn || mode == .recording)
        }
    }

    private func figure(for beats: Double) -> NoteFigure {
        NoteFigure.allCases.first { $0.beats == beats } ?? .quarter
    }

    private func after(_ seconds: Double, _ action: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
            MainActor.assumeIsolated { action() }
        }
    }

    /// Cuatro clics de entrada y el ritmo tocado por la app
    private func listen() {
        mode = .listening
        hits = []
        for i in 0..<4 {
            after(Double(i) * beat) {
                NotePlayer.shared.click(accent: i == 0)
                countText = "\(i + 1)"
            }
        }
        for o in onsets {
            after((4 + o) * beat) {
                NotePlayer.shared.play(72, duration: 0.3)
                countText = "♪"
            }
        }
        for i in 0..<4 {
            after(Double(4 + i) * beat) { NotePlayer.shared.click(accent: i == 0) }
        }
        after(8.3 * beat) {
            countText = ""
            mode = .idle
        }
    }

    private func record() {
        mode = .countIn
        hits = []
        taps = []
        for i in 0..<4 {
            after(Double(i) * beat) {
                NotePlayer.shared.click(accent: i == 0)
                countText = "\(i + 1)"
            }
        }
        startTime = CACurrentMediaTime() + 4 * beat
        after(4 * beat - 0.25) {
            mode = .recording
            countText = "¡Ya!"
        }
        for i in 0..<4 {
            after(Double(4 + i) * beat) { NotePlayer.shared.click(accent: i == 0) }
        }
        after(8.6 * beat) { evaluate() }
    }

    private func tap() {
        guard mode == .recording else { return }
        taps.append(CACurrentMediaTime())
        NotePlayer.shared.play(72, duration: 0.25)
        withAnimation(.easeOut(duration: 0.08)) { pulse = true }
        after(0.1) { withAnimation { pulse = false } }
    }

    private func evaluate() {
        mode = .done
        countText = ""
        let tolerance = 0.22
        let times = taps.map { $0 - startTime }
        var used = Set<Int>()
        var result: [Bool] = []
        for o in onsets {
            let expected = o * beat
            if let j = times.indices.filter({ !used.contains($0) }).min(by: { abs(times[$0] - expected) < abs(times[$1] - expected) }),
               abs(times[j] - expected) <= tolerance {
                used.insert(j)
                result.append(true)
            } else {
                result.append(false)
            }
        }
        hits = result
        let extra = times.count - used.count
        onResult(result.allSatisfy { $0 } && extra <= 1)
    }
}
