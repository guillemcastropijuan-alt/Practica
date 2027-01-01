#if DEBUG
import SwiftUI

/// Solo para las capturas del simulador: abre una pantalla concreta
struct DemoScreens: View {
    private static let names = ["bienvenida", "leccion", "nota", "ritmo", "test", "fin", "mira", "aprende", "aprende-juntas",
                                "toca", "resultado", "componer", "profe", "adorno", "guia", "galeria", "camino-abajo", "leida", "leida-mira", "voces", "tritono", "pedal", "mira-pedal", "aprende-pedal", "nueva", "nueva-album", "autores", "autor", "midi", "viajes", "viaje-pase", "viaje-girada", "viaje-toca", "viaje-sin", "viaje-manos", "teclado", "revisar", "napolitana", "lacrimosa", "horizontal", "aprende-horizontal", "toca-horizontal", "banda", "dedos", "repaso", "repaso-trozo"]
    static var name: String? {
        guard let wanted = DemoData.requestedScreen, names.contains(wanted) else { return nil }
        return wanted
    }

    var body: some View {
        switch Self.name {
        case "bienvenida": OnboardingView()
        case "leccion": lesson("p-fa-sol")
        case "adorno": lesson("a-trino")
        case "nota": exercise("p-pentagrama-dremi")
        case "ritmo": exercise("p-ritmo-1")
        case "test": exercise("a-septimas-test")
        case "fin": DemoFinish()
        case "pedal": exercise("d-cambio")
        case "mira-pedal": song("chopin-nocturno-72", .watch)
        case "aprende-pedal": DemoLearn(id: "pop-rising-3", both: true)
        case "revisar": DemoCheck()
        case "lacrimosa": song("pop-lacrimosa-3", .watch)
        case "horizontal": song("pop-lacrimosa-2", .watch).onAppear { turn() }
        case "aprende-horizontal": DemoLearn(id: "pop-rising-3", both: true).onAppear { turn() }
        case "toca-horizontal": song("pop-lacrimosa-2", .play).onAppear { turn() }
        case "nueva": song("vivaldi-verano-3", .watch)
        case "nueva-album": song("chaikovski-dulce-sueno", .watch)
        case "autores": NavigationStack { AuthorsView { _ in } }
        case "autor": NavigationStack { AuthorSongsView(author: .init(name: "Piotr Ilich Chaikovski", count: 40)) { _ in } }
        case "midi": DemoMIDI()
        case "viajes": NavigationStack { TravelListView() }
        case "viaje-pase": lesson("r-pulgar")
        case "viaje-girada": ScrollView { ThumbPassCard().padding() }.defaultScrollAnchor(.bottom)
        case "viaje-sin": exercise("r-negras")
        case "viaje-manos": demoTravel("r-reparto")
        case "viaje-toca": exercise("r-derecha").task { await playTravel() }
        case "teclado": NavigationStack { KeyboardConnectView().themedBackground().navigationTitle("Conectar mi teclado").navigationBarTitleDisplayMode(.inline) }
            .task { MIDIKeyboard.shared.start(); MIDIKeyboard.shared.plugFake(); try? await Task.sleep(for: .seconds(1)); MIDIKeyboard.shared.sendFake([0x90, 67, 90]) }
        case "banda": song("pop-rising-2", .watch)
        case "dedos": DemoFingers()
        case "repaso": ReviewView()
        case "repaso-trozo": DemoReviewChunk()
        case "mira": song("beethoven-para-elisa", .watch)
        case "toca": song("cancion-oda", .play)
        case "aprende": DemoLearn(id: "cancion-oda", both: false)
        case "aprende-juntas": DemoLearn(id: "cancion-estrellita", both: true)
        case "resultado": DemoResult()
        case "componer": ComposeStudioView(composition: composition)
        case "profe": TutorView(demoQuestion: "¿Cómo paso el pulgar?")
        case "galeria": HandGallery()
        case "camino-abajo": DemoPathEnd()
        case "leida": DemoOwn(review: true)
        case "leida-mira": DemoOwn(review: false)
        case "voces": lesson("x-voces")
        case "tritono": lesson("x-tritono")
        case "napolitana": lesson("x-napolitana")
        case "guia":
            if let item = LibraryCatalog.piece("bach-minueto-sol"), let guide = PieceGuides.guide(for: item.id) {
                NavigationStack { PieceGuideView(item: item, guide: guide, startPage: 4) }
            }
        default: EmptyView()
        }
    }

    private func turn() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 14) { MainActor.assumeIsolated { Turn.to(landscape: true) } }
    }

    @ViewBuilder
    private func lesson(_ id: String) -> some View {
        if let lesson = Store.allLessons.first(where: { $0.id == id }) { FoundationLessonView(lesson: lesson) { _ in } }
    }

    /// El ejercicio que usa las dos manos
    @ViewBuilder
    private func demoTravel(_ id: String) -> some View {
        if let base = TravelLessons.lessons.first(where: { $0.id == id }), case .travel(let clips) = base.exercise {
            FoundationLessonView(lesson: FoundationLesson(id: base.id, title: base.title, subtitle: "", symbol: base.symbol, pages: [],
                                                          exercise: .travel(Array(clips.suffix(1))), questions: 1))
        }
    }

    /// Un teclado de mentira toca el arpegio y se frena en el primer pase
    private func playTravel() async {
        let keys = MIDIKeyboard.shared
        keys.start()
        keys.plugFake()
        try? await Task.sleep(for: .seconds(4))
        for note in TravelLessons.twoOctavesR.notes {
            try? await Task.sleep(for: .seconds(note.beat == 3 ? 0.95 : 0.38))
            keys.sendFake([0x90, UInt8(note.midi), 80])
            keys.sendFake([0x80, UInt8(note.midi), 0])
        }
    }

    /// La lección, ya en el ejercicio
    @ViewBuilder
    private func exercise(_ id: String) -> some View {
        if id == "a-septimas-test" {
            FoundationLessonView(lesson: FoundationLesson(id: "demo", title: "Demo", subtitle: "", symbol: "star", pages: [],
                exercise: .quiz([QuizQuestion(text: L("¿Hacia dónde va este mordente?"), options: [L("A la nota de arriba"), L("A la nota de abajo")],
                                              correct: 0, glyph: "\u{E56C}")]), questions: 1))
        } else if let base = Store.allLessons.first(where: { $0.id == id }) {
            let kind: ExerciseKind = id == "p-pentagrama-dremi" ? .noteToKey(.treble, [0, 1, 2, 3, 4]) : base.exercise
            FoundationLessonView(lesson: FoundationLesson(id: base.id, title: base.title, subtitle: base.subtitle, symbol: base.symbol,
                                                          pages: [], exercise: kind, questions: base.questions))
        }
    }

    @ViewBuilder
    private func song(_ id: String, _ mode: SongMode) -> some View {
        if let song = Journey.steps.first(where: { $0.id == id }).flatMap({ Playable($0) }) ?? LibraryCatalog.piece(id).map({ Playable($0) }) { SongScreen(song: song, mode: mode) }
    }

    private var composition: Composition {
        var c = Mood.adventure.start("Aventura en el bosque")
        let notes: [(Int?, Double)] = [(64, 1), (67, 1), (72, 2), (71, 1), (67, 0.5), (69, 0.5), (71, 2)]
        c.melody = notes.map { MelodyNote(midi: $0.0, beats: $0.1) }
        return c
    }
}

private struct DemoFinish: View {
    var body: some View {
        VStack(spacing: 24) {
            BigStars(stars: 3).padding(.top, 100)
            Text("¡Fa y sol!\nYa lo tienes").heavy(.largeTitle).multilineTextAlignment(.center)
            Text("10 de 10, sin fallos").strong(.title3).foregroundStyle(Theme.onEbony)
            if let next = Journey.steps.first(where: { $0.id == "cancion-oda" }) { NextStepCard(step: next) }
            Spacer()
            Button("Tocarla ahora") {}.buttonStyle(KeyButtonStyle(tone: .red))
        }
        .padding(24)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .background(Theme.ebony.ignoresSafeArea())
    }
}

private struct DemoLearn: View {
    let id: String
    let both: Bool
    @Environment(Store.self) private var store
    @State private var data: PlayableData?

    private var song: Playable? { Journey.steps.first { $0.id == id }.flatMap { Playable($0) } }

    var body: some View {
        if let song {
            if let data {
                LearnView(song: song, data: data, chunk: 0) { _ in }
            } else {
                Color.black.task {
                    store.updateSettings { $0.fragmentProgress = both ? ["\(id)|0|Derecha", "\(id)|0|Izquierda"] : [] }
                    data = PlayableData.load(id, song: song.song?.clip, bpm: 90)
                }
            }
        }
    }
}

private struct DemoFingers: View {
    @State private var data: PlayableData?

    var body: some View {
        if let data {
            FingerEditorView(title: "Lacrimosa", data: data, custom: [:], onSave: { _, _ in }, demoBeat: 12)
        } else {
            Color.black.task { data = PlayableData.load("pop-lacrimosa-3", song: nil, bpm: 54) }
        }
    }
}

private struct DemoReviewChunk: View {
    @State private var data: PlayableData?

    var body: some View {
        if let item = LibraryCatalog.piece("bach-minueto-sol") {
            if let data {
                LearnView(song: Playable(item), data: data, chunk: 1, review: LearnReview(hand: .left, position: 2, total: 4) { _ in }) { _ in }
            } else {
                Color.black.task { data = PlayableData.load(item.id, song: nil, bpm: 90) }
            }
        }
    }
}

private struct DemoResult: View {
    var body: some View {
        if let step = Journey.steps.first(where: { $0.id == "cancion-oda" }), let song = Playable(step),
           let data = PlayableData.load(song.id, song: song.song?.clip, bpm: 90) {
            SongResultView(song: song, data: data, result: SongResult(total: 62, errors: [7: 60], filter: .right), hasNext: false,
                           onReview: { _ in }, onAgain: {}, onClose: {}, onNext: { _ in })
        }
    }
}

/// Lee de verdad una partitura en PDF, como si la hubiera añadido el usuario
private struct DemoOwn: View {
    let review: Bool
    @State private var own: OwnScore?
    @State private var text = "Leyendo…"

    var body: some View {
        if let own {
            if review {
                ReadingReviewView(own: own, title: "Minueto", isNew: true) {}
            } else {
                SongScreen(song: Playable(Piece(title: "Mi partitura"), own))
            }
        } else {
            Text(text).task {
                let name = "demo-lectura.pdf"
                try? FileManager.default.createDirectory(at: Paths.scores, withIntermediateDirectories: true)
                if let url = LibraryFiles.url("bach-minueto-sol.pdf") {
                    try? FileManager.default.copyItem(at: url, to: Paths.scores.appendingPathComponent(name))
                }
                let start = Date()
                let result = await Task.detached { Result { try ScoreReader.read([Attachment(fileName: name)], pieceID: UUID()) { _, _ in } } }.value
                switch result {
                case .success(let score):
                    NSLog("PRACTICA leida: %d notas, %d compases, %d dudosos, tempo %.0f, en %.2f s", score.reading.notes.count,
                          score.reading.bars.count, score.reading.doubtful.count, score.reading.bpm, Date().timeIntervalSince(start))
                    own = score
                case .failure(let error): text = error.localizedDescription
                }
            }
        }
    }
}

/// Repasa todas las canciones: que carguen, que cuadren dedos y manos, y que las fiestas salgan cuando toca
private struct DemoCheck: View {
    @State private var text = "Revisando…"

    var body: some View {
        ScrollView { Text(text).font(.footnote.monospaced()).padding() }.task {
            var lines: [String] = []
            let day = DateFormatter()
            day.dateFormat = "d/M/yy"
            for festival in Festival.allCases {
                if let d = festival.dates(2027) { lines.append("\(festival.title): \(day.string(from: d.first)) a \(day.string(from: d.last))") }
            }
            lines.append("Ahora: " + Festival.current().map(\.title).joined(separator: ", "))
            text = lines.joined(separator: "\n")
            // Cuánto tarda en abrirse una partitura recién instalada la app
            let opening = await Task.detached { () -> String in
                try? FileManager.default.removeItem(at: FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("Biblioteca"))
                var worst = 0.0, total = 0.0
                let some = LibraryCatalog.all.filter { LibraryFiles.has($0.id + ".pdf") }.enumerated().filter { $0.offset % 20 == 0 }.map(\.element)
                for item in some {
                    let t = Date()
                    if LibraryFiles.url(item.id + ".pdf") == nil { return "MAL: no se abre \(item.id)" }
                    let s = Date().timeIntervalSince(t)
                    worst = max(worst, s)
                    total += s
                }
                return String(format: "Abrir una partitura: %.2f s de media, %.2f la peor", total / Double(some.count), worst)
            }.value
            lines.append(opening)
            text = lines.joined(separator: "\n")
            let start = Date()
            let result = await Task.detached { () -> [String] in
                var bad: [String] = []
                for item in LibraryCatalog.all {
                    guard let score = ScoreFollow.load(item.id), let url = ScorePlayer.midiURL(for: item.id), let midi = MIDINotes.load(url) else {
                        bad.append("\(item.id): no carga")
                        continue
                    }
                    if let pdf = LibraryFiles.data(item.id + ".pdf"), let provider = CGDataProvider(data: pdf as CFData),
                       let document = CGPDFDocument(provider), document.numberOfPages > (score.lines.map(\.page).max() ?? 0) {} else {
                        bad.append("\(item.id): partitura")
                    }
                    if score.fingers.count != midi.notes.count || score.hands.count != midi.notes.count {
                        bad.append("\(item.id): dedos \(score.fingers.count) notas \(midi.notes.count)")
                    }
                }
                return bad
            }.value
            lines.append("\(LibraryCatalog.all.count) obras en \(String(format: "%.1f", Date().timeIntervalSince(start))) s. Con problemas: \(result.count)")
            lines += result.prefix(40)
            // La banda: acordes de una conocida y que ninguna obra la rompa
            let bands = await Task.detached { () -> [String] in
                let names = ["Do", "Do#", "Re", "Mib", "Mi", "Fa", "Fa#", "Sol", "Lab", "La", "Sib", "Si"], kinds = ["", "m", "7", "dim"]
                var out: [String] = []
                for id in ["pop-rising-2", "bach-minueto-sol"] {
                    guard let d = PlayableData.load(id, song: nil, bpm: 100) else { continue }
                    let band = Band(clip: d.clip, meter: d.meter, drums: true)
                    out.append("\(id): " + band.chords.prefix(16).map { names[$0.root] + kinds[$0.kind] }.joined(separator: " "))
                }
                let start = Date()
                var empty = 0, slowest = 0.0
                for item in LibraryCatalog.all {
                    guard let url = ScorePlayer.midiURL(for: item.id), let midi = MIDINotes.piece(item.id, url: url) else { continue }
                    let t = Date()
                    let clip = midi.clip(fromBar: 0, toBar: midi.bars, bpm: 90)
                    if Band(clip: clip, meter: Meter(bar: midi.beatsPerBar, pickup: midi.pickup, beat: midi.compound ? 1.5 : 1), drums: true).chords.isEmpty { empty += 1 }
                    slowest = max(slowest, Date().timeIntervalSince(t))
                }
                out.append(String(format: "Bandas en %.1f s (la más lenta %.2f). Vacías: %d", Date().timeIntervalSince(start), slowest, empty))
                return out
            }.value
            lines += bands
            lines.append("Sonidos de la banda: \(BandPlayer.shared.prepare() ? "bien" : "MAL")")
            text = lines.joined(separator: "\n")
            for line in lines { NSLog("PRACTICA revisar %@", line) }
        }
    }
}

/// El camino colocado en una parte avanzada
private struct DemoPathEnd: View {
    @Environment(Store.self) private var store

    var body: some View {
        PathView().onAppear { store.updateSettings { $0.startPart = 3 } }
    }
}

/// Un teclado de mentira toca una canción entera a través de CoreMIDI
private struct DemoMIDI: View {
    @State private var text = "Probando…"

    var body: some View {
        ScrollView { Text(text).font(.footnote.monospaced()).padding() }.task {
            var lines: [String] = []
            func check(_ name: String, _ ok: Bool) { lines.append((ok ? "BIEN  " : "MAL   ") + name); text = lines.joined(separator: "\n") }
            func wait(_ s: Double = 0.15) async { try? await Task.sleep(for: .seconds(s)) }

            var parser = MIDIParser()
            check("nota partida en dos envíos", parser.feed([0x90, 60]).isEmpty && parser.feed([90]) == [.on(note: 60, velocity: 90)])
            check("tipo sin repetir y reloj por medio", parser.feed([64, 0xF8, 80, 67, 0]) == [.on(note: 64, velocity: 80), .off(note: 67)])
            check("pedal", parser.feed([0xB0, 64, 127, 64, 0]) == [.pedal(true), .pedal(false)])
            check("ignora lo del sistema", parser.feed([0xF0, 1, 2, 3, 0xF7, 0xC0, 5, 0x80, 60, 0]) == [.off(note: 60)])

            let keys = MIDIKeyboard.shared
            keys.start()
            check("sin teclado al empezar", !keys.isConnected)
            keys.plugFake()
            await wait(1)
            check("detecta el teclado: \(keys.devices.joined(separator: ", "))", keys.isConnected)

            guard let data = PlayableData.load("pop-lacrimosa-3", song: nil, bpm: 90) else { return check("cargar canción", false) }
            let player = HandGuidePlayer(clip: data.clip)
            player.setWaitMode(true)
            await PitchDetector.shared.start { player.input($0, fromScreen: false) }
            check("escucha el teclado sin micrófono", PitchDetector.shared.isListening && PitchDetector.shared.isExact)

            var chords = 0, early = 0, steps = 0
            let total = player.groupBeats.count
            while !player.waitFinished, steps < total + 5 {
                let index = player.waitIndex
                let notes = Array(Set(player.targets.map(\.midi))).sorted()
                let classes = Set(notes.map { $0 % 12 }).count
                for (i, note) in notes.enumerated() {
                    keys.sendFake([0x90, UInt8(note), 80])
                    if i == 0, classes > 1 {
                        chords += 1
                        await wait(0.03)
                        if player.waitIndex != index { early += 1 }
                    }
                }
                for note in notes { keys.sendFake([0x80, UInt8(note), 0]) }
                for _ in 0..<60 where player.waitIndex == index && !player.waitFinished { await wait(0.02) }
                steps += 1
            }
            check("canción entera: \(steps) de \(total) pasos", player.waitFinished && steps == total)
            check("fallos: \(player.mistakes)", player.mistakes == 0)
            check("acordes que pasan con una sola nota: \(early) de \(chords)", early == 0 && chords > 0)
            check("teclas sueltas al acabar", keys.pressed.isEmpty)

            player.setWaitMode(true)
            let wrong = (0..<12).first { pc in !player.targets.contains { $0.midi % 12 == pc } } ?? 1
            keys.sendFake([0x90, UInt8(60 + wrong), 80])
            await wait()
            check("cuenta la tecla equivocada", player.mistakes == 1)

            var feet: [Bool] = []
            keys.onPedal = { feet.append($0) }
            keys.sendFake([0xB0, 64, 127])
            keys.sendFake([0xB0, 64, 0])
            await wait()
            check("pedal de verdad", feet == [true, false])
            keys.onPedal = nil
            keys.unplugFake()
            await wait(0.6)
            check("se entera de que lo desenchufan", !keys.isConnected)
        }
    }
}
#endif
