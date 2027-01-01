import SwiftUI

/// Ficha que se guarda al terminar una lección: lo que has aprendido, en partitura
struct LessonSheetView: View {
    let lesson: FoundationLesson
    /// Ancho fijo para el PDF; sin ancho, ocupa todo el ancho disponible (pantalla)
    var width: CGFloat? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.title).font(.title2.weight(.bold))
                Text(lesson.subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
            content
            Text(L("Práctica · fichas de aprendizaje"))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(width == nil ? 16 : 24)
        .frame(width: width, alignment: .leading)
        .frame(maxWidth: width == nil ? .infinity : nil, alignment: .leading)
        .background(Color.white)
        .environment(\.colorScheme, .light)
    }

    @ViewBuilder
    private var content: some View {
        switch lesson.exercise {
        case .findKey(let pool):
            section(L("Las teclas")) {
                PianoKeyboard(lowMidi: 60, octaves: 1, labels: true, highlight: Set(pool.map { WrittenNote(step: $0).midi }), height: 120)
            }
            section(L("En la partitura")) {
                StaffView(clef: .treble, notes: pool.sorted().map { WrittenNote(step: $0) }, labels: true, height: 130)
            }
        case .readNote(let clef, let pool), .noteToKey(let clef, let pool):
            section(L("Notas en {0}", clef.name)) {
                StaffView(clef: clef, notes: pool.sorted().map { WrittenNote(step: $0) }, labels: true, height: 140)
            }
        case .melody(let clef, _, let tunes):
            ForEach(tunes, id: \.self) { tune in
                section(tune.title) {
                    // Como mucho 8 notas por línea para que se lea bien en cualquier ancho
                    VStack(spacing: 2) {
                        ForEach(Array(Self.lines(tune.steps).enumerated()), id: \.offset) { _, line in
                            StaffView(clef: clef, notes: line.map { WrittenNote(step: $0) }, labels: true, height: 120)
                        }
                    }
                }
            }
        case .figureBeats(_, let rests):
            section(L("Figuras")) { FiguresRow() }
            if rests { section(L("Silencios")) { FiguresRow(rests: true) } }
        case .tapRhythm(let patterns):
            section(L("Ritmos")) {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(patterns.enumerated()), id: \.offset) { i, pattern in
                        HStack(spacing: 4) {
                            Text("\(i + 1).").font(.caption).foregroundStyle(.secondary).frame(width: 20)
                            ForEach(Array(pattern.enumerated()), id: \.offset) { _, beats in
                                FigureGlyph(glyph: (NoteFigure.allCases.first { $0.beats == beats } ?? .quarter).glyph, size: 40)
                            }
                        }
                    }
                }
            }
        case .barBeats:
            section(L("Compases")) { TimeSignaturesRow() }
        case .pedal(let drills):
            section(L("Acordes para practicar el pedal")) {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(drills.enumerated()), id: \.offset) { i, drill in
                        Text("\(i + 1).  \(drill.chords.map(\.name).joined(separator: "   "))").font(.headline)
                    }
                }
            }
        case .buildChord(let chords):
            section(L("Acordes")) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(chords, id: \.self) { chord in
                        HStack(spacing: 12) {
                            Text(chord.name).font(.headline).frame(width: 70, alignment: .leading)
                            PianoKeyboard(lowMidi: 12 * ((chord.midis.min() ?? 60) / 12), octaves: 2, labels: false,
                                          highlight: Set(chord.midis), height: 70)
                        }
                    }
                }
            }
            pagesSection
        case .travel(let clips):
            pagesSection
            section(L("Ejercicios")) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(clips, id: \.self) { clip in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(clip.title).font(.headline)
                            Text(HandSheet.fingering(clip)).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        case .quiz:
            pagesSection
        }
    }

    @ViewBuilder
    private var pagesSection: some View {
        if true {
            ForEach(Array(lesson.pages.enumerated()), id: \.offset) { _, page in
                section(page.title) {
                    VStack(alignment: .leading, spacing: 8) {
                        sheetVisual(page.visual)
                        Text(page.text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func sheetVisual(_ visual: IntroVisual) -> some View {
        switch visual {
        case .sound(let clip, let low):
            PianoKeyboard(lowMidi: low, octaves: max(1, Int(ceil(Double((clip.notes.max() ?? low) - low + 1) / 12))),
                          labels: true, highlight: Set(clip.notes), height: 100)
        case .chord(let clef, let steps, let arpeggio):
            StaffView(clef: clef, notes: steps.map { WrittenNote(step: $0) }, labels: true, height: 120, stacked: !arpeggio)
        case .staff(let clef, let notes, let labels):
            StaffView(clef: clef, notes: notes, labels: labels, height: 120)
        case .keyboard(let low, let highlight, let labels):
            PianoKeyboard(lowMidi: low, octaves: 1, labels: labels, highlight: Set(highlight), height: 100)
        case .figures:
            FiguresRow()
        case .rests:
            FiguresRow(rests: true)
        case .timeSignatures:
            TimeSignaturesRow()
        case .fingers(let low, let keys, let fingers):
            FingersCard(low: low, keys: keys, fingers: fingers)
        case .grandStaff(let treble, let bass):
            VStack(spacing: 0) {
                StaffView(clef: .treble, notes: treble.map { WrittenNote(step: $0) }, labels: true, height: 100)
                StaffView(clef: .bass, notes: bass.map { WrittenNote(step: $0) }, labels: true, height: 100)
            }
        case .symbols(let items):
            SymbolsCard(items: items)
        case .posture:
            PostureCard()
        case .thumbPass:
            ThumbPassCard()
        case .hands(let clip):
            VStack(alignment: .leading, spacing: 4) {
                HandStage(clip: clip, beat: 0.001, height: 240)
                Text(HandSheet.fingering(clip)).font(.caption).foregroundStyle(.secondary)
            }
        case .none:
            EmptyView()
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).foregroundStyle(Color(red: 0.24, green: 0.2, blue: 0.54))
            content()
        }
    }

    static func lines(_ steps: [Int], max: Int = 8) -> [[Int]] {
        stride(from: 0, to: steps.count, by: max).map { Array(steps[$0..<min(steps.count, $0 + max)]) }
    }

    /// Convierte la ficha en PDF (para guardarla en Mis piezas)
    @MainActor
    static func makePDF(_ lesson: FoundationLesson) -> Data? {
        let renderer = ImageRenderer(content: LessonSheetView(lesson: lesson, width: 560))
        renderer.proposedSize = ProposedViewSize(width: 560, height: nil)
        let data = NSMutableData()
        renderer.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            guard let consumer = CGDataConsumer(data: data as CFMutableData),
                  let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return }
            context.beginPDFPage(nil)
            draw(context)
            context.endPDFPage()
            context.closePDF()
        }
        return data.length > 0 ? data as Data : nil
    }
}

/// Texto con la digitación de una animación (para la ficha)
enum HandSheet {
    static func fingering(_ clip: HandClip) -> String {
        var lines: [String] = []
        for hand in [Hand.right, Hand.left] {
            let notes = clip.notes.filter { $0.hand == hand }
            guard !notes.isEmpty else { continue }
            let groups = Dictionary(grouping: notes, by: \.beat).sorted { $0.key < $1.key }
            let text = groups.prefix(16).map { group in
                group.value.sorted { $0.midi < $1.midi }
                    .map { "\(NoteNames.name($0.midi)) \($0.finger)" }.joined(separator: "+")
            }.joined(separator: " · ")
            lines.append("\(hand == .right ? L("Derecha") : L("Izquierda")): \(text)\(groups.count > 16 ? " …" : "")")
        }
        return lines.joined(separator: "\n")
    }
}
