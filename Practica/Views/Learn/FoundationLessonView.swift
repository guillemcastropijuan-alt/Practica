import QuartzCore
import SwiftUI

/// Barra de arriba de lecciones y resultados: cerrar, avance y profe
struct LessonTopBar: View {
    let progress: Double
    var context: String? = nil
    let onClose: () -> Void
    @State private var showTutor = false

    var body: some View {
        HStack(spacing: 10) {
            RoundIconButton(symbol: "xmark", label: L("Salir"), action: onClose)
            KeyProgress(value: progress)
            RoundIconButton(symbol: "questionmark", label: L("Preguntar al profe"), filled: true) { showTutor = true }
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .sheet(isPresented: $showTutor) { TutorView(context: context) }
    }
}

/// Una lección: explicación por páginas, ejercicio y final con estrellas
struct FoundationLessonView: View {
    let lesson: FoundationLesson
    /// Si se abre desde el camino: ir directo a lo siguiente
    var onNext: ((JourneyStep) -> Void)? = nil
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    @Environment(\.dismiss) private var dismiss

    private enum Phase: Equatable { case intro(Int), exercise, result(Int) }
    @State private var phase: Phase
    @State private var attempt = 0
    @State private var question = 0
    @State private var showSheet = false
    @State private var began = Date()

    init(lesson: FoundationLesson, onNext: ((JourneyStep) -> Void)? = nil) {
        self.lesson = lesson
        self.onNext = onNext
        _phase = State(initialValue: lesson.pages.isEmpty ? .exercise : .intro(0))
    }

    private var isResult: Bool {
        if case .result = phase { return true }
        return false
    }

    var body: some View {
        VStack(spacing: 0) {
            if !isResult {
                LessonTopBar(progress: progress, context: L("Está haciendo la lección «{0}».", lesson.title)) { dismiss() }
            }
            switch phase {
            case .intro(let index):
                introPage(index)
            case .exercise:
                ExerciseView(kind: lesson.exercise, total: lesson.questions, onProgress: { question = $0 }, onFinish: { score in
                    withAnimation { phase = .result(score) }
                })
                .id(attempt)
            case .result(let score):
                resultView(score)
            }
        }
        .background((isResult ? Theme.ebony : Theme.background).ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar, .tabBar)
        .onDisappear {
            store.logPractice(lesson.title, since: began)
            began = Date()
        }
    }

    private var progress: Double {
        let pages = Double(lesson.pages.count)
        let total = pages + Double(max(1, lesson.questions))
        switch phase {
        case .intro(let i): return Double(i) / total
        case .exercise: return (pages + Double(question)) / total
        case .result: return 1
        }
    }

    private func introPage(_ index: Int) -> some View {
        let page = lesson.pages[index]
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(page.title)
                        .heavy(.title)
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    IntroVisualView(visual: page.visual)
                    Text(page.text)
                        .font(.system(.title3, design: .rounded, weight: .semibold))
                        .lineSpacing(4)
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
            }
            .id(index)
            Button(index + 1 < lesson.pages.count ? L("Seguir") : L("¡A practicar!")) {
                withAnimation {
                    phase = index + 1 < lesson.pages.count ? .intro(index + 1) : .exercise
                }
            }
            .buttonStyle(KeyButtonStyle(tone: .red))
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
    }

    private var isDaily: Bool { lesson.id.hasPrefix("reto-") }
    private var isPartChallenge: Bool { lesson.id.hasPrefix("parte-") }

    /// 3 estrellas sin fallos, 2 con un 90 % o más, 1 aprobando
    private func starsFor(_ score: Int) -> Int {
        if score >= lesson.questions { return 3 }
        if Double(score) >= Double(lesson.questions) * 0.9 { return 2 }
        return 1
    }

    private func resultView(_ score: Int) -> some View {
        let passed = score >= lesson.passMark
        let stars = passed ? starsFor(score) : 0
        let next = passed && onNext != nil ? store.nextStep(after: lesson.id, pro: pro.canUse(.library)) : nil
        return VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 20) {
                    BigStars(stars: stars).padding(.top, 60)
                    Text(headline(passed))
                        .heavy(.largeTitle)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    Text(passed ? resultText(score) : L("{0} de {1} bien. Necesitas {2} para pasar.", score, lesson.questions, lesson.passMark))
                        .strong(.title3)
                        .foregroundStyle(Theme.onEbony)
                        .multilineTextAlignment(.center)
                    if passed && isDaily {
                        Text(L("Llevas {0} {1} leyendo música. Mañana, 5 melodías nuevas.", store.challengeStreak, store.challengeStreak == 1 ? L("día") : L("días")))
                            .strong(.headline)
                            .foregroundStyle(Theme.gold)
                            .multilineTextAlignment(.center)
                    }
                    if let next { NextStepCard(step: next).padding(.top, 14) }
                    if passed && !isDaily && !isPartChallenge {
                        Button(L("Ver el resumen de la lección")) { showSheet = true }
                            .strong(.headline)
                            .foregroundStyle(.white)
                            .frame(minHeight: 44)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
            VStack(spacing: 12) {
                if passed {
                    if let next, let onNext {
                        Button(next.isMusic ? L("Tocarla ahora") : L("Seguir")) { onNext(next) }
                            .buttonStyle(KeyButtonStyle(tone: .red))
                        plainButton(L("Volver al camino")) { dismiss() }
                    } else {
                        Button(L("Seguir")) { dismiss() }.buttonStyle(KeyButtonStyle(tone: .red))
                    }
                } else {
                    Button(L("Probar otra vez")) {
                        attempt += 1
                        question = 0
                        withAnimation { phase = .exercise }
                    }
                    .buttonStyle(KeyButtonStyle(tone: .red))
                    if lesson.pages.isEmpty {
                        plainButton(L("Volver")) { dismiss() }
                    } else {
                        plainButton(L("Ver la explicación")) {
                            question = 0
                            withAnimation { phase = .intro(0) }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .foregroundStyle(.white)
        .sheet(isPresented: $showSheet) {
            NavigationStack {
                ScrollView {
                    LessonSheetView(lesson: lesson)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .padding(16)
                }
                .themedBackground()
                .navigationTitle(L("Resumen"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button(L("Cerrar")) { showSheet = false } } }
            }
            .fontDesign(.rounded)
        }
        .onAppear { save(score, passed: passed) }
    }

    private func headline(_ passed: Bool) -> String {
        if !passed { return L("¡Casi lo tienes!") }
        if isPartChallenge { return L("¡Parte completada!") }
        if isDaily { return L("¡Reto superado!") }
        return L("¡{0}!\nYa lo tienes", lesson.title)
    }

    private func resultText(_ score: Int) -> String {
        score == lesson.questions ? L("{0} de {1}, sin fallos", score, score) : L("{0} de {1} bien. Repítela sin fallos y ganas las 3 estrellas", score, lesson.questions)
    }

    private func plainButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .strong(.headline)
            .foregroundStyle(.white)
            .frame(minHeight: 44)
    }

    private func save(_ score: Int, passed: Bool) {
        guard passed else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        if isDaily {
            store.markChallengeDone()
            return
        }
        store.markFoundationDone(lesson.id)
        store.setStars(starsFor(score), for: lesson.id)
        if !isPartChallenge { store.saveLessonSheet(lesson, pdf: LessonSheetView.makePDF(lesson)) }
    }
}

/// Las tres estrellas grandes del final
struct BigStars: View {
    let stars: Int
    @State private var shown = false

    var body: some View {
        HStack(alignment: .bottom, spacing: 6) {
            star(1).rotationEffect(.degrees(-12))
            star(2).padding(.bottom, 26)
            star(3).rotationEffect(.degrees(12))
        }
        .onAppear { withAnimation(.spring(duration: 0.5, bounce: 0.5)) { shown = true } }
        .accessibilityElement()
        .accessibilityLabel(L("{0} de 3 estrellas", stars))
    }

    private func star(_ i: Int) -> some View {
        Image(systemName: "star.fill")
            .font(.system(size: i == 2 ? 92 : 74))
            .foregroundStyle(i <= stars ? Theme.gold : Theme.ebonyKey)
            .scaleEffect(shown ? 1 : 0.6)
    }
}

/// Tarjeta con lo que viene después
struct NextStepCard: View {
    let step: JourneyStep

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: step.isMusic ? "music.note" : "arrow.right")
                .font(.system(size: 28, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .keyShape(.purple, radius: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(step.isMusic ? L("Canción nueva") : L("Lo siguiente")).strong(.subheadline).foregroundStyle(Theme.grey)
                Text(step.title).heavy(.title3).foregroundStyle(Theme.ebony)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .keyShape(.ivory, radius: 26, edge: 6)
        .environment(\.colorScheme, .light)
    }
}

struct IntroVisualView: View {
    let visual: IntroVisual

    var body: some View {
        switch visual {
        case .keyboard(let low, let highlight, let labels):
            PianoKeyboard(lowMidi: low, octaves: 1, labels: labels, highlight: Set(highlight), height: 140)
                .padding(14)
                .keyShape(.white, radius: 26, edge: 6)
        case .staff(let clef, let notes, let labels):
            StaffView(clef: clef, notes: notes, labels: labels, height: 150)
                .padding(14)
                .keyShape(.white, radius: 26, edge: 6)
                .onTapGesture {
                    // Toca las notas una detrás de otra
                    for (i, n) in notes.enumerated() {
                        DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.45) {
                            MainActor.assumeIsolated { NotePlayer.shared.play(n.midi, duration: 0.5) }
                        }
                    }
                }
        case .figures:
            FiguresRow().padding(14)
                .keyShape(.white, radius: 26, edge: 6)
        case .rests:
            FiguresRow(rests: true).padding(14)
                .keyShape(.white, radius: 26, edge: 6)
        case .timeSignatures:
            TimeSignaturesRow().padding(14)
                .keyShape(.white, radius: 26, edge: 6)
        case .sound(let clip, let low):
            VStack(spacing: 12) {
                PianoKeyboard(lowMidi: low, octaves: max(1, Int(ceil(Double((clip.notes.max() ?? low) - low + 1) / 12))),
                              labels: true, highlight: Set(clip.notes), height: 130)
                PlayClipButton(clip: clip)
            }
            .padding(14)
            .keyShape(.white, radius: 26, edge: 6)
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
        case .thumbPass:
            ThumbPassCard()
        case .none:
            EmptyView()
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
    var drill: PedalDrill? = nil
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
    var onProgress: (Int) -> Void = { _ in }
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
    /// Si quiere tocar en su piano, se recuerda para la próxima lección
    @AppStorage("escucharPiano") private var prefersPiano = false
    private var detector: PitchDetector { PitchDetector.shared }

    private var clef: Clef {
        switch kind {
        case .readNote(let c, _), .noteToKey(let c, _), .melody(let c, _, _): return c
        default: return .treble
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if isTap {
                RhythmTapper(pattern: question.rhythm) { ok in
                    // Puedes repetirlo: cuenta en cuanto te salga bien
                    guard answered != true else { return }
                    if ok { score += 1 }
                    answered = ok
                }
                .id(number)
                .padding(.horizontal, 24)
                .padding(.top, 20)
                .padding(.bottom, 14)
            } else if let drill = question.drill {
                PedalTrainer(drill: drill) { ok in
                    guard answered != true else { return }
                    if ok { score += 1 }
                    answered = ok
                }
                .id(number)
                .padding(.horizontal, 24)
                .padding(.top, 20)
                .padding(.bottom, 14)
            } else if case .travel(let clips) = kind {
                TravelTrainer(clip: clips[min(number, clips.count - 1)]) { ok in
                    // Puedes repetirlo: cuenta en cuanto te salga bien
                    guard answered != true else { return }
                    if ok { score += 1 }
                    answered = ok
                }
                .id(number)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text(title)
                            .heavy(.title)
                            .foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                        prompt
                        if !usesKeyboard { options }
                        feedback
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                }
            }

            if answered != nil {
                Button(L("Seguir")) { next() }
                    .buttonStyle(KeyButtonStyle(tone: answered == true ? .green : .red))
                    .padding(.horizontal, 24)
                    .padding(.bottom, usesKeyboard ? 14 : 16)
            } else if usesKeyboard {
                micBar.padding(.bottom, 14)
            }

            if usesKeyboard { keyboard }
        }
        .onAppear {
            makeQuestion()
            if usesKeyboard && (prefersPiano || MIDIKeyboard.shared.isConnected) { startListening() }
        }
        .onDisappear { detector.stop() }
        .onKeyboardPlugged { if usesKeyboard && !listen { startListening() } }
        .alert(L("Micrófono desactivado"), isPresented: Binding(get: { detector.permissionDenied },
                                                             set: { detector.permissionDenied = $0 })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(L("Para que la app te escuche, activa el micrófono en Ajustes › Privacidad y seguridad › Micrófono › Práctica."))
        }
    }

    /// Tocar en tu piano de verdad: la app escucha por el micrófono
    private var micBar: some View {
        Button { toggleListening() } label: {
            Label(listen ? (detector.heardMidi.map { L("Oigo un {0}", Self.noteName($0).inSentence) } ?? L("Te escucho: toca en tu piano"))
                         : L("Tocar en mi piano"),
                  systemImage: PianoEar.symbol(listen))
        }
        .buttonStyle(KeyButtonStyle(tone: listen ? .green : .white, height: 44, radius: 14, edge: 4, font: .callout, fill: false))
    }

    private var keyboard: some View {
        let range = kind.keyboard
        return KeyboardDock {
            PianoKeyboard(lowMidi: range.low, octaves: range.octaves,
                          labels: answered != nil || (isMelody && mistakes >= 2), onlyDo: true,
                          marks: keyMarks, height: range.octaves > 1 ? 165 : 185) { midi in
                answerKey(midi)
            }
        }
    }

    static func noteName(_ midi: Int) -> String {
        let names = [L("Do"), L("Do♯"), L("Re"), L("Re♯"), L("Mi"), L("Fa"), L("Fa♯"), L("Sol"), L("Sol♯"), L("La"), L("La♯"), L("Si")]
        return names[((midi % 12) + 12) % 12]
    }

    private func toggleListening() {
        if listen {
            detector.stop()
            listen = false
            prefersPiano = false
        } else {
            startListening()
        }
    }

    private func startListening() {
        listen = true
        Task {
            await detector.start { midi in
                answerKey(midi)
            }
            listen = detector.isListening
            if !detector.isExact { prefersPiano = detector.isListening }
        }
    }

    private var isMelody: Bool {
        if case .melody = kind { return true }
        return false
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

    private var title: String {
        switch kind {
        case .findKey: return L("Toca el {0}", question.note?.name.inSentence ?? "")
        case .readNote: return L("¿Qué nota es?")
        case .noteToKey: return L("Toca esta nota")
        case .melody: return answered == nil ? L("Toca la melodía") : L("¡Melodía terminada!")
        case .figureBeats: return question.isRest ? L("¿Cuánto dura este silencio?") : L("¿Cuánto dura esta figura?")
        case .barBeats: return L("¿Cuántos tiempos suman?")
        case .buildChord: return L("Toca el acorde {0}", question.tuneTitle)
        case .quiz: return question.quiz?.text ?? ""
        case .tapRhythm: return L("Toca este ritmo")
        case .pedal: return L("Pon el pedal")
        case .travel: return ""
        }
    }

    /// «Va justo después de mi»
    private var hint: String? {
        guard answered == nil else { return nil }
        switch kind {
        case .findKey, .noteToKey:
            guard let note = question.note else { return nil }
            if note.nameIndex == 0 { return L("Pista: está justo a la izquierda de las dos negras") }
            return L("Pista: va justo después de {0}", WrittenNote.names[(note.nameIndex + 6) % 7].inSentence)
        case .melody:
            if mistakes >= 2 { return L("Te dejo los nombres a la vista") }
            return mistakes == 1 ? L("Casi. Mira bien la nota morada") : L("Toca la nota morada. Sin prisa")
        case .buildChord:
            return L("{0} de {1} notas. De una en una o todas a la vez", chordFound.count, question.chordTarget.count)
        default: return nil
        }
    }

    @ViewBuilder
    private var prompt: some View {
        switch kind {
        case .findKey, .tapRhythm, .pedal, .travel:
            EmptyView()
        case .readNote, .noteToKey:
            if let note = question.note {
                StaffView(clef: clef, notes: [note], labels: answered != nil,
                          colors: answered == nil ? [:] : [0: answered == true ? Theme.green : .red],
                          height: 165)
                    .card(padding: 14)
            }
        case .melody:
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(question.tuneTitle).strong(.headline).foregroundStyle(Theme.grey)
                    Spacer()
                    Button { playMelody() } label: { Label(L("Oírla"), systemImage: "speaker.wave.2.fill") }
                        .strong(.headline)
                        .foregroundStyle(Theme.purple)
                        .frame(minHeight: 44)
                }
                StaffView(clef: clef, notes: question.melody, labels: answered != nil || mistakes >= 2,
                          colors: melodyColors, height: 150)
            }
            .card(padding: 14)
        case .figureBeats:
            if let f = question.figure {
                FigureGlyph(glyph: question.isRest ? f.restGlyph : f.glyph, size: 90)
                    .frame(maxWidth: .infinity)
                    .card(padding: 14)
            }
        case .barBeats:
            HStack(spacing: 4) {
                ForEach(Array(question.bar.enumerated()), id: \.offset) { _, f in
                    FigureGlyph(glyph: f.glyph, size: 64)
                }
            }
            .frame(maxWidth: .infinity)
            .card(padding: 14)
        case .buildChord:
            Button {
                NotePlayer.shared.play(SoundClip(notes: question.chordMidis, together: true, length: 1.2))
            } label: {
                Label(L("Oírlo"), systemImage: "speaker.wave.2.fill")
            }
            .buttonStyle(KeyButtonStyle(tone: .white, height: 52, font: .headline))
        case .quiz:
            VStack(spacing: 14) {
                if let glyph = question.quiz?.glyph {
                    FigureGlyph(glyph: glyph, size: 70)
                        .frame(maxWidth: .infinity)
                        .card(padding: 10)
                }
                if let keys = question.quiz?.keys {
                    QuizKeys(keys: keys)
                }
                if let steps = question.quiz?.chord {
                    ChordCard(clef: .treble, steps: steps, arpeggio: question.quiz?.arpeggio ?? false)
                }
                if let clip = question.quiz?.sound {
                    Button { NotePlayer.shared.play(clip) } label: { Label(L("Escuchar"), systemImage: "speaker.wave.2.fill") }
                        .buttonStyle(KeyButtonStyle(tone: .purple))
                }
            }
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

    private var options: some View {
        VStack(spacing: 12) {
            // Las respuestas cortas (nombres de nota, tiempos) van de dos en dos
            let short = question.options.allSatisfy { $0.count <= 12 }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: short ? 2 : 1), spacing: 12) {
                ForEach(Array(question.options.enumerated()), id: \.offset) { i, option in
                    Button(option) { answerOption(i) }
                        .buttonStyle(KeyButtonStyle(tone: optionTone(i), height: 58, font: .headline))
                        .allowsHitTesting(answered == nil)
                }
            }
        }
    }

    @ViewBuilder
    private var feedback: some View {
        if let ok = answered {
            Label(ok ? L("¡Bien!") : feedbackText, systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                .heavy(.headline)
                .foregroundStyle(ok ? Theme.greenText : Theme.red)
        } else if let hint {
            Text(hint).strong(.headline).foregroundStyle(Theme.grey)
        }
    }

    private var feedbackText: String {
        switch kind {
        case .findKey, .readNote, .noteToKey: return L("Era un {0}", question.note?.name.inSentence ?? "")
        case .melody: return L("Terminada con {0} fallos. ¡Repítela cuando quieras!", mistakes)
        case .figureBeats, .barBeats, .quiz: return L("Era: {0}", question.options[question.correctOption ?? 0].inSentence)
        case .tapRhythm: return L("Casi: escúchalo otra vez y cuenta en voz alta")
        case .pedal: return L("Casi: míralo otra vez y prueba más tranquilo")
        case .travel: return ""
        case .buildChord: return L("Esa nota no es del acorde. Mira las teclas en verde")
        }
    }

    private func optionTone(_ i: Int) -> KeyTone {
        guard answered != nil else { return .white }
        if i == question.correctOption { return .green }
        return i == chosenOption ? .red : .white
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
        onProgress(number)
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
                q.tuneTitle = L("Melodía nueva")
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
            q.options = choices.map { L("{0} tiempos", Int($0)) }
            q.correctOption = choices.firstIndex(of: beats)
        case .tapRhythm(let patterns):
            // Del más fácil al más difícil
            q.rhythm = patterns[min(number, patterns.count - 1)]
        case .pedal(let drills):
            q.drill = drills[min(number, drills.count - 1)]
        case .travel:
            break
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
    /// Pulso por el que va el compás (0 = parado)
    @State private var count = 0
    @State private var pressed = false
    @State private var hits: [Bool] = []

    private var onsets: [Double] {
        var t = 0.0
        return pattern.map { d in defer { t += d }; return t }
    }

    private var message: String {
        switch mode {
        case .idle: return L("Escúchalo o dale a la tecla grande y repítelo")
        case .listening: return L("Escucha y sigue el pulso")
        case .countIn: return L("Cuenta cuatro y entra")
        case .recording: return L("¡Ahora tú!")
        case .done: return hits.allSatisfy { $0 } ? L("¡Clavado!") : L("Casi: escúchalo otra vez y cuenta en voz alta")
        }
    }

    private var padTitle: String {
        switch mode {
        case .idle: return L("Empezar")
        case .listening: return L("Escucha…")
        case .countIn: return L("Prepárate…")
        case .recording: return L("Toca aquí")
        case .done: return L("Otra vez")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text(L("Toca este ritmo")).heavy(.title).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { listen() } label: { Label(L("Oírlo"), systemImage: "speaker.wave.2.fill") }
                    .strong(.headline)
                    .foregroundStyle(Theme.purple)
                    .frame(minHeight: 44)
                    .disabled(busy)
            }
            HStack(spacing: 6) {
                ForEach(Array(pattern.enumerated()), id: \.offset) { i, d in
                    VStack(spacing: 4) {
                        FigureGlyph(glyph: rhythmGlyph(d), size: 60)
                        Circle()
                            .fill(hits.count > i ? (hits[i] ? Theme.leaf : Theme.felt) : Color.clear)
                            .frame(width: 12, height: 12)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .card(padding: 14)
            HStack(spacing: 10) {
                ForEach(1...4, id: \.self) { i in
                    Text("\(i)")
                        .heavy(.title2)
                        .foregroundStyle(i <= count ? Theme.ebony : Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .keyShape(i <= count ? .yellow : .white, radius: 12, flatTop: true)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(L("Pulso"))
            Text(message).strong(.headline).foregroundStyle(Theme.greenText)
            pad
        }
    }

    private var busy: Bool { mode == .listening || mode == .countIn || mode == .recording }

    /// La tecla gigante: responde al tocar, no al soltar, para no ir tarde
    private var pad: some View {
        Text(padTitle)
            .heavy(.largeTitle)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 110, maxHeight: .infinity)
            .keyShape(.purple, radius: 30, edge: 10, pressed: pressed)
            .opacity(mode == .listening || mode == .countIn ? 0.55 : 1)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !pressed else { return }
                    pressed = true
                    if mode == .recording { tap() }
                }
                .onEnded { _ in
                    pressed = false
                    if !busy { record() }
                })
            .accessibilityElement()
            .accessibilityLabel(padTitle)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { mode == .recording ? tap() : record() }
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

    /// Dos compases de pulso: el primero para entrar y el segundo con el ritmo
    private func pulse() {
        for i in 0..<8 {
            after(Double(i) * beat) {
                NotePlayer.shared.click(accent: i % 4 == 0)
                count = i % 4 + 1
            }
        }
    }

    private func listen() {
        guard !busy else { return }
        mode = .listening
        hits = []
        pulse()
        for o in onsets {
            after((4 + o) * beat) { NotePlayer.shared.play(72, duration: 0.3) }
        }
        after(8.3 * beat) {
            count = 0
            mode = .idle
        }
    }

    private func record() {
        guard !busy else { return }
        mode = .countIn
        hits = []
        taps = []
        startTime = CACurrentMediaTime() + 4 * beat
        pulse()
        after(4 * beat - 0.25) { mode = .recording }
        after(8.6 * beat) { evaluate() }
    }

    private func tap() {
        taps.append(CACurrentMediaTime())
        NotePlayer.shared.play(72, duration: 0.25)
    }

    private func evaluate() {
        mode = .done
        count = 0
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
    var title = L("Escuchar")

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
