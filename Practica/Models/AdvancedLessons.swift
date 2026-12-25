import Foundation

/// Lecciones de nivel intermedio y avanzado: adornos, polirritmia, tonalidades, armonía, formas, pedal y primera vista
enum AdvancedLessons {
    private static func q(_ text: String, _ options: [String], _ correct: Int,
                          sound: SoundClip? = nil, glyph: String? = nil, keys: [Int]? = nil) -> QuizQuestion {
        question(text, options, correct, sound: sound, glyph: glyph, keys: keys)
    }

    static func question(_ text: String, _ options: [String], _ correct: Int,
                         sound: SoundClip? = nil, glyph: String? = nil, keys: [Int]? = nil) -> QuizQuestion {
        // La buena no cae siempre en el mismo sitio, pero cada pregunta sale siempre igual
        let turn = text.unicodeScalars.reduce(0) { ($0 * 17 + Int($1.value)) % 100_003 } / 7 % options.count
        let shown = options.indices.map { options[($0 + turn) % options.count] }
        return QuizQuestion(text: text, options: shown, correct: (correct - turn + options.count) % options.count,
                            sound: sound, glyph: glyph, keys: keys)
    }

    /// Notas rápidas seguidas (adornos)
    private static func fast(_ notes: [Int], gap: Double = 0.12) -> SoundClip {
        SoundClip(notes: notes, length: 0.3, gap: gap)
    }

    /// Acordes de cuatro notas seguidos
    private static func chords(_ list: [[Int]], each: Double = 1.1) -> SoundClip {
        SoundClip(notes: list.flatMap { $0 }, length: each * 0.95, gap: each, chordSize: list.first?.count ?? 3)
    }

    /// Dos contra tres: agudas en tresillo, graves de dos en dos
    private static let twoThree = SoundClip(notes: [72, 48, 74, 55, 76, 72, 48, 74, 55, 76, 72, 48, 74, 55, 76, 72, 48],
                                            length: 0.35,
                                            durations: [0, 0.4, 0.2, 0.2, 0.4, 0, 0.4, 0.2, 0.2, 0.4, 0, 0.4, 0.2, 0.2, 0.4, 0])
    /// Tres contra cuatro (un tiempo dura 1,2 s)
    private static let threeFour = SoundClip(notes: [72, 48, 74, 55, 76, 60, 77, 72, 48, 74, 55, 76, 60, 77, 72, 48],
                                             length: 0.3,
                                             durations: [0, 0.3, 0.1, 0.2, 0.2, 0.1, 0.3, 0, 0.3, 0.1, 0.2, 0.2, 0.1, 0.3, 0])

    private static let trill = "\u{E566}", turn = "\u{E567}", upperMordent = "\u{E56C}", mordent = "\u{E56D}"
    private static let acciaccatura = "\u{E560}", appoggiatura = "\u{E562}"

    static var sections: [LessonSection] {
        [
            LessonSection(id: "adornos", title: "Adornos", symbol: "sparkle",
                          footer: "Trinos, mordentes, grupetos y notas de adorno.", lessons: ornaments),
            LessonSection(id: "polirritmia", title: "Ritmos cruzados", symbol: "square.3.layers.3d",
                          footer: "Dos contra tres y tres contra cuatro.", lessons: polyrhythm),
            LessonSection(id: "tonalidades", title: "Todas las tonalidades", symbol: "circle.hexagongrid.fill",
                          footer: "Escalas con más sostenidos y bemoles, y cómo saber en qué tono estás.", lessons: keys),
            LessonSection(id: "armonia", title: "Armonía", symbol: "square.stack.3d.up.fill",
                          footer: "Qué hace cada acorde y cómo viajar de un tono a otro.", lessons: harmony),
            LessonSection(id: "formas", title: "Formas musicales", symbol: "square.grid.2x2.fill",
                          footer: "Cómo están construidas las obras que tocas.", lessons: forms),
            LessonSection(id: "pedal", title: "Pedal avanzado", symbol: "shoe.fill",
                          footer: "Cambiar el pedal sin que se ensucie.", lessons: pedal),
            LessonSection(id: "vista", title: "Leer a primera vista", symbol: "eye.fill",
                          footer: "Tocar algo que no has visto nunca.", lessons: sight),
        ]
    }

    // MARK: Adornos

    static let ornaments: [FoundationLesson] = [
        FoundationLesson(
            id: "a-trino", title: "El trino", subtitle: "Dos notas vecinas muy rápidas",
            symbol: "waveform",
            pages: [
                IntroPage(title: "Dos teclas que tiemblan",
                          text: "Un trino es tocar muy rápido la nota escrita y la de arriba, una y otra vez, mientras dure la nota. Se escribe «tr» encima.",
                          visual: .symbols([MusicSymbol(glyph: trill, name: "Trino", meaning: "Alterna con la nota de arriba")])),
                IntroPage(title: "Con qué dedos",
                          text: "Lo más cómodo suele ser 2 y 3, o 1 y 3. Los dedos se quedan pegados a la tecla y la muñeca suelta: si aprietas, se frena.",
                          visual: .hands(HandClip("Trino en do", bpm: 60,
                              right: "do5:0.25:2 re5:0.25:3 do5:0.25:2 re5:0.25:3 do5:0.25:2 re5:0.25:3 do5:0.25:2 re5:0.25:3 do5:1:2",
                              tips: [ClipTip(beat: 0, text: "Empieza lento y muy igual: la velocidad llega sola.")]))),
                IntroPage(title: "En Bach empieza por arriba",
                          text: "En la música barroca el trino suele empezar en la nota de arriba. Desde Chopin en adelante, casi siempre en la nota escrita.",
                          visual: .sound(fast([74, 72, 74, 72, 74, 72, 74, 72]), low: 72)),
            ],
            exercise: .quiz([
                q("¿Qué adorno es?", ["Trino", "Mordente", "Calderón"], 0, glyph: trill),
                q("Un trino sobre do alterna…", ["Do y re", "Do y mi", "Do y do agudo"], 0),
                q("En Bach, ¿por dónde suele empezar?", ["Por la nota de arriba", "Por la nota escrita", "Por la de abajo"], 0),
                q("¿Es un trino?", ["Sí", "No, es una escala"], 0, sound: fast([72, 74, 72, 74, 72, 74, 72, 74, 72])),
                q("¿Es un trino?", ["Sí", "No, es una escala"], 1, sound: fast([72, 74, 76, 77, 79, 81, 83, 84])),
            ]), questions: 5),
        FoundationLesson(
            id: "a-mordente", title: "El mordente", subtitle: "Un pellizco de tres notas",
            symbol: "bolt.fill",
            pages: [
                IntroPage(title: "Ir y volver",
                          text: "Son solo tres notas muy rápidas: la escrita, la vecina y otra vez la escrita. Sin raya vas a la de arriba; con la raya vertical, a la de abajo.",
                          visual: .symbols([MusicSymbol(glyph: upperMordent, name: "Mordente superior", meaning: "Do – re – do"),
                                            MusicSymbol(glyph: mordent, name: "Mordente inferior", meaning: "Do – si – do")])),
                IntroPage(title: "Dónde lo vas a ver",
                          text: "Es muy típico de Bach: lo verás en sus invenciones. Suena en el tiempo, no antes: la primera de las tres notas cae con la otra mano.",
                          visual: .hands(HandClip("Mordente superior", bpm: 60, right: "do5:0.125:2 re5:0.125:3 do5:0.75:2 do5:0.125:2 re5:0.125:3 do5:0.75:2"))),
            ],
            exercise: .quiz([
                q("¿Hacia dónde va este mordente?", ["A la nota de arriba", "A la nota de abajo"], 0, glyph: upperMordent),
                q("¿Y este, con la raya?", ["A la nota de arriba", "A la nota de abajo"], 1, glyph: mordent),
                q("¿Cuántas notas suenan?", ["Dos", "Tres", "Muchas, hasta que acabe"], 1),
                q("Escucha: ¿superior o inferior?", ["Superior", "Inferior"], 0, sound: fast([72, 74, 72])),
                q("¿Y ahora?", ["Superior", "Inferior"], 1, sound: fast([72, 71, 72])),
            ]), questions: 5),
        FoundationLesson(
            id: "a-grupeto", title: "Grupeto y notas pequeñas", subtitle: "Rodear la nota y apoyarse en ella",
            symbol: "arrow.triangle.turn.up.right.circle.fill",
            pages: [
                IntroPage(title: "El grupeto",
                          text: "Una ese tumbada. Rodeas la nota: la de arriba, la escrita, la de abajo y la escrita. En do: re – do – si – do.",
                          visual: .symbols([MusicSymbol(glyph: turn, name: "Grupeto", meaning: "Arriba – nota – abajo – nota")])),
                IntroPage(title: "Las notas pequeñitas",
                          text: "Si la nota pequeña lleva una raya, se toca rapidísima, casi pegada a la grande: es la acciaccatura. Sin raya es una apoyatura: se toma su tiempo y le quita parte a la grande.",
                          visual: .symbols([MusicSymbol(glyph: acciaccatura, name: "Acciaccatura", meaning: "Cortísima"),
                                            MusicSymbol(glyph: appoggiatura, name: "Apoyatura", meaning: "Se apoya y resuelve")])),
                IntroPage(title: "Escúchalo", text: "Así suena un grupeto sobre do.", visual: .sound(fast([74, 72, 71, 72], gap: 0.16), low: 60)),
            ],
            exercise: .quiz([
                q("¿Qué adorno es?", ["Grupeto", "Trino", "Segno"], 0, glyph: turn),
                q("Grupeto sobre sol:", ["La – sol – fa – sol", "Sol – la – sol – la", "Fa – sol – la – si"], 0),
                q("Nota pequeña con raya:", ["Muy corta", "Larga", "No se toca"], 0, glyph: acciaccatura),
                q("Nota pequeña sin raya:", ["Toma parte del tiempo de la grande", "Es un error", "Se toca con la izquierda"], 0, glyph: appoggiatura),
            ]), questions: 4),
    ]

    // MARK: Ritmos cruzados

    static let polyrhythm: [FoundationLesson] = [
        FoundationLesson(
            id: "a-dos-tres", title: "Dos contra tres", subtitle: "Cada mano a lo suyo",
            symbol: "2.circle.fill",
            pages: [
                IntroPage(title: "El truco es una frase",
                          text: "Una mano toca tres notas y la otra dos, en el mismo tiempo. No cuentes por separado: juntas forman un solo ritmo, «jun-tas, y, ya»: a la vez, derecha, izquierda, derecha.",
                          visual: .sound(twoThree, low: 48)),
                IntroPage(title: "Míralo en las manos",
                          text: "La primera cae junta. La segunda de la izquierda cae justo en medio de la segunda y la tercera de la derecha.",
                          visual: .hands(HandClip("Dos contra tres", bpm: 40,
                              right: "mi5:0.333333:3 fa5:0.333333:4 sol5:0.333333:5 mi5:0.333333:3 fa5:0.333333:4 sol5:0.333333:5 mi5:1:3",
                              left: "do3:0.5:5 sol3:0.5:1 do3:0.5:5 sol3:0.5:1 do3:1:5",
                              tips: [ClipTip(beat: 0, text: "Juntas – derecha – izquierda – derecha.")]))),
                IntroPage(title: "Cómo practicarlo",
                          text: "Primero en la mesa, con las manos. Cuando te salga hablando, pásalo al piano con una sola nota en cada mano. Lo encontrarás en la Arabesca n.º 1 de Debussy.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Cuándo caen juntas las dos manos?", ["En la primera nota", "En todas", "En ninguna"], 0),
                q("El orden de los golpes es…", ["Juntas – derecha – izquierda – derecha", "Izquierda – derecha – izquierda – derecha", "Juntas – juntas – derecha"], 0),
                q("La 2.ª nota de la mano que hace dos cae…", ["Entre la 2.ª y la 3.ª de la otra", "A la vez que la 2.ª", "Al final"], 0),
                q("¿Oyes dos contra tres?", ["Sí", "No, van a la vez"], 0, sound: twoThree),
                q("¿Y aquí?", ["Sí", "No, van a la vez"], 1,
                  sound: SoundClip(notes: [48, 72, 55, 74, 48, 76, 55, 74], length: 0.4, gap: 0.5, chordSize: 2)),
            ]), questions: 5),
        FoundationLesson(
            id: "a-tres-cuatro", title: "Tres contra cuatro", subtitle: "El de la Fantasía-Impromptu",
            symbol: "4.circle.fill",
            pages: [
                IntroPage(title: "Más notas, misma idea",
                          text: "La derecha hace cuatro y la izquierda tres. Solo coinciden en la primera. A velocidad real no se cuentan: cada mano sale sola y se encuentran en cada tiempo.",
                          visual: .sound(threeFour, low: 48)),
                IntroPage(title: "Cómo se estudia",
                          text: "Aprende cada mano hasta que no tengas que pensar. Luego júntalas apuntando solo al primer golpe de cada tiempo. Empieza lento y deja que las de en medio caigan donde caigan; se colocan al subir la velocidad.",
                          visual: .hands(HandClip("Tres contra cuatro", bpm: 36,
                              right: "sol4:0.25:1 la4:0.25:2 si4:0.25:3 do5:0.25:4 sol4:0.25:1 la4:0.25:2 si4:0.25:3 do5:0.25:4 sol4:1:1",
                              left: "do3:0.333333:5 sol3:0.333333:2 do4:0.333333:1 do3:0.333333:5 sol3:0.333333:2 do4:0.333333:1 do3:1:5"))),
            ],
            exercise: .quiz([
                q("¿Cuántas veces coinciden en cada tiempo?", ["Una", "Dos", "Tres"], 0),
                q("Para juntarlas, apunta…", ["Al primer golpe de cada tiempo", "A todas las notas", "Al último"], 0),
                q("¿Qué obra famosa lo usa?", ["Fantasía-Impromptu de Chopin", "Himno de la alegría", "Minueto en sol"], 0),
                q("Antes de juntar las manos…", ["Cada una tiene que salir sola", "Hay que ir rápido", "Hay que quitar notas"], 0),
            ]), questions: 4),
    ]

    // MARK: Tonalidades

    static let keys: [FoundationLesson] = [
        FoundationLesson(
            id: "a-la-mi", title: "La mayor y mi mayor", subtitle: "Tres y cuatro sostenidos",
            symbol: "number",
            pages: [
                IntroPage(title: "La mayor: tres",
                          text: "Fa♯, do♯ y sol♯. Los sostenidos siempre llegan en el mismo orden: fa – do – sol – re – la – mi – si.",
                          visual: .hands(HandClip("La mayor", bpm: 70, right: "la4:1:1 si4:1:2 do#5:1:3 re5:1:1 mi5:1:2 fa#5:1:3 sol#5:1:4 la5:1:5"))),
                IntroPage(title: "Mi mayor: cuatro",
                          text: "Los mismos tres más re♯. Los dedos no cambian: 1-2-3, pulgar por debajo, 1-2-3-4-5.",
                          visual: .hands(HandClip("Mi mayor", bpm: 70, right: "mi4:1:1 fa#4:1:2 sol#4:1:3 la4:1:1 si4:1:2 do#5:1:3 re#5:1:4 mi5:1:5"))),
            ],
            exercise: .quiz([
                q("¿Cuántos sostenidos tiene la mayor?", ["Dos", "Tres", "Cuatro"], 1),
                q("¿Qué sostenido añade mi mayor?", ["Re♯", "La♯", "Mi♯"], 0),
                q("Los tres primeros sostenidos son…", ["Fa, do y sol", "Do, re y mi", "Si, mi y la"], 0),
                q("Acorde de la mayor. ¿Qué tecla negra lleva?", ["Do♯", "Fa♯", "Sol♯"], 0, keys: [69, 73, 76]),
                q("¿Qué acorde es?", ["Mi mayor", "Mi menor", "La mayor"], 0, keys: [64, 68, 71]),
            ]), questions: 5),
        FoundationLesson(
            id: "a-sib-mib", title: "Si♭ mayor y mi♭ mayor", subtitle: "Dos y tres bemoles",
            symbol: "b.circle.fill",
            pages: [
                IntroPage(title: "Si♭ mayor",
                          text: "Si♭ y mi♭. Empieza en tecla negra, así que el pulgar no puede ir primero: la derecha arranca con el 2.",
                          visual: .hands(HandClip("Si♭ mayor", bpm: 70, right: "sib4:1:2 do5:1:1 re5:1:2 mib5:1:3 fa5:1:1 sol5:1:2 la5:1:3 sib5:1:4"))),
                IntroPage(title: "Mi♭ mayor",
                          text: "Se añade la♭. Es el tono del Nocturno op. 9 n.º 2 de Chopin. Regla de oro: el pulgar, siempre en tecla blanca.",
                          visual: .hands(HandClip("Mi♭ mayor", bpm: 70, right: "mib4:1:3 fa4:1:1 sol4:1:2 lab4:1:3 sib4:1:4 do5:1:1 re5:1:2 mib5:1:3"))),
            ],
            exercise: .quiz([
                q("¿Qué bemoles tiene si♭ mayor?", ["Si♭ y mi♭", "Si♭ y la♭", "Solo si♭"], 0),
                q("¿Cuál añade mi♭ mayor?", ["La♭", "Re♭", "Sol♭"], 0),
                q("En las escalas que empiezan en negra, el pulgar va…", ["En la primera blanca que toque", "En la negra del principio", "Nunca se usa"], 0),
                q("El orden de los bemoles empieza por…", ["Si – mi – la", "Fa – do – sol", "Do – re – mi"], 0),
                q("¿Qué acorde es?", ["Mi♭ mayor", "Do menor", "Mi mayor"], 0, keys: [63, 67, 70]),
            ]), questions: 5),
        FoundationLesson(
            id: "a-que-tono", title: "¿En qué tono estoy?", subtitle: "Saberlo en tres segundos",
            symbol: "questionmark.circle.fill",
            pages: [
                IntroPage(title: "Con sostenidos",
                          text: "Mira el último sostenido y sube un semitono: ese es el tono. Si el último es do♯, estás en re mayor.",
                          visual: .symbols([MusicSymbol(glyph: Glyph.sharp, name: "Último sostenido + medio tono", meaning: "Fa♯ → sol mayor. Do♯ → re mayor. Sol♯ → la mayor")])),
                IntroPage(title: "Con bemoles",
                          text: "Mira el penúltimo bemol: ese es el tono. Con si♭ y mi♭, el penúltimo es si♭: si♭ mayor. Con uno solo, es fa mayor.",
                          visual: .symbols([MusicSymbol(glyph: Glyph.flat, name: "El penúltimo bemol", meaning: "Si♭ – mi♭ → si♭ mayor. Si♭ – mi♭ – la♭ → mi♭ mayor")])),
                IntroPage(title: "¿Mayor o menor?",
                          text: "Cada armadura vale para dos tonos: el mayor y su relativo menor, tres semitonos por debajo. Para saber cuál es, mira la última nota grave de la pieza: casi siempre es la tónica.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("Último sostenido: sol♯. ¿Tono mayor?", ["La mayor", "Sol mayor", "Mi mayor"], 0),
                q("Último sostenido: re♯.", ["Mi mayor", "Re mayor", "Si mayor"], 0),
                q("Bemoles: si♭, mi♭ y la♭.", ["Mi♭ mayor", "La♭ mayor", "Si♭ mayor"], 0),
                q("Un solo bemol.", ["Fa mayor", "Si♭ mayor", "Do mayor"], 0),
                q("Sin nada en la armadura y acaba en la grave.", ["La menor", "Do mayor", "Fa mayor"], 0),
                q("El relativo menor de sol mayor es…", ["Mi menor", "Sol menor", "Si menor"], 0),
            ]), questions: 6),
        FoundationLesson(
            id: "a-menor-melodica", title: "La menor melódica", subtitle: "Sube de una forma y baja de otra",
            symbol: "arrow.up.arrow.down",
            pages: [
                IntroPage(title: "Para que cante mejor",
                          text: "La armónica tiene un salto raro entre fa y sol♯. Al subir, la melódica también sube el fa: la – si – do – re – mi – fa♯ – sol♯ – la.",
                          visual: .sound(SoundClip(notes: [69, 71, 72, 74, 76, 78, 80, 81], length: 0.45, gap: 0.4), low: 69)),
                IntroPage(title: "Al bajar, vuelve a la normal",
                          text: "Bajando se toca sin alteraciones: la – sol – fa – mi – re – do – si – la. En jazz se usa la de subir en los dos sentidos.",
                          visual: .sound(SoundClip(notes: [81, 79, 77, 76, 74, 72, 71, 69], length: 0.45, gap: 0.4), low: 69)),
            ],
            exercise: .quiz([
                q("Al subir en la menor melódica se elevan…", ["Fa y sol", "Solo sol", "Do y re"], 0),
                q("Al bajar, en la música clásica…", ["Vuelve a la menor natural", "Sigue igual", "Se convierte en mayor"], 0),
                q("¿Sube o baja?", ["Sube, con fa♯ y sol♯", "Baja, sin alteraciones"], 0, sound: SoundClip(notes: [69, 71, 72, 74, 76, 78, 80, 81], length: 0.4, gap: 0.35)),
                q("¿Por qué existe?", ["Para evitar el salto de la armónica", "Para tocar más rápido", "Para usar menos dedos"], 0),
            ]), questions: 4),
    ]

    // MARK: Armonía

    private static let Dm7 = [62, 65, 69, 72], G7 = [62, 65, 67, 71], Cmaj7 = [60, 64, 67, 71]
    private static let D7 = [62, 66, 69, 72], A7 = [61, 64, 67, 69]

    static let harmony: [FoundationLesson] = [
        FoundationLesson(
            id: "a-funciones", title: "Casa, viaje y tensión", subtitle: "Qué hace cada acorde",
            symbol: "house.fill",
            pages: [
                IntroPage(title: "Tres papeles",
                          text: "El I (tónica) es casa: descanso. El IV (subdominante) es salir de viaje. El V (dominante) es tensión: pide volver. En do mayor: do, fa y sol.",
                          visual: .sound(SoundClip(notes: [60, 64, 67, 60, 65, 69, 59, 62, 67, 60, 64, 67], length: 1.0, gap: 1.0, chordSize: 3), low: 48)),
                IntroPage(title: "Los otros se apuntan",
                          text: "El vi hace de casa triste, el ii hace de viaje como el IV, y el vii° tensa como el V. Por eso se pueden cambiar unos por otros.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("En do mayor, ¿qué acorde es «casa»?", ["Do", "Fa", "Sol"], 0),
                q("¿Cuál crea tensión?", ["V (sol)", "I (do)", "vi (la menor)"], 0),
                q("El ii puede sustituir al…", ["IV", "I", "V"], 0),
                q("¿Este final descansa?", ["Sí, acaba en casa", "No, se queda en tensión"], 0,
                  sound: SoundClip(notes: [60, 65, 69, 59, 62, 67, 60, 64, 67], length: 1.0, gap: 1.0, chordSize: 3)),
                q("¿Y este?", ["Sí, acaba en casa", "No, se queda en tensión"], 1,
                  sound: SoundClip(notes: [60, 64, 67, 60, 65, 69, 59, 62, 67], length: 1.0, gap: 1.0, chordSize: 3)),
            ]), questions: 5),
        FoundationLesson(
            id: "a-septimas", title: "Las cuatro séptimas", subtitle: "Maj7, 7, m7 y m7♭5",
            symbol: "7.circle.fill",
            pages: [
                IntroPage(title: "Una tercera más encima",
                          text: "Añade una nota al acorde de siempre. Cmaj7 (do-mi-sol-si) es dulce. C7 (do-mi-sol-si♭) tira hacia fa. Cm7 (do-mi♭-sol-si♭) es suave.",
                          visual: .sound(chords([[60, 64, 67, 71], [60, 64, 67, 70], [60, 63, 67, 70]]), low: 60)),
                IntroPage(title: "La inquieta",
                          text: "Bm7♭5 (si-re-fa-la) es una séptima con la quinta bajada. Aparece mucho antes del V en los tonos menores.",
                          visual: .sound(chords([[59, 62, 65, 69]]), low: 48)),
            ],
            exercise: .buildChord([
                ChordTarget(name: "Cmaj7", midis: [60, 64, 67, 71]),
                ChordTarget(name: "C7", midis: [60, 64, 67, 70]),
                ChordTarget(name: "Dm7", midis: [62, 65, 69, 72]),
                ChordTarget(name: "Am7", midis: [57, 60, 64, 67]),
            ]), questions: 4),
        FoundationLesson(
            id: "a-dos-cinco-uno", title: "El ii – V – I", subtitle: "La progresión del jazz",
            symbol: "arrow.right.circle.fill",
            pages: [
                IntroPage(title: "Viaje, tensión, casa",
                          text: "En do: Dm7 – G7 – Cmaj7. Es la fórmula más usada del jazz y también está por todas partes en la música clásica.",
                          visual: .sound(chords([Dm7, G7, Cmaj7]), low: 60)),
                IntroPage(title: "Casi sin mover la mano",
                          text: "Colócalos cerca: el do de Dm7 baja a si en G7 y se queda en Cmaj7. Solo se mueven uno o dos dedos cada vez.",
                          visual: .hands(HandClip("ii – V – I", bpm: 60,
                              right: "re4+fa4+la4+do5:2:1+2+3+5 re4+fa4+sol4+si4:2:1+2+3+5 do4+mi4+sol4+si4:2:1+2+3+5",
                              left: "re3:2:2 sol2:2:5 do3:2:3"))),
            ],
            exercise: .buildChord([
                ChordTarget(name: "Dm7", midis: Dm7),
                ChordTarget(name: "G7", midis: G7),
                ChordTarget(name: "Cmaj7", midis: Cmaj7),
                ChordTarget(name: "Dm7", midis: Dm7),
                ChordTarget(name: "G7", midis: G7),
            ]), questions: 5),
        FoundationLesson(
            id: "a-dominante-secundaria", title: "Dominantes prestadas", subtitle: "El acorde que no esperabas",
            symbol: "wand.and.stars",
            pages: [
                IntroPage(title: "Un V para cada acorde",
                          text: "Cualquier acorde puede tener su propio V delante. En do mayor, D7 es el V de sol: trae un fa♯ que no es del tono y por eso sorprende.",
                          visual: .sound(chords([[60, 64, 67, 72], D7, [59, 62, 67, 71], [60, 64, 67, 72]]), low: 48)),
                IntroPage(title: "Cómo encontrarlo",
                          text: "Cuenta cinco notas desde el acorde al que quieres llegar y tócalo mayor con séptima. ¿Vas a re menor? Cinco notas desde re: la. Así que A7.",
                          visual: .sound(chords([[60, 64, 67, 72], A7, [62, 65, 69, 74]]), low: 60)),
            ],
            exercise: .quiz([
                q("¿Cuál es el V de sol?", ["D7", "G7", "F7"], 0),
                q("Vas a la menor. ¿Qué acorde pones antes?", ["E7", "A7", "C7"], 0),
                q("¿Qué nota de D7 no es de do mayor?", ["Fa♯", "La", "Do"], 0),
                q("Vas a re menor. ¿Antes?", ["A7", "G7", "D7"], 0),
                q("¿Por qué suenan especiales?", ["Traen una nota de fuera del tono", "Son más graves", "Tienen menos notas"], 0),
            ]), questions: 5),
        FoundationLesson(
            id: "a-modular", title: "Cambiar de tono", subtitle: "Modular sin que se note",
            symbol: "arrow.triangle.swap",
            pages: [
                IntroPage(title: "El acorde puente",
                          text: "La menor está en do mayor y también en sol mayor. Si pasas por él y sigues con D7 – sol, ya estás en sol sin que nadie note el salto.",
                          visual: .sound(chords([[60, 64, 67, 72], [57, 60, 64, 69], D7, [59, 62, 67, 71]]), low: 48)),
                IntroPage(title: "A dónde se va",
                          text: "Lo más común es ir al tono de la quinta (de do a sol) o al relativo (de do a la menor). En la sonata K. 545 de Mozart el segundo tema ya está en sol. Sabrás que has cambiado porque la alteración nueva se repite.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("Modular es…", ["Cambiar de tono", "Cambiar de velocidad", "Repetir una parte"], 0),
                q("Desde do mayor, lo más habitual es ir a…", ["Sol mayor", "Fa♯ mayor", "Si mayor"], 0),
                q("Un acorde puente…", ["Está en los dos tonos", "Es siempre menor", "No se toca"], 0),
                q("En una pieza en do empiezan a salir muchos fa♯. Has ido a…", ["Sol mayor", "Fa mayor", "Sigues en do"], 0),
                q("El relativo de do mayor es…", ["La menor", "Do menor", "Mi menor"], 0),
            ]), questions: 5),
    ]

    // MARK: Formas

    static let forms: [FoundationLesson] = [
        FoundationLesson(
            id: "a-minueto", title: "Minueto y vals", subtitle: "Bailes de tres tiempos",
            symbol: "figure.dance",
            pages: [
                IntroPage(title: "El minueto",
                          text: "Un baile de palacio, elegante y tranquilo, en 3/4. Suele tener dos partes que se repiten: A A B B. El Minueto en sol que tienes en Canciones es así.",
                          visual: .none),
                IntroPage(title: "El vals",
                          text: "También en 3/4, pero gira: bajo en el 1 y acorde ligero en el 2 y el 3. Los de Chopin son para escuchar, no para bailar, y tienen forma A – B – A: vuelves al principio al acabar.",
                          visual: .hands(HandClip("Izquierda de vals", bpm: 100, left: "do3:1:5 mi3+sol3:1:3+1 mi3+sol3:1:3+1 sol2:1:5 re3+sol3:1:2+1 re3+sol3:1:2+1 do3:3:5"))),
            ],
            exercise: .quiz([
                q("¿En qué compás están?", ["3/4", "4/4", "2/4"], 0),
                q("Un minueto barroco suele ser…", ["A A B B", "A B C D", "Una sola parte"], 0),
                q("En el vals, el bajo va en…", ["El 1", "El 2", "El 3"], 0),
                q("Forma A – B – A significa que…", ["Vuelves a la primera parte", "Todo es distinto", "Se toca tres veces lo mismo"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "a-sonata", title: "La forma sonata", subtitle: "Una historia en tres actos",
            symbol: "book.fill",
            pages: [
                IntroPage(title: "Exposición, desarrollo, reexposición",
                          text: "1. Exposición: conoces dos temas, cada uno en su tono. 2. Desarrollo: los personajes se meten en líos y cambian de tono. 3. Reexposición: vuelven los dos, ya en el tono de casa.",
                          visual: .none),
                IntroPage(title: "Escúchala en tus obras",
                          text: "La Sonatina op. 36 n.º 1 de Clementi y la sonata K. 545 de Mozart la siguen (Mozart hace una broma: el primer tema vuelve en fa, no en do). Truco para aprenderlas: la reexposición es casi igual que el principio, así que ya sabes media pieza.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Cuál es el orden?", ["Exposición – desarrollo – reexposición", "Desarrollo – exposición – final", "Tema – variación – coda"], 0),
                q("El segundo tema de la exposición suele estar…", ["En otro tono", "En el mismo tono", "Sin tono"], 0),
                q("En la reexposición, los dos temas…", ["Están en el tono principal", "Desaparecen", "Van más lentos"], 0),
                q("Para estudiarla, ayuda saber que…", ["La reexposición se parece mucho al principio", "El desarrollo no se toca", "Se toca de memoria"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "a-invencion", title: "La invención", subtitle: "Dos voces que se persiguen",
            symbol: "arrow.left.arrow.right",
            pages: [
                IntroPage(title: "Una idea pequeña",
                          text: "Bach coge un motivo corto y se lo pasan las dos manos. En la Invención n.º 1 la derecha lo dice y la izquierda lo repite una octava abajo.",
                          visual: .hands(HandClip("Motivo de la Invención n.º 1", bpm: 60,
                              right: "-:0.25 do4:0.25:1 re4:0.25:2 mi4:0.25:3 fa4:0.25:4 re4:0.25:2 mi4:0.25:3 do4:0.25:1 sol4:1:5",
                              left: "-:2.25 do3:0.25:5 re3:0.25:4 mi3:0.25:3 fa3:0.25:2 re3:0.25:4 mi3:0.25:3 do3:0.25:5 sol3:0.5:1"))),
                IntroPage(title: "Las dos manos mandan",
                          text: "Aquí la izquierda no acompaña: es otra melodía. Marca con un lápiz cada vez que sale el motivo y haz que se oiga siempre, esté en la mano que esté.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Cuántas voces tiene una invención de Bach a dos voces?", ["Dos", "Una con acordes", "Cuatro"], 0),
                q("Repetir el motivo en la otra mano se llama…", ["Imitación", "Trino", "Modulación"], 0),
                q("La izquierda…", ["Es otra melodía", "Solo hace acordes", "Descansa"], 0),
                q("¿Qué hay que hacer oír siempre?", ["El motivo", "Las notas largas", "El pedal"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "a-variaciones", title: "Variaciones y rondó", subtitle: "Lo mismo, pero distinto",
            symbol: "square.on.square",
            pages: [
                IntroPage(title: "Tema y variaciones",
                          text: "Tocas una melodía y luego la disfrazas: con más notas, en menor, con otro ritmo… Debajo sigue la misma. Mozart lo hizo con la melodía de «Estrellita».",
                          visual: .sound(SoundClip(notes: [60, 60, 67, 67, 69, 69, 67], length: 0.45, gap: 0.45), low: 60)),
                IntroPage(title: "Rondó",
                          text: "Un estribillo que vuelve entre partes nuevas: A – B – A – C – A. Para Elisa es un rondó: el principio que conoce todo el mundo vuelve dos veces más.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("En unas variaciones, ¿qué se mantiene?", ["La melodía o su armonía", "La velocidad", "Los dedos"], 0),
                q("¿Qué forma tiene un rondó?", ["A – B – A – C – A", "A – A – B – B", "A – B – C – D"], 0),
                q("Para Elisa es…", ["Un rondó", "Un minueto", "Una invención"], 0),
                q("Escucha: ¿es la misma melodía de «Estrellita», adornada?", ["Sí", "No"], 0,
                  sound: SoundClip(notes: [62, 60, 59, 60, 69, 67, 66, 67, 71, 69, 68, 69, 67], length: 0.22, gap: 0.2)),
            ]), questions: 4),
    ]

    // MARK: Pedal

    static let pedal: [FoundationLesson] = [
        FoundationLesson(
            id: "a-pedal-ligado", title: "Cambiar el pedal sin manchar", subtitle: "El pedal sincopado",
            symbol: "arrow.down.to.line",
            pages: [
                IntroPage(title: "Primero la tecla, luego el pie",
                          text: "Al cambiar de acorde: tocas el nuevo, sueltas el pedal justo en ese momento y lo vuelves a pisar enseguida. El pie va un poquito después que las manos.",
                          visual: .symbols([MusicSymbol(glyph: Glyph.pedal, name: "Pisa"), MusicSymbol(glyph: Glyph.pedalUp, name: "Suelta")])),
                IntroPage(title: "Escúchate",
                          text: "Si al cambiar oyes los dos acordes mezclados, has soltado tarde o poco. Practica solo con dos acordes, muy lento, hasta que el cambio quede limpio y sin hueco.",
                          visual: .sound(SoundClip(notes: [48, 60, 64, 67, 43, 59, 62, 67], length: 1.6, gap: 1.6, chordSize: 4), low: 36)),
            ],
            exercise: .quiz([
                q("¿Cuándo se cambia el pedal?", ["Justo al tocar el acorde nuevo", "Mucho antes", "Nunca"], 0),
                q("Si suenan mezclados dos acordes…", ["No has soltado del todo", "Has soltado de más", "El piano está desafinado"], 0),
                q("¿Qué indica este signo?", ["Pisar el pedal", "Tocar fuerte", "Repetir"], 0, glyph: Glyph.pedal),
                q("El pie va…", ["Un poco después que las manos", "Un poco antes", "A la vez exacta"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "a-medio-pedal", title: "Medio pedal y sordina", subtitle: "Los colores de Debussy",
            symbol: "drop.fill",
            pages: [
                IntroPage(title: "No todo es pisar o soltar",
                          text: "Si pisas a medias, el sonido sigue pero no se amontona. Es lo que se usa en Debussy cuando un bajo tiene que durar y arriba cambian las notas.",
                          visual: .none),
                IntroPage(title: "El pedal de la izquierda",
                          text: "«Una corda» es pisar el pedal izquierdo: el sonido se vuelve más suave y velado. «Tre corde» es soltarlo. No sustituye a tocar piano con los dedos: es otro color.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("El medio pedal sirve para…", ["Que siga sonando sin amontonarse", "Tocar más fuerte", "Ir más rápido"], 0),
                q("«Una corda» significa…", ["Pisar el pedal izquierdo", "Tocar una sola nota", "Quitar el pedal derecho"], 0),
                q("«Tre corde»…", ["Suelta el pedal izquierdo", "Son tres notas", "Pisa los tres pedales"], 0),
                q("¿En qué compositor se usa mucho el medio pedal?", ["Debussy", "Bach", "Clementi"], 0),
            ]), questions: 4),
    ]

    // MARK: Primera vista

    static let sight: [FoundationLesson] = [
        FoundationLesson(
            id: "a-vista-metodo", title: "Leer a primera vista", subtitle: "Cinco segundos antes de tocar",
            symbol: "eye.fill",
            pages: [
                IntroPage(title: "Antes de la primera nota",
                          text: "Mira cuatro cosas: la clave, la armadura, el compás y la nota más aguda y la más grave. Coloca la mano para que quepan todas.",
                          visual: .none),
                IntroPage(title: "Mientras tocas",
                          text: "Los ojos van una nota por delante de los dedos. Si fallas, no pares ni corrijas: sigue. Más vale un fallo a tiempo que una nota perfecta tarde.",
                          visual: .none),
            ],
            exercise: .melody(.treble, Array(0...9), []), questions: 5),
        FoundationLesson(
            id: "a-vista-intervalos", title: "Leer saltos, no notas", subtitle: "El truco para ir más rápido",
            symbol: "ruler.fill",
            pages: [
                IntroPage(title: "De línea a línea",
                          text: "No pienses el nombre de cada nota. De línea a la línea siguiente es una tercera: te saltas una tecla. De línea a espacio es la tecla de al lado.",
                          visual: .staff(.treble, [0, 2, 4, 5, 4, 2].map { WrittenNote(step: $0) }, labels: true)),
                IntroPage(title: "Ahora en clave de fa",
                          text: "La regla es igual en las dos claves. Pruébalo con la izquierda: lee la primera nota y luego solo los saltos.",
                          visual: .staff(.bass, [-7, -5, -3, -4, -5].map { WrittenNote(step: $0) }, labels: true)),
            ],
            exercise: .melody(.bass, Array(-10 ... -1), []), questions: 5),
    ]
}
