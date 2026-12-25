import Foundation
import Observation
import SwiftUI

/// Todos los datos de la app y cómo se guardan.
/// Reglas para no perder nunca nada:
/// 1. Se escribe en disco de forma atómica (o se escribe entero o no se toca el archivo anterior).
/// 2. Las acciones importantes (guardar sesión, borrar, restaurar) se escriben al momento.
/// 3. Si datos.json no se puede leer, NO se sobrescribe: se aparta una copia y se carga la última copia buena.
/// 4. Cada día se hace una copia en Documentos/Copias de seguridad (visible en Archivos).
@MainActor
@Observable
final class Store {
    private(set) var data: AppData
    /// Aviso al arrancar (p. ej. si se han recuperado los datos de una copia)
    var startupMessage: String? = nil
    var lastSaveError: String? = nil

    @ObservationIgnored private var saveTask: Task<Void, Never>? = nil
    /// Datos de ejemplo: no se guarda nada en disco
    @ObservationIgnored private var readOnly = false

    private struct LoadResult {
        var data: AppData
        var message: String?
        var isFirstLaunch: Bool
    }

    init() {
        Paths.ensureDirectories()
        let loaded = Store.load()
        data = loaded.data
        startupMessage = loaded.message
        if loaded.isFirstLaunch {
            data.routines = [Routine.sample]
            saveNow()
        }
        BackupManager.makeDailyBackupIfNeeded()
    }

    /// Solo para las capturas del simulador
    init(demo: AppData) {
        data = demo
        readOnly = true
    }

    static func forLaunch() -> Store {
        #if DEBUG
        if let screen = DemoData.requestedScreen {
            return Store(demo: DemoData.make(live: screen == "live", onboarding: screen == "onboarding"))
        }
        #endif
        return Store()
    }

    nonisolated private static func load() -> LoadResult {
        let fm = FileManager.default
        let url = Paths.dataFile

        if !fm.fileExists(atPath: url.path) {
            // Sin datos pero con copias: recupera la más reciente
            if let restored = restoreFromBackups() {
                return LoadResult(data: restored.data,
                                  message: L("Se han recuperado tus datos de la copia de seguridad del {0}.", Fmt.date(restored.date, "dMMMMyyyy")),
                                  isFirstLaunch: false)
            }
            return LoadResult(data: AppData(), message: nil, isFirstLaunch: true)
        }

        do {
            let bytes = try Data(contentsOf: url)
            return LoadResult(data: try DataCoding.decode(bytes), message: nil, isFirstLaunch: false)
        } catch {
            // Aparta el archivo tal cual para no perderlo nunca
            let stamp = Int(Date().timeIntervalSince1970)
            try? fm.copyItem(at: url, to: Paths.backups.appendingPathComponent("datos ilegibles \(stamp).json"))
            if let restored = restoreFromBackups() {
                return LoadResult(data: restored.data,
                                  message: L("No se han podido leer los datos actuales y se han cargado los de la copia del {0}. El archivo original está guardado en Copias de seguridad.", Fmt.date(restored.date, "dMMMMyyyy")),
                                  isFirstLaunch: false)
            }
            return LoadResult(data: AppData(),
                              message: L("No se han podido leer tus datos. El archivo original está guardado en Archivos › Práctica › Copias de seguridad."),
                              isFirstLaunch: false)
        }
    }

    nonisolated private static func restoreFromBackups() -> (data: AppData, date: Date)? {
        for backup in BackupManager.list() {
            if let bytes = try? Data(contentsOf: backup.url), let restored = try? DataCoding.decode(bytes) {
                return (restored, backup.date)
            }
        }
        return nil
    }

    // MARK: Guardar

    func saveNow() {
        saveTask?.cancel()
        saveTask = nil
        guard !readOnly else { return }
        do {
            try DataCoding.encode(data).write(to: Paths.dataFile, options: [.atomic])
            lastSaveError = nil
        } catch {
            lastSaveError = error.localizedDescription
        }
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)
            if Task.isCancelled { return }
            self?.saveNow()
        }
    }

    func mutate(immediate: Bool = false, _ change: (inout AppData) -> Void) {
        change(&data)
        if immediate { saveNow() } else { scheduleSave() }
    }

    /// Al ir a segundo plano: guarda lo pendiente y hace la copia del día
    func flush() {
        saveNow()
        if !readOnly { BackupManager.makeDailyBackupIfNeeded() }
    }

    // MARK: Consultas

    var settings: AppSettings { data.settings }

    var visiblePieces: [Piece] {
        data.pieces.filter { !$0.archived }.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    func piece(_ id: UUID?) -> Piece? {
        guard let id else { return nil }
        return data.pieces.first { $0.id == id }
    }

    func routine(_ id: UUID?) -> Routine? {
        guard let id else { return nil }
        return data.routines.first { $0.id == id }
    }

    /// Nombre que se muestra para un tramo de sesión
    func title(for segment: Segment) -> String {
        let pieceName = piece(segment.pieceID)?.title ?? (segment.pieceTitle.isEmpty ? nil : segment.pieceTitle)
        switch (segment.label.isEmpty, pieceName) {
        case (true, let name?): return name
        case (false, let name?): return "\(segment.label) · \(name)"
        case (false, nil): return segment.label
        case (true, nil): return L("Práctica libre")
        }
    }

    func sessions(for pieceID: UUID) -> [PracticeSession] {
        data.sessions.filter { s in s.segments.contains { $0.pieceID == pieceID } }
    }

    func seconds(for pieceID: UUID, in sessions: [PracticeSession]? = nil) -> Int {
        (sessions ?? data.sessions).reduce(0) { total, s in
            total + s.segments.filter { $0.pieceID == pieceID }.reduce(0) { $0 + $1.seconds }
        }
    }

    func lastPracticed(_ pieceID: UUID) -> Date? {
        data.sessions.first { s in s.segments.contains { $0.pieceID == pieceID } }?.start
    }

    func recordings(for pieceID: UUID) -> [Recording] {
        data.recordings.filter { $0.pieceID == pieceID }
    }

    func recordings(forSession id: UUID) -> [Recording] {
        data.recordings.filter { $0.sessionID == id }
    }

    var secondsToday: Int { Stats.secondsToday(data.sessions) }

    /// La última nota que escribiste en una sesión con esta pieza
    func lastNote(for pieceID: UUID) -> (date: Date, text: String)? {
        guard let s = data.sessions.first(where: { s in
            !s.notes.isEmpty && s.segments.contains { $0.pieceID == pieceID }
        }) else { return nil }
        return (s.start, s.notes)
    }

    /// Piezas dominadas que llevas tiempo sin tocar (para repasarlas y no olvidarlas)
    func piecesToReview(olderThan days: Int = 14) -> [(piece: Piece, last: Date?)] {
        let limit = Stats.addDays(-days, to: Date())
        return visiblePieces
            .filter { $0.status == .mastered }
            .map { (piece: $0, last: lastPracticed($0.id)) }
            .filter { ($0.last ?? .distantPast) < limit }
            .sorted { ($0.last ?? .distantPast) < ($1.last ?? .distantPast) }
    }

    // MARK: Piezas

    // MARK: Composiciones

    func saveComposition(_ composition: Composition) {
        var c = composition
        c.updated = Date()
        mutate { d in
            if let i = d.compositions.firstIndex(where: { $0.id == c.id }) {
                d.compositions[i] = c
            } else {
                d.compositions.insert(c, at: 0)
            }
        }
    }

    func deleteComposition(_ id: UUID) {
        mutate(immediate: true) { $0.compositions.removeAll { $0.id == id } }
    }

    func addPiece(_ piece: Piece) {
        mutate(immediate: true) { $0.pieces.append(piece) }
    }

    func updatePiece(_ piece: Piece) {
        mutate { d in
            guard let i = d.pieces.firstIndex(where: { $0.id == piece.id }) else { return }
            var p = piece
            if d.pieces[i].status != p.status { p.statusChangedAt = Date() }
            d.pieces[i] = p
        }
    }

    func setStatus(_ status: PieceStatus, for id: UUID) {
        guard var p = piece(id), p.status != status else { return }
        p.status = status
        updatePiece(p)
    }

    func deletePiece(_ id: UUID) {
        if let p = piece(id) {
            for att in p.scores { try? FileManager.default.removeItem(at: att.url) }
            OwnScore.delete(id)
        }
        mutate(immediate: true) { d in
            d.pieces.removeAll { $0.id == id }
            for i in d.recordings.indices where d.recordings[i].pieceID == id {
                d.recordings[i].pieceID = nil
            }
            for r in d.routines.indices {
                for b in d.routines[r].blocks.indices where d.routines[r].blocks[b].pieceID == id {
                    d.routines[r].blocks[b].pieceID = nil
                }
            }
        }
    }

    /// Copia un PDF o una imagen a Partituras y lo añade a la pieza
    func addScore(to pieceID: UUID, from source: URL, displayName: String, kind: Attachment.Kind) throws {
        let ext = source.pathExtension.isEmpty ? (kind == .pdf ? "pdf" : "jpg") : source.pathExtension.lowercased()
        let title = piece(pieceID)?.title ?? L("Partitura")
        let name = Paths.uniqueFileName(in: Paths.scores, base: "\(title) - \(displayName)", ext: ext)
        try FileManager.default.copyItem(at: source, to: Paths.scores.appendingPathComponent(name))
        let att = Attachment(fileName: name, displayName: displayName, kind: kind)
        mutate(immediate: true) { d in
            guard let i = d.pieces.firstIndex(where: { $0.id == pieceID }) else { return }
            d.pieces[i].scores.append(att)
        }
    }

    func addScore(to pieceID: UUID, imageData: Data, displayName: String) throws {
        let title = piece(pieceID)?.title ?? L("Partitura")
        let name = Paths.uniqueFileName(in: Paths.scores, base: "\(title) - \(displayName)", ext: "jpg")
        try imageData.write(to: Paths.scores.appendingPathComponent(name), options: .atomic)
        let att = Attachment(fileName: name, displayName: displayName, kind: .image)
        mutate(immediate: true) { d in
            guard let i = d.pieces.firstIndex(where: { $0.id == pieceID }) else { return }
            d.pieces[i].scores.append(att)
        }
    }

    // MARK: Biblioteca

    func piece(forLesson lessonID: String) -> Piece? {
        data.pieces.first { $0.lessonID == lessonID }
    }

    /// Añade una obra de la biblioteca a tus piezas, con su partitura. Si ya está, devuelve la que hay.
    @discardableResult
    func addFromLibrary(_ item: LibraryPiece) -> Piece {
        if let existing = piece(forLesson: item.id) {
            if existing.archived {
                var p = existing
                p.archived = false
                updatePiece(p)
                return p
            }
            return existing
        }
        var piece = Piece(title: item.title, composer: item.composer, status: .learning, targetBPM: item.targetBPM)
        piece.lessonID = item.id
        if let src = item.pdfURL {
            let name = Paths.uniqueFileName(in: Paths.scores, base: item.title, ext: "pdf")
            if (try? FileManager.default.copyItem(at: src, to: Paths.scores.appendingPathComponent(name))) != nil {
                piece.scores = [Attachment(fileName: name, displayName: L("Partitura (Mutopia)"), kind: .pdf)]
            }
        }
        addPiece(piece)
        return piece
    }

    // MARK: Camino de aprendizaje

    var learningLevel: LibraryLevel { LibraryLevel(rawValue: data.settings.learningLevel) ?? .beginner }

    func isComplete(_ item: LibraryPiece) -> Bool {
        guard let p = piece(forLesson: item.id) else { return false }
        return Set(p.lessonDone).isSuperset(of: Set(item.steps.indices))
    }

    func stepsDone(_ item: LibraryPiece) -> Int {
        guard let p = piece(forLesson: item.id) else { return 0 }
        return Set(p.lessonDone).intersection(Set(item.steps.indices)).count
    }

    /// La siguiente lección del camino en tu nivel (o del siguiente nivel si ya has acabado)
    var nextLesson: LibraryPiece? {
        let levels = LibraryLevel.allCases.filter { $0.rawValue >= learningLevel.rawValue }
        for level in levels {
            if let item = LibraryCatalog.pieces(in: level).first(where: { !isComplete($0) }) { return item }
        }
        return nil
    }

    /// Una lección está abierta si es la primera de su nivel o si la anterior está completada
    func isUnlocked(_ item: LibraryPiece) -> Bool {
        let list = LibraryCatalog.pieces(in: item.level)
        guard let i = list.firstIndex(of: item) else { return true }
        if i == 0 || isComplete(item) || piece(forLesson: item.id) != nil { return true }
        return isComplete(list[i - 1])
    }

    /// Puntos («notas»): 10 por paso de clase, 50 por clase o lección de primeros pasos y 1 por minuto
    var points: Int {
        let steps = data.pieces.filter { $0.lessonID != nil }.reduce(0) { $0 + $1.lessonDone.count }
        let completed = LibraryCatalog.all.filter { isComplete($0) }.count + data.settings.foundationsDone.count
        let minutes = data.sessions.reduce(0) { $0 + $1.totalSeconds } / 60
        return steps * 10 + completed * 50 + minutes
    }

    // MARK: Primeros pasos

    func isFoundationDone(_ id: String) -> Bool { data.settings.foundationsDone.contains(id) }

    var nextFoundation: FoundationLesson? {
        Foundations.all.first { !isFoundationDone($0.id) }
    }

    /// El camino empieza por los primeros pasos si no sabe leer y aún no los ha terminado
    var showsFoundationsPath: Bool { data.settings.needsFoundations && nextFoundation != nil }

    func isFoundationUnlocked(_ lesson: FoundationLesson) -> Bool {
        guard let i = Foundations.all.firstIndex(of: lesson) else { return true }
        return i == 0 || isFoundationDone(lesson.id) || isFoundationDone(Foundations.all[i - 1].id)
    }

    /// Guarda la ficha de la lección (PDF) en Mis piezas. Si ya existe, la actualiza.
    @discardableResult
    func saveLessonSheet(_ lesson: FoundationLesson, pdf: Data?) -> Piece {
        let fileName = "Lección \(Paths.sanitize(lesson.title)).pdf"
        if let pdf { try? pdf.write(to: Paths.scores.appendingPathComponent(fileName), options: .atomic) }
        let attachment = Attachment(fileName: fileName, displayName: L("Ficha de la lección"), kind: .pdf)
        let composer = Courses.section(of: lesson.id)?.title ?? L("Primeros pasos")
        if var existing = data.pieces.first(where: { $0.lessonID == lesson.id }) {
            existing.scores = pdf == nil ? existing.scores : [attachment]
            existing.archived = false
            updatePiece(existing)
            return existing
        }
        var piece = Piece(title: lesson.title, composer: composer, status: .mastered)
        piece.lessonID = lesson.id
        piece.notes = lesson.subtitle
        if pdf != nil { piece.scores = [attachment] }
        addPiece(piece)
        return piece
    }

    /// Todas las lecciones (primeros pasos y bloques de Aprender)
    static var allLessons: [FoundationLesson] { Foundations.all + Courses.sections.flatMap(\.lessons) }

    /// Rehace las fichas guardadas cuando cambia cómo se dibujan (versión 2: notas visibles y ancho completo)
    func refreshLessonSheets() {
        let key = "fichasVersion"
        guard UserDefaults.standard.integer(forKey: key) < 3 else { return }
        for piece in data.pieces {
            guard let id = piece.lessonID, let lesson = Self.allLessons.first(where: { $0.id == id }) else { continue }
            saveLessonSheet(lesson, pdf: LessonSheetView.makePDF(lesson))
        }
        UserDefaults.standard.set(3, forKey: key)
    }

    // MARK: Reto del día

    static func dayKey(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    var challengeDoneToday: Bool { data.settings.challengeDays.contains(Self.dayKey()) }

    /// Días seguidos con el reto hecho (si hoy aún no, cuenta hasta ayer)
    var challengeStreak: Int {
        let days = Set(data.settings.challengeDays)
        var date = Date()
        if !days.contains(Self.dayKey(date)) { date = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date }
        var streak = 0
        while days.contains(Self.dayKey(date)) {
            streak += 1
            date = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date
        }
        return streak
    }

    func markChallengeDone() {
        let key = Self.dayKey()
        guard !data.settings.challengeDays.contains(key) else { return }
        mutate(immediate: true) { $0.settings.challengeDays.append(key) }
    }

    /// Lectura a primera vista: 5 melodías nuevas con las notas que ya conoces
    var dailyChallenge: FoundationLesson {
        let done = Set(data.settings.foundationsDone)
        var treble = [0, 1, 2]
        if done.contains("p-fa-sol") || !data.settings.needsFoundations { treble = [0, 1, 2, 3, 4] }
        if done.contains("p-la-si-do") || !data.settings.needsFoundations { treble = Array(0...7) }
        if done.contains("p-agudas") || done.contains("c-lineas") { treble = Array(0...11) }
        let knowsBass = done.contains("p-fa-dosila") || done.contains("c-izquierda") || !data.settings.needsFoundations
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        let bassDay = knowsBass && day % 3 == 2
        let clef: Clef = bassDay ? .bass : .treble
        let pool = bassDay ? Array(-9 ... -3) : treble
        return FoundationLesson(
            id: "reto-\(Self.dayKey())", title: L("Reto del día"), subtitle: L("5 melodías a primera vista"),
            symbol: "eye.fill",
            pages: [IntroPage(title: L("Leer sin haberlo visto antes"),
                              text: L("Cinco melodías cortas y nuevas, en {0}, con las notas que ya conoces. Lee una nota por delante, sin parar y sin mirar las manos. Si tienes tu piano cerca, activa el micrófono. Hacerlo cada día es lo que más mejora la lectura.", clef.name),
                              visual: .staff(clef, pool.map { WrittenNote(step: $0) }, labels: true))],
            exercise: .melody(clef, pool, []), questions: 5)
    }

    // MARK: Estrellas, entrenadores y logros

    func stars(_ lessonID: String) -> Int { data.settings.lessonStars[lessonID] ?? (isFoundationDone(lessonID) ? 1 : 0) }

    /// Guarda las estrellas si mejoran las anteriores
    func setStars(_ stars: Int, for lessonID: String) {
        let key = Self.dayKey()
        if !data.settings.lessonDays.contains(key) {
            mutate(immediate: true) { $0.settings.lessonDays.append(key) }
        }
        guard stars > (data.settings.lessonStars[lessonID] ?? 0) else { return }
        mutate(immediate: true) { $0.settings.lessonStars[lessonID] = min(3, max(1, stars)) }
    }

    func markTourDone() {
        guard !data.settings.tourDone else { return }
        mutate(immediate: true) { $0.settings.tourDone = true }
    }

    // MARK: Piezas por fragmentos

    func isStepDone(_ piece: String, _ fragment: Int, _ step: String) -> Bool {
        data.settings.fragmentProgress.contains("\(piece)|\(fragment)|\(step)")
    }

    func isFragmentDone(_ piece: String, _ fragment: Int) -> Bool {
        data.settings.fragmentProgress.contains("\(piece)|\(fragment)")
    }

    func markStepDone(_ piece: String, _ fragment: Int, _ step: String) { markProgress("\(piece)|\(fragment)|\(step)") }
    func markFragmentDone(_ piece: String, _ fragment: Int) { markProgress("\(piece)|\(fragment)") }

    private func markProgress(_ key: String) {
        let day = Self.dayKey()
        if !data.settings.lessonDays.contains(day) {
            mutate { $0.settings.lessonDays.append(day) }
        }
        guard !data.settings.fragmentProgress.contains(key) else { return }
        mutate(immediate: true) { $0.settings.fragmentProgress.append(key) }
    }

    // MARK: Camino

    /// Canción u obra tocada entera con buena nota
    func isPlayed(_ scoreID: String) -> Bool { data.settings.fragmentProgress.contains("\(scoreID)|tocada") }
    func markPlayed(_ scoreID: String) { markProgress("\(scoreID)|tocada") }

    /// Pasos que se dejan para más tarde (no frenan el camino)
    func isPostponed(_ stepID: String) -> Bool { data.settings.fragmentProgress.contains("\(stepID)|luego") }
    func postpone(_ stepID: String) {
        guard !isPostponed(stepID) else { return }
        mutate(immediate: true) { $0.settings.fragmentProgress.append("\(stepID)|luego") }
    }

    /// Parte del camino por la que empieza (1...8)
    var startPart: Int {
        let s = data.settings
        if s.startPart > 0 { return min(Journey.parts.count, s.startPart) }
        if s.needsFoundations { return 1 }
        return [1: 1, 2: 4, 3: 6, 4: 7][s.learningLevel] ?? 1
    }

    /// Días (yyyy-MM-dd) en los que ha hecho algo: practicar, una lección, una canción…
    var activeDays: Set<String> {
        let s = data.settings
        var days = Set(s.lessonDays + s.challengeDays + s.trainerDays + s.warmupDays)
        for session in data.sessions { days.insert(Self.dayKey(session.start)) }
        return days
    }

    /// Días seguidos con actividad (si hoy aún no hay, cuenta hasta ayer)
    var activityStreak: Int {
        let days = activeDays
        var date = Date()
        func back() { date = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date.addingTimeInterval(-86_400) }
        if !days.contains(Self.dayKey(date)) { back() }
        var streak = 0
        while days.contains(Self.dayKey(date)) {
            streak += 1
            back()
        }
        return streak
    }

    /// Apunta solo el tiempo de una lección o canción (a partir de un minuto y como mucho 45)
    func logPractice(_ title: String, since start: Date) {
        let seconds = min(45 * 60, Int(Date().timeIntervalSince(start)))
        guard activeSession == nil, seconds >= 60 else { return }
        addSession(PracticeSession(start: start, end: start.addingTimeInterval(Double(seconds)),
                                   segments: [Segment(label: title, seconds: seconds)]))
    }

    var warmupDoneToday: Bool { data.settings.warmupDays.contains(Self.dayKey()) }

    func markWarmupDone() {
        let key = Self.dayKey()
        guard !data.settings.warmupDays.contains(key) else { return }
        mutate(immediate: true) { $0.settings.warmupDays.append(key) }
    }

    var lessonDoneToday: Bool { data.settings.lessonDays.contains(Self.dayKey()) }

    /// La siguiente lección que toca: primeros pasos si hacen falta, si no la primera sin hacer de Aprender
    var nextLessonToDo: FoundationLesson? {
        if showsFoundationsPath, let f = nextFoundation { return f }
        return Courses.sections.flatMap(\.lessons).first { !isFoundationDone($0.id) }
    }

    var totalStars: Int { data.settings.lessonStars.values.reduce(0, +) }

    func trainerBest(_ id: String) -> Int { data.settings.trainerBest[id] ?? 0 }

    /// Devuelve true si es récord
    @discardableResult
    func recordTrainer(_ id: String, score: Int) -> Bool {
        let key = Self.dayKey()
        let record = score > trainerBest(id)
        mutate(immediate: true) {
            if record { $0.settings.trainerBest[id] = score }
            if !$0.settings.trainerDays.contains(key) { $0.settings.trainerDays.append(key) }
        }
        return record
    }

    var trainerDoneToday: Bool { data.settings.trainerDays.contains(Self.dayKey()) }

    var achievements: [Achievement] { Achievement.all(for: self) }

    func markFoundationDone(_ id: String) {
        guard !isFoundationDone(id) else { return }
        mutate(immediate: true) { $0.settings.foundationsDone.append(id) }
    }

    func toggleLessonStep(_ index: Int, for pieceID: UUID) {
        guard var p = piece(pieceID) else { return }
        if let i = p.lessonDone.firstIndex(of: index) {
            p.lessonDone.remove(at: i)
        } else {
            p.lessonDone.append(index)
        }
        updatePiece(p)
    }

    func removeScore(_ att: Attachment, from pieceID: UUID) {
        try? FileManager.default.removeItem(at: att.url)
        mutate(immediate: true) { d in
            guard let i = d.pieces.firstIndex(where: { $0.id == pieceID }) else { return }
            d.pieces[i].scores.removeAll { $0.id == att.id }
        }
    }

    // MARK: Sesiones

    func addSession(_ session: PracticeSession) {
        mutate(immediate: true) { d in
            d.sessions.append(session)
            d.sessions.sort { $0.start > $1.start }
        }
        rescheduleReminders()
    }

    func updateSession(_ session: PracticeSession) {
        mutate(immediate: true) { d in
            guard let i = d.sessions.firstIndex(where: { $0.id == session.id }) else { return }
            d.sessions[i] = session
            d.sessions.sort { $0.start > $1.start }
        }
        rescheduleReminders()
    }

    func deleteSession(_ id: UUID) {
        mutate(immediate: true) { $0.sessions.removeAll { $0.id == id } }
        rescheduleReminders()
    }

    // MARK: Grabaciones

    func addRecording(_ recording: Recording) {
        mutate(immediate: true) { $0.recordings.insert(recording, at: 0) }
    }

    func updateRecording(_ recording: Recording) {
        mutate { d in
            guard let i = d.recordings.firstIndex(where: { $0.id == recording.id }) else { return }
            d.recordings[i] = recording
        }
    }

    func deleteRecording(_ id: UUID) {
        if let r = data.recordings.first(where: { $0.id == id }) {
            try? FileManager.default.removeItem(at: r.url)
        }
        mutate(immediate: true) { $0.recordings.removeAll { $0.id == id } }
    }

    // MARK: Rutinas

    func addRoutine(_ routine: Routine) {
        mutate(immediate: true) { $0.routines.append(routine) }
    }

    func updateRoutine(_ routine: Routine) {
        mutate(immediate: true) { d in
            guard let i = d.routines.firstIndex(where: { $0.id == routine.id }) else { return }
            d.routines[i] = routine
        }
    }

    func deleteRoutine(_ id: UUID) {
        mutate(immediate: true) { $0.routines.removeAll { $0.id == id } }
    }

    // MARK: Ajustes

    func updateSettings(_ change: (inout AppSettings) -> Void) {
        mutate { change(&$0.settings) }
    }

    func settingBinding<T>(_ keyPath: WritableKeyPath<AppSettings, T>) -> Binding<T> {
        Binding(get: { self.data.settings[keyPath: keyPath] },
                set: { value in self.updateSettings { $0[keyPath: keyPath] = value } })
    }

    func rescheduleReminders() {
        let s = data.settings
        let practiced = secondsToday > 0 || data.activeSession != nil
        Task {
            await ReminderScheduler.reschedule(enabled: s.reminderEnabled, hour: s.reminderHour,
                                               minute: s.reminderMinute, goalMinutes: s.dailyGoalMinutes,
                                               practicedToday: practiced)
        }
    }

    // MARK: Sesión en curso

    var activeSession: ActiveSession? { data.activeSession }

    private func mutateActive(_ change: (inout ActiveSession) -> Void) {
        guard var s = data.activeSession else { return }
        change(&s)
        mutate(immediate: true) { $0.activeSession = s }
    }

    /// Cierra el tramo actual y lo pasa a la lista de tramos
    private static func closeCurrentSegment(_ s: inout ActiveSession, now: Date) {
        let secs = Int(s.currentSegmentSeconds(at: now).rounded())
        if secs > 0 {
            s.segments.append(Segment(pieceID: s.currentPieceID, pieceTitle: s.currentPieceTitle,
                                      label: s.currentLabel, seconds: secs))
        }
        s.accumulated = 0
        if s.runningSince != nil { s.runningSince = now }
    }

    func startSession(piece: Piece? = nil, routine: Routine? = nil) {
        guard data.activeSession == nil else { return }
        var s = ActiveSession()
        let now = Date()
        s.startedAt = now
        s.runningSince = now
        if let routine, let first = routine.blocks.first {
            s.routineID = routine.id
            s.routineName = routine.name
            s.blockIndex = 0
            s.currentLabel = first.title
            if let p = self.piece(first.pieceID) {
                s.currentPieceID = p.id
                s.currentPieceTitle = p.title
            }
        } else if let piece {
            s.currentPieceID = piece.id
            s.currentPieceTitle = piece.title
        }
        mutate(immediate: true) { $0.activeSession = s }
        rescheduleReminders()
    }

    func pauseSession() {
        mutateActive { s in
            guard let since = s.runningSince else { return }
            s.accumulated += max(0, Date().timeIntervalSince(since))
            s.runningSince = nil
        }
    }

    func resumeSession() {
        mutateActive { s in
            if s.runningSince == nil { s.runningSince = Date() }
        }
    }

    func switchPiece(to piece: Piece?) {
        mutateActive { s in
            guard s.currentPieceID != piece?.id else { return }
            Store.closeCurrentSegment(&s, now: Date())
            s.currentPieceID = piece?.id
            s.currentPieceTitle = piece?.title ?? ""
        }
    }

    /// Pasa al siguiente bloque de la rutina. Devuelve false si ya no quedan bloques.
    @discardableResult
    func advanceRoutineBlock() -> Bool {
        guard var s = data.activeSession, let routine = self.routine(s.routineID) else { return false }
        let now = Date()
        Store.closeCurrentSegment(&s, now: now)
        let next = s.blockIndex + 1
        var hasNext = false
        if next < routine.blocks.count {
            let block = routine.blocks[next]
            s.currentLabel = block.title
            let p = piece(block.pieceID)
            s.currentPieceID = p?.id
            s.currentPieceTitle = p?.title ?? ""
            hasNext = true
        } else {
            // Rutina terminada: lo que sigas tocando cuenta como práctica libre
            s.currentLabel = ""
        }
        s.blockIndex = next
        s.blockStartOffset = s.totalSeconds(at: now)
        mutate(immediate: true) { $0.activeSession = s }
        return hasNext
    }

    /// Junta tramos seguidos de lo mismo y quita los vacíos
    nonisolated static func merge(_ segments: [Segment]) -> [Segment] {
        var result: [Segment] = []
        for seg in segments where seg.seconds > 0 {
            if var last = result.last, last.pieceID == seg.pieceID, last.label == seg.label {
                last.seconds += seg.seconds
                result[result.count - 1] = last
            } else {
                result.append(seg)
            }
        }
        return result
    }

    /// Borrador de la sesión en curso para rellenar al terminar
    func draftFromActive() -> PracticeSession? {
        guard let s = data.activeSession else { return nil }
        let now = Date()
        var segments = s.segments
        let secs = Int(s.currentSegmentSeconds(at: now).rounded())
        if secs > 0 {
            segments.append(Segment(pieceID: s.currentPieceID, pieceTitle: s.currentPieceTitle,
                                    label: s.currentLabel, seconds: secs))
        }
        return PracticeSession(id: s.id, start: s.startedAt, end: now,
                               segments: Store.merge(segments), routineName: s.routineName)
    }

    func commitActive(_ session: PracticeSession) {
        mutate(immediate: true) { d in
            d.sessions.append(session)
            d.sessions.sort { $0.start > $1.start }
            d.activeSession = nil
        }
        ReminderScheduler.cancelBlockEnd()
        rescheduleReminders()
    }

    func discardActive() {
        mutate(immediate: true) { $0.activeSession = nil }
        ReminderScheduler.cancelBlockEnd()
        rescheduleReminders()
    }

    // MARK: Restaurar copia

    func restore(_ candidate: ImportCandidate) {
        BackupManager.makeBackupNow(label: L("antes de restaurar"))
        if let media = candidate.mediaFolder { BackupManager.copyMedia(from: media) }
        var newData = candidate.data
        newData.activeSession = nil
        data = newData
        saveNow()
        rescheduleReminders()
    }
}
