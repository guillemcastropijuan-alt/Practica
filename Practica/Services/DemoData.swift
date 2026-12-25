#if DEBUG
import Foundation

/// Datos de ejemplo para sacar capturas en el simulador (solo en compilaciones Debug,
/// nunca en la IPA ni en el App Store). Se activa abriendo la app con `-capturas <pantalla>`.
enum DemoData {
    /// camino, canciones, crear, yo… (ver DemoScreens)
    static var requestedScreen: String? { UserDefaults.standard.string(forKey: "capturas") }

    static func make(live: Bool, onboarding: Bool = false) -> AppData {
        var d = AppData()
        d.settings.onboardingDone = !onboarding
        d.settings.tourDone = true
        d.settings.learningLevel = 3
        d.settings.needsFoundations = true
        d.settings.startPart = 1
        d.settings.foundationsDone = ["p-teclado-dremi", "c-dedos", "p-pentagrama-dremi", "p-melodias-dremi"]
        d.settings.lessonStars = ["p-teclado-dremi": 3, "c-dedos": 2, "p-pentagrama-dremi": 3, "p-melodias-dremi": 3]
        d.settings.weakSpots = [WeakSpot(song: "bach-minueto-sol", chunk: 1, hand: "Izquierda", due: "2026-01-01", misses: 5),
                                WeakSpot(song: "cancion-oda", chunk: 2, hand: "Las dos", due: "2026-01-01", misses: 2)]
        d.settings.fragmentProgress = ["cancion-oda|0", "cancion-oda|0|Derecha", "cancion-estrellita|tocada"]
        var song = Composition()
        song.title = "Mi primera canción"
        d.compositions = [song]
        d.settings.userName = "Guillem"
        d.settings.dailyGoalMinutes = 20
        let cal = Calendar.practice
        let now = Date()

        let pieces = [
            Piece(title: "Nocturno op. 9 n.º 2", composer: "Frédéric Chopin", status: .polishing, targetBPM: 66),
            Piece(title: "Clair de lune", composer: "Claude Debussy", status: .learning),
            Piece(title: "Sonata K. 545, 1.er mov.", composer: "W. A. Mozart", status: .polishing, targetBPM: 132),
            Piece(title: "Estudio op. 10 n.º 3", composer: "Frédéric Chopin", status: .learning),
            Piece(title: "Preludio en do mayor, BWV 846", composer: "J. S. Bach", status: .mastered),
            Piece(title: "Gymnopédie n.º 1", composer: "Erik Satie", status: .mastered),
        ]
        d.pieces = pieces
        // Camino: dos lecciones hechas y una a medias
        for (id, done) in [("bach-preludio-do", 99), ("bach-invencion-1", 99), ("bach-invencion-8", 2)] {
            guard let item = LibraryCatalog.piece(id) else { continue }
            var p = Piece(title: item.title, composer: item.composer, status: done == 99 ? .mastered : .learning,
                          targetBPM: item.targetBPM)
            p.lessonID = id
            p.lessonDone = Array(0..<min(done, item.steps.count))
            if let url = item.pdfURL {
                let name = "\(id).pdf"
                try? FileManager.default.copyItem(at: url, to: Paths.scores.appendingPathComponent(name))
                p.scores = [Attachment(fileName: name, displayName: "Partitura", kind: .pdf)]
            }
            d.pieces.append(p)
        }

        var routine = Routine.sample
        routine.blocks[2].pieceID = pieces[0].id
        let technique = Routine(name: "Técnica a fondo", blocks: [
            RoutineBlock(title: "Escalas mayores", minutes: 10),
            RoutineBlock(title: "Arpegios", minutes: 10),
            RoutineBlock(title: "Estudio", minutes: 20, pieceID: pieces[3].id),
        ])
        d.routines = [routine, technique]

        // Sesiones de los últimos 80 días (siempre las mismas)
        var seed: UInt32 = 2026
        func rand(_ n: Int) -> Int {
            seed = seed &* 1_664_525 &+ 1_013_904_223
            return Int(seed >> 8) % max(1, n)
        }
        let tags = AppSettings.defaultFocusTags
        let active = Array(pieces.prefix(4))
        for back in (0...80).reversed() {
            guard let day = cal.date(byAdding: .day, value: -back, to: cal.startOfDay(for: now)) else { continue }
            let practiced = back <= 11 || rand(10) < 7
            if !practiced { continue }
            let sessionsToday = back == 0 ? 1 : (rand(4) == 0 ? 2 : 1)
            for k in 0..<sessionsToday {
                let hour = k == 0 ? 18 + rand(3) : 10 + rand(2)
                guard let start = cal.date(bySettingHour: hour, minute: rand(60), second: 0, of: day) else { continue }
                var segments: [Segment] = []
                let parts = 1 + rand(3)
                for _ in 0..<parts {
                    let p = active[rand(active.count)]
                    segments.append(Segment(pieceID: p.id, pieceTitle: p.title, seconds: (8 + rand(22)) * 60))
                }
                if back == 0 { segments = [Segment(pieceID: pieces[0].id, pieceTitle: pieces[0].title, seconds: 22 * 60)] }
                let total = segments.reduce(0) { $0 + $1.seconds }
                var focus: [String] = []
                for _ in 0..<(1 + rand(3)) {
                    let t = tags[rand(tags.count)]
                    if !focus.contains(t) { focus.append(t) }
                }
                let notes = back == 1 ? "El compás 13 ya sale limpio. Mañana: pedal en la segunda página." : ""
                d.sessions.append(PracticeSession(start: start, end: start.addingTimeInterval(Double(total)),
                                                  segments: Store.merge(segments), focus: focus, notes: notes,
                                                  rating: 2 + rand(4)))
            }
        }
        d.sessions.removeAll { $0.start > now }
        d.sessions.sort { $0.start > $1.start }

        if live {
            var s = ActiveSession()
            s.startedAt = now.addingTimeInterval(-14 * 60 - 25)
            s.routineID = routine.id
            s.routineName = routine.name
            s.segments = [
                Segment(label: "Calentamiento", seconds: 5 * 60 + 10),
                Segment(label: "Escalas y arpegios", seconds: 6 * 60 + 40),
            ]
            s.blockIndex = 1
            s.currentLabel = "Escalas y arpegios"
            s.blockStartOffset = 5 * 60 + 10
            s.accumulated = 0
            s.runningSince = now.addingTimeInterval(-155)
            d.activeSession = s
        }
        return d
    }
}
#endif
