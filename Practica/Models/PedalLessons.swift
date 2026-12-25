import Foundation

/// Todo lo del pedal: dónde va el pie, cómo se cambia, cuándo no se pone y los trucos de cada época
enum PedalLessons {
    private static func q(_ text: String, _ options: [String], sound: SoundClip? = nil, glyph: String? = nil) -> QuizQuestion {
        AdvancedLessons.question(text, options, 0, sound: sound, glyph: glyph)
    }

    // Acordes: el bajo y tres notas arriba
    private static let c = [48, 60, 64, 67], f = [41, 60, 65, 69], g = [43, 59, 62, 67], am = [45, 60, 64, 69]
    private static let dm = [50, 57, 62, 65], em = [40, 59, 64, 67], e7 = [40, 56, 62, 64]

    private static func drill(_ list: [(String, [Int], Double)], bpm: Double = 66, broken: Bool = false) -> PedalDrill {
        PedalDrill(bpm: bpm, chords: list.map { PedalDrill.Chord(name: $0.0, midis: $0.1, beats: $0.2, broken: broken) })
    }

    /// Dos versiones del mismo paso: cambiando el pedal o dejándolo pisado
    private static func passage(clean: Bool) -> SoundClip {
        SoundClip(notes: c + f + g + c, length: clean ? 1.15 : 4, gap: 1.2, chordSize: 4)
    }

    private static let scaleDry = SoundClip(notes: [60, 62, 64, 65, 67, 69, 71, 72], length: 0.3, gap: 0.28)
    private static let scaleWet = SoundClip(notes: [60, 62, 64, 65, 67, 69, 71, 72], length: 2.8, gap: 0.28)

    static var sections: [LessonSection] {
        [LessonSection(id: "pedal-pie", title: "El pedal, paso a paso", symbol: "shoe.fill",
                       footer: "El pie también toca el piano.", lessons: all)]
    }

    static let all: [FoundationLesson] = [
        FoundationLesson(
            id: "d-pie", title: "Dónde va el pie", subtitle: "Talón en el suelo", symbol: "shoe.fill",
            pages: [
                IntroPage(title: "El de la derecha",
                          text: "De los dos o tres pedales, el que se usa casi siempre es el de la derecha, y se pisa con el pie derecho. El izquierdo descansa en el suelo.",
                          visual: .none),
                IntroPage(title: "El talón no se mueve",
                          text: "Apoya el talón en el suelo y pon encima del pedal la parte ancha del pie, donde nacen los dedos. Se mueve solo el tobillo. Si levantas toda la pierna, te cansas y se oyen golpes.",
                          visual: .none),
                IntroPage(title: "Pegado al pedal",
                          text: "Al soltar, el zapato no se separa: sube con el pedal. Así no hace ruido y estás listo para volver a pisar.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Dónde va el talón?", ["En el suelo, quieto", "En el aire", "Encima del pedal"]),
                q("¿Qué se mueve al pisar?", ["El tobillo", "Toda la pierna", "Los dedos de la mano"]),
                q("Al soltar, el pie…", ["Sube tocando el pedal", "Se separa bastante", "Se va al suelo"]),
                q("¿Qué pedal se usa casi siempre?", ["El de la derecha", "El de la izquierda", "El de en medio"]),
            ]), questions: 4),
        FoundationLesson(
            id: "d-pisar-soltar", title: "Pisa y suelta", subtitle: "Tus primeros cambios de pedal", symbol: "arrow.up.arrow.down",
            pages: [
                IntroPage(title: "La barra dorada es tu pie",
                          text: "Cuando la barra toca la raya blanca, el pie está abajo. En el hueco entre dos barras, sube un momento y vuelve a bajar.",
                          visual: .none),
                IntroPage(title: "Suelta con el acorde nuevo",
                          text: "Parece raro, pero el pie sube justo cuando bajan las manos. Si sueltas antes, se queda un hueco; si sueltas después, se mezclan los dos acordes.",
                          visual: .sound(passage(clean: true), low: 36)),
            ],
            exercise: .pedal([
                drill([("Do", c, 4), ("Do", c, 4), ("Do", c, 4)], bpm: 60),
                drill([("Do", c, 4), ("Fa", f, 4), ("Do", c, 4)], bpm: 60),
                drill([("Do", c, 4), ("Sol", g, 4), ("Do", c, 4), ("Do", c, 4)], bpm: 63),
            ]), questions: 3),
        FoundationLesson(
            id: "d-partitura", title: "El pedal en la partitura", subtitle: "Ped., asteriscos y rayas", symbol: "doc.text.magnifyingglass",
            pages: [
                IntroPage(title: "Dos maneras de escribirlo",
                          text: "La antigua: «Ped.» para pisar y un asterisco para soltar. La moderna: una raya por debajo; donde hace un piquito, se cambia.",
                          visual: .symbols([MusicSymbol(glyph: Glyph.pedal, name: "Pisa"), MusicSymbol(glyph: Glyph.pedalUp, name: "Suelta")])),
                IntroPage(title: "Y muchas veces, nada",
                          text: "«Con pedale» significa: ponlo tú donde haga falta. «Senza pedale», sin pedal. Y si no pone nada en una pieza romántica, casi siempre lleva: lo decides con el oído.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Qué indica este signo?", ["Pisar", "Soltar", "Repetir"], glyph: Glyph.pedal),
                q("¿Y este?", ["Soltar", "Pisar más fuerte", "Tocar una octava más arriba"], glyph: Glyph.pedalUp),
                q("«Con pedale» quiere decir…", ["Usa el pedal donde haga falta", "Pisa y no sueltes", "Usa el pedal izquierdo"]),
                q("En la raya moderna, el piquito es…", ["Un cambio de pedal", "Un acento", "Un silencio"]),
            ]), questions: 4),
        FoundationLesson(
            id: "d-cambio", title: "El cambio limpio", subtitle: "Un pedal por acorde", symbol: "arrow.triangle.2.circlepath",
            pages: [
                IntroPage(title: "Escucha la diferencia",
                          text: "Aquí se cambia con cada acorde: todo queda unido y a la vez claro.",
                          visual: .sound(passage(clean: true), low: 36)),
                IntroPage(title: "Y aquí no se cambia",
                          text: "Lo mismo con el pie abajo todo el rato. Es el error más común al empezar.",
                          visual: .sound(passage(clean: false), low: 36)),
                IntroPage(title: "En tu piano",
                          text: "Toca do y fa con un solo dedo cada uno, muy lentos, intentando que no se oiga ni un hueco ni una mezcla. Eso lo hace el pie, no el dedo.",
                          visual: .none),
            ],
            exercise: .pedal([
                drill([("Do", c, 4), ("Fa", f, 4), ("Sol", g, 4), ("Do", c, 4)]),
                drill([("Lam", am, 4), ("Fa", f, 4), ("Do", c, 4), ("Sol", g, 4)], bpm: 72),
                drill([("Do", c, 2), ("Sol", g, 2), ("Lam", am, 2), ("Fa", f, 2), ("Do", c, 4)], bpm: 63),
            ]), questions: 3),
        FoundationLesson(
            id: "d-armonia", title: "¿Cuándo cambio?", subtitle: "Sigue al bajo", symbol: "ear.fill",
            pages: [
                IntroPage(title: "Manda el acorde",
                          text: "No se cambia en cada compás porque sí, sino cuando cambia el acorde. Hay compases con un pedal y compases con tres.",
                          visual: .none),
                IntroPage(title: "El truco: el bajo",
                          text: "La nota más grave casi siempre avisa: si el bajo es nuevo, pedal nuevo. Y las notas graves son las que más ensucian si se mezclan.",
                          visual: .sound(SoundClip(notes: [48, 41, 43, 48], length: 1.1, gap: 1.1), low: 36)),
                IntroPage(title: "Si la melodía va por pasos",
                          text: "Do, re, mi, fa pisados a la vez suenan a niebla. Cuando la melodía va nota a nota en la zona media, cambia más a menudo.",
                          visual: .sound(scaleWet, low: 60)),
            ],
            exercise: .pedal([
                drill([("Do", c, 4), ("Fa", f, 2), ("Sol", g, 2), ("Do", c, 4)]),
                drill([("Lam", am, 3), ("Rem", dm, 3), ("Mi7", e7, 3), ("Lam", am, 3)], bpm: 80),
                drill([("Do", c, 2), ("Do", c, 2), ("Fa", f, 1), ("Sol", g, 1), ("Do", c, 2)], bpm: 54),
            ]), questions: 3),
        FoundationLesson(
            id: "d-bajo", title: "Atrapa el bajo", subtitle: "El pedal en los valses", symbol: "figure.dance",
            pages: [
                IntroPage(title: "Una mano que está en dos sitios",
                          text: "En un vals, la izquierda toca un bajo grave y salta a los acordes. El dedo tiene que irse, pero el pedal guarda el bajo sonando.",
                          visual: .sound(SoundClip(notes: [48, 64, 67, 43, 59, 65, 48, 64, 67], length: 0.6, gap: 0.45), low: 36)),
                IntroPage(title: "Pisa antes de saltar",
                          text: "Orden exacto: tocas el bajo, pisas, y entonces saltas. Si saltas antes de pisar, el bajo se pierde.",
                          visual: .none),
                IntroPage(title: "Arriba en el tres",
                          text: "En los valses rápidos de Chopin se pisa en el uno y se suelta en el tres. Así respira y se puede bailar.",
                          visual: .none),
            ],
            exercise: .pedal([
                drill([("Do", [48, 64, 67], 3), ("Sol", [43, 59, 65], 3), ("Do", [48, 64, 67], 3)], bpm: 84, broken: true),
                drill([("Lam", [45, 60, 64], 3), ("Rem", [50, 62, 65], 3), ("Mi7", [40, 59, 62], 3), ("Lam", [45, 60, 64], 3)], bpm: 96, broken: true),
            ]), questions: 2),
        FoundationLesson(
            id: "d-sin", title: "Cuándo no se pone", subtitle: "Bach, escalas y notas cortas", symbol: "nosign",
            pages: [
                IntroPage(title: "Bach no tenía",
                          text: "Sus instrumentos no tenían este pedal. En su música, unir las notas es trabajo de los dedos. Si pones pedal, que casi no se note.",
                          visual: .none),
                IntroPage(title: "Las escalas, limpias",
                          text: "Compara esta escala con la de la página siguiente.",
                          visual: .sound(scaleDry, low: 60)),
                IntroPage(title: "Con el pie abajo",
                          text: "Las notas vecinas chocan. Por eso en Mozart y en las escalas rápidas se toca seco o con toques cortísimos.",
                          visual: .sound(scaleWet, low: 60)),
                IntroPage(title: "Si hay puntitos, pie quieto",
                          text: "Un staccato con el pedal pisado deja de ser corto. Y en el ragtime de Joplin pasa igual: la gracia es que salte.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Cuál de estas lleva más pedal?", ["Un nocturno de Chopin", "Una invención de Bach", "Una escala de Mozart"]),
                q("Escucha: ¿cómo está tocada?", ["Con el pedal pisado", "Sin pedal"], sound: scaleWet),
                q("Escucha: ¿y esta?", ["Sin pedal", "Con el pedal pisado"], sound: scaleDry),
                q("Con notas en staccato, el pedal…", ["Mejor quieto", "Siempre abajo", "Se pisa dos veces por nota"]),
                q("En Bach, unir las notas lo hacen…", ["Los dedos", "El pie", "El afinador"]),
            ]), questions: 5),
        FoundationLesson(
            id: "d-ritmico", title: "Pedal con el golpe", subtitle: "El otro tipo de pedal", symbol: "bolt.fill",
            pages: [
                IntroPage(title: "Dos pedales distintos",
                          text: "El que ya sabes va después de la nota: une. El rítmico va a la vez que la nota: pisas y tocas juntos, y sueltas enseguida. No une, da fuerza.",
                          visual: .none),
                IntroPage(title: "Para qué",
                          text: "Para acentos, marchas y el primer tiempo de un baile. El pedal abre todas las cuerdas y el acorde suena más grande.",
                          visual: .sound(SoundClip(notes: c + f + g + c, length: 0.55, gap: 0.9, chordSize: 4), low: 36)),
            ],
            exercise: .quiz([
                q("El pedal rítmico se pisa…", ["A la vez que la nota", "Después de la nota", "Antes de sentarte"]),
                q("¿Para unir dos acordes?", ["El que va después de la nota", "El rítmico", "Ninguno"]),
                q("¿Para dar fuerza a un acento?", ["El rítmico", "El izquierdo", "Soltar todos"]),
            ]), questions: 3),
        FoundationLesson(
            id: "d-nocturno", title: "El pedal de los nocturnos", subtitle: "Un solo gesto por acorde", symbol: "moon.stars.fill",
            pages: [
                IntroPage(title: "El bajo sostiene todo",
                          text: "En un nocturno, la izquierda abre un arpegio muy ancho desde un bajo grave. El pedal lo convierte en un solo acorde enorme.",
                          visual: .sound(SoundClip(notes: [36, 48, 55, 64, 60, 55], length: 2, gap: 0.33), low: 36)),
                IntroPage(title: "Cambia con el bajo, no con la melodía",
                          text: "La melodía puede llevar notas que no son del acorde: arriba, en los agudos, molestan poco. Lo que no perdona es mezclar dos bajos.",
                          visual: .none),
                IntroPage(title: "El oído decide",
                          text: "Cada piano y cada sala resuenan distinto. Un pianista no cambia el pedal igual en casa que en un teatro: escucha y corrige sobre la marcha.",
                          visual: .none),
            ],
            exercise: .pedal([
                drill([("Do", [36, 48, 55, 64, 60, 55], 3), ("Fa", [41, 53, 60, 69, 65, 60], 3), ("Do", [36, 48, 55, 64, 60, 55], 3)], bpm: 60, broken: true),
                drill([("Lam", [45, 52, 60, 64, 60, 52], 3), ("Rem", [38, 50, 57, 65, 62, 57], 3), ("Mi7", [40, 52, 59, 68, 62, 59], 3), ("Lam", [45, 52, 60, 64, 60, 52], 3)], bpm: 66, broken: true),
            ]), questions: 2),
    ]
}
