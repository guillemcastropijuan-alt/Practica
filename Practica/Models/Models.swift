import Foundation

// MARK: - Lectura tolerante
// Todos los modelos leen con valores por defecto lo que falte o no entiendan.
// Así una versión nueva de la app siempre puede abrir los datos de una versión anterior
// (y al revés), y nunca se pierde nada por un cambio de formato.

extension KeyedDecodingContainer {
    func value<T: Decodable>(_ key: Key, _ fallback: @autoclosure () -> T) -> T {
        if let v = try? decodeIfPresent(T.self, forKey: key) { return v }
        return fallback()
    }
}

// MARK: - Piezas

enum PieceStatus: String, Codable, CaseIterable, Identifiable {
    case learning, polishing, mastered

    var id: String { rawValue }

    var title: String {
        switch self {
        case .learning: return L("Aprendiendo")
        case .polishing: return L("Puliendo")
        case .mastered: return L("Dominada")
        }
    }

    var symbol: String {
        switch self {
        case .learning: return "book.fill"
        case .polishing: return "sparkles"
        case .mastered: return "checkmark.seal.fill"
        }
    }

    init(from decoder: Decoder) throws {
        let raw = (try? decoder.singleValueContainer().decode(String.self)) ?? ""
        self = PieceStatus(rawValue: raw) ?? .learning
    }
}

/// Partitura adjunta a una pieza (PDF o foto). El archivo está en Documentos/Partituras.
struct Attachment: Identifiable, Codable, Hashable {
    enum Kind: String, Codable {
        case pdf, image

        init(from decoder: Decoder) throws {
            let raw = (try? decoder.singleValueContainer().decode(String.self)) ?? ""
            self = Kind(rawValue: raw) ?? .pdf
        }
    }

    var id: UUID = UUID()
    var fileName: String
    var displayName: String = ""
    var kind: Kind = .pdf
    var addedAt: Date = Date()

    var url: URL { Paths.scores.appendingPathComponent(fileName) }
}

extension Attachment {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        fileName = c.value(.fileName, "")
        displayName = c.value(.displayName, "")
        kind = c.value(.kind, .pdf)
        addedAt = c.value(.addedAt, Date())
    }
}

struct Piece: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var composer: String = ""
    var status: PieceStatus = .learning
    var notes: String = ""
    /// Tempo al que quieres llegar (opcional)
    var targetBPM: Int? = nil
    var scores: [Attachment] = []
    var createdAt: Date = Date()
    var statusChangedAt: Date = Date()
    var archived: Bool = false
    /// Si viene de la biblioteca: su clase y los pasos hechos
    var lessonID: String? = nil
    var lessonDone: [Int] = []
}

extension Piece {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        title = c.value(.title, L("Sin título"))
        composer = c.value(.composer, "")
        status = c.value(.status, .learning)
        notes = c.value(.notes, "")
        targetBPM = c.value(.targetBPM, nil)
        scores = c.value(.scores, [])
        createdAt = c.value(.createdAt, Date())
        statusChangedAt = c.value(.statusChangedAt, createdAt)
        archived = c.value(.archived, false)
        lessonID = c.value(.lessonID, nil)
        lessonDone = c.value(.lessonDone, [])
    }
}

// MARK: - Sesiones

/// Un tramo de la sesión dedicado a una pieza o a un bloque de rutina.
struct Segment: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var pieceID: UUID? = nil
    /// Nombre de la pieza al guardarla (por si luego se borra la pieza)
    var pieceTitle: String = ""
    /// Nombre del bloque de rutina (p. ej. "Escalas"), vacío si no hay
    var label: String = ""
    var seconds: Int = 0
}

extension Segment {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        pieceID = c.value(.pieceID, nil)
        pieceTitle = c.value(.pieceTitle, "")
        label = c.value(.label, "")
        seconds = max(0, c.value(.seconds, 0))
    }
}

struct PracticeSession: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var start: Date
    var end: Date
    var segments: [Segment] = []
    /// Qué has trabajado (etiquetas: técnica, lectura, pedal...)
    var focus: [String] = []
    var notes: String = ""
    /// 0 = sin valorar, 1...5
    var rating: Int = 0
    var routineName: String? = nil
    var isManual: Bool = false

    var totalSeconds: Int { segments.reduce(0) { $0 + $1.seconds } }
}

extension PracticeSession {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        start = c.value(.start, Date())
        end = c.value(.end, start)
        segments = c.value(.segments, [])
        focus = c.value(.focus, [])
        notes = c.value(.notes, "")
        rating = min(5, max(0, c.value(.rating, 0)))
        routineName = c.value(.routineName, nil)
        isManual = c.value(.isManual, false)
    }
}

// MARK: - Grabaciones

struct Recording: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var fileName: String
    var title: String = ""
    var createdAt: Date = Date()
    var duration: Double = 0
    var pieceID: UUID? = nil
    var sessionID: UUID? = nil
    var notes: String = ""
    var favorite: Bool = false

    var url: URL { Paths.recordings.appendingPathComponent(fileName) }
}

extension Recording {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        fileName = c.value(.fileName, "")
        title = c.value(.title, "")
        createdAt = c.value(.createdAt, Date())
        duration = c.value(.duration, 0)
        pieceID = c.value(.pieceID, nil)
        sessionID = c.value(.sessionID, nil)
        notes = c.value(.notes, "")
        favorite = c.value(.favorite, false)
    }
}

// MARK: - Rutinas

struct RoutineBlock: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var minutes: Int = 5
    var pieceID: UUID? = nil
}

extension RoutineBlock {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        title = c.value(.title, L("Bloque"))
        minutes = max(1, c.value(.minutes, 5))
        pieceID = c.value(.pieceID, nil)
    }
}

struct Routine: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var blocks: [RoutineBlock] = []

    var totalMinutes: Int { blocks.reduce(0) { $0 + $1.minutes } }

    static var sample: Routine {
        Routine(name: L("Rutina diaria"), blocks: [
            RoutineBlock(title: L("Calentamiento"), minutes: 5),
            RoutineBlock(title: L("Escalas y arpegios"), minutes: 10),
            RoutineBlock(title: L("Repertorio"), minutes: 15),
        ])
    }
}

extension Routine {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        name = c.value(.name, L("Rutina"))
        blocks = c.value(.blocks, [])
    }
}

// MARK: - Ajustes

enum ClickSound: String, Codable, CaseIterable, Identifiable {
    case wood, click, beep

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wood: return L("Madera")
        case .click: return L("Clic")
        case .beep: return L("Pitido")
        }
    }

    init(from decoder: Decoder) throws {
        let raw = (try? decoder.singleValueContainer().decode(String.self)) ?? ""
        self = ClickSound(rawValue: raw) ?? .wood
    }
}

struct MetronomeSettings: Codable, Hashable {
    var bpm: Int = 80
    var beatsPerBar: Int = 4
    /// 1 = negras, 2 = corcheas, 3 = tresillos, 4 = semicorcheas
    var subdivision: Int = 1
    var accentFirstBeat: Bool = true
    var sound: ClickSound = .wood
    var volume: Double = 0.9

    static let bpmRange = 20...300

    init() {}
}

extension MetronomeSettings {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = MetronomeSettings()
        bpm = min(Self.bpmRange.upperBound, max(Self.bpmRange.lowerBound, c.value(.bpm, d.bpm)))
        beatsPerBar = min(12, max(1, c.value(.beatsPerBar, d.beatsPerBar)))
        subdivision = min(4, max(1, c.value(.subdivision, d.subdivision)))
        accentFirstBeat = c.value(.accentFirstBeat, d.accentFirstBeat)
        sound = c.value(.sound, d.sound)
        volume = min(1, max(0, c.value(.volume, d.volume)))
    }
}

struct AppSettings: Codable, Hashable {
    var dailyGoalMinutes: Int = 30
    var reminderEnabled: Bool = false
    var reminderHour: Int = 19
    var reminderMinute: Int = 0
    var instrument: String = L("Piano")
    var focusTags: [String] = AppSettings.defaultFocusTags
    var metronome: MetronomeSettings = MetronomeSettings()
    /// Aviso para descansar cada X minutos seguidos (0 = no avisar)
    var breakReminderMinutes: Int = 0
    /// Bienvenida vista y nivel elegido (1...4) para el camino de lecciones
    var onboardingDone: Bool = false
    var learningLevel: Int = 1
    var userName: String = ""
    /// Si no sabe leer música, el camino empieza por «Primeros pasos»
    var needsFoundations: Bool = false
    var foundationsDone: [String] = []
    /// Días (yyyy-MM-dd) con el reto de lectura hecho
    var challengeDays: [String] = []
    /// Estrellas (1-3) de cada lección superada
    var lessonStars: [String: Int] = [:]
    /// Récord de cada entrenador
    var trainerBest: [String: Int] = [:]
    /// Días (yyyy-MM-dd) con algún entrenador hecho
    var trainerDays: [String] = []
    /// Visita guiada de la app vista
    var tourDone: Bool = false
    /// Días (yyyy-MM-dd) con alguna lección superada
    var lessonDays: [String] = []
    /// Días (yyyy-MM-dd) con el calentamiento hecho
    var warmupDays: [String] = []
    /// Fragmentos aprendidos («pieza|fragmento») y pasos hechos («pieza|fragmento|paso»)
    var fragmentProgress: [String] = []
    /// Parte del camino por la que se empieza (0 = según el nivel elegido antes)
    var startPart: Int = 0
    /// Trozos que se le resisten, para el repaso de cada día
    var weakSpots: [WeakSpot] = []
    /// Último día (yyyy-MM-dd) que tocó cada canción y días con el repaso hecho
    var lastPlayed: [String: String] = [:]
    var reviewDays: [String] = []
    /// Dedos cambiados a su gusto: canción → nota («milésimas de negra-tecla») → dedo
    var customFingers: [String: [String: Int]] = [:]

    static let defaultFocusTags = [
        L("Técnica"), L("Escalas"), L("Lectura"), L("Memoria"), L("Mano derecha"), L("Mano izquierda"),
        L("Manos juntas"), L("Ritmo"), L("Pedal"), L("Dinámicas"), L("Pasaje difícil"), L("Interpretación"),
    ]

    init() {}
}

extension AppSettings {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = AppSettings()
        dailyGoalMinutes = max(1, c.value(.dailyGoalMinutes, d.dailyGoalMinutes))
        reminderEnabled = c.value(.reminderEnabled, d.reminderEnabled)
        reminderHour = c.value(.reminderHour, d.reminderHour)
        reminderMinute = c.value(.reminderMinute, d.reminderMinute)
        instrument = c.value(.instrument, d.instrument)
        focusTags = c.value(.focusTags, d.focusTags)
        metronome = c.value(.metronome, d.metronome)
        breakReminderMinutes = max(0, c.value(.breakReminderMinutes, d.breakReminderMinutes))
        onboardingDone = c.value(.onboardingDone, d.onboardingDone)
        learningLevel = min(4, max(1, c.value(.learningLevel, d.learningLevel)))
        userName = c.value(.userName, d.userName)
        needsFoundations = c.value(.needsFoundations, d.needsFoundations)
        foundationsDone = c.value(.foundationsDone, d.foundationsDone)
        challengeDays = c.value(.challengeDays, d.challengeDays)
        lessonStars = c.value(.lessonStars, d.lessonStars)
        trainerBest = c.value(.trainerBest, d.trainerBest)
        trainerDays = c.value(.trainerDays, d.trainerDays)
        tourDone = c.value(.tourDone, d.tourDone)
        lessonDays = c.value(.lessonDays, d.lessonDays)
        warmupDays = c.value(.warmupDays, d.warmupDays)
        fragmentProgress = c.value(.fragmentProgress, d.fragmentProgress)
        startPart = max(0, c.value(.startPart, d.startPart))
        weakSpots = c.value(.weakSpots, d.weakSpots)
        lastPlayed = c.value(.lastPlayed, d.lastPlayed)
        reviewDays = c.value(.reviewDays, d.reviewDays)
        customFingers = c.value(.customFingers, d.customFingers)
    }
}

// MARK: - Sesión en curso
// Se guarda en disco en cada cambio: si la app se cierra o el iPhone se reinicia,
// la sesión sigue donde estaba (el tiempo se calcula con fechas, no con un contador).

struct ActiveSession: Codable, Hashable {
    var id: UUID = UUID()
    var startedAt: Date = Date()
    /// Tramos ya cerrados
    var segments: [Segment] = []
    var currentPieceID: UUID? = nil
    var currentPieceTitle: String = ""
    var currentLabel: String = ""
    /// Cuándo empezó a correr el tramo actual (nil = en pausa)
    var runningSince: Date? = Date()
    /// Segundos del tramo actual acumulados antes de la última pausa
    var accumulated: Double = 0
    var routineID: UUID? = nil
    var routineName: String? = nil
    var blockIndex: Int = 0
    /// Segundos totales de la sesión cuando empezó el bloque actual
    var blockStartOffset: Double = 0

    var isPaused: Bool { runningSince == nil }

    func currentSegmentSeconds(at now: Date) -> Double {
        accumulated + (runningSince.map { max(0, now.timeIntervalSince($0)) } ?? 0)
    }

    func totalSeconds(at now: Date) -> Double {
        Double(segments.reduce(0) { $0 + $1.seconds }) + currentSegmentSeconds(at: now)
    }

    func blockSeconds(at now: Date) -> Double {
        max(0, totalSeconds(at: now) - blockStartOffset)
    }
}

extension ActiveSession {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID())
        startedAt = c.value(.startedAt, Date())
        segments = c.value(.segments, [])
        currentPieceID = c.value(.currentPieceID, nil)
        currentPieceTitle = c.value(.currentPieceTitle, "")
        currentLabel = c.value(.currentLabel, "")
        runningSince = c.value(.runningSince, nil)
        accumulated = c.value(.accumulated, 0)
        routineID = c.value(.routineID, nil)
        routineName = c.value(.routineName, nil)
        blockIndex = c.value(.blockIndex, 0)
        blockStartOffset = c.value(.blockStartOffset, 0)
    }
}

// MARK: - Todo junto

struct AppData: Codable {
    var schemaVersion: Int = 1
    var pieces: [Piece] = []
    var sessions: [PracticeSession] = []
    var recordings: [Recording] = []
    var routines: [Routine] = []
    var settings: AppSettings = AppSettings()
    var activeSession: ActiveSession? = nil
    var compositions: [Composition] = []

    init() {}
}

extension AppData {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = c.value(.schemaVersion, 1)
        // Las listas principales se leen "en serio": si fallan, no se sobrescribe nada
        // y se intenta con la última copia de seguridad (ver Store).
        pieces = try c.decodeIfPresent([Piece].self, forKey: .pieces) ?? []
        sessions = try c.decodeIfPresent([PracticeSession].self, forKey: .sessions) ?? []
        recordings = try c.decodeIfPresent([Recording].self, forKey: .recordings) ?? []
        routines = try c.decodeIfPresent([Routine].self, forKey: .routines) ?? []
        settings = c.value(.settings, AppSettings())
        activeSession = c.value(.activeSession, nil)
        compositions = c.value(.compositions, [])
    }
}
