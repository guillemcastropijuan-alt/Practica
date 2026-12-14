import Foundation

/// Una medalla: se consigue sola al llegar a un hito
struct Achievement: Identifiable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let current: Int
    let goal: Int

    var done: Bool { current >= goal }
    var progress: Double { goal == 0 ? 1 : min(1, Double(current) / Double(goal)) }

    @MainActor
    static func all(for store: Store) -> [Achievement] {
        let lessonsDone = store.data.settings.foundationsDone.filter { !$0.hasPrefix("reto-") }.count
        let threeStars = store.data.settings.lessonStars.values.filter { $0 >= 3 }.count
        let byDay = Stats.secondsByDay(store.data.sessions)
        let bestStreak = Stats.bestStreak(byDay)
        let minutes = store.data.sessions.reduce(0) { $0 + $1.totalSeconds } / 60
        let pieces = store.data.pieces.count
        let mastered = store.data.pieces.filter { $0.status == .mastered && $0.lessonID == nil }.count
        let challengeStreak = store.challengeStreak
        let challengeDays = store.data.settings.challengeDays.count
        let notesRecord = store.trainerBest("notas")
        let earRecord = store.trainerBest("oido")
        let foundationsAll = Foundations.all.count
        let foundationsDone = Foundations.all.filter { store.isFoundationDone($0.id) }.count
        let techniqueDone = Courses.technique.filter { store.isFoundationDone($0.id) }.count
        let chordsDone = Courses.chordLessons.filter { store.isFoundationDone($0.id) }.count

        return [
            Achievement(id: "primera", title: "Primera nota", detail: "Supera tu primera lección", symbol: "music.note", current: lessonsDone, goal: 1),
            Achievement(id: "lector", title: "Ya sé leer", detail: "Termina todos los Primeros pasos", symbol: "book.fill", current: foundationsDone, goal: foundationsAll),
            Achievement(id: "tecnica", title: "Manos de pianista", detail: "Termina el bloque de Técnica", symbol: "hand.raised.fingers.spread.fill", current: techniqueDone, goal: Courses.technique.count),
            Achievement(id: "acordes", title: "Acompañante", detail: "Termina Acordes y acompañamiento", symbol: "square.stack.3d.up.fill", current: chordsDone, goal: Courses.chordLessons.count),
            Achievement(id: "estudioso", title: "Estudioso", detail: "Supera 20 lecciones", symbol: "graduationcap.fill", current: lessonsDone, goal: 20),
            Achievement(id: "perfecto", title: "Perfeccionista", detail: "Consigue 3 estrellas en 10 lecciones", symbol: "star.fill", current: threeStars, goal: 10),
            Achievement(id: "racha3", title: "Constante", detail: "Practica 3 días seguidos", symbol: "flame.fill", current: bestStreak, goal: 3),
            Achievement(id: "racha7", title: "Una semana entera", detail: "Practica 7 días seguidos", symbol: "flame.circle.fill", current: bestStreak, goal: 7),
            Achievement(id: "racha30", title: "Imparable", detail: "Practica 30 días seguidos", symbol: "bolt.heart.fill", current: bestStreak, goal: 30),
            Achievement(id: "hora", title: "Primera hora", detail: "Suma 60 minutos de práctica", symbol: "clock.fill", current: minutes, goal: 60),
            Achievement(id: "diez", title: "Diez horas", detail: "Suma 10 horas de práctica", symbol: "hourglass", current: minutes, goal: 600),
            Achievement(id: "repertorio", title: "Repertorio", detail: "Ten 5 piezas en Mis piezas", symbol: "music.note.list", current: pieces, goal: 5),
            Achievement(id: "dominada", title: "¡Dominada!", detail: "Marca una pieza como dominada", symbol: "checkmark.seal.fill", current: mastered, goal: 1),
            Achievement(id: "vista", title: "Ojo de lince", detail: "Haz el reto de lectura 7 días seguidos", symbol: "eye.fill", current: challengeStreak, goal: 7),
            Achievement(id: "retos", title: "Lector diario", detail: "Haz 30 retos de lectura", symbol: "calendar", current: challengeDays, goal: 30),
            Achievement(id: "rapido", title: "Lectura veloz", detail: "Acierta 25 notas en el entrenador de 60 segundos", symbol: "timer", current: notesRecord, goal: 25),
            Achievement(id: "oido", title: "Buen oído", detail: "Acierta 10 intervalos seguidos de oído", symbol: "ear.fill", current: earRecord, goal: 10),
        ]
    }
}
