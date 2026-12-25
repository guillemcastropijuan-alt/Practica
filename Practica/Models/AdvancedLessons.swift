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
            LessonSection(id: "adornos", title: L("Adornos"), symbol: "sparkle",
                          footer: L("Trinos, mordentes, grupetos y notas de adorno."), lessons: ornaments),
            LessonSection(id: "polirritmia", title: L("Ritmos cruzados"), symbol: "square.3.layers.3d",
                          footer: L("Dos contra tres y tres contra cuatro."), lessons: polyrhythm),
            LessonSection(id: "tonalidades", title: L("Todas las tonalidades"), symbol: "circle.hexagongrid.fill",
                          footer: L("Escalas con más sostenidos y bemoles, y cómo saber en qué tono estás."), lessons: keys),
            LessonSection(id: "armonia", title: L("Armonía"), symbol: "square.stack.3d.up.fill",
                          footer: L("Qué hace cada acorde y cómo viajar de un tono a otro."), lessons: harmony),
            LessonSection(id: "formas", title: L("Formas musicales"), symbol: "square.grid.2x2.fill",
                          footer: L("Cómo están construidas las obras que tocas."), lessons: forms),
            LessonSection(id: "pedal", title: L("Pedal avanzado"), symbol: "shoe.fill",
                          footer: L("Cambiar el pedal sin que se ensucie."), lessons: pedal),
            LessonSection(id: "vista", title: L("Leer a primera vista"), symbol: "eye.fill",
                          footer: L("Tocar algo que no has visto nunca."), lessons: sight),
        ]
    }

    // MARK: Adornos

    static let ornaments: [FoundationLesson] = [
        FoundationLesson(
            id: "a-trino", title: L("El trino"), subtitle: L("Dos notas vecinas muy rápidas"),
            symbol: "waveform",
            pages: [
                IntroPage(title: L("Dos teclas que tiemblan"),
                          text: L("Un trino es tocar muy rápido la nota escrita y la de arriba, una y otra vez, mientras dure la nota. Se escribe «tr» encima."),
                          visual: .symbols([MusicSymbol(glyph: trill, name: L("Trino"), meaning: L("Alterna con la nota de arriba"))])),
                IntroPage(title: L("Con qué dedos"),
                          text: L("Lo más cómodo suele ser 2 y 3, o 1 y 3. Los dedos se quedan pegados a la tecla y la muñeca suelta: si aprietas, se frena."),
                          visual: .hands(HandClip(L("Trino en do"), bpm: 60,
                              right: "do5:0.25:2 re5:0.25:3 do5:0.25:2 re5:0.25:3 do5:0.25:2 re5:0.25:3 do5:0.25:2 re5:0.25:3 do5:1:2",
                              tips: [ClipTip(beat: 0, text: L("Empieza lento y muy igual: la velocidad llega sola."))]))),
                IntroPage(title: L("En Bach empieza por arriba"),
                          text: L("En la música barroca el trino suele empezar en la nota de arriba. Desde Chopin en adelante, casi siempre en la nota escrita."),
                          visual: .sound(fast([74, 72, 74, 72, 74, 72, 74, 72]), low: 72)),
            ],
            exercise: .quiz([
                q(L("¿Qué adorno es?"), [L("Trino"), L("Mordente"), L("Calderón")], 0, glyph: trill),
                q(L("Un trino sobre do alterna…"), [L("Do y re"), L("Do y mi"), L("Do y do agudo")], 0),
                q(L("En Bach, ¿por dónde suele empezar?"), [L("Por la nota de arriba"), L("Por la nota escrita"), L("Por la de abajo")], 0),
                q(L("¿Es un trino?"), [L("Sí"), L("No, es una escala")], 0, sound: fast([72, 74, 72, 74, 72, 74, 72, 74, 72])),
                q(L("¿Es un trino?"), [L("Sí"), L("No, es una escala")], 1, sound: fast([72, 74, 76, 77, 79, 81, 83, 84])),
            ]), questions: 5),
        FoundationLesson(
            id: "a-mordente", title: L("El mordente"), subtitle: L("Un pellizco de tres notas"),
            symbol: "bolt.fill",
            pages: [
                IntroPage(title: L("Ir y volver"),
                          text: L("Son solo tres notas muy rápidas: la escrita, la vecina y otra vez la escrita. Sin raya vas a la de arriba; con la raya vertical, a la de abajo."),
                          visual: .symbols([MusicSymbol(glyph: upperMordent, name: L("Mordente superior"), meaning: L("Do – re – do")),
                                            MusicSymbol(glyph: mordent, name: L("Mordente inferior"), meaning: L("Do – si – do"))])),
                IntroPage(title: L("Dónde lo vas a ver"),
                          text: L("Es muy típico de Bach: lo verás en sus invenciones. Suena en el tiempo, no antes: la primera de las tres notas cae con la otra mano."),
                          visual: .hands(HandClip(L("Mordente superior"), bpm: 60, right: "do5:0.125:2 re5:0.125:3 do5:0.75:2 do5:0.125:2 re5:0.125:3 do5:0.75:2"))),
            ],
            exercise: .quiz([
                q(L("¿Hacia dónde va este mordente?"), [L("A la nota de arriba"), L("A la nota de abajo")], 0, glyph: upperMordent),
                q(L("¿Y este, con la raya?"), [L("A la nota de arriba"), L("A la nota de abajo")], 1, glyph: mordent),
                q(L("¿Cuántas notas suenan?"), [L("Dos"), L("Tres"), L("Muchas, hasta que acabe")], 1),
                q(L("Escucha: ¿superior o inferior?"), [L("Superior"), L("Inferior")], 0, sound: fast([72, 74, 72])),
                q(L("¿Y ahora?"), [L("Superior"), L("Inferior")], 1, sound: fast([72, 71, 72])),
            ]), questions: 5),
        FoundationLesson(
            id: "a-grupeto", title: L("Grupeto y notas pequeñas"), subtitle: L("Rodear la nota y apoyarse en ella"),
            symbol: "arrow.triangle.turn.up.right.circle.fill",
            pages: [
                IntroPage(title: L("El grupeto"),
                          text: L("Una ese tumbada. Rodeas la nota: la de arriba, la escrita, la de abajo y la escrita. En do: re – do – si – do."),
                          visual: .symbols([MusicSymbol(glyph: turn, name: L("Grupeto"), meaning: L("Arriba – nota – abajo – nota"))])),
                IntroPage(title: L("Las notas pequeñitas"),
                          text: L("Si la nota pequeña lleva una raya, se toca rapidísima, casi pegada a la grande: es la acciaccatura. Sin raya es una apoyatura: se toma su tiempo y le quita parte a la grande."),
                          visual: .symbols([MusicSymbol(glyph: acciaccatura, name: L("Acciaccatura"), meaning: L("Cortísima")),
                                            MusicSymbol(glyph: appoggiatura, name: L("Apoyatura"), meaning: L("Se apoya y resuelve"))])),
                IntroPage(title: L("Escúchalo"), text: L("Así suena un grupeto sobre do."), visual: .sound(fast([74, 72, 71, 72], gap: 0.16), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Qué adorno es?"), [L("Grupeto"), L("Trino"), L("Segno")], 0, glyph: turn),
                q(L("Grupeto sobre sol:"), [L("La – sol – fa – sol"), L("Sol – la – sol – la"), L("Fa – sol – la – si")], 0),
                q(L("Nota pequeña con raya:"), [L("Muy corta"), L("Larga"), L("No se toca")], 0, glyph: acciaccatura),
                q(L("Nota pequeña sin raya:"), [L("Toma parte del tiempo de la grande"), L("Es un error"), L("Se toca con la izquierda")], 0, glyph: appoggiatura),
            ]), questions: 4),
    ]

    // MARK: Ritmos cruzados

    static let polyrhythm: [FoundationLesson] = [
        FoundationLesson(
            id: "a-dos-tres", title: L("Dos contra tres"), subtitle: L("Cada mano a lo suyo"),
            symbol: "2.circle.fill",
            pages: [
                IntroPage(title: L("El truco es una frase"),
                          text: L("Una mano toca tres notas y la otra dos, en el mismo tiempo. No cuentes por separado: juntas forman un solo ritmo, «jun-tas, y, ya»: a la vez, derecha, izquierda, derecha."),
                          visual: .sound(twoThree, low: 48)),
                IntroPage(title: L("Míralo en las manos"),
                          text: L("La primera cae junta. La segunda de la izquierda cae justo en medio de la segunda y la tercera de la derecha."),
                          visual: .hands(HandClip(L("Dos contra tres"), bpm: 40,
                              right: "mi5:0.333333:3 fa5:0.333333:4 sol5:0.333333:5 mi5:0.333333:3 fa5:0.333333:4 sol5:0.333333:5 mi5:1:3",
                              left: "do3:0.5:5 sol3:0.5:1 do3:0.5:5 sol3:0.5:1 do3:1:5",
                              tips: [ClipTip(beat: 0, text: L("Juntas – derecha – izquierda – derecha."))]))),
                IntroPage(title: L("Cómo practicarlo"),
                          text: L("Primero en la mesa, con las manos. Cuando te salga hablando, pásalo al piano con una sola nota en cada mano. Lo encontrarás en la Arabesca n.º 1 de Debussy."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Cuándo caen juntas las dos manos?"), [L("En la primera nota"), L("En todas"), L("En ninguna")], 0),
                q(L("El orden de los golpes es…"), [L("Juntas – derecha – izquierda – derecha"), L("Izquierda – derecha – izquierda – derecha"), L("Juntas – juntas – derecha")], 0),
                q(L("La 2.ª nota de la mano que hace dos cae…"), [L("Entre la 2.ª y la 3.ª de la otra"), L("A la vez que la 2.ª"), L("Al final")], 0),
                q(L("¿Oyes dos contra tres?"), [L("Sí"), L("No, van a la vez")], 0, sound: twoThree),
                q(L("¿Y aquí?"), [L("Sí"), L("No, van a la vez")], 1,
                  sound: SoundClip(notes: [48, 72, 55, 74, 48, 76, 55, 74], length: 0.4, gap: 0.5, chordSize: 2)),
            ]), questions: 5),
        FoundationLesson(
            id: "a-tres-cuatro", title: L("Tres contra cuatro"), subtitle: L("El de la Fantasía-Impromptu"),
            symbol: "4.circle.fill",
            pages: [
                IntroPage(title: L("Más notas, misma idea"),
                          text: L("La derecha hace cuatro y la izquierda tres. Solo coinciden en la primera. A velocidad real no se cuentan: cada mano sale sola y se encuentran en cada tiempo."),
                          visual: .sound(threeFour, low: 48)),
                IntroPage(title: L("Cómo se estudia"),
                          text: L("Aprende cada mano hasta que no tengas que pensar. Luego júntalas apuntando solo al primer golpe de cada tiempo. Empieza lento y deja que las de en medio caigan donde caigan; se colocan al subir la velocidad."),
                          visual: .hands(HandClip(L("Tres contra cuatro"), bpm: 36,
                              right: "sol4:0.25:1 la4:0.25:2 si4:0.25:3 do5:0.25:4 sol4:0.25:1 la4:0.25:2 si4:0.25:3 do5:0.25:4 sol4:1:1",
                              left: "do3:0.333333:5 sol3:0.333333:2 do4:0.333333:1 do3:0.333333:5 sol3:0.333333:2 do4:0.333333:1 do3:1:5"))),
            ],
            exercise: .quiz([
                q(L("¿Cuántas veces coinciden en cada tiempo?"), [L("Una"), L("Dos"), L("Tres")], 0),
                q(L("Para juntarlas, apunta…"), [L("Al primer golpe de cada tiempo"), L("A todas las notas"), L("Al último")], 0),
                q(L("¿Qué obra famosa lo usa?"), [L("Fantasía-Impromptu de Chopin"), L("Himno de la alegría"), L("Minueto en sol")], 0),
                q(L("Antes de juntar las manos…"), [L("Cada una tiene que salir sola"), L("Hay que ir rápido"), L("Hay que quitar notas")], 0),
            ]), questions: 4),
    ]

    // MARK: Tonalidades

    static let keys: [FoundationLesson] = [
        FoundationLesson(
            id: "a-la-mi", title: L("La mayor y mi mayor"), subtitle: L("Tres y cuatro sostenidos"),
            symbol: "number",
            pages: [
                IntroPage(title: L("La mayor: tres"),
                          text: L("Fa♯, do♯ y sol♯. Los sostenidos siempre llegan en el mismo orden: fa – do – sol – re – la – mi – si."),
                          visual: .hands(HandClip(L("La mayor"), bpm: 70, right: "la4:1:1 si4:1:2 do#5:1:3 re5:1:1 mi5:1:2 fa#5:1:3 sol#5:1:4 la5:1:5"))),
                IntroPage(title: L("Mi mayor: cuatro"),
                          text: L("Los mismos tres más re♯. Los dedos no cambian: 1-2-3, pulgar por debajo, 1-2-3-4-5."),
                          visual: .hands(HandClip(L("Mi mayor"), bpm: 70, right: "mi4:1:1 fa#4:1:2 sol#4:1:3 la4:1:1 si4:1:2 do#5:1:3 re#5:1:4 mi5:1:5"))),
            ],
            exercise: .quiz([
                q(L("¿Cuántos sostenidos tiene la mayor?"), [L("Dos"), L("Tres"), L("Cuatro")], 1),
                q(L("¿Qué sostenido añade mi mayor?"), [L("Re♯"), L("La♯"), L("Mi♯")], 0),
                q(L("Los tres primeros sostenidos son…"), [L("Fa, do y sol"), L("Do, re y mi"), L("Si, mi y la")], 0),
                q(L("Acorde de la mayor. ¿Qué tecla negra lleva?"), [L("Do♯"), L("Fa♯"), L("Sol♯")], 0, keys: [69, 73, 76]),
                q(L("¿Qué acorde es?"), [L("Mi mayor"), L("Mi menor"), L("La mayor")], 0, keys: [64, 68, 71]),
            ]), questions: 5),
        FoundationLesson(
            id: "a-sib-mib", title: L("Si♭ mayor y mi♭ mayor"), subtitle: L("Dos y tres bemoles"),
            symbol: "b.circle.fill",
            pages: [
                IntroPage(title: L("Si♭ mayor"),
                          text: L("Si♭ y mi♭. Empieza en tecla negra, así que el pulgar no puede ir primero: la derecha arranca con el 2."),
                          visual: .hands(HandClip(L("Si♭ mayor"), bpm: 70, right: "sib4:1:2 do5:1:1 re5:1:2 mib5:1:3 fa5:1:1 sol5:1:2 la5:1:3 sib5:1:4"))),
                IntroPage(title: L("Mi♭ mayor"),
                          text: L("Se añade la♭. Es el tono del Nocturno op. 9 n.º 2 de Chopin. Regla de oro: el pulgar, siempre en tecla blanca."),
                          visual: .hands(HandClip(L("Mi♭ mayor"), bpm: 70, right: "mib4:1:3 fa4:1:1 sol4:1:2 lab4:1:3 sib4:1:4 do5:1:1 re5:1:2 mib5:1:3"))),
            ],
            exercise: .quiz([
                q(L("¿Qué bemoles tiene si♭ mayor?"), [L("Si♭ y mi♭"), L("Si♭ y la♭"), L("Solo si♭")], 0),
                q(L("¿Cuál añade mi♭ mayor?"), [L("La♭"), L("Re♭"), L("Sol♭")], 0),
                q(L("En las escalas que empiezan en negra, el pulgar va…"), [L("En la primera blanca que toque"), L("En la negra del principio"), L("Nunca se usa")], 0),
                q(L("El orden de los bemoles empieza por…"), [L("Si – mi – la"), L("Fa – do – sol"), L("Do – re – mi")], 0),
                q(L("¿Qué acorde es?"), [L("Mi♭ mayor"), L("Do menor"), L("Mi mayor")], 0, keys: [63, 67, 70]),
            ]), questions: 5),
        FoundationLesson(
            id: "a-que-tono", title: L("¿En qué tono estoy?"), subtitle: L("Saberlo en tres segundos"),
            symbol: "questionmark.circle.fill",
            pages: [
                IntroPage(title: L("Con sostenidos"),
                          text: L("Mira el último sostenido y sube un semitono: ese es el tono. Si el último es do♯, estás en re mayor."),
                          visual: .symbols([MusicSymbol(glyph: Glyph.sharp, name: L("Último sostenido + medio tono"), meaning: L("Fa♯ → sol mayor. Do♯ → re mayor. Sol♯ → la mayor"))])),
                IntroPage(title: L("Con bemoles"),
                          text: L("Mira el penúltimo bemol: ese es el tono. Con si♭ y mi♭, el penúltimo es si♭: si♭ mayor. Con uno solo, es fa mayor."),
                          visual: .symbols([MusicSymbol(glyph: Glyph.flat, name: L("El penúltimo bemol"), meaning: L("Si♭ – mi♭ → si♭ mayor. Si♭ – mi♭ – la♭ → mi♭ mayor"))])),
                IntroPage(title: L("¿Mayor o menor?"),
                          text: L("Cada armadura vale para dos tonos: el mayor y su relativo menor, tres semitonos por debajo. Para saber cuál es, mira la última nota grave de la pieza: casi siempre es la tónica."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("Último sostenido: sol♯. ¿Tono mayor?"), [L("La mayor"), L("Sol mayor"), L("Mi mayor")], 0),
                q(L("Último sostenido: re♯."), [L("Mi mayor"), L("Re mayor"), L("Si mayor")], 0),
                q(L("Bemoles: si♭, mi♭ y la♭."), [L("Mi♭ mayor"), L("La♭ mayor"), L("Si♭ mayor")], 0),
                q(L("Un solo bemol."), [L("Fa mayor"), L("Si♭ mayor"), L("Do mayor")], 0),
                q(L("Sin nada en la armadura y acaba en la grave."), [L("La menor"), L("Do mayor"), L("Fa mayor")], 0),
                q(L("El relativo menor de sol mayor es…"), [L("Mi menor"), L("Sol menor"), L("Si menor")], 0),
            ]), questions: 6),
        FoundationLesson(
            id: "a-menor-melodica", title: L("La menor melódica"), subtitle: L("Sube de una forma y baja de otra"),
            symbol: "arrow.up.arrow.down",
            pages: [
                IntroPage(title: L("Para que cante mejor"),
                          text: L("La armónica tiene un salto raro entre fa y sol♯. Al subir, la melódica también sube el fa: la – si – do – re – mi – fa♯ – sol♯ – la."),
                          visual: .sound(SoundClip(notes: [69, 71, 72, 74, 76, 78, 80, 81], length: 0.45, gap: 0.4), low: 69)),
                IntroPage(title: L("Al bajar, vuelve a la normal"),
                          text: L("Bajando se toca sin alteraciones: la – sol – fa – mi – re – do – si – la. En jazz se usa la de subir en los dos sentidos."),
                          visual: .sound(SoundClip(notes: [81, 79, 77, 76, 74, 72, 71, 69], length: 0.45, gap: 0.4), low: 69)),
            ],
            exercise: .quiz([
                q(L("Al subir en la menor melódica se elevan…"), [L("Fa y sol"), L("Solo sol"), L("Do y re")], 0),
                q(L("Al bajar, en la música clásica…"), [L("Vuelve a la menor natural"), L("Sigue igual"), L("Se convierte en mayor")], 0),
                q(L("¿Sube o baja?"), [L("Sube, con fa♯ y sol♯"), L("Baja, sin alteraciones")], 0, sound: SoundClip(notes: [69, 71, 72, 74, 76, 78, 80, 81], length: 0.4, gap: 0.35)),
                q(L("¿Por qué existe?"), [L("Para evitar el salto de la armónica"), L("Para tocar más rápido"), L("Para usar menos dedos")], 0),
            ]), questions: 4),
    ]

    // MARK: Armonía

    private static let Dm7 = [62, 65, 69, 72], G7 = [62, 65, 67, 71], Cmaj7 = [60, 64, 67, 71]
    private static let D7 = [62, 66, 69, 72], A7 = [61, 64, 67, 69]

    static let harmony: [FoundationLesson] = [
        FoundationLesson(
            id: "a-funciones", title: L("Casa, viaje y tensión"), subtitle: L("Qué hace cada acorde"),
            symbol: "house.fill",
            pages: [
                IntroPage(title: L("Tres papeles"),
                          text: L("El I (tónica) es casa: descanso. El IV (subdominante) es salir de viaje. El V (dominante) es tensión: pide volver. En do mayor: do, fa y sol."),
                          visual: .sound(SoundClip(notes: [60, 64, 67, 60, 65, 69, 59, 62, 67, 60, 64, 67], length: 1.0, gap: 1.0, chordSize: 3), low: 48)),
                IntroPage(title: L("Los otros se apuntan"),
                          text: L("El vi hace de casa triste, el ii hace de viaje como el IV, y el vii° tensa como el V. Por eso se pueden cambiar unos por otros."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("En do mayor, ¿qué acorde es «casa»?"), [L("Do"), L("Fa"), L("Sol")], 0),
                q(L("¿Cuál crea tensión?"), [L("V (sol)"), L("I (do)"), L("vi (la menor)")], 0),
                q(L("El ii puede sustituir al…"), ["IV", "I", "V"], 0),
                q(L("¿Este final descansa?"), [L("Sí, acaba en casa"), L("No, se queda en tensión")], 0,
                  sound: SoundClip(notes: [60, 65, 69, 59, 62, 67, 60, 64, 67], length: 1.0, gap: 1.0, chordSize: 3)),
                q(L("¿Y este?"), [L("Sí, acaba en casa"), L("No, se queda en tensión")], 1,
                  sound: SoundClip(notes: [60, 64, 67, 60, 65, 69, 59, 62, 67], length: 1.0, gap: 1.0, chordSize: 3)),
            ]), questions: 5),
        FoundationLesson(
            id: "a-septimas", title: L("Las cuatro séptimas"), subtitle: L("Maj7, 7, m7 y m7♭5"),
            symbol: "7.circle.fill",
            pages: [
                IntroPage(title: L("Una tercera más encima"),
                          text: L("Añade una nota al acorde de siempre. Cmaj7 (do-mi-sol-si) es dulce. C7 (do-mi-sol-si♭) tira hacia fa. Cm7 (do-mi♭-sol-si♭) es suave."),
                          visual: .sound(chords([[60, 64, 67, 71], [60, 64, 67, 70], [60, 63, 67, 70]]), low: 60)),
                IntroPage(title: L("La inquieta"),
                          text: L("Bm7♭5 (si-re-fa-la) es una séptima con la quinta bajada. Aparece mucho antes del V en los tonos menores."),
                          visual: .sound(chords([[59, 62, 65, 69]]), low: 48)),
            ],
            exercise: .buildChord([
                ChordTarget(name: L("Cmaj7"), midis: [60, 64, 67, 71]),
                ChordTarget(name: "C7", midis: [60, 64, 67, 70]),
                ChordTarget(name: L("Dm7"), midis: [62, 65, 69, 72]),
                ChordTarget(name: L("Am7"), midis: [57, 60, 64, 67]),
            ]), questions: 4),
        FoundationLesson(
            id: "a-dos-cinco-uno", title: L("El ii – V – I"), subtitle: L("La progresión del jazz"),
            symbol: "arrow.right.circle.fill",
            pages: [
                IntroPage(title: L("Viaje, tensión, casa"),
                          text: L("En do: Dm7 – G7 – Cmaj7. Es la fórmula más usada del jazz y también está por todas partes en la música clásica."),
                          visual: .sound(chords([Dm7, G7, Cmaj7]), low: 60)),
                IntroPage(title: L("Casi sin mover la mano"),
                          text: L("Colócalos cerca: el do de Dm7 baja a si en G7 y se queda en Cmaj7. Solo se mueven uno o dos dedos cada vez."),
                          visual: .hands(HandClip(L("ii – V – I"), bpm: 60,
                              right: "re4+fa4+la4+do5:2:1+2+3+5 re4+fa4+sol4+si4:2:1+2+3+5 do4+mi4+sol4+si4:2:1+2+3+5",
                              left: "re3:2:2 sol2:2:5 do3:2:3"))),
            ],
            exercise: .buildChord([
                ChordTarget(name: L("Dm7"), midis: Dm7),
                ChordTarget(name: "G7", midis: G7),
                ChordTarget(name: L("Cmaj7"), midis: Cmaj7),
                ChordTarget(name: L("Dm7"), midis: Dm7),
                ChordTarget(name: "G7", midis: G7),
            ]), questions: 5),
        FoundationLesson(
            id: "a-dominante-secundaria", title: L("Dominantes prestadas"), subtitle: L("El acorde que no esperabas"),
            symbol: "wand.and.stars",
            pages: [
                IntroPage(title: L("Un V para cada acorde"),
                          text: L("Cualquier acorde puede tener su propio V delante. En do mayor, D7 es el V de sol: trae un fa♯ que no es del tono y por eso sorprende."),
                          visual: .sound(chords([[60, 64, 67, 72], D7, [59, 62, 67, 71], [60, 64, 67, 72]]), low: 48)),
                IntroPage(title: L("Cómo encontrarlo"),
                          text: L("Cuenta cinco notas desde el acorde al que quieres llegar y tócalo mayor con séptima. ¿Vas a re menor? Cinco notas desde re: la. Así que A7."),
                          visual: .sound(chords([[60, 64, 67, 72], A7, [62, 65, 69, 74]]), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Cuál es el V de sol?"), ["D7", "G7", "F7"], 0),
                q(L("Vas a la menor. ¿Qué acorde pones antes?"), ["E7", "A7", "C7"], 0),
                q(L("¿Qué nota de D7 no es de do mayor?"), [L("Fa♯"), L("La"), L("Do")], 0),
                q(L("Vas a re menor. ¿Antes?"), ["A7", "G7", "D7"], 0),
                q(L("¿Por qué suenan especiales?"), [L("Traen una nota de fuera del tono"), L("Son más graves"), L("Tienen menos notas")], 0),
            ]), questions: 5),
        FoundationLesson(
            id: "a-modular", title: L("Cambiar de tono"), subtitle: L("Modular sin que se note"),
            symbol: "arrow.triangle.swap",
            pages: [
                IntroPage(title: L("El acorde puente"),
                          text: L("La menor está en do mayor y también en sol mayor. Si pasas por él y sigues con D7 – sol, ya estás en sol sin que nadie note el salto."),
                          visual: .sound(chords([[60, 64, 67, 72], [57, 60, 64, 69], D7, [59, 62, 67, 71]]), low: 48)),
                IntroPage(title: L("A dónde se va"),
                          text: L("Lo más común es ir al tono de la quinta (de do a sol) o al relativo (de do a la menor). En la sonata K. 545 de Mozart el segundo tema ya está en sol. Sabrás que has cambiado porque la alteración nueva se repite."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("Modular es…"), [L("Cambiar de tono"), L("Cambiar de velocidad"), L("Repetir una parte")], 0),
                q(L("Desde do mayor, lo más habitual es ir a…"), [L("Sol mayor"), L("Fa♯ mayor"), L("Si mayor")], 0),
                q(L("Un acorde puente…"), [L("Está en los dos tonos"), L("Es siempre menor"), L("No se toca")], 0),
                q(L("En una pieza en do empiezan a salir muchos fa♯. Has ido a…"), [L("Sol mayor"), L("Fa mayor"), L("Sigues en do")], 0),
                q(L("El relativo de do mayor es…"), [L("La menor"), L("Do menor"), L("Mi menor")], 0),
            ]), questions: 5),
    ]

    // MARK: Formas

    static let forms: [FoundationLesson] = [
        FoundationLesson(
            id: "a-minueto", title: L("Minueto y vals"), subtitle: L("Bailes de tres tiempos"),
            symbol: "figure.dance",
            pages: [
                IntroPage(title: L("El minueto"),
                          text: L("Un baile de palacio, elegante y tranquilo, en 3/4. Suele tener dos partes que se repiten: A A B B. El Minueto en sol que tienes en Canciones es así."),
                          visual: .none),
                IntroPage(title: L("El vals"),
                          text: L("También en 3/4, pero gira: bajo en el 1 y acorde ligero en el 2 y el 3. Los de Chopin son para escuchar, no para bailar, y tienen forma A – B – A: vuelves al principio al acabar."),
                          visual: .hands(HandClip(L("Izquierda de vals"), bpm: 100, left: "do3:1:5 mi3+sol3:1:3+1 mi3+sol3:1:3+1 sol2:1:5 re3+sol3:1:2+1 re3+sol3:1:2+1 do3:3:5"))),
            ],
            exercise: .quiz([
                q(L("¿En qué compás están?"), ["3/4", "4/4", "2/4"], 0),
                q(L("Un minueto barroco suele ser…"), ["A A B B", "A B C D", L("Una sola parte")], 0),
                q(L("En el vals, el bajo va en…"), [L("El 1"), L("El 2"), L("El 3")], 0),
                q(L("Forma A – B – A significa que…"), [L("Vuelves a la primera parte"), L("Todo es distinto"), L("Se toca tres veces lo mismo")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "a-sonata", title: L("La forma sonata"), subtitle: L("Una historia en tres actos"),
            symbol: "book.fill",
            pages: [
                IntroPage(title: L("Exposición, desarrollo, reexposición"),
                          text: L("1. Exposición: conoces dos temas, cada uno en su tono. 2. Desarrollo: los personajes se meten en líos y cambian de tono. 3. Reexposición: vuelven los dos, ya en el tono de casa."),
                          visual: .none),
                IntroPage(title: L("Escúchala en tus obras"),
                          text: L("La Sonatina op. 36 n.º 1 de Clementi y la sonata K. 545 de Mozart la siguen (Mozart hace una broma: el primer tema vuelve en fa, no en do). Truco para aprenderlas: la reexposición es casi igual que el principio, así que ya sabes media pieza."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Cuál es el orden?"), [L("Exposición – desarrollo – reexposición"), L("Desarrollo – exposición – final"), L("Tema – variación – coda")], 0),
                q(L("El segundo tema de la exposición suele estar…"), [L("En otro tono"), L("En el mismo tono"), L("Sin tono")], 0),
                q(L("En la reexposición, los dos temas…"), [L("Están en el tono principal"), L("Desaparecen"), L("Van más lentos")], 0),
                q(L("Para estudiarla, ayuda saber que…"), [L("La reexposición se parece mucho al principio"), L("El desarrollo no se toca"), L("Se toca de memoria")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "a-invencion", title: L("La invención"), subtitle: L("Dos voces que se persiguen"),
            symbol: "arrow.left.arrow.right",
            pages: [
                IntroPage(title: L("Una idea pequeña"),
                          text: L("Bach coge un motivo corto y se lo pasan las dos manos. En la Invención n.º 1 la derecha lo dice y la izquierda lo repite una octava abajo."),
                          visual: .hands(HandClip(L("Motivo de la Invención n.º 1"), bpm: 60,
                              right: "-:0.25 do4:0.25:1 re4:0.25:2 mi4:0.25:3 fa4:0.25:4 re4:0.25:2 mi4:0.25:3 do4:0.25:1 sol4:1:5",
                              left: "-:2.25 do3:0.25:5 re3:0.25:4 mi3:0.25:3 fa3:0.25:2 re3:0.25:4 mi3:0.25:3 do3:0.25:5 sol3:0.5:1"))),
                IntroPage(title: L("Las dos manos mandan"),
                          text: L("Aquí la izquierda no acompaña: es otra melodía. Marca con un lápiz cada vez que sale el motivo y haz que se oiga siempre, esté en la mano que esté."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Cuántas voces tiene una invención de Bach a dos voces?"), [L("Dos"), L("Una con acordes"), L("Cuatro")], 0),
                q(L("Repetir el motivo en la otra mano se llama…"), [L("Imitación"), L("Trino"), L("Modulación")], 0),
                q(L("La izquierda…"), [L("Es otra melodía"), L("Solo hace acordes"), L("Descansa")], 0),
                q(L("¿Qué hay que hacer oír siempre?"), [L("El motivo"), L("Las notas largas"), L("El pedal")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "a-variaciones", title: L("Variaciones y rondó"), subtitle: L("Lo mismo, pero distinto"),
            symbol: "square.on.square",
            pages: [
                IntroPage(title: L("Tema y variaciones"),
                          text: L("Tocas una melodía y luego la disfrazas: con más notas, en menor, con otro ritmo… Debajo sigue la misma. Mozart lo hizo con la melodía de «Estrellita»."),
                          visual: .sound(SoundClip(notes: [60, 60, 67, 67, 69, 69, 67], length: 0.45, gap: 0.45), low: 60)),
                IntroPage(title: L("Rondó"),
                          text: L("Un estribillo que vuelve entre partes nuevas: A – B – A – C – A. Para Elisa es un rondó: el principio que conoce todo el mundo vuelve dos veces más."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("En unas variaciones, ¿qué se mantiene?"), [L("La melodía o su armonía"), L("La velocidad"), L("Los dedos")], 0),
                q(L("¿Qué forma tiene un rondó?"), ["A – B – A – C – A", "A – A – B – B", "A – B – C – D"], 0),
                q(L("Para Elisa es…"), [L("Un rondó"), L("Un minueto"), L("Una invención")], 0),
                q(L("Escucha: ¿es la misma melodía de «Estrellita», adornada?"), [L("Sí"), L("No")], 0,
                  sound: SoundClip(notes: [62, 60, 59, 60, 69, 67, 66, 67, 71, 69, 68, 69, 67], length: 0.22, gap: 0.2)),
            ]), questions: 4),
    ]

    // MARK: Pedal

    static let pedal: [FoundationLesson] = [
        FoundationLesson(
            id: "a-pedal-ligado", title: L("Cambiar el pedal sin manchar"), subtitle: L("El pedal sincopado"),
            symbol: "arrow.down.to.line",
            pages: [
                IntroPage(title: L("Primero la tecla, luego el pie"),
                          text: L("Al cambiar de acorde: tocas el nuevo, sueltas el pedal justo en ese momento y lo vuelves a pisar enseguida. El pie va un poquito después que las manos."),
                          visual: .symbols([MusicSymbol(glyph: Glyph.pedal, name: L("Pisa")), MusicSymbol(glyph: Glyph.pedalUp, name: L("Suelta"))])),
                IntroPage(title: L("Escúchate"),
                          text: L("Si al cambiar oyes los dos acordes mezclados, has soltado tarde o poco. Practica solo con dos acordes, muy lento, hasta que el cambio quede limpio y sin hueco."),
                          visual: .sound(SoundClip(notes: [48, 60, 64, 67, 43, 59, 62, 67], length: 1.6, gap: 1.6, chordSize: 4), low: 36)),
            ],
            exercise: .quiz([
                q(L("¿Cuándo se cambia el pedal?"), [L("Justo al tocar el acorde nuevo"), L("Mucho antes"), L("Nunca")], 0),
                q(L("Si suenan mezclados dos acordes…"), [L("No has soltado del todo"), L("Has soltado de más"), L("El piano está desafinado")], 0),
                q(L("¿Qué indica este signo?"), [L("Pisar el pedal"), L("Tocar fuerte"), L("Repetir")], 0, glyph: Glyph.pedal),
                q(L("El pie va…"), [L("Un poco después que las manos"), L("Un poco antes"), L("A la vez exacta")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "a-medio-pedal", title: L("Medio pedal y sordina"), subtitle: L("Los colores de Debussy"),
            symbol: "drop.fill",
            pages: [
                IntroPage(title: L("No todo es pisar o soltar"),
                          text: L("Si pisas a medias, el sonido sigue pero no se amontona. Es lo que se usa en Debussy cuando un bajo tiene que durar y arriba cambian las notas."),
                          visual: .none),
                IntroPage(title: L("El pedal de la izquierda"),
                          text: L("«Una corda» es pisar el pedal izquierdo: el sonido se vuelve más suave y velado. «Tre corde» es soltarlo. No sustituye a tocar piano con los dedos: es otro color."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("El medio pedal sirve para…"), [L("Que siga sonando sin amontonarse"), L("Tocar más fuerte"), L("Ir más rápido")], 0),
                q(L("«Una corda» significa…"), [L("Pisar el pedal izquierdo"), L("Tocar una sola nota"), L("Quitar el pedal derecho")], 0),
                q(L("«Tre corde»…"), [L("Suelta el pedal izquierdo"), L("Son tres notas"), L("Pisa los tres pedales")], 0),
                q(L("¿En qué compositor se usa mucho el medio pedal?"), [L("Debussy"), L("Bach"), L("Clementi")], 0),
            ]), questions: 4),
    ]

    // MARK: Primera vista

    static let sight: [FoundationLesson] = [
        FoundationLesson(
            id: "a-vista-metodo", title: L("Leer a primera vista"), subtitle: L("Cinco segundos antes de tocar"),
            symbol: "eye.fill",
            pages: [
                IntroPage(title: L("Antes de la primera nota"),
                          text: L("Mira cuatro cosas: la clave, la armadura, el compás y la nota más aguda y la más grave. Coloca la mano para que quepan todas."),
                          visual: .none),
                IntroPage(title: L("Mientras tocas"),
                          text: L("Los ojos van una nota por delante de los dedos. Si fallas, no pares ni corrijas: sigue. Más vale un fallo a tiempo que una nota perfecta tarde."),
                          visual: .none),
            ],
            exercise: .melody(.treble, Array(0...9), []), questions: 5),
        FoundationLesson(
            id: "a-vista-intervalos", title: L("Leer saltos, no notas"), subtitle: L("El truco para ir más rápido"),
            symbol: "ruler.fill",
            pages: [
                IntroPage(title: L("De línea a línea"),
                          text: L("No pienses el nombre de cada nota. De línea a la línea siguiente es una tercera: te saltas una tecla. De línea a espacio es la tecla de al lado."),
                          visual: .staff(.treble, [0, 2, 4, 5, 4, 2].map { WrittenNote(step: $0) }, labels: true)),
                IntroPage(title: L("Ahora en clave de fa"),
                          text: L("La regla es igual en las dos claves. Pruébalo con la izquierda: lee la primera nota y luego solo los saltos."),
                          visual: .staff(.bass, [-7, -5, -3, -4, -5].map { WrittenNote(step: $0) }, labels: true)),
            ],
            exercise: .melody(.bass, Array(-10 ... -1), []), questions: 5),
    ]
}
