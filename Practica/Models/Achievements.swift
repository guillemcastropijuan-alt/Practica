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
            Achievement(id: "primera", title: L("Primera nota"), detail: L("Supera tu primera lección"), symbol: "music.note", current: lessonsDone, goal: 1),
            Achievement(id: "lector", title: L("Ya sé leer"), detail: L("Termina todos los Primeros pasos"), symbol: "book.fill", current: foundationsDone, goal: foundationsAll),
            Achievement(id: "tecnica", title: L("Manos de pianista"), detail: L("Termina el bloque de Técnica"), symbol: "hand.raised.fingers.spread.fill", current: techniqueDone, goal: Courses.technique.count),
            Achievement(id: "acordes", title: L("Acompañante"), detail: L("Termina Acordes y acompañamiento"), symbol: "square.stack.3d.up.fill", current: chordsDone, goal: Courses.chordLessons.count),
            Achievement(id: "estudioso", title: L("Estudioso"), detail: L("Supera 20 lecciones"), symbol: "graduationcap.fill", current: lessonsDone, goal: 20),
            Achievement(id: "perfecto", title: L("Perfeccionista"), detail: L("Consigue 3 estrellas en 10 lecciones"), symbol: "star.fill", current: threeStars, goal: 10),
            Achievement(id: "racha3", title: L("Constante"), detail: L("Practica 3 días seguidos"), symbol: "flame.fill", current: bestStreak, goal: 3),
            Achievement(id: "racha7", title: L("Una semana entera"), detail: L("Practica 7 días seguidos"), symbol: "flame.circle.fill", current: bestStreak, goal: 7),
            Achievement(id: "racha30", title: L("Imparable"), detail: L("Practica 30 días seguidos"), symbol: "bolt.heart.fill", current: bestStreak, goal: 30),
            Achievement(id: "hora", title: L("Primera hora"), detail: L("Suma 60 minutos de práctica"), symbol: "clock.fill", current: minutes, goal: 60),
            Achievement(id: "diez", title: L("Diez horas"), detail: L("Suma 10 horas de práctica"), symbol: "hourglass", current: minutes, goal: 600),
            Achievement(id: "repertorio", title: L("Repertorio"), detail: L("Reúne 5 partituras"), symbol: "music.note.list", current: pieces, goal: 5),
            Achievement(id: "dominada", title: L("¡Dominada!"), detail: L("Marca una pieza como dominada"), symbol: "checkmark.seal.fill", current: mastered, goal: 1),
            Achievement(id: "vista", title: L("Ojo de lince"), detail: L("Haz el reto de lectura 7 días seguidos"), symbol: "eye.fill", current: challengeStreak, goal: 7),
            Achievement(id: "retos", title: L("Lector diario"), detail: L("Haz 30 retos de lectura"), symbol: "calendar", current: challengeDays, goal: 30),
            Achievement(id: "rapido", title: L("Lectura veloz"), detail: L("Acierta 25 notas en el entrenador de 60 segundos"), symbol: "timer", current: notesRecord, goal: 25),
            Achievement(id: "oido", title: L("Buen oído"), detail: L("Acierta 10 intervalos seguidos de oído"), symbol: "ear.fill", current: earRecord, goal: 10),
        ]
    }
}
