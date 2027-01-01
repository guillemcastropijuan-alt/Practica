import Foundation

/// Un paso del camino: una lección, una canción, una obra o el reto que cierra cada parte
enum JourneyStep: Identifiable {
    case lesson(FoundationLesson)
    case song(Song)
    case piece(LibraryPiece)
    case challenge(FoundationLesson)

    var id: String {
        switch self {
        case .lesson(let l), .challenge(let l): return l.id
        case .song(let s): return s.scoreID
        case .piece(let p): return p.id
        }
    }

    var title: String {
        switch self {
        case .lesson(let l), .challenge(let l): return l.title
        case .song(let s): return s.title
        case .piece(let p): return p.shortTitle
        }
    }

    /// Lo que sale debajo del nombre en el camino (las lecciones, solo el nombre)
    var kind: String? {
        switch self {
        case .lesson: return nil
        case .song: return L("Canción")
        case .piece(let p): return p.shortComposer
        case .challenge: return L("Repaso de todo")
        }
    }

    var detail: String {
        switch self {
        case .lesson(let l): return L("{0}. {1} minutos", l.subtitle, l.questions > 6 ? 5 : 3)
        case .song(let s): return s.origin.components(separatedBy: " (").first ?? s.origin
        case .piece(let p): return p.shortComposer
        case .challenge(let l): return l.subtitle
        }
    }

    var isMusic: Bool {
        switch self {
        case .song, .piece: return true
        default: return false
        }
    }
}

struct JourneyPart: Identifiable {
    let number: Int
    let title: String
    let steps: [JourneyStep]
    var id: Int { number }
}

/// El camino entero, en orden: lecciones y canciones mezcladas
@MainActor
enum Journey {
    /// Cada nombre es una lección, una canción (cancion-…) o una obra de la biblioteca
    private static let plan: [(title: String, ids: [String])] = [
        (L("Tus primeras notas"), [
            "p-teclado-dremi", "c-dedos", "p-pentagrama-dremi", "p-melodias-dremi", "p-fa-sol", "c-cinco",
            "p-melodias-5", "cancion-oda", "p-la-si-do", "p-melodias-8", "cancion-estrellita",
        ]),
        (L("Lee y toca con ritmo"), [
            "p-figuras-1", "p-ritmo-1", "cancion-frere", "p-corcheas", "p-ritmo-2", "p-compas", "t-tempo",
            "t-dinamicas", "c-puntillo", "cancion-cumple", "t-articulacion", "c-ligadura",
        ]),
        (L("La mano izquierda"), [
            "p-fa-dosila", "c-izquierda", "p-fa-solfa", "p-melodias-fa", "pop-saints-1", "p-fa-octava",
            "c-gran-pentagrama", "c-manos-juntas", "pop-amazing-1", "c-relajar", "p-agudas", "schumann-melodia",
        ]),
        (L("Tus primeros acordes"), [
            "t-tono", "t-alteraciones", "t-escala", "c-pulgar", "t-intervalos", "t-acorde", "c-acordes-do",
            "schumann-cancion-tarareada", "pop-clair-1", "t-mayor-menor", "c-menores", "c-inversiones", "c-cifrado", "c-pop",
            "c-acompanar", "pop-scarborough-1", "czerny-821-1", "t-arpegio", "c-arpegio-mano", "t-pedal", "d-pie", "d-pisar-soltar", "bach-minueto-sol",
        ]),
        (L("Toca música de verdad"), [
            "c-estudiar", "c-compases", "c-repeticiones", "schumann-pequena-pieza", "c-articulaciones", "c-lineas",
            "r-mano", "r-pulgar", "c-sol-mayor", "schumann-marcha", "c-fa-mayor", "c-armadura", "mozart-minueto-k2", "c-dacapo", "pop-susanna-1",
            "c-anacrusa", "c-tresillo", "burgmuller-candor", "r-derecha", "c-negras", "czerny-821-2", "c-blues", "bach-minueto-la-menor", "bach-minueto-sol-menor",
        ]),
        (L("Inventa y afina el oído"), [
            "c-oido-intervalos", "c-oido-ritmo", "c-menor", "burgmuller-arabesca", "comp-motivo", "comp-pregunta", "burgmuller-progreso",
            "c-oido-melodia", "schumann-campesino", "r-izquierda", "r-grupos", "c-menor-armonica", "c-cadencias", "chaikovski-francesa", "comp-melodia-acordes",
            "burgmuller-pastoral", "c-septima", "comp-progresiones", "c-oido-acordes", "pop-rising-2", "bach-musette", "comp-forma",
            "comp-ritmo", "c-re-mayor", "r-escala", "schumann-jinete", "comp-acompanar", "strauss-danubio", "comp-emocion", "comp-final",
            "burgmuller-inocencia", "c-quintas", "c-expresion", "burgmuller-balada", "clementi-sonatina-1",
        ]),
        (L("Toca como un pianista"), [
            "a-vista-metodo", "a-minueto", "d-sin", "beethoven-minueto-woo82", "a-pedal-ligado", "d-cambio", "schumann-coral", "d-partitura", "d-armonia", "satie-gymnopedie-1",
            "a-mordente", "a-invencion", "bach-invencion-1", "a-la-mi", "pop-rising-3", "a-sib-mib", "chopin-preludio-7",
            "a-funciones", "d-bajo", "brahms-vals-15", "a-septimas", "bach-preludio-do", "r-cuatro", "r-rutina", "a-trino", "a-variaciones", "beethoven-para-elisa",
            "a-que-tono", "r-negras", "r-reparto", "a-vista-intervalos", "chopin-preludio-6", "schumann-paises-lejanos", "a-grupeto", "a-sonata",
            "kuhlau-sonatina-1", "beethoven-sonata-49-2", "a-menor-melodica", "chopin-preludio-4",
            "satie-gnossienne-1", "bach-invencion-8", "grieg-hoja-album", "mozart-k545",
        ]),
        (L("Acordes con color"), [
            "a-dos-cinco-uno", "x-voces", "x-sus", "chopin-preludio-20", "a-dominante-secundaria", "x-novenas", "satie-gymnopedie-3",
            "x-prestados", "schumann-ensueno", "x-disminuido", "a-modular", "x-cadencia-rota", "d-ritmico", "a-medio-pedal", "grieg-muerte-ase",
            "x-romanos", "x-napolitana", "beethoven-claro-de-luna", "x-sexta-aumentada", "x-tritono", "chopin-preludio-9",
            "beethoven-patetica-2",
        ]),
        (L("Modos, voces y ritmos raros"), [
            "x-modos", "x-dorico", "x-lidio", "x-notas-paso", "x-frigio", "satie-gnossienne-3", "x-contrapunto", "x-canon", "x-fuga",
            "x-irregulares", "x-hemiola", "schubert-momento-3", "x-swing", "x-tonos-enteros", "x-octatonica", "chopin-preludio-15",
        ]),
        (L("El gran repertorio"), [
            "a-dos-tres", "debussy-arabesca-1", "x-rubato", "d-nocturno", "chopin-nocturno-72", "chopin-nocturno-9-2", "mozart-marcha-turca",
            "chopin-vals-64-1", "chopin-vals-69-2", "joplin-entertainer", "debussy-claro-de-luna", "liszt-consolacion-3", "a-tres-cuatro", "chopin-fantasia-impromptu", "schubert-impromptu-90-3", "rachmaninov-preludio-23-5", "chopin-balada-1",
        ]),
    ]

    static let parts: [JourneyPart] = {
        let lessons = Dictionary(Store.allLessons.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let songs = Dictionary(Songs.all.map { ($0.scoreID, $0) }, uniquingKeysWith: { a, _ in a })
        return plan.enumerated().map { index, part in
            var steps: [JourneyStep] = part.ids.compactMap { id in
                if let l = lessons[id] { return .lesson(l) }
                if let s = songs[id] { return .song(s) }
                if let p = LibraryCatalog.piece(id) { return .piece(p) }
                return nil
            }
            steps.append(.challenge(challenge(index + 1, steps)))
            return JourneyPart(number: index + 1, title: part.title, steps: steps)
        }
    }()

    static let steps: [JourneyStep] = parts.flatMap(\.steps)

    /// Reto al final de cada parte: tocar en las primeras, preguntas mezcladas en las demás
    private static func challenge(_ number: Int, _ steps: [JourneyStep]) -> FoundationLesson {
        let exercise: ExerciseKind
        let text: String
        var count = 5
        switch number {
        case 1:
            exercise = .melody(.treble, Array(0...7), [])
            text = L("Cinco melodías nuevas con todas las notas que ya sabes.")
        case 2:
            exercise = .tapRhythm([[1, 1, 2], [0.5, 0.5, 1, 1, 1], [1.5, 0.5, 2], [1, 0.5, 0.5, 2], [1.5, 0.5, 0.5, 0.5, 1]])
            text = L("Cinco ritmos, del más fácil al más difícil.")
        case 3:
            exercise = .melody(.bass, Array(-7 ... -1), [])
            text = L("Cinco melodías nuevas para la izquierda.")
        default:
            var all: [QuizQuestion] = []
            for step in steps {
                if case .lesson(let l) = step, case .quiz(let questions) = l.exercise, let first = questions.last { all.append(first) }
            }
            let picked = Array(all.prefix(10))
            exercise = .quiz(picked)
            count = max(1, picked.count)
            text = L("Una pregunta de cada tema de esta parte.")
        }
        return FoundationLesson(id: "parte-\(number)", title: L("Reto de la parte"), subtitle: text, symbol: "star.fill",
                                pages: [], exercise: exercise, questions: count)
    }
}

extension LibraryPiece {
    /// «Para Elisa» en vez de «Para Elisa, WoO 59»
    var shortTitle: String {
        let cut = title.components(separatedBy: ", BWV").first ?? title
        if let r = cut.range(of: ", op.", options: .caseInsensitive) ?? cut.range(of: ", WoO") ?? cut.range(of: ", K.") { return String(cut[..<r.lowerBound]) }
        return cut
    }

    /// Solo el apellido
    var shortComposer: String {
        if family != nil { return composer.components(separatedBy: ",").first ?? composer }
        let whole = ["Popular", "Cuaderno", "Anónimo", "Espiritual"]
        if composerES.contains(" / ") || whole.contains(where: composerES.hasPrefix) { return composer }
        let name = composer.components(separatedBy: " (").first ?? composer
        return name.components(separatedBy: " ").last ?? name
    }
}

extension Store {
    func isDone(_ step: JourneyStep) -> Bool {
        switch step {
        case .lesson(let l), .challenge(let l): return isFoundationDone(l.id)
        case .song(let s): return isPlayed(s.scoreID)
        case .piece(let p): return isPlayed(p.id) || isComplete(p)
        }
    }

    /// El paso que toca ahora. `pro` = tiene todas las obras
    func currentStep(pro: Bool) -> JourneyStep? {
        func waiting(_ step: JourneyStep) -> Bool {
            if isDone(step) || isPostponed(step.id) { return false }
            if case .piece(let p) = step, !pro, p.level != .beginner { return false }
            return true
        }
        let parts = Journey.parts
        return parts.filter { $0.number >= startPart }.flatMap(\.steps).first(where: waiting)
            ?? parts.flatMap(\.steps).first(where: waiting)
    }

    func part(of stepID: String) -> JourneyPart? {
        Journey.parts.first { $0.steps.contains { $0.id == stepID } }
    }

    /// Abierto: ya hecho, es de una parte anterior o está antes del paso de ahora
    func isOpen(_ step: JourneyStep, current: JourneyStep?) -> Bool {
        if isDone(step) || step.id == current?.id { return true }
        guard let current else { return true }
        let all = Journey.steps
        guard let here = all.firstIndex(where: { $0.id == step.id }),
              let now = all.firstIndex(where: { $0.id == current.id }) else { return false }
        return here < now
    }

    /// Lo que viene después de un paso
    func nextStep(after id: String, pro: Bool) -> JourneyStep? {
        let all = Journey.steps
        if let i = all.firstIndex(where: { $0.id == id }), i + 1 < all.count {
            if let next = all[(i + 1)...].first(where: { step in
                if isDone(step) { return false }
                if case .piece(let p) = step, !pro, p.level != .beginner { return false }
                return true
            }) { return next }
        }
        return currentStep(pro: pro)
    }

    /// Empezar por otra parte («esto ya me lo sé»)
    func jump(toPart number: Int) {
        updateSettings { $0.startPart = number }
        saveNow()
    }
}
