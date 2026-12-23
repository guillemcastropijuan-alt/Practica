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
    @State private var savedSheet: Attachment?
    @State private var showSheet = false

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

    private var isChallenge: Bool { lesson.id.hasPrefix("reto-") }

    /// 3 estrellas sin fallos, 2 con un 90 % o más, 1 aprobando
    private func starsFor(_ score: Int) -> Int {
        if score >= lesson.questions { return 3 }
        if Double(score) >= Double(lesson.questions) * 0.9 { return 2 }
        return 1
    }

    private func resultView(_ score: Int) -> some View {
        let passed = score >= lesson.passMark
        return ScrollView {
            VStack(spacing: 16) {
                ZStack {
                    Circle().fill(passed ? Theme.greenSoft : Theme.amberSoft).frame(width: 120, height: 120)
                    Image(systemName: passed ? "star.fill" : "arrow.clockwise")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundStyle(passed ? Theme.green : Theme.amberText)
                }
                .padding(.top, 10)
                Text(passed ? "¡Lección superada!" : "¡Casi!")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(Theme.purpleDark)
                Text("\(score) de \(lesson.questions) bien\(passed && !isChallenge ? " · +50 notas" : "")")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                if passed {
                    HStack(spacing: 10) {
                        ForEach(1...3, id: \.self) { i in
                            Image(systemName: i <= starsFor(score) ? "star.fill" : "star")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundStyle(i <= starsFor(score) ? Color.yellow : Color.secondary.opacity(0.4))
                        }
                    }
                    Text(starsFor(score) == 3 ? "¡Perfecto!" : "Repítela sin fallos para conseguir las 3 estrellas.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if passed && isChallenge {
                    Label("Racha de lectura: \(store.challengeStreak) \(store.challengeStreak == 1 ? "día" : "días")", systemImage: "flame.fill")
                        .font(.headline)
                        .foregroundStyle(Theme.amberText)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Theme.amberSoft, in: Capsule())
                    Text("Mañana tendrás 5 melodías nuevas.")
                        .foregroundStyle(.secondary)
                    Button("Continuar") { dismiss() }
                        .buttonStyle(PillButtonStyle(color: Theme.green))
                } else if passed {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Lo que has aprendido", systemImage: "doc.richtext")
                            .font(.headline)
                            .foregroundStyle(Theme.purpleDark)
                        LessonSheetView(lesson: lesson)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        Label("Guardada en Mis piezas", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.green)
                    }
                    .softCard()

                    if savedSheet != nil {
                        Button("Ver la partitura completa") { showSheet = true }
                            .buttonStyle(PillButtonStyle(color: Theme.levelColor(.elementary)))
                    }
                    Button("Continuar") { dismiss() }
                        .buttonStyle(PillButtonStyle(color: Theme.green))
                } else {
                    Text("Necesitas \(lesson.passMark) para pasar. Repasa la explicación si quieres y vuelve a intentarlo.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 20)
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
        }
        .fullScreenCover(isPresented: $showSheet) {
            if let savedSheet { ScoreViewer(attachment: savedSheet) }
        }
        .onAppear {
            guard passed else { return }
            if isChallenge {
                store.markChallengeDone()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                return
            }
            store.markFoundationDone(lesson.id)
            store.setStars(starsFor(score), for: lesson.id)
            let piece = store.saveLessonSheet(lesson, pdf: LessonSheetView.makePDF(lesson))
            savedSheet = store.piece(piece.id)?.scores.first ?? piece.scores.first
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
}

struct IntroVisualView: View {
    let visual: IntroVisual

    var body: some View {
        switch visual {
        case .keyboard(let low, let highlight, let labels):
            PianoKeyboard(lowMidi: low, octaves: 1, labels: labels, highlight: Set(highlight), height: 140)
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
        case .sound(let clip, let low):
            VStack(spacing: 12) {
                PianoKeyboard(lowMidi: low, octaves: max(1, Int(ceil(Double((clip.notes.max() ?? low) - low + 1) / 12))),
                              labels: true, highlight: Set(clip.notes), height: 130)
                PlayClipButton(clip: clip)
            }
            .padding(12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        case .chord(let clef, let steps, let arpeggio):
            ChordCard(clef: clef, steps: steps, arpeggio: arpeggio)
        case .fingers(let low, let keys, let fingers):
            FingersCard(low: low, keys: keys, fingers: fingers)
        case .grandStaff(let treble, let bass):
            GrandStaffCard(treble: treble, bass: bass)
        case .symbols(let items):
            SymbolsCard(items: items)
        case .hands(let clip):
            HandGuideView(clip: clip)
        case .posture:
            PostureCard()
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
    var figure: NoteFigure? = nil
    var isRest = false
    var bar: [NoteFigure] = []
    var options: [String] = []
    var correctOption: Int? = nil
    var rhythm: [Double] = []
    var melody: [WrittenNote] = []
    var tuneTitle = ""
    var quiz: QuizQuestion? = nil
    /// Clases de nota (0 = do … 11 = si) del acorde a construir
    var chordTarget: Set<Int> = []
    var chordMidis: [Int] = []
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
    @State private var melodyIndex = 0
    @State private var mistakes = 0
    @State private var listen = false
    @State private var chordFound: Set<Int> = []
    private var detector: PitchDetector { PitchDetector.shared }

    private var clef: Clef {
        switch kind {
        case .readNote(let c, _), .noteToKey(let c, _), .melody(let c, _, _): return c
        default: return .treble
        }
    }

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text(isMelody ? "Partitura \(min(number + 1, total)) de \(total)" : "Pregunta \(min(number + 1, total)) de \(total)")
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
                    if usesKeyboard { micBar }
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
        .onDisappear { detector.stop() }
        .alert("Micrófono desactivado", isPresented: Binding(get: { detector.permissionDenied },
                                                             set: { detector.permissionDenied = $0 })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Para que la app te escuche, activa el micrófono en Ajustes › Privacidad y seguridad › Micrófono › Práctica.")
        }
    }

    /// Tocar en tu piano de verdad: la app escucha por el micrófono
    private var micBar: some View {
        VStack(spacing: 6) {
            Button {
                toggleListening()
            } label: {
                Label(listen ? "Te estoy escuchando" : "Tocar en mi piano (micrófono)",
                      systemImage: listen ? "waveform" : "mic.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .foregroundStyle(listen ? Color.white : Theme.purpleDark)
                    .background(listen ? Theme.green : Theme.card, in: Capsule())
                    .symbolEffect(.variableColor.iterative, isActive: listen)
            }
            .buttonStyle(.plain)
            if listen {
                Text(detector.heardMidi.map { "Oigo: \(Self.noteName($0))" } ?? "Toca una nota en tu piano")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    static func noteName(_ midi: Int) -> String {
        let names = ["Do", "Do♯", "Re", "Re♯", "Mi", "Fa", "Fa♯", "Sol", "Sol♯", "La", "La♯", "Si"]
        return names[((midi % 12) + 12) % 12]
    }

    private func toggleListening() {
        if listen {
            detector.stop()
            listen = false
        } else {
            listen = true
            Task {
                await detector.start { midi in
                    answerKey(midi)
                }
                if !detector.isListening { listen = false }
            }
        }
    }

    private var isMelody: Bool {
        if case .melody = kind { return true }
        return false
    }

    /// Teclas que se practican (en blanco en el teclado)
    private var poolMidis: Set<Int> {
        switch kind {
        case .findKey(let p), .noteToKey(_, let p), .melody(_, let p, _): return Set(p.map { WrittenNote(step: $0).midi })
        default: return []
        }
    }

    private var isTap: Bool {
        if case .tapRhythm = kind { return true }
        return false
    }

    private var usesKeyboard: Bool {
        switch kind {
        case .findKey, .noteToKey, .melody, .buildChord: return true
        default: return false
        }
    }

    // MARK: Lo que se pregunta

    @ViewBuilder
    private var prompt: some View {
        switch kind {
        case .findKey:
            Text("Toca el **\(question.note?.name.lowercased() ?? "")**")
                .font(.title.weight(.bold))
                .foregroundStyle(Theme.purpleDark)
                .padding(.top, 20)
        case .readNote, .noteToKey:
            VStack(spacing: 8) {
                Text(usesKeyboard ? "Toca esta nota en el teclado" : "¿Qué nota es?")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.purpleDark)
                if let note = question.note {
                    StaffView(clef: clef, notes: [note], labels: answered != nil,
                              colors: answered == nil ? [:] : [0: answered == true ? Theme.green : .red],
                              height: 170)
                        .padding(12)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            }
        case .melody:
            VStack(spacing: 10) {
                Text(answered == nil ? "Toca la nota marcada" : "¡Partitura terminada!")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.purpleDark)
                if !question.tuneTitle.isEmpty {
                    Text(question.tuneTitle).font(.subheadline.weight(.medium)).foregroundStyle(Theme.purple)
                }
                StaffView(clef: clef, notes: question.melody, labels: answered != nil || mistakes >= 2,
                          colors: melodyColors, height: 170)
                    .padding(12)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                Button {
                    playMelody()
                } label: {
                    Label("Escuchar", systemImage: "speaker.wave.2.fill")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                        .foregroundStyle(Theme.purpleDark)
                        .background(Theme.card, in: Capsule())
                }
                .buttonStyle(.plain)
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
        case .buildChord:
            VStack(spacing: 8) {
                Text(answered == nil ? "Toca el acorde" : "¡Acorde completo!")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.purpleDark)
                Text(question.tuneTitle)
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.purple)
                Text("Toca sus \(question.chordTarget.count) notas, de una en una o todas. \(chordFound.count) de \(question.chordTarget.count)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 10)
        case .quiz:
            VStack(spacing: 12) {
                Text(question.quiz?.text ?? "")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.purpleDark)
                    .multilineTextAlignment(.center)
                    .padding(.top, 10)
                if let glyph = question.quiz?.glyph {
                    FigureGlyph(glyph: glyph, size: 70)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                if let keys = question.quiz?.keys {
                    QuizKeys(keys: keys)
                }
                if let steps = question.quiz?.chord {
                    ChordCard(clef: .treble, steps: steps, arpeggio: question.quiz?.arpeggio ?? false)
                }
                if let clip = question.quiz?.sound {
                    PlayClipButton(clip: clip, title: "Escuchar")
                        .padding(.vertical, 6)
                }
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

    private var melodyColors: [Int: Color] {
        var c: [Int: Color] = [:]
        for i in question.melody.indices {
            if i < melodyIndex { c[i] = Theme.green } else if i == melodyIndex && answered == nil { c[i] = Theme.purple }
        }
        return c
    }

    // MARK: Dónde se responde

    @ViewBuilder
    private var answerArea: some View {
        if usesKeyboard {
            let range = kind.keyboard
            PianoKeyboard(lowMidi: range.low, octaves: range.octaves, labels: answered != nil || (isMelody && mistakes >= 2),
                          highlight: poolMidis, marks: keyMarks, height: 160) { midi in
                answerKey(midi)
            }
        } else if isTap {
            EmptyView()
        } else {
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
        }
    }

    @ViewBuilder
    private var feedback: some View {
        if let ok = answered {
            Label(ok ? "¡Bien!" : feedbackText, systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.headline)
                .foregroundStyle(ok ? Theme.green : .red)
        } else if isMelody && mistakes > 0 {
            Text(mistakes >= 2 ? "Te dejo los nombres a la vista. ¡Tú puedes!" : "Casi. Mira bien la nota marcada.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var feedbackText: String {
        switch kind {
        case .findKey, .readNote, .noteToKey: return "Era un \(question.note?.name.lowercased() ?? "")"
        case .melody: return "Terminada con \(mistakes) fallos. ¡Repítela cuando quieras!"
        case .figureBeats, .barBeats, .quiz: return "Era: \(question.options[question.correctOption ?? 0].lowercased())"
        case .tapRhythm: return "Casi: escúchalo otra vez y cuenta en voz alta"
        case .buildChord: return "Esa nota no es del acorde. Mira las teclas en verde"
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

    /// Vale cualquier tecla con el mismo nombre (cualquier do es un do)
    private func sameNote(_ midi: Int, _ note: WrittenNote) -> Bool {
        ((midi - note.midi) % 12 + 12) % 12 == 0
    }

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
        if isMelody {
            answerMelody(midi)
            return
        }
        if case .buildChord = kind {
            answerChord(midi)
            return
        }
        guard let target = question.note else { return }
        let ok = sameNote(midi, target)
        if ok {
            keyMarks = [midi: Theme.green]
        } else {
            // Marca en verde la tecla correcta más cercana a la que has tocado
            let keys = (0...(kind.keyboard.octaves * 12)).map { kind.keyboard.low + $0 }
            let right = keys.filter { sameNote($0, target) }.min { abs($0 - midi) < abs($1 - midi) } ?? target.midi
            keyMarks = [midi: .red, right: Theme.green]
        }
        answered = ok
        if ok { score += 1 }
        UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .error)
    }

    private func answerMelody(_ midi: Int) {
        guard melodyIndex < question.melody.count else { return }
        let target = question.melody[melodyIndex]
        if sameNote(midi, target) {
            keyMarks = [midi: Theme.green]
            melodyIndex += 1
            if melodyIndex >= question.melody.count {
                let ok = mistakes <= 1
                answered = ok
                if ok { score += 1 }
                UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .warning)
            }
        } else {
            mistakes += 1
            keyMarks = [midi: .red]
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
        let marked = midi
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            MainActor.assumeIsolated {
                if keyMarks[marked] != nil && answered == nil { keyMarks = [:] }
            }
        }
    }

    private func answerChord(_ midi: Int) {
        let pc = ((midi % 12) + 12) % 12
        if question.chordTarget.contains(pc) {
            chordFound.insert(pc)
            keyMarks[midi] = Theme.green
            if chordFound == question.chordTarget {
                let ok = mistakes == 0
                answered = ok
                if ok { score += 1 }
                NotePlayer.shared.play(SoundClip(notes: question.chordMidis, together: true, length: 1.2))
                UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .warning)
            }
        } else {
            mistakes += 1
            if mistakes >= 2 {
                let range = kind.keyboard
                for m in range.low...(range.low + range.octaves * 12) where question.chordTarget.contains(m % 12) {
                    keyMarks[m] = keyMarks[m] ?? Theme.green.opacity(0.45)
                }
            }
            keyMarks[midi] = .red
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            let marked = midi
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                MainActor.assumeIsolated { if keyMarks[marked] == .red { keyMarks[marked] = nil } }
            }
        }
    }

    private func playMelody() {
        for (i, n) in question.melody.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.55) {
                MainActor.assumeIsolated { NotePlayer.shared.play(n.midi, duration: 0.5) }
            }
        }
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
        melodyIndex = 0
        mistakes = 0
        chordFound = []
        var q = Question()
        switch kind {
        case .findKey(let pool), .noteToKey(_, let pool):
            q.note = WrittenNote(step: pool[randomIndex(pool.count)])
        case .readNote(_, let pool):
            let note = WrittenNote(step: pool[randomIndex(pool.count)])
            q.note = note
            // Solo los nombres que se están practicando, en orden
            let names = Array(Set(pool.map { WrittenNote(step: $0).nameIndex })).sorted()
            q.options = names.map { WrittenNote.names[$0] }
            q.correctOption = names.firstIndex(of: note.nameIndex)
        case .melody(_, let pool, let tunes):
            if number < tunes.count {
                q.melody = tunes[number].steps.map { WrittenNote(step: $0) }
                q.tuneTitle = tunes[number].title
            } else {
                q.melody = randomMelody(pool).map { WrittenNote(step: $0) }
                q.tuneTitle = "Melodía nueva"
            }
        case .buildChord(let chords):
            let target = number < chords.count ? chords[number] : chords[randomIndex(chords.count)]
            q.tuneTitle = target.name
            q.chordMidis = target.midis
            q.chordTarget = Set(target.midis.map { (($0 % 12) + 12) % 12 })
        case .quiz(let questions):
            let item = questions[min(number, questions.count - 1)]
            q.quiz = item
            q.options = item.options
            q.correctOption = item.correct
        case .figureBeats(let figures, let rests):
            let count = rests ? figures.count * 2 : figures.count
            let i = randomIndex(count)
            let f = figures[i % figures.count]
            q.figure = f
            q.isRest = i >= figures.count
            let order = NoteFigure.allCases.filter { figures.contains($0) }
            q.options = order.map(\.beatsText)
            q.correctOption = order.firstIndex(of: f)
        case .barBeats:
            let bars: [[NoteFigure]] = [
                [.quarter, .quarter, .quarter, .quarter], [.half, .quarter, .quarter], [.half, .half],
                [.quarter, .quarter, .half], [.whole], [.half, .quarter], [.quarter, .quarter, .quarter],
                [.eighth, .eighth, .quarter, .half], [.quarter, .eighth, .eighth, .quarter],
                [.eighth, .eighth, .eighth, .eighth], [.half, .eighth, .eighth],
            ]
            let bar = bars[randomIndex(bars.count)]
            q.bar = bar
            let beats = bar.reduce(0) { $0 + $1.beats }
            let choices: [Double] = [2, 3, 4, 5]
            q.options = choices.map { "\(Int($0)) tiempos" }
            q.correctOption = choices.firstIndex(of: beats)
        case .tapRhythm(let patterns):
            // Del más fácil al más difícil
            q.rhythm = patterns[min(number, patterns.count - 1)]
        }
        question = q
    }

    /// Melodía inventada: pasos cortos entre las notas permitidas, de 5 a 8 notas
    private func randomMelody(_ pool: [Int]) -> [Int] {
        let sorted = pool.sorted()
        var i = Int.random(in: 0..<sorted.count)
        var result = [sorted[i]]
        let length = Int.random(in: 5...8)
        while result.count < length {
            let move = [-2, -1, -1, 1, 1, 2, 0].randomElement() ?? 1
            i = min(sorted.count - 1, max(0, i + move))
            result.append(sorted[i])
        }
        return result
    }

    /// Índice al azar sin repetir el anterior
    private func randomIndex(_ count: Int) -> Int {
        guard count > 1 else { return 0 }
        var value = Int.random(in: 0..<count)
        while value == previous { value = Int.random(in: 0..<count) }
        previous = value
        return value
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
                        FigureGlyph(glyph: rhythmGlyph(d), size: 60)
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

    private func rhythmGlyph(_ beats: Double) -> String {
        if beats == 1.5 { return Glyph.dottedQuarter }
        if beats == 3 { return Glyph.dottedHalf }
        return figure(for: beats).glyph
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

struct PlayClipButton: View {
    let clip: SoundClip
    var title = "Escuchar"

    var body: some View {
        Button {
            NotePlayer.shared.play(clip)
        } label: {
            Label(title, systemImage: "speaker.wave.2.fill")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .foregroundStyle(.white)
                .background(Theme.purple, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// Acorde (notas una encima de otra) o arpegio (seguidas), con su sonido
struct ChordCard: View {
    let clef: Clef
    let steps: [Int]
    let arpeggio: Bool

    var body: some View {
        let notes = steps.map { WrittenNote(step: $0) }
        VStack(spacing: 10) {
            StaffView(clef: clef, notes: notes, labels: !arpeggio, height: 150, stacked: !arpeggio)
            if !arpeggio {
                Text(notes.map(\.name).joined(separator: " · "))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.purple)
            }
            PianoKeyboard(lowMidi: 60, octaves: max(1, (notes.map(\.midi).max() ?? 60) > 72 ? 2 : 1), labels: true,
                          highlight: Set(notes.map(\.midi)), height: 110)
            PlayClipButton(clip: SoundClip(notes: notes.map(\.midi), together: !arpeggio,
                                           length: arpeggio ? 0.7 : 1.4, gap: 0.35))
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// Las dos claves juntas, como en las partituras de piano
struct GrandStaffCard: View {
    let treble: [Int]
    let bass: [Int]

    var body: some View {
        VStack(spacing: 0) {
            StaffView(clef: .treble, notes: treble.map { WrittenNote(step: $0) }, labels: true, height: 120)
            StaffView(clef: .bass, notes: bass.map { WrittenNote(step: $0) }, labels: true, height: 120)
            PlayClipButton(clip: SoundClip(notes: (bass + treble).map { WrittenNote(step: $0).midi }, length: 0.5, gap: 0.45))
                .padding(.top, 8)
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// Símbolos de la partitura con su nombre
struct SymbolsCard: View {
    let items: [MusicSymbol]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(items, id: \.self) { item in
                HStack(spacing: 14) {
                    FigureGlyph(glyph: item.glyph, size: 44)
                        .frame(width: 60)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.purpleDark)
                        if !item.meaning.isEmpty {
                            Text(item.meaning).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// Teclado con el número de dedo en cada tecla
struct FingersCard: View {
    let low: Int
    let keys: [Int]
    let fingers: [Int]

    private var octaves: Int {
        let top = keys.max() ?? low
        return max(1, Int(ceil(Double(top - low + 1) / 12)))
    }

    private var map: [Int: Int] {
        var m: [Int: Int] = [:]
        for (k, f) in zip(keys, fingers) where m[k] == nil { m[k] = f }
        return m
    }

    var body: some View {
        VStack(spacing: 12) {
            PianoKeyboard(lowMidi: low, octaves: octaves, labels: true, highlight: Set(keys), height: 140, fingers: map)
            PlayClipButton(clip: SoundClip(notes: keys, length: 0.45, gap: 0.4))
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// Teclado pequeño con unas teclas marcadas (preguntas de teoría)
struct QuizKeys: View {
    let keys: [Int]

    private var low: Int {
        let lowest: Int = keys.min() ?? 60
        return 12 * (lowest / 12)
    }

    private var octaves: Int {
        let highest: Int = keys.max() ?? 60
        let span: Int = highest - low + 1
        return max(1, (span + 11) / 12)
    }

    var body: some View {
        PianoKeyboard(lowMidi: low, octaves: octaves, labels: false, highlight: Set(keys), height: 120)
    }
}
