import Foundation

/// Un bloque de clases en Aprender (Técnica, Acordes, Oído…)
struct LessonSection: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let footer: String
    let lessons: [FoundationLesson]
}

/// Clases que hay en las apps de piano más usadas (técnica, ritmo, símbolos, acordes, escalas, oído e improvisación)
enum Courses {
    private static func n(_ steps: [Int]) -> [WrittenNote] { steps.map { WrittenNote(step: $0) } }
    private static func q(_ text: String, _ options: [String], _ correct: Int,
                          sound: SoundClip? = nil, glyph: String? = nil, keys: [Int]? = nil,
                          chord: [Int]? = nil, arpeggio: Bool = false) -> QuizQuestion {
        QuizQuestion(text: text, options: options, correct: correct, sound: sound, chord: chord,
                     arpeggio: arpeggio, glyph: glyph, keys: keys)
    }
    /// Ritmo sobre una nota: duraciones en tiempos a 100 BPM
    private static func rhythm(_ beats: [Double], note: Int = 67) -> SoundClip {
        SoundClip(notes: beats.map { _ in note }, length: 0.25, durations: beats.map { $0 * 0.6 })
    }
    /// Acordes seguidos (cada uno de 3 o 4 notas)
    private static func chords(_ list: [[Int]], each: Double = 1.0) -> SoundClip {
        SoundClip(notes: list.flatMap { $0 }, together: false, length: each * 0.95, gap: each,
                  chordSize: list.first?.count ?? 3)
    }

    static let C = [60, 64, 67], F = [65, 69, 72], G = [67, 71, 74]
    static let Am = [57, 60, 64], Dm = [62, 65, 69], Em = [64, 67, 71], G7 = [55, 59, 62, 65]

    static var sections: [LessonSection] {
        [
            LessonSection(id: "tecnica", title: L("Técnica"), symbol: "hand.raised.fingers.spread.fill",
                          footer: L("Dedos, posición de la mano, pase del pulgar y manos juntas."), lessons: technique),
            TravelLessons.section,
            LessonSection(id: "ritmo", title: L("Más ritmo"), symbol: "metronome.fill",
                          footer: L("Puntillo, ligaduras, otros compases, anacrusa, síncopa y tresillo."), lessons: rhythmLessons),
            LessonSection(id: "simbolos", title: L("Leer la partitura"), symbol: "doc.text.magnifyingglass",
                          footer: L("Repeticiones, D.C. y Coda, articulaciones, líneas adicionales y las dos claves."), lessons: symbols),
            LessonSection(id: "teoria", title: L("Teoría"), symbol: "lightbulb.fill",
                          footer: L("Conceptos básicos con sonido: acordes, arpegios, escalas, intervalos, dinámicas…"), lessons: Theory.all),
            LessonSection(id: "acordes", title: L("Acordes y acompañamiento"), symbol: "square.stack.3d.up.fill",
                          footer: L("Toca acordes, lee el cifrado y acompaña canciones con la mano izquierda."), lessons: chordLessons),
            LessonSection(id: "escalas", title: L("Escalas y armaduras"), symbol: "stairs",
                          footer: L("Sol mayor, fa mayor, la escala menor y el círculo de quintas."), lessons: scales),
            LessonSection(id: "oido", title: L("Oído"), symbol: "ear.fill",
                          footer: L("Reconocer intervalos, ritmos y melodías solo escuchando."), lessons: ear),
            LessonSection(id: "improvisar", title: L("Improvisar"), symbol: "sparkles",
                          footer: L("Tocar sin partitura: teclas negras y tu primer blues."), lessons: improvise),
            composeSection,
        ] + AdvancedLessons.sections + PedalLessons.sections + ExpertLessons.sections
    }

    static func section(of lessonID: String) -> LessonSection? {
        sections.first { $0.lessons.contains { $0.id == lessonID } }
    }

    // MARK: Técnica

    static let technique: [FoundationLesson] = [
        FoundationLesson(
            id: "c-dedos", title: L("Los números de los dedos"), subtitle: L("Del 1 (pulgar) al 5 (meñique)"),
            symbol: "hand.raised.fill",
            pages: [
                IntroPage(title: L("Cada dedo, un número"),
                          text: L("En las partituras verás numeritos encima de las notas: dicen qué dedo usar. En las dos manos el pulgar es el 1, el índice el 2, el corazón el 3, el anular el 4 y el meñique el 5."),
                          visual: .hands(HandClips.fiveRight)),
                IntroPage(title: L("La mano izquierda, al revés"),
                          text: L("En la mano izquierda el pulgar queda a la derecha. Si pones la mano en do-re-mi-fa-sol graves, el meñique (5) va en el do y el pulgar (1) en el sol."),
                          visual: .hands(HandClips.fiveLeft)),
                IntroPage(title: L("La postura"),
                          text: L("Siéntate a una distancia en la que los codos queden un poco por delante del cuerpo. Mano redondeada, como si sujetaras una naranja, y los dedos tocan con la yema. Hombros sueltos: si notas tensión, para y sacude las manos."),
                          visual: .posture),
            ],
            exercise: .quiz([
                q(L("¿Qué número es el pulgar?"), ["1", "3", "5"], 0),
                q(L("¿Qué número es el meñique?"), ["1", "4", "5"], 2),
                q(L("Mano derecha en do-re-mi-fa-sol: ¿qué dedo toca el mi?"), ["2", "3", "4"], 1, keys: [64]),
                q(L("Mano izquierda en do-re-mi-fa-sol: ¿qué dedo toca el do?"), ["1", "5", "3"], 1, keys: [48]),
                q(L("¿Cómo debe estar la mano?"), [L("Redondeada y suelta"), L("Plana y tensa"), L("Con los dedos estirados")], 0),
            ]), questions: 5),
        FoundationLesson(
            id: "c-cinco", title: L("La posición de do"), subtitle: L("Cinco dedos, cinco notas"),
            symbol: "hand.point.up.left.fill",
            pages: [
                IntroPage(title: L("Un dedo en cada tecla"),
                          text: L("Pon el pulgar derecho en el do central y deja cada dedo encima de una tecla: re, mi, fa y sol. Así puedes tocar cinco notas sin mover la mano. Muchas piezas para empezar se tocan entera en esta posición."),
                          visual: .hands(HandClips.fiveRight)),
                IntroPage(title: L("Sin mirar las manos"),
                          text: L("El truco es no mirar el teclado: los ojos en la partitura, la mano quieta en su sitio. Si la nota sube un paso, usas el dedo de al lado. Toca las melodías con el micrófono o en la pantalla."),
                          visual: .staff(.treble, n([0, 1, 2, 3, 4, 3, 2, 1, 0]), labels: true)),
            ],
            exercise: .melody(.treble, [0, 1, 2, 3, 4], [
                Tune(title: L("Escalera 1-2-3-4-5"), steps: [0, 1, 2, 3, 4, 3, 2, 1, 0]),
                Tune(title: L("Saltitos 1-3-5"), steps: [0, 2, 4, 2, 0, 2, 4]),
                Tune(title: L("Dedos 2 y 4"), steps: [1, 3, 1, 3, 2, 1, 0]),
                Tune(title: L("Oda a la alegría"), steps: [2, 2, 3, 4, 4, 3, 2, 1, 0, 0, 1, 2, 2, 1, 1]),
            ]), questions: 5),
        FoundationLesson(
            id: "c-pulgar", title: L("Pasar el pulgar"), subtitle: L("La escala de do con una mano"),
            symbol: "arrow.uturn.right",
            pages: [
                IntroPage(title: L("Ocho notas, cinco dedos"),
                          text: L("Para tocar la escala de do entera solo tienes cinco dedos. El truco: tocas do-re-mi con 1-2-3 y pasas el pulgar por debajo de la mano hasta el fa. Desde ahí sigues 1-2-3-4-5 hasta el do agudo."),
                          visual: .hands(HandClips.thumbUnder)),
                IntroPage(title: L("Bajando, al revés"),
                          text: L("Al bajar desde el do agudo, cuando el pulgar llega al fa, el dedo 3 pasa por encima hasta el mi. El brazo se desliza de lado, suave, sin dar saltos con el codo. Empieza muy lento."),
                          visual: .staff(.treble, n([0, 1, 2, 3, 4, 5, 6, 7]), labels: true)),
            ],
            exercise: .melody(.treble, [0, 1, 2, 3, 4, 5, 6, 7], [
                Tune(title: L("La escala subiendo"), steps: [0, 1, 2, 3, 4, 5, 6, 7]),
                Tune(title: L("La escala bajando"), steps: [7, 6, 5, 4, 3, 2, 1, 0]),
                Tune(title: L("Sube y baja"), steps: [0, 1, 2, 3, 4, 5, 6, 7, 6, 5, 4, 3, 2, 1, 0]),
                Tune(title: L("El pase del pulgar"), steps: [1, 2, 3, 4, 3, 2, 3, 4, 5]),
            ]), questions: 4),
        FoundationLesson(
            id: "c-arpegio-mano", title: L("Arpegios: cómo mover la mano"), subtitle: L("Pulgar por debajo y la muñeca en ola"),
            symbol: "point.topleft.down.to.point.bottomright.curvepath.fill",
            pages: [
                IntroPage(title: L("Mano derecha"),
                          text: L("Un arpegio recorre las notas de un acorde por todo el teclado. En la derecha se toca 1-2-3 (do-mi-sol) y el pulgar pasa por debajo hasta el siguiente do. Mírala primero muy lento y luego en «Nota a nota»."),
                          visual: .hands(HandClips.arpeggioRight)),
                IntroPage(title: L("Mano izquierda"),
                          text: L("En la izquierda, subiendo: 5-4-2 y el pulgar; luego el 4 cruza por encima del pulgar. Bajando es al revés: el pulgar pasa por debajo del 4."),
                          visual: .hands(HandClips.arpeggioLeft)),
                IntroPage(title: L("Los tres trucos"),
                          text: L("1. Prepara el pulgar antes: que viaje mientras el dedo 3 aún toca, no después. 2. La muñeca dibuja una ola de lado, sin subir ni girar hacia fuera. 3. El codo va siempre un poco por delante de la mano, en la dirección a la que vas. Si oyes un «bache» al pasar el pulgar, ve más lento: el bache desaparece con la preparación."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("En el arpegio de do (derecha), ¿qué dedo toca el sol antes de pasar el pulgar?"), [L("El 3"), L("El 5"), L("El 2")], 0),
                q(L("¿Cuándo empieza a moverse el pulgar?"), [L("Mientras el 3 aún toca"), L("Después de soltar el 3"), L("Cuando acaba el arpegio")], 0),
                q(L("¿Cómo se mueve la muñeca?"), [L("En una ola de lado, plana"), L("Girando hacia fuera"), L("Subiendo y bajando mucho")], 0),
                q(L("Bajando con la derecha, ¿qué dedo cruza por encima del pulgar?"), [L("El 3"), L("El 5"), L("Ninguno")], 0),
                q(L("Oyes un salto al pasar el pulgar. ¿Qué haces?"), [L("Ir más lento y preparar antes"), L("Tocar más fuerte"), L("Usar el pedal")], 0),
            ]), questions: 5),
        FoundationLesson(
            id: "c-izquierda", title: L("La mano izquierda"), subtitle: L("Notas graves en clave de fa"),
            symbol: "hand.raised.fill",
            pages: [
                IntroPage(title: L("La izquierda también lee"),
                          text: L("Pon el meñique izquierdo (5) en el do de una octava por debajo del central y cada dedo en una tecla hasta el sol (pulgar). Estas notas se escriben en clave de fa."),
                          visual: .hands(HandClips.fiveLeft)),
                IntroPage(title: L("En la partitura"),
                          text: L("Do grave va en el segundo espacio de la clave de fa, y el sol en la línea de arriba del todo. Lee despacio: la izquierda suele ser la mano que más cuesta al principio."),
                          visual: .staff(.bass, n([-7, -6, -5, -4, -3]), labels: true)),
            ],
            exercise: .melody(.bass, [-7, -6, -5, -4, -3], [
                Tune(title: L("Escalera grave"), steps: [-7, -6, -5, -4, -3, -4, -5, -6, -7]),
                Tune(title: L("Bajo de do y sol"), steps: [-7, -3, -7, -3, -7]),
                Tune(title: L("Oda grave"), steps: [-5, -5, -4, -3, -3, -4, -5, -6, -7]),
            ]), questions: 4),
        FoundationLesson(
            id: "c-manos-juntas", title: L("Manos juntas"), subtitle: L("Cómo empezar a coordinar"),
            symbol: "hands.clap.fill",
            pages: [
                IntroPage(title: L("Las dos claves a la vez"),
                          text: L("En las partituras de piano la mano derecha lee la clave de sol (arriba) y la izquierda la clave de fa (abajo). Lo que está alineado en vertical suena a la vez."),
                          visual: .grandStaff(treble: [2, 3, 4, 2], bass: [-7, -7, -3, -7])),
                IntroPage(title: L("El método que funciona"),
                          text: L("1. Cada mano por separado hasta que salga sola. 2. Juntas, muy lento, aunque sea con metrónomo a 50. 3. Empieza con la izquierda haciendo notas largas y la derecha la melodía. 4. Sube el tempo poco a poco. Si te equivocas siempre en el mismo sitio, practica solo ese compás."),
                          visual: .hands(HandClips.handsTogether)),
            ],
            exercise: .quiz([
                q(L("¿Qué clave lee la mano izquierda?"), [L("Clave de fa"), L("Clave de sol")], 0),
                q(L("Lo que está alineado en vertical…"), [L("Suena a la vez"), L("Se toca después"), L("Es un silencio")], 0),
                q(L("¿Qué haces primero con una pieza nueva?"), [L("Cada mano por separado"), L("Manos juntas rápido"), L("Tocarla de memoria")], 0),
                q(L("Te equivocas siempre en el mismo compás. ¿Qué haces?"), [L("Practicar solo ese compás"), L("Empezar siempre desde el principio"), L("Tocarlo más rápido")], 0),
            ]), questions: 4),

        FoundationLesson(
            id: "c-relajar", title: L("Tocar sin tensión"), subtitle: L("El peso del brazo y la muñeca suelta"),
            symbol: "figure.mind.and.body",
            pages: [
                IntroPage(title: L("El brazo pesa: úsalo"),
                          text: L("La fuerza no sale de apretar los dedos, sino del peso del brazo que cae en la tecla. Prueba: deja caer el brazo suelto sobre una tecla con el dedo 3 firme. Suena lleno y no cansa."),
                          visual: .sound(SoundClip(notes: [60, 64, 67, 72], velocity: 100, length: 1.2, gap: 1.0), low: 60)),
                IntroPage(title: L("Señales de tensión"),
                          text: L("Hombros subidos, muñeca rígida o bloqueada hacia abajo, pulgar apretado contra la mano, contener la respiración. Si lo notas: para, sacude las manos, respira y vuelve más lento."),
                          visual: .none),
                IntroPage(title: L("El truco de la muñeca"),
                          text: L("Después de cada frase, deja que la muñeca suba un poco, como si respirara. Así la tensión no se acumula. Y nunca toques con dolor: si duele, se para."),
                          visual: .hands(HandClips.fiveRight)),
            ],
            exercise: .quiz([
                q(L("¿De dónde sale el sonido lleno?"), [L("Del peso del brazo"), L("De apretar fuerte los dedos"), L("De levantar mucho la mano")], 0),
                q(L("¿Cuál es una señal de tensión?"), [L("Hombros subidos"), L("Muñeca a la altura de las teclas"), L("Respirar con calma")], 0),
                q(L("Notas tensión. ¿Qué haces?"), [L("Paro, suelto y voy más lento"), L("Toco más rápido"), L("Aprieto más")], 0),
                q(L("Si te duele al tocar…"), [L("Paro y descanso"), L("Sigo hasta que se pase"), L("Toco más fuerte")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "c-estudiar", title: L("Cómo estudiar una pieza nueva"), subtitle: L("El método que usan los profesores"),
            symbol: "list.number",
            pages: [
                IntroPage(title: L("1. Escucha y mira"),
                          text: L("Antes de tocar: escúchala, mira la armadura, el compás y dónde se repite algo. Marca con lápiz las partes que parecen difíciles."),
                          visual: .none),
                IntroPage(title: L("2. Trozos pequeños, manos separadas"),
                          text: L("Divide en trozos de 2-4 compases. Cada mano sola, lento, con la digitación decidida desde el primer día. Empieza por el trozo más difícil, no siempre por el principio."),
                          visual: .none),
                IntroPage(title: L("3. Juntas, lento, y une los trozos"),
                          text: L("Manos juntas al 50-60 % del tempo. Une cada trozo con la primera nota del siguiente (los «puentes»). Sube el metrónomo 4 BPM solo cuando salga tres veces seguidas bien."),
                          visual: .none),
                IntroPage(title: L("4. Repasa al día siguiente"),
                          text: L("Lo que aprendes hoy se fija mientras duermes. Empieza cada día repasando lo de ayer antes de añadir algo nuevo. Mejor 15 minutos cada día que dos horas el domingo."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Por dónde empiezas a estudiar una pieza nueva?"), [L("Escuchándola y mirando la partitura"), L("Tocándola entera rápido"), L("Por el final")], 0),
                q(L("¿Qué tamaño de trozo es mejor?"), [L("2-4 compases"), L("Una página entera"), L("La pieza completa")], 0),
                q(L("¿Cuándo subes el metrónomo?"), [L("Cuando sale 3 veces seguidas bien"), L("Cada vez que te equivocas"), L("Nunca")], 0),
                q(L("¿Qué son los «puentes»?"), [L("Unir un trozo con la primera nota del siguiente"), L("Saltarse compases"), L("Tocar con pedal")], 0),
                q(L("¿Qué es mejor?"), [L("15 minutos cada día"), L("2 horas una vez a la semana")], 0),
            ]), questions: 5),
    ]

    // MARK: Más ritmo

    static let rhythmLessons: [FoundationLesson] = [
        FoundationLesson(
            id: "c-puntillo", title: L("El puntillo"), subtitle: L("Una nota y media"),
            symbol: "circle.fill",
            pages: [
                IntroPage(title: L("El punto alarga"),
                          text: L("Un punto a la derecha de la nota le suma la mitad de lo que dura. Una blanca con puntillo dura 2 + 1 = 3 tiempos. Una negra con puntillo, 1 + ½ = 1 tiempo y medio."),
                          visual: .symbols([MusicSymbol(glyph: Glyph.dottedHalf, name: L("Blanca con puntillo"), meaning: L("3 tiempos")),
                                            MusicSymbol(glyph: Glyph.dottedQuarter, name: L("Negra con puntillo"), meaning: L("1 tiempo y medio"))])),
                IntroPage(title: L("Negra con puntillo y corchea"),
                          text: L("La pareja más típica: negra con puntillo + corchea, que juntas suman 2 tiempos. Suena «largo-corto», como en el principio de «Cumpleaños feliz»."),
                          visual: .sound(rhythm([1.5, 0.5, 1, 1, 1.5, 0.5, 2]), low: 60)),
            ],
            exercise: .tapRhythm([[3, 1], [1.5, 0.5, 1, 1], [1, 1, 1.5, 0.5], [1.5, 0.5, 1.5, 0.5]]), questions: 4),
        FoundationLesson(
            id: "c-ligadura", title: L("Ligadura y ligado"), subtitle: L("Dos curvas que se parecen"),
            symbol: "point.topleft.down.to.point.bottomright.curvepath",
            pages: [
                IntroPage(title: L("Ligadura de prolongación"),
                          text: L("Una curva que une dos notas IGUALES suma sus duraciones: tocas la primera y la mantienes sin volver a tocar la segunda. Sirve para alargar una nota más allá de la barra de compás."),
                          visual: .sound(SoundClip(notes: [67], length: 2.3), low: 60)),
                IntroPage(title: L("Ligadura de expresión"),
                          text: L("Una curva sobre notas DISTINTAS significa tocarlas ligadas (legato), sin cortar el sonido entre ellas. Mismo dibujo, otro significado: fíjate si las notas son iguales o no."),
                          visual: .sound(SoundClip(notes: [64, 65, 67, 65, 64], length: 0.6, gap: 0.5), low: 60)),
            ],
            exercise: .quiz([
                q(L("Curva entre dos notas iguales: ¿qué haces?"), [L("Tocar una vez y mantener"), L("Tocar las dos"), L("Tocarlas picadas")], 0),
                q(L("Curva sobre notas distintas: ¿qué haces?"), [L("Tocarlas ligadas"), L("Tocar solo la primera"), L("Hacer silencio")], 0),
                q(L("Negra ligada a negra dura…"), [L("1 tiempo"), L("2 tiempos"), L("3 tiempos")], 1),
                q(L("Blanca ligada a negra dura…"), [L("2 tiempos"), L("3 tiempos"), L("4 tiempos")], 1),
            ]), questions: 4),
        FoundationLesson(
            id: "c-compases", title: "2/4, 3/4 y 6/8", subtitle: L("Marcha, vals y balanceo"),
            symbol: "number.square",
            pages: [
                IntroPage(title: L("Contar de otra forma"),
                          text: L("El número de arriba del compás dice cuántos tiempos hay; el de abajo, qué figura es el tiempo (4 = negra, 8 = corchea). 2/4 son dos negras: suena a marcha. 3/4 son tres negras: el vals."),
                          visual: .sound(SoundClip(notes: [48, 64, 64, 43, 62, 62, 48, 64, 64], length: 0.4, gap: 0.5), low: 36)),
                IntroPage(title: L("El 6/8"),
                          text: L("6/8 son seis corcheas agrupadas de tres en tres: se siente en dos grandes golpes, como un balanceo (UN-dos-tres DOS-dos-tres). Muchas canciones de cuna y barcarolas van en 6/8."),
                          visual: .sound(SoundClip(notes: [60, 64, 67, 72, 67, 64, 60, 64, 67, 72, 67, 64], velocity: 80, length: 0.25, gap: 0.22), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Cuántas negras caben en un compás de 3/4?"), ["2", "3", "4"], 1),
                q(L("El vals va en…"), ["2/4", "3/4", "6/8"], 1),
                q(L("¿Qué significa el 8 de abajo en 6/8?"), [L("La corchea es la unidad"), L("Hay 8 tiempos"), L("Se toca rápido")], 0),
                q(L("Escucha: ¿de 2 o de 3?"), [L("De 2 (marcha)"), L("De 3 (vals)")], 1,
                  sound: SoundClip(notes: [48, 64, 64, 43, 62, 62, 48, 64, 64], length: 0.4, gap: 0.5)),
                q(L("Escucha: ¿de 2 o de 3?"), [L("De 2 (marcha)"), L("De 3 (vals)")], 0,
                  sound: SoundClip(notes: [48, 64, 43, 62, 48, 64, 43, 62], length: 0.35, gap: 0.5)),
            ]), questions: 5),
        FoundationLesson(
            id: "c-anacrusa", title: L("Anacrusa y síncopa"), subtitle: L("Empezar antes y acentos a contratiempo"),
            symbol: "arrow.right.to.line",
            pages: [
                IntroPage(title: L("La anacrusa"),
                          text: L("Algunas melodías empiezan antes del primer tiempo fuerte, con un compás incompleto. Eso es la anacrusa. «Cumpleaños feliz» empieza así: «cum-ple» va antes del primer tiempo fuerte («A-ños»)."),
                          visual: .sound(SoundClip(notes: [67, 67, 69, 67, 72, 71], length: 0.4, durations: [0.45, 0.15, 0.6, 0.6, 0.6, 1.2]), low: 60)),
                IntroPage(title: L("La síncopa"),
                          text: L("La síncopa pone el acento donde no lo esperas: una nota empieza a contratiempo y se alarga por encima del tiempo fuerte. Da ese «empujón» típico del pop, el jazz y el ragtime."),
                          visual: .sound(rhythm([0.5, 1, 0.5, 1, 1]), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Qué es la anacrusa?"), [L("Notas antes del primer tiempo fuerte"), L("Un silencio largo"), L("El final de la pieza")], 0),
                q(L("La síncopa…"), [L("Acentúa a contratiempo"), L("Toca todo más lento"), L("Es un tipo de acorde")], 0),
                q(L("Escucha: ¿hay síncopa?"), [L("Sí"), L("No")], 0, sound: rhythm([0.5, 1, 0.5, 1, 0.5, 0.5])),
                q(L("Escucha: ¿hay síncopa?"), [L("Sí"), L("No")], 1, sound: rhythm([1, 1, 1, 1, 2])),
            ]), questions: 4),
        FoundationLesson(
            id: "c-tresillo", title: L("El tresillo"), subtitle: L("Tres en el sitio de dos"),
            symbol: "3.circle.fill",
            pages: [
                IntroPage(title: L("Tres en un tiempo"),
                          text: L("Dos corcheas llenan un tiempo. Un tresillo mete tres corcheas en ese mismo tiempo, iguales entre ellas. Se escribe con un 3 encima. Dilo en voz alta: «tri-po-la, tri-po-la»."),
                          visual: .sound(SoundClip(notes: [67, 67, 67, 67, 67, 67], length: 0.15, gap: 0.2), low: 60)),
                IntroPage(title: L("Corcheas y tresillos"),
                          text: L("Escucha la diferencia: primero dos corcheas por tiempo, luego tres. El tresillo suena más «redondo», como un galope."),
                          visual: .sound(SoundClip(notes: [60, 60, 60, 60, 64, 64, 64, 64, 64, 64], length: 0.15,
                                                   durations: [0.3, 0.3, 0.3, 0.3, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2]), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Cuántas notas tiene un tresillo de corcheas?"), ["2", "3", "4"], 1),
                q(L("Un tresillo de corcheas dura…"), [L("1 tiempo"), L("3 tiempos"), L("Medio tiempo")], 0),
                q(L("Escucha: ¿corcheas o tresillos?"), [L("Corcheas (2 por tiempo)"), L("Tresillos (3 por tiempo)")], 1,
                  sound: SoundClip(notes: [67, 67, 67, 67, 67, 67, 67, 67, 67], length: 0.15, gap: 0.2)),
                q(L("Escucha: ¿corcheas o tresillos?"), [L("Corcheas (2 por tiempo)"), L("Tresillos (3 por tiempo)")], 0,
                  sound: SoundClip(notes: [67, 67, 67, 67, 67, 67], length: 0.15, gap: 0.3)),
            ]), questions: 4),
    ]

    // MARK: Leer la partitura

    static let symbols: [FoundationLesson] = [
        FoundationLesson(
            id: "c-repeticiones", title: L("Repeticiones"), subtitle: L("Barras de repetición y casillas"),
            symbol: "repeat",
            pages: [
                IntroPage(title: L("Las barras de repetición"),
                          text: L("Dos puntos junto a una doble barra significan «repite». Vuelves a la barra con los puntos mirando hacia la derecha o, si no hay, al principio."),
                          visual: .symbols([MusicSymbol(glyph: Glyph.repeatStart, name: L("Inicio de repetición"), meaning: L("Aquí vuelves")),
                                            MusicSymbol(glyph: Glyph.repeatEnd, name: L("Fin de repetición"), meaning: L("Vuelve atrás una vez"))])),
                IntroPage(title: L("Casillas 1ª y 2ª"),
                          text: L("A veces el final cambia la segunda vez. La 1ª casilla se toca la primera vez; al repetir te la saltas y vas directo a la 2ª. Ejemplo: A-B-[1: C] repite → A-B-[2: D]."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Qué significa este signo?"), [L("Vuelve atrás y repite"), L("Final de la pieza"), L("Silencio")], 0, glyph: Glyph.repeatEnd),
                q(L("Sin barra de inicio, ¿a dónde vuelves?"), [L("Al principio"), L("Al compás anterior"), L("A ninguna parte")], 0),
                q(L("Partes A, B, casilla 1 (C), casilla 2 (D). ¿Orden?"), ["A B C A B D", "A B C D", "A B D A B C"], 0),
                q(L("¿Cuántas veces se toca normalmente lo repetido?"), [L("Una"), L("Dos"), L("Tres")], 1),
            ]), questions: 4),
        FoundationLesson(
            id: "c-dacapo", title: L("D.C., D.S. y Coda"), subtitle: L("Los mapas de la partitura"),
            symbol: "map.fill",
            pages: [
                IntroPage(title: L("Da Capo y Dal Segno"),
                          text: L("D.C. (da capo) = vuelve al principio. D.S. (dal segno) = vuelve al signo. «Al fine» significa que después terminas donde pone Fine."),
                          visual: .symbols([MusicSymbol(glyph: Glyph.segno, name: L("Segno"), meaning: L("D.S. te manda aquí"))])),
                IntroPage(title: L("La Coda"),
                          text: L("La coda es un final aparte. «D.C. al Coda»: vuelves al principio y, al llegar al primer signo de coda, saltas al final donde está el otro signo de coda."),
                          visual: .symbols([MusicSymbol(glyph: Glyph.coda, name: L("Coda"), meaning: L("Salta al final que tiene este signo"))])),
            ],
            exercise: .quiz([
                q(L("¿Qué significa D.C.?"), [L("Vuelve al principio"), L("Vuelve al signo"), L("Más despacio")], 0),
                q(L("¿Qué es este signo?"), [L("Segno"), L("Coda"), L("Calderón")], 0, glyph: Glyph.segno),
                q(L("¿Qué es este signo?"), [L("Segno"), L("Coda"), L("Pedal")], 1, glyph: Glyph.coda),
                q(L("«D.C. al Fine»: ¿dónde acabas?"), [L("Donde pone Fine"), L("En la última nota"), L("En la coda")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "c-articulaciones", title: L("Calderón, acentos y 8va"), subtitle: L("Los signos pequeños"),
            symbol: "textformat.abc",
            pages: [
                IntroPage(title: L("Encima de las notas"),
                          text: L("Estos signos cambian cómo suena cada nota."),
                          visual: .symbols([
                            MusicSymbol(glyph: Glyph.fermata, name: L("Calderón"), meaning: L("Para y alarga la nota lo que quieras")),
                            MusicSymbol(glyph: Glyph.accent, name: L("Acento"), meaning: L("Esa nota, más fuerte")),
                            MusicSymbol(glyph: Glyph.staccato, name: L("Staccato"), meaning: L("Corta y suelta")),
                            MusicSymbol(glyph: Glyph.tenuto, name: L("Tenuto"), meaning: L("Mantenla todo su valor")),
                          ])),
                IntroPage(title: "8va",
                          text: L("8va encima de unas notas significa tocarlas una octava más aguda de lo escrito, hasta que acabe la línea de puntos. Se usa para no llenar la partitura de líneas adicionales."),
                          visual: .symbols([MusicSymbol(glyph: Glyph.ottava, name: L("Octava alta"), meaning: L("Una octava más aguda"))])),
            ],
            exercise: .quiz([
                q(L("¿Qué es este signo?"), [L("Calderón"), L("Acento"), L("Coda")], 0, glyph: Glyph.fermata),
                q(L("¿Qué es este signo?"), [L("Staccato"), L("Acento"), L("Tenuto")], 1, glyph: Glyph.accent),
                q(L("Un punto encima de la nota es…"), [L("Staccato"), L("Puntillo"), L("Calderón")], 0, glyph: Glyph.staccato),
                q(L("¿Qué significa 8va?"), [L("Una octava más aguda"), L("Ocho compases"), L("Repetir 8 veces")], 0, glyph: Glyph.ottava),
                q(L("Ante un calderón…"), [L("Alargas la nota"), L("Tocas más rápido"), L("Saltas al final")], 0),
            ]), questions: 5),
        FoundationLesson(
            id: "c-lineas", title: L("Líneas adicionales"), subtitle: L("Notas fuera del pentagrama"),
            symbol: "line.3.horizontal",
            pages: [
                IntroPage(title: L("Más allá de las cinco líneas"),
                          text: L("Cuando una nota es muy aguda o muy grave se dibujan rayitas cortas para ella: líneas adicionales. Ya conoces una: el do central, con una rayita debajo de la clave de sol."),
                          visual: .staff(.treble, n([-2, -1, 0]), labels: true)),
                IntroPage(title: L("Por arriba"),
                          text: L("Por encima de la quinta línea siguen sol, la (primera línea adicional), si y do agudo (segunda línea adicional). Cuenta como en la escalera: línea, espacio, línea…"),
                          visual: .staff(.treble, n([11, 12, 13, 14]), labels: true)),
            ],
            exercise: .readNote(.treble, [-2, -1, 0, 11, 12, 13, 14]), questions: 8),
        FoundationLesson(
            id: "c-gran-pentagrama", title: L("El pentagrama del piano"), subtitle: L("Las dos claves y el do central"),
            symbol: "rectangle.split.1x2",
            pages: [
                IntroPage(title: L("Dos pentagramas unidos"),
                          text: L("La música de piano usa dos pentagramas unidos por una llave: arriba clave de sol, abajo clave de fa. El do central está justo en medio: una rayita por debajo del de arriba o por encima del de abajo."),
                          visual: .grandStaff(treble: [0, 2, 4], bass: [0, -3, -7])),
                IntroPage(title: L("No siempre derecha arriba"),
                          text: L("Normalmente la derecha lee arriba y la izquierda abajo, pero no es una regla fija: a veces la izquierda cruza o las dos manos leen la misma clave. Si pone m.d. es mano derecha; m.i., mano izquierda."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Dónde está el do central?"), [L("Entre los dos pentagramas"), L("En la quinta línea"), L("Abajo del todo")], 0),
                q(L("Arriba normalmente va…"), [L("Clave de sol"), L("Clave de fa")], 0),
                q(L("¿Qué significa «m.i.»?"), [L("Mano izquierda"), L("Muy intenso"), L("Medio tiempo")], 0),
                q(L("Notas en clave de fa suenan…"), [L("Más graves"), L("Más agudas")], 0),
            ]), questions: 4),
    ]

    // MARK: Acordes y acompañamiento

    static let chordLessons: [FoundationLesson] = [
        FoundationLesson(
            id: "c-acordes-do", title: L("Tus tres primeros acordes"), subtitle: L("Do, fa y sol"),
            symbol: "square.stack.3d.up",
            pages: [
                IntroPage(title: L("Una sí, una no"),
                          text: L("Un acorde de tres notas se forma con una tecla sí, una no, una sí. Desde do: do-mi-sol. Desde fa: fa-la-do. Desde sol: sol-si-re. Con estos tres acordes se tocan cientos de canciones."),
                          visual: .sound(chords([C, F, G, C]), low: 60)),
                IntroPage(title: L("Dedos 1-3-5"),
                          text: L("Toca cada acorde con los dedos 1, 3 y 5. Las tres notas a la vez, con la mano redonda. Ahora construye tú los acordes en el teclado (o en tu piano con el micrófono, nota a nota)."),
                          visual: .hands(HandClips.chordsCFG)),
            ],
            exercise: .buildChord([
                ChordTarget(name: L("Do"), midis: C), ChordTarget(name: L("Fa"), midis: F), ChordTarget(name: L("Sol"), midis: G),
                ChordTarget(name: L("Do"), midis: C), ChordTarget(name: L("Sol"), midis: G), ChordTarget(name: L("Fa"), midis: F),
            ]), questions: 6),
        FoundationLesson(
            id: "c-cifrado", title: L("El cifrado americano"), subtitle: "C, Am, G7…",
            symbol: "textformat",
            pages: [
                IntroPage(title: L("Letras en vez de nombres"),
                          text: L("En las canciones de pop los acordes se escriben con letras: A = la, B = si, C = do, D = re, E = mi, F = fa, G = sol. Una letra sola es acorde mayor: C = do mayor."),
                          visual: .none),
                IntroPage(title: L("La «m» y el «7»"),
                          text: L("Una «m» detrás es menor: Am = la menor (la-do-mi). Un 7 añade una cuarta nota: G7 = sol-si-re-fa. Así verás los acordes encima de la letra de las canciones."),
                          visual: .sound(chords([Am, Dm, Em]), low: 48)),
            ],
            exercise: .buildChord([
                ChordTarget(name: "C", midis: C), ChordTarget(name: L("Am"), midis: Am), ChordTarget(name: "F", midis: F),
                ChordTarget(name: L("Dm"), midis: Dm), ChordTarget(name: "G", midis: G), ChordTarget(name: L("Em"), midis: Em),
            ]), questions: 6),
        FoundationLesson(
            id: "c-inversiones", title: L("Inversiones"), subtitle: L("Cambiar de acorde sin saltar"),
            symbol: "arrow.up.arrow.down",
            pages: [
                IntroPage(title: L("Las mismas notas, otro orden"),
                          text: L("Do-mi-sol, mi-sol-do y sol-do-mi son el mismo acorde de do: solo cambia qué nota va abajo. Son sus inversiones."),
                          visual: .sound(chords([C, [64, 67, 72], [67, 72, 76]]), low: 60)),
                IntroPage(title: L("Para qué sirven"),
                          text: L("Si tocas do (do-mi-sol) y luego fa como do-fa-la, la mano casi no se mueve: solo dos dedos. Los pianistas eligen la inversión más cercana para que los cambios suenen suaves."),
                          visual: .sound(chords([C, [60, 65, 69], [59, 62, 67], C]), low: 48)),
            ],
            exercise: .quiz([
                q(L("Mi-sol-do es un acorde de…"), [L("Do"), L("Mi"), L("Sol")], 0, keys: [64, 67, 72]),
                q(L("Do-fa-la es un acorde de…"), [L("Do"), L("Fa"), L("La")], 1, keys: [60, 65, 69]),
                q(L("¿Para qué sirven las inversiones?"), [L("Para mover menos la mano"), L("Para tocar más fuerte"), L("Para cambiar de tonalidad")], 0),
                q(L("Si-re-sol es un acorde de…"), [L("Si"), L("Re"), L("Sol")], 2, keys: [59, 62, 67]),
            ]), questions: 4),
        FoundationLesson(
            id: "c-pop", title: L("La progresión de las mil canciones"), subtitle: "C – G – Am – F",
            symbol: "music.mic",
            pages: [
                IntroPage(title: L("Cuatro acordes"),
                          text: L("Do, sol, la menor y fa, uno tras otro y en bucle. Esta progresión está en cientos de canciones de pop. Cuando la domines, podrás acompañar muchas melodías solo cambiando el ritmo."),
                          visual: .sound(chords([C, [59, 62, 67], [57, 60, 64], [57, 60, 65], C, [59, 62, 67], [57, 60, 64], [57, 60, 65]], each: 0.9), low: 48)),
                IntroPage(title: L("Con el bajo"),
                          text: L("La izquierda toca solo la nota que da nombre al acorde (do, sol, la, fa), grave. La derecha, el acorde en la inversión más cercana. Ya suena a canción."),
                          visual: .sound(chords([[48, 60, 64, 67], [43, 59, 62, 67], [45, 57, 60, 64], [41, 57, 60, 65]], each: 1.1), low: 36)),
            ],
            exercise: .buildChord([
                ChordTarget(name: "C", midis: C), ChordTarget(name: "G", midis: [59, 62, 67]),
                ChordTarget(name: L("Am"), midis: [57, 60, 64]), ChordTarget(name: "F", midis: [57, 60, 65]),
            ]), questions: 4),
        FoundationLesson(
            id: "c-acompanar", title: L("Acompañar con la izquierda"), subtitle: L("Bajo-acorde y bajo Alberti"),
            symbol: "waveform",
            pages: [
                IntroPage(title: L("Bajo y acorde"),
                          text: L("El patrón más fácil: la izquierda toca la nota grave en el tiempo 1 y el resto del acorde en los otros tiempos. En 3/4 sale un vals: «bum-chas-chas»."),
                          visual: .sound(SoundClip(notes: [48, 52, 55, 52, 55, 48, 52, 55, 52, 55], length: 0.35, gap: 0.42, chordSize: 1), low: 36)),
                IntroPage(title: L("Bajo Alberti"),
                          text: L("Las notas del acorde en el orden grave-agudo-medio-agudo, seguidas y suaves. Mozart lo usa muchísimo: lo oirás en la Sonata facile (K. 545) de la biblioteca."),
                          visual: .hands(HandClips.alberti)),
            ],
            exercise: .quiz([
                q(L("Escucha: ¿qué patrón es?"), [L("Bajo Alberti"), L("Bajo y acorde (vals)")], 0,
                  sound: SoundClip(notes: [48, 55, 52, 55, 48, 55, 52, 55], velocity: 75, length: 0.2, gap: 0.2)),
                q(L("Escucha: ¿qué patrón es?"), [L("Bajo Alberti"), L("Bajo y acorde (vals)")], 1,
                  sound: SoundClip(notes: [48, 52, 55, 52, 55, 48, 52, 55, 52, 55], length: 0.35, gap: 0.42)),
                q(L("El bajo Alberti va en orden…"), [L("Grave-agudo-medio-agudo"), L("Agudo-grave-agudo-grave"), L("Todas a la vez")], 0),
                q(L("¿Qué mano suele acompañar?"), [L("La izquierda"), L("La derecha")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "c-septima", title: L("Acordes de séptima"), subtitle: L("G7 y la tensión que pide resolver"),
            symbol: "7.square.fill",
            pages: [
                IntroPage(title: L("Una nota más"),
                          text: L("Añade una tecla sí-una no más al acorde: sol-si-re + fa = G7. Suena con tensión, como una pregunta que pide respuesta."),
                          visual: .chord(.treble, [-3, -1, 1, 3], arpeggio: false)),
                IntroPage(title: L("La respuesta: do"),
                          text: L("Después de G7 el oído quiere ir a do. Ese movimiento (G7 → C) es el final más típico de la música: lo oirás al acabar muchísimas piezas."),
                          visual: .sound(chords([G7, [55, 60, 64, 64]], each: 1.3), low: 48)),
            ],
            exercise: .buildChord([
                ChordTarget(name: "G7", midis: G7), ChordTarget(name: "C", midis: C),
                ChordTarget(name: "G7", midis: G7), ChordTarget(name: "C", midis: C),
            ]), questions: 4),

        FoundationLesson(
            id: "c-menores", title: L("Acordes menores"), subtitle: L("La menor, re menor y mi menor"),
            symbol: "moon.stars.fill",
            pages: [
                IntroPage(title: L("Los menores de las teclas blancas"),
                          text: L("Con la regla «una sí, una no» desde re, mi y la salen acordes menores: re-fa-la (Dm), mi-sol-si (Em) y la-do-mi (Am). Suenan más tristes que do, fa y sol."),
                          visual: .sound(chords([Dm, Em, Am]), low: 60)),
                IntroPage(title: L("Los seis acordes de do mayor"),
                          text: L("Con do, re menor, mi menor, fa, sol y la menor puedes acompañar casi cualquier canción en do. El séptimo (si-re-fa) es disminuido: suena tenso y se usa poco al empezar."),
                          visual: .sound(chords([C, Dm, Em, F, G, Am]), low: 60)),
            ],
            exercise: .buildChord([
                ChordTarget(name: L("Am"), midis: Am), ChordTarget(name: L("Dm"), midis: Dm), ChordTarget(name: L("Em"), midis: Em),
                ChordTarget(name: L("Am"), midis: Am), ChordTarget(name: L("Em"), midis: Em), ChordTarget(name: L("Dm"), midis: Dm),
            ]), questions: 6),
        FoundationLesson(
            id: "c-cadencias", title: L("Cadencias"), subtitle: L("Cómo termina una frase"),
            symbol: "period",
            pages: [
                IntroPage(title: L("El punto final"),
                          text: L("Una cadencia es el final de una frase, como un punto. La más fuerte es sol → do (V → I): suena a «se acabó». Muchísimas piezas terminan así."),
                          visual: .sound(chords([G, C], each: 1.2), low: 60)),
                IntroPage(title: L("La coma y la pregunta"),
                          text: L("Si la frase acaba en sol (do → sol), suena a coma o a pregunta: pide continuar. Fa → do suena a «amén», más suave. Escúchalas y fíjate en dónde terminan las frases de tus piezas."),
                          visual: .sound(chords([C, G, F, C], each: 1.1), low: 60)),
            ],
            exercise: .quiz([
                q(L("Escucha: ¿suena a final o a pregunta?"), [L("Final"), L("Pregunta")], 0, sound: chords([F, G, C], each: 1.0)),
                q(L("Escucha: ¿suena a final o a pregunta?"), [L("Final"), L("Pregunta")], 1, sound: chords([C, F, G], each: 1.0)),
                q(L("La cadencia más típica para terminar es…"), [L("Sol → do"), L("Do → sol"), L("Do → re")], 0),
                q(L("Fa → do suena a…"), [L("Amén, final suave"), L("Pregunta"), L("Error")], 0),
            ]), questions: 4),
    ]

    // MARK: Escalas y armaduras

    static let scales: [FoundationLesson] = [
        FoundationLesson(
            id: "c-sol-mayor", title: L("Sol mayor"), subtitle: L("La escala con fa sostenido"),
            symbol: "number",
            pages: [
                IntroPage(title: L("El patrón desde sol"),
                          text: L("Si haces el patrón de la escala mayor (T T S T T T S) desde sol, el séptimo paso no cae en fa sino en fa sostenido, la tecla negra. Escucha cómo suena «bien» con el fa♯."),
                          visual: .sound(SoundClip(notes: [55, 57, 59, 60, 62, 64, 66, 67], length: 0.4, gap: 0.35), low: 48)),
                IntroPage(title: L("Y si tocas fa normal…"),
                          text: L("Con el fa blanco la escala suena rara al final, ¿verdad? Por eso las piezas en sol mayor llevan un ♯ en la línea del fa al principio de cada pentagrama."),
                          visual: .sound(SoundClip(notes: [55, 57, 59, 60, 62, 64, 65, 67], length: 0.4, gap: 0.35), low: 48)),
            ],
            exercise: .quiz([
                q(L("¿Qué alteración tiene sol mayor?"), [L("Fa♯"), L("Si♭"), L("Ninguna")], 0),
                q(L("Escucha: ¿está bien la escala de sol mayor?"), [L("Sí"), L("No, el fa suena mal")], 1,
                  sound: SoundClip(notes: [55, 57, 59, 60, 62, 64, 65, 67], length: 0.35, gap: 0.3)),
                q(L("Escucha: ¿está bien la escala de sol mayor?"), [L("Sí"), L("No, el fa suena mal")], 0,
                  sound: SoundClip(notes: [55, 57, 59, 60, 62, 64, 66, 67], length: 0.35, gap: 0.3)),
                q(L("¿Qué tecla es fa♯?"), [L("La negra a la derecha del fa"), L("La negra a la izquierda del fa"), L("El sol")], 0, keys: [66]),
            ]), questions: 4),
        FoundationLesson(
            id: "c-fa-mayor", title: L("Fa mayor"), subtitle: L("La escala con si bemol"),
            symbol: "b.circle",
            pages: [
                IntroPage(title: L("El patrón desde fa"),
                          text: L("Desde fa, el cuarto paso tiene que estar a un semitono del tercero (la). Por eso no es si sino si bemol. Fa mayor lleva un ♭."),
                          visual: .sound(SoundClip(notes: [53, 55, 57, 58, 60, 62, 64, 65], length: 0.4, gap: 0.35), low: 48)),
                IntroPage(title: L("Dedos en fa mayor"),
                          text: L("Con la mano derecha: 1-2-3-4 (fa-sol-la-si♭), pasas el pulgar al do y sigues 1-2-3-4 hasta el fa. El 4 cae en la tecla negra."),
                          visual: .fingers(low: 48, keys: [53, 55, 57, 58, 60, 62, 64, 65], fingers: [1, 2, 3, 4, 1, 2, 3, 4])),
            ],
            exercise: .quiz([
                q(L("¿Qué alteración tiene fa mayor?"), [L("Si♭"), L("Fa♯"), L("Do♯")], 0),
                q(L("¿Qué tecla es si♭?"), [L("La negra a la izquierda del si"), L("La negra a la derecha del si"), L("El do")], 0, keys: [70]),
                q(L("Escucha: ¿está bien la escala de fa mayor?"), [L("Sí"), L("No, el si suena mal")], 1,
                  sound: SoundClip(notes: [53, 55, 57, 59, 60, 62, 64, 65], length: 0.35, gap: 0.3)),
                q(L("Escucha: ¿está bien la escala de fa mayor?"), [L("Sí"), L("No, el si suena mal")], 0,
                  sound: SoundClip(notes: [53, 55, 57, 58, 60, 62, 64, 65], length: 0.35, gap: 0.3)),
            ]), questions: 4),
        FoundationLesson(
            id: "c-armadura", title: L("La armadura"), subtitle: L("Los sostenidos y bemoles del principio"),
            symbol: "key.fill",
            pages: [
                IntroPage(title: L("Alteraciones para toda la pieza"),
                          text: L("En vez de poner ♯ en cada fa, se pone una vez al principio de cada pentagrama, junto a la clave: es la armadura. Vale para todos los fa de la pieza, en cualquier octava."),
                          visual: .symbols([MusicSymbol(glyph: Glyph.sharp, name: L("1 sostenido (fa♯)"), meaning: L("Sol mayor o mi menor")),
                                            MusicSymbol(glyph: Glyph.flat, name: L("1 bemol (si♭)"), meaning: L("Fa mayor o re menor"))])),
                IntroPage(title: L("Alteraciones accidentales"),
                          text: L("Si aparece un ♯, ♭ o ♮ junto a una nota en medio de la pieza, solo vale hasta el final de ese compás. En el compás siguiente se vuelve a la armadura."),
                          visual: .symbols([MusicSymbol(glyph: Glyph.natural, name: L("Becuadro"), meaning: L("Anula la alteración en ese compás"))])),
            ],
            exercise: .quiz([
                q(L("La armadura vale…"), [L("Para toda la pieza"), L("Solo un compás"), L("Solo una nota")], 0),
                q(L("Una alteración en medio del compás vale…"), [L("Hasta el final del compás"), L("Para toda la pieza"), L("Solo esa octava para siempre")], 0),
                q(L("Armadura con un ♯: ¿qué tonalidad mayor?"), [L("Sol mayor"), L("Fa mayor"), L("Do mayor")], 0, glyph: Glyph.sharp),
                q(L("Armadura con un ♭: ¿qué tonalidad mayor?"), [L("Sol mayor"), L("Fa mayor"), L("Re mayor")], 1, glyph: Glyph.flat),
                q(L("Sin nada en la armadura, la pieza suele estar en…"), [L("Do mayor o la menor"), L("Sol mayor"), L("Fa mayor")], 0),
            ]), questions: 5),
        FoundationLesson(
            id: "c-menor", title: L("La escala menor"), subtitle: L("La menor, la hermana de do mayor"),
            symbol: "moon.fill",
            pages: [
                IntroPage(title: L("Las mismas teclas, otro color"),
                          text: L("Toca solo teclas blancas pero empezando y acabando en la: es la escala de la menor. Suena más triste o misteriosa que do mayor, aunque usa las mismas notas."),
                          visual: .sound(SoundClip(notes: [57, 59, 60, 62, 64, 65, 67, 69], length: 0.4, gap: 0.35), low: 48)),
                IntroPage(title: L("Relativas"),
                          text: L("Do mayor y la menor comparten armadura (ninguna alteración): son relativas. Cada tonalidad mayor tiene su relativa menor tres semitonos por debajo: sol mayor ↔ mi menor, fa mayor ↔ re menor."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("Escucha: ¿escala mayor o menor?"), [L("Mayor"), L("Menor")], 1,
                  sound: SoundClip(notes: [57, 59, 60, 62, 64, 65, 67, 69], length: 0.35, gap: 0.3)),
                q(L("Escucha: ¿escala mayor o menor?"), [L("Mayor"), L("Menor")], 0,
                  sound: SoundClip(notes: [60, 62, 64, 65, 67, 69, 71, 72], length: 0.35, gap: 0.3)),
                q(L("¿Cuál es la relativa menor de do mayor?"), [L("La menor"), L("Do menor"), L("Mi menor")], 0),
                q(L("¿Cuál es la relativa menor de sol mayor?"), [L("Mi menor"), L("Re menor"), L("Sol menor")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "c-quintas", title: L("El círculo de quintas"), subtitle: L("El mapa de todas las tonalidades"),
            symbol: "circle.dashed",
            pages: [
                IntroPage(title: L("De quinta en quinta"),
                          text: L("Empieza en do y sube de quinta en quinta: do, sol, re, la, mi… Cada paso añade un sostenido: sol mayor tiene 1, re mayor 2 (fa♯ y do♯), la mayor 3…"),
                          visual: .sound(SoundClip(notes: [48, 55, 62, 69, 76], length: 0.6, gap: 0.55), low: 48)),
                IntroPage(title: L("Y hacia el otro lado"),
                          text: L("Bajando de quinta en quinta desde do: fa, si♭, mi♭… Cada paso añade un bemol: fa mayor 1, si♭ mayor 2. Las tonalidades vecinas en el círculo comparten casi todas las notas."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Cuántos sostenidos tiene re mayor?"), ["1", "2", "3"], 1),
                q(L("Después de do, sol, re… sigue…"), [L("La"), L("Mi"), L("Fa")], 0),
                q(L("¿Cuántos bemoles tiene si♭ mayor?"), ["1", "2", "3"], 1),
                q(L("Subir una quinta desde do lleva a…"), [L("Sol"), L("Fa"), L("Mi")], 0),
            ]), questions: 4),

        FoundationLesson(
            id: "c-re-mayor", title: L("Re mayor"), subtitle: L("Dos sostenidos: fa♯ y do♯"),
            symbol: "number.circle",
            pages: [
                IntroPage(title: L("El patrón desde re"),
                          text: L("Haz el patrón de la escala mayor (T T S T T T S) desde re y salen dos teclas negras: fa♯ y do♯. Es la tonalidad de la Musette de Bach de la biblioteca."),
                          visual: .hands(HandClip(L("Escala de re mayor · mano derecha"), bpm: 80,
                                                  right: "re4:1:1 mi4:1:2 fa#4:1:3 sol4:1:1 la4:1:2 si4:1:3 do#5:1:4 re5:2:5",
                                                  tips: [ClipTip(beat: 0, text: L("Misma digitación que do: 1-2-3, pasa el pulgar, 1-2-3-4-5.")),
                                                         ClipTip(beat: 2, text: L("El 3 en la tecla negra (fa♯): la mano un poco más adentro."))]))),
            ],
            exercise: .quiz([
                q(L("¿Cuántos sostenidos tiene re mayor?"), ["1", "2", "3"], 1),
                q(L("¿Cuáles son?"), [L("Fa♯ y do♯"), L("Fa♯ y sol♯"), L("Do♯ y re♯")], 0),
                q(L("Escucha: ¿está bien la escala de re mayor?"), [L("Sí"), L("No, falla una nota")], 1,
                  sound: SoundClip(notes: [62, 64, 66, 67, 69, 71, 72, 74], length: 0.35, gap: 0.3)),
                q(L("Escucha: ¿está bien la escala de re mayor?"), [L("Sí"), L("No, falla una nota")], 0,
                  sound: SoundClip(notes: [62, 64, 66, 67, 69, 71, 73, 74], length: 0.35, gap: 0.3)),
            ]), questions: 4),
        FoundationLesson(
            id: "c-menor-armonica", title: L("La menor armónica"), subtitle: L("El sol♯ que da sabor"),
            symbol: "sparkle",
            pages: [
                IntroPage(title: L("Subir la séptima"),
                          text: L("En la menor natural el séptimo paso es sol. Si lo subes a sol♯, la escala se vuelve «armónica»: suena más intensa, casi oriental, y el sol♯ empuja con fuerza hacia el la."),
                          visual: .sound(SoundClip(notes: [57, 59, 60, 62, 64, 65, 68, 69], length: 0.4, gap: 0.35), low: 48)),
                IntroPage(title: L("Por qué se usa"),
                          text: L("Ese sol♯ es la nota del acorde de mi mayor, que lleva a la menor igual que sol lleva a do. Por eso, en piezas en la menor (como Para Elisa), verás sol♯ todo el rato aunque no esté en la armadura."),
                          visual: .sound(SoundClip(notes: [64, 68, 71, 57, 60, 64], together: false, length: 0.8, gap: 0.6, chordSize: 3), low: 48)),
            ],
            exercise: .quiz([
                q(L("¿Qué nota cambia en la menor armónica?"), [L("Sol pasa a sol♯"), L("Fa pasa a fa♯"), L("Do pasa a do♯")], 0),
                q(L("Escucha: ¿natural o armónica?"), [L("Natural"), L("Armónica")], 1,
                  sound: SoundClip(notes: [57, 59, 60, 62, 64, 65, 68, 69], length: 0.35, gap: 0.3)),
                q(L("Escucha: ¿natural o armónica?"), [L("Natural"), L("Armónica")], 0,
                  sound: SoundClip(notes: [57, 59, 60, 62, 64, 65, 67, 69], length: 0.35, gap: 0.3)),
                q(L("¿En qué pieza famosa sale mucho el sol♯?"), [L("Para Elisa"), L("Minueto en sol"), L("Marcha del soldado")], 0),
            ]), questions: 4),
    ]

    // MARK: Oído

    static let ear: [FoundationLesson] = [
        FoundationLesson(
            id: "c-oido-intervalos", title: L("Intervalos de oído"), subtitle: L("Segunda, tercera, quinta y octava"),
            symbol: "ear",
            pages: [
                IntroPage(title: L("Asocia cada intervalo a una canción"),
                          text: L("El truco de los músicos: una segunda suena como el principio de «Cumpleaños feliz» (cum-ple). Una quinta, como el principio de «Estrellita». Una octava, como «Somewhere over the rainbow». Escúchalas."),
                          visual: .sound(SoundClip(notes: [60, 62, 60, 64, 60, 67, 60, 72], length: 0.45, gap: 0.5), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Qué intervalo es?"), [L("Segunda"), L("Tercera"), L("Quinta"), L("Octava")], 2, sound: SoundClip(notes: [60, 67], gap: 0.7)),
                q(L("¿Qué intervalo es?"), [L("Segunda"), L("Tercera"), L("Quinta"), L("Octava")], 0, sound: SoundClip(notes: [62, 64], gap: 0.7)),
                q(L("¿Qué intervalo es?"), [L("Segunda"), L("Tercera"), L("Quinta"), L("Octava")], 3, sound: SoundClip(notes: [57, 69], gap: 0.7)),
                q(L("¿Qué intervalo es?"), [L("Segunda"), L("Tercera"), L("Quinta"), L("Octava")], 1, sound: SoundClip(notes: [60, 64], gap: 0.7)),
                q(L("¿Qué intervalo es?"), [L("Segunda"), L("Tercera"), L("Quinta"), L("Octava")], 2, sound: SoundClip(notes: [62, 69], gap: 0.7)),
                q(L("¿Qué intervalo es?"), [L("Segunda"), L("Tercera"), L("Quinta"), L("Octava")], 1, sound: SoundClip(notes: [65, 69], gap: 0.7)),
            ]), questions: 6),
        FoundationLesson(
            id: "c-oido-ritmo", title: L("Dictado de ritmo"), subtitle: L("Escucha y elige"),
            symbol: "ear.badge.waveform",
            pages: [
                IntroPage(title: L("Escuchar duraciones"),
                          text: L("Escucharás un compás de 4 tiempos y tendrás que elegir cuál es. Cuenta mentalmente 1-2-3-4: las negras caen en cada número, las blancas duran dos, las corcheas van de dos en dos."),
                          visual: .sound(rhythm([1, 1, 2]), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Qué ritmo has oído?"), [L("Negra · negra · blanca"), L("Blanca · negra · negra"), L("Cuatro negras")], 0, sound: rhythm([1, 1, 2])),
                q(L("¿Qué ritmo has oído?"), [L("Negra · negra · blanca"), L("Blanca · negra · negra"), L("Cuatro negras")], 1, sound: rhythm([2, 1, 1])),
                q(L("¿Qué ritmo has oído?"), [L("Dos corcheas · negra · blanca"), L("Cuatro negras"), L("Redonda")], 0, sound: rhythm([0.5, 0.5, 1, 2])),
                q(L("¿Qué ritmo has oído?"), [L("Blanca con puntillo · negra"), L("Dos blancas"), L("Negra · blanca con puntillo")], 0, sound: rhythm([3, 1])),
                q(L("¿Qué ritmo has oído?"), [L("Negra con puntillo · corchea · blanca"), L("Negra · negra · blanca"), L("Dos blancas")], 0, sound: rhythm([1.5, 0.5, 2])),
            ]), questions: 5),
        FoundationLesson(
            id: "c-oido-melodia", title: L("¿Qué melodía es?"), subtitle: L("Sube, baja o salta"),
            symbol: "waveform.path.ecg",
            pages: [
                IntroPage(title: L("Seguir la forma"),
                          text: L("No hace falta saber el nombre de cada nota: fíjate si la melodía sube, baja, repite o salta. Escucharás tres o cuatro notas y elegirás cuáles son."),
                          visual: .sound(SoundClip(notes: [60, 62, 64, 62, 60], length: 0.45, gap: 0.45), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Qué has oído?"), [L("Do-re-mi"), L("Mi-re-do"), L("Do-mi-sol")], 0, sound: SoundClip(notes: [60, 62, 64], gap: 0.5)),
                q(L("¿Qué has oído?"), [L("Do-re-mi"), L("Mi-re-do"), L("Do-do-do")], 1, sound: SoundClip(notes: [64, 62, 60], gap: 0.5)),
                q(L("¿Qué has oído?"), [L("Do-re-mi"), L("Do-mi-sol"), L("Sol-mi-do")], 1, sound: SoundClip(notes: [60, 64, 67], gap: 0.5)),
                q(L("¿Qué has oído?"), [L("Sol-sol-la-sol"), L("Do-re-mi-fa"), L("Mi-mi-fa-sol")], 2, sound: SoundClip(notes: [64, 64, 65, 67], gap: 0.5)),
                q(L("¿Qué has oído?"), [L("Do-sol-do"), L("Do-re-do"), L("Sol-do-sol")], 0, sound: SoundClip(notes: [60, 67, 72], gap: 0.5)),
            ]), questions: 5),

        FoundationLesson(
            id: "c-oido-acordes", title: L("Acordes de oído"), subtitle: L("Mayor, menor o disminuido"),
            symbol: "ear.trianglebadge.exclamationmark",
            pages: [
                IntroPage(title: L("Tres colores"),
                          text: L("Mayor suena luminoso, menor triste y disminuido tenso, como de película de suspense. Escucha los tres sobre do."),
                          visual: .sound(chords([[60, 64, 67], [60, 63, 67], [60, 63, 66]], each: 1.4), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Qué acorde es?"), [L("Mayor"), L("Menor"), L("Disminuido")], 0, sound: SoundClip(notes: [62, 66, 69], together: true, length: 1.4)),
                q(L("¿Qué acorde es?"), [L("Mayor"), L("Menor"), L("Disminuido")], 1, sound: SoundClip(notes: [64, 67, 71], together: true, length: 1.4)),
                q(L("¿Qué acorde es?"), [L("Mayor"), L("Menor"), L("Disminuido")], 2, sound: SoundClip(notes: [59, 62, 65], together: true, length: 1.4)),
                q(L("¿Qué acorde es?"), [L("Mayor"), L("Menor"), L("Disminuido")], 1, sound: SoundClip(notes: [57, 60, 64], together: true, length: 1.4)),
                q(L("¿Qué acorde es?"), [L("Mayor"), L("Menor"), L("Disminuido")], 0, sound: SoundClip(notes: [65, 69, 72], together: true, length: 1.4)),
            ]), questions: 5),
        FoundationLesson(
            id: "c-expresion", title: L("Tocar con expresión"), subtitle: L("Frases que respiran"),
            symbol: "wind",
            pages: [
                IntroPage(title: L("La música habla en frases"),
                          text: L("Igual que al hablar, una frase musical crece hacia su nota más importante y luego se relaja. Toca un poco más fuerte hacia el punto alto y suaviza al final de la frase."),
                          visual: .sound(SoundClip(notes: [60, 62, 64, 65, 67, 65, 64, 62, 60], velocity: 70, length: 0.5, gap: 0.45), low: 60)),
                IntroPage(title: L("Respira entre frases"),
                          text: L("Al final de cada frase deja un instante mínimo, como quien respira antes de seguir hablando. Y canta la melodía: si sabes cantarla con intención, tus dedos la imitarán."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("Una frase suele…"), [L("Crecer hacia su punto alto y relajarse"), L("Ir siempre igual de fuerte"), L("Acelerar todo el rato")], 0),
                q(L("Al final de una frase…"), [L("Suavizas y respiras"), L("Haces un golpe fuerte"), L("Aceleras")], 0),
                q(L("¿Qué ayuda a tocar con expresión?"), [L("Cantar la melodía"), L("Tocar más rápido"), L("No mirar la partitura")], 0),
            ]), questions: 3),
    ]

    // MARK: Improvisar

    static let improvise: [FoundationLesson] = [
        FoundationLesson(
            id: "c-negras", title: L("Improvisar con las teclas negras"), subtitle: L("Imposible que suene mal"),
            symbol: "pianokeys.inverse",
            pages: [
                IntroPage(title: L("La escala pentatónica"),
                          text: L("Las cinco teclas negras forman una escala pentatónica: la de la música china, la del blues y la de muchísimas canciones. Como no tiene semitonos, toques lo que toques, suena bien."),
                          visual: .sound(SoundClip(notes: [61, 63, 66, 68, 70, 73], length: 0.4, gap: 0.35), low: 60)),
                IntroPage(title: L("Pruébalo"),
                          text: L("Toca en tu piano solo negras: pasos cortos, alguna nota larga, repite pequeñas ideas. Termina en el fa♯ y sonará a final. Si quieres acompañarte, la izquierda puede tocar fa♯ y do♯ graves juntos."),
                          visual: .sound(SoundClip(notes: [66, 68, 70, 68, 66, 63, 66, 61, 63, 66], length: 0.35, gap: 0.3), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Cuántas teclas negras hay en cada octava?"), ["5", "7", "12"], 0, keys: [61, 63, 66, 68, 70]),
                q(L("¿Cómo se llama una escala de 5 notas?"), [L("Pentatónica"), L("Cromática"), L("Menor")], 0),
                q(L("¿Por qué la pentatónica suena bien siempre?"), [L("No tiene semitonos que choquen"), L("Es más aguda"), L("Tiene más notas")], 0),
                q(L("¿Qué nota de las negras suena a final?"), [L("Fa♯"), L("La♯"), L("Ninguna")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "c-blues", title: L("Tu primer blues"), subtitle: L("12 compases y la escala de blues"),
            symbol: "guitars.fill",
            pages: [
                IntroPage(title: L("Los 12 compases"),
                          text: L("El blues repite siempre el mismo esquema de 12 compases con tres acordes: 4 de do, 2 de fa, 2 de do, 1 de sol, 1 de fa, 2 de do. Con la izquierda tocando esos acordes ya tienes la base."),
                          visual: .sound(chords([[48, 52, 55], [48, 52, 55], [53, 57, 60], [48, 52, 55], [55, 59, 62], [53, 57, 60], [48, 52, 55]], each: 0.8), low: 48)),
                IntroPage(title: L("La escala de blues"),
                          text: L("Do, mi♭, fa, fa♯, sol, si♭ y do. Con la derecha toca estas notas encima de la base: frases cortas, repítelas y deja huecos. La «nota azul» (fa♯) da el sabor."),
                          visual: .sound(SoundClip(notes: [60, 63, 65, 66, 67, 70, 72], length: 0.4, gap: 0.35), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Cuántos compases tiene el blues clásico?"), ["8", "12", "16"], 1),
                q(L("¿Cuántos acordes usa?"), ["2", "3", "5"], 1),
                q(L("¿Qué nota NO está en la escala de blues de do?"), [L("Mi♭"), L("Fa♯"), L("Re")], 2),
                q(L("Escucha: ¿escala de blues o escala mayor?"), [L("Blues"), L("Mayor")], 0,
                  sound: SoundClip(notes: [60, 63, 65, 66, 67, 70, 72], length: 0.35, gap: 0.3)),
            ]), questions: 4),
    ]

    // MARK: Componer

    static var composeSection: LessonSection {
        LessonSection(id: "componer", title: L("Aprende a componer"), symbol: "pencil.and.scribble",
                      footer: L("Motivos, frases, acordes, forma y emoción. Cada clase acaba con algo para probar en el Estudio de composición."),
                      lessons: compose)
    }

    static let compose: [FoundationLesson] = [
        FoundationLesson(
            id: "comp-motivo", title: L("El motivo"), subtitle: L("Una idea pequeña que se recuerda"),
            symbol: "sparkle",
            pages: [
                IntroPage(title: L("Todo empieza con 3 o 4 notas"),
                          text: L("Un motivo es una idea musical muy corta con un ritmo reconocible. La Quinta de Beethoven empieza con cuatro notas: «ta-ta-ta-taaan». Con eso construyó una sinfonía entera."),
                          visual: .sound(SoundClip(notes: [67, 67, 67, 63], length: 0.25, durations: [0.22, 0.22, 0.22, 1.2]), low: 60)),
                IntroPage(title: L("Repetir y variar"),
                          text: L("El truco de los compositores: repetir el motivo, y luego repetirlo cambiando algo (más agudo, más grave, otro final). Escucha el mismo motivo subiendo un escalón."),
                          visual: .sound(SoundClip(notes: [60, 62, 64, 60, 62, 64, 65, 67, 64, 65, 67], length: 0.3,
                                                   durations: [0.3, 0.3, 0.6, 0.3, 0.3, 0.6, 0.3, 0.3, 0.6, 0.3, 0.3]), low: 60)),
                IntroPage(title: L("Pruébalo"),
                          text: L("En el Estudio (Aprender › Componer), escribe un motivo de 3-4 notas y repítelo dos veces: una igual y otra cambiando la última nota."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Qué es un motivo?"), [L("Una idea corta y reconocible"), L("La pieza entera"), L("Un acorde largo")], 0),
                q(L("¿Qué hacen los compositores con un motivo?"), [L("Lo repiten y lo varían"), L("Lo usan una sola vez"), L("Lo tocan siempre igual")], 0),
                q(L("Escucha: ¿se repite el motivo?"), [L("Sí, con variación"), L("No, son ideas distintas")], 0,
                  sound: SoundClip(notes: [67, 64, 67, 69, 67, 64, 67, 72], length: 0.3, gap: 0.32)),
                q(L("¿Cuántas notas suele tener un motivo?"), [L("De 2 a 6"), L("Más de 30"), L("Solo 1")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "comp-pregunta", title: L("Pregunta y respuesta"), subtitle: L("Cómo se construye una frase"),
            symbol: "bubble.left.and.bubble.right.fill",
            pages: [
                IntroPage(title: L("La pregunta"),
                          text: L("Una melodía suele tener dos mitades. La primera (pregunta) acaba en una nota que deja en suspenso, normalmente sobre el acorde V (sol en do mayor)."),
                          visual: .sound(SoundClip(notes: [60, 64, 67, 65, 64, 62], length: 0.4, durations: [0.4, 0.4, 0.4, 0.4, 0.4, 1.2]), low: 60)),
                IntroPage(title: L("La respuesta"),
                          text: L("La segunda mitad (respuesta) empieza igual o parecido y termina en la tónica (do): cierra la frase. Pregunta + respuesta = una frase completa de 8 compases."),
                          visual: .sound(SoundClip(notes: [60, 64, 67, 65, 64, 62, 60, 64, 67, 65, 62, 60], length: 0.4,
                                                   durations: [0.4, 0.4, 0.4, 0.4, 0.4, 1.2, 0.4, 0.4, 0.4, 0.4, 0.4, 1.2]), low: 60)),
                IntroPage(title: L("Pruébalo"),
                          text: L("En el Estudio pon 8 compases: que el compás 4 tenga el acorde V y el 8 el I. Haz que la melodía del 5 empiece como la del 1."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("Escucha: ¿pregunta o respuesta?"), [L("Pregunta (queda abierta)"), L("Respuesta (cierra)")], 0,
                  sound: SoundClip(notes: [60, 62, 64, 65, 67], length: 0.4, durations: [0.4, 0.4, 0.4, 0.4, 1.2])),
                q(L("Escucha: ¿pregunta o respuesta?"), [L("Pregunta (queda abierta)"), L("Respuesta (cierra)")], 1,
                  sound: SoundClip(notes: [67, 65, 64, 62, 60], length: 0.4, durations: [0.4, 0.4, 0.4, 0.4, 1.2])),
                q(L("¿En qué acaba normalmente la respuesta?"), [L("En la tónica"), L("En el acorde V"), L("En un silencio")], 0),
                q(L("La respuesta suele empezar…"), [L("Igual o parecido a la pregunta"), L("Con algo totalmente distinto")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "comp-melodia-acordes", title: L("Melodía sobre acordes"), subtitle: L("Qué notas encajan en cada compás"),
            symbol: "square.stack.3d.up",
            pages: [
                IntroPage(title: L("Notas del acorde en los tiempos fuertes"),
                          text: L("Si el compás tiene el acorde de do (do-mi-sol), pon una de esas notas en el tiempo 1. Así melodía y acompañamiento encajan siempre."),
                          visual: .sound(SoundClip(notes: [48, 64, 65, 67, 65], length: 0.45, durations: [0, 0.5, 0.5, 0.5, 0.5]), low: 48)),
                IntroPage(title: L("Notas de paso"),
                          text: L("Entre dos notas del acorde puedes pasar por las de en medio (notas de paso): mi-fa-sol sobre do suena bien porque el fa va de paso, en tiempo débil."),
                          visual: .none),
                IntroPage(title: L("Pruébalo"),
                          text: L("En el Estudio, en cada compás empieza con una nota del acorde que está escrito encima. El análisis del profe te dirá si encajan."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("Sobre el acorde de do, ¿qué nota va mejor en el tiempo 1?"), [L("Mi"), L("Fa"), L("Si")], 0),
                q(L("Sobre el acorde de sol (sol-si-re), ¿qué nota encaja en el tiempo 1?"), [L("Re"), L("Do"), L("Fa")], 0),
                q(L("¿Qué es una nota de paso?"), [L("Una nota entre dos del acorde, en tiempo débil"), L("Una nota muy larga"), L("Un acorde")], 0),
                q(L("¿Dónde conviene poner las notas del acorde?"), [L("En los tiempos fuertes"), L("Nunca"), L("Solo al final")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "comp-progresiones", title: L("Progresiones que funcionan"), subtitle: L("Los caminos de acordes más usados"),
            symbol: "point.3.connected.trianglepath.dotted",
            pages: [
                IntroPage(title: L("I – V – vi – IV"),
                          text: L("Do – Sol – La m – Fa. La progresión del pop: luminosa y emotiva a la vez. En el Estudio está en «Progresiones»."),
                          visual: .sound(chords([C, [59, 62, 67], [57, 60, 64], [57, 60, 65]], each: 0.9), low: 48)),
                IntroPage(title: "I – IV – V – I",
                          text: L("Do – Fa – Sol – Do. La clásica: sale de casa, se aleja, crea tensión y vuelve. Perfecta para terminar."),
                          visual: .sound(chords([C, [60, 65, 69], [59, 62, 67], C], each: 0.9), low: 48)),
                IntroPage(title: L("vi – IV – I – V"),
                          text: L("La m – Fa – Do – Sol. La misma familia de acordes empezando por el menor: suena más melancólica."),
                          visual: .sound(chords([[57, 60, 64], [57, 60, 65], C, [59, 62, 67]], each: 0.9), low: 48)),
            ],
            exercise: .quiz([
                q(L("Escucha: ¿suena a final cerrado?"), [L("Sí"), L("No, queda abierta")], 0, sound: chords([C, F, G, C], each: 0.8)),
                q(L("Escucha: ¿empieza alegre o melancólica?"), [L("Alegre"), L("Melancólica")], 1, sound: chords([Am, F, C, G], each: 0.8)),
                q(L("I – V – vi – IV en do mayor es…"), [L("Do – Sol – La m – Fa"), L("Do – Fa – Sol – Do"), L("La m – Fa – Do – Sol")], 0),
                q(L("¿Qué acorde crea más tensión antes de volver a casa?"), [L("El V"), L("El I"), L("El vi")], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "comp-forma", title: L("La forma"), subtitle: L("A, B y vuelta a A"),
            symbol: "rectangle.split.3x1",
            pages: [
                IntroPage(title: L("Contraste y regreso"),
                          text: L("Casi toda la música alterna lo conocido y lo nuevo. Forma ABA: una parte A, una B distinta (otros acordes, otro registro, otro ritmo) y vuelta a A. El oyente disfruta reconociendo el regreso."),
                          visual: .none),
                IntroPage(title: L("Estrofa y estribillo"),
                          text: L("En las canciones: estrofa (cuenta), estribillo (lo que se canta, más agudo y pegadizo), estrofa, estribillo… y un puente distinto antes del último estribillo."),
                          visual: .none),
                IntroPage(title: L("Pruébalo"),
                          text: L("Haz una parte A de 8 compases en el Estudio. Luego crea otra composición como parte B: en menor o con otra progresión. Al tocarlas A-B-A verás el efecto."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Qué es la forma ABA?"), [L("Parte A, parte distinta B y vuelta a A"), L("Tres partes iguales"), L("Solo dos notas")], 0),
                q(L("¿Cómo haces que B contraste?"), [L("Cambiando acordes, ritmo o registro"), L("Tocando lo mismo más rápido"), L("No se puede")], 0),
                q(L("En una canción, ¿qué parte suele ser más pegadiza?"), [L("El estribillo"), L("La estrofa"), L("El final")], 0),
            ]), questions: 3),
        FoundationLesson(
            id: "comp-ritmo", title: L("El ritmo da carácter"), subtitle: L("Mismas notas, otra música"),
            symbol: "metronome",
            pages: [
                IntroPage(title: L("Marcha"),
                          text: L("Las mismas notas con ritmo de puntillo (largo-corto) suenan a marcha."),
                          visual: .sound(SoundClip(notes: [60, 64, 67, 64, 60], length: 0.3, durations: [0.45, 0.15, 0.45, 0.15, 0.8]), low: 60)),
                IntroPage(title: L("Vals"),
                          text: L("En 3, con la primera nota larga, suenan a vals."),
                          visual: .sound(SoundClip(notes: [60, 64, 67, 64, 60], length: 0.4, durations: [0.8, 0.4, 0.8, 0.4, 1.2]), low: 60)),
                IntroPage(title: L("Balada"),
                          text: L("Lentas y largas, suenan a balada. Antes de escribir notas, decide el carácter y elige el ritmo."),
                          visual: .sound(SoundClip(notes: [60, 64, 67, 64, 60], length: 1.0, gap: 1.0), low: 60)),
            ],
            exercise: .quiz([
                q(L("Escucha: ¿qué carácter tiene?"), [L("Marcha"), L("Balada")], 0,
                  sound: SoundClip(notes: [67, 67, 69, 67, 72], length: 0.25, durations: [0.4, 0.13, 0.4, 0.13, 0.8])),
                q(L("Escucha: ¿qué carácter tiene?"), [L("Marcha"), L("Balada")], 1,
                  sound: SoundClip(notes: [67, 69, 67, 64], length: 1.0, gap: 1.0)),
                q(L("¿Qué conviene decidir antes de escribir notas?"), [L("El carácter y el ritmo"), L("El título"), L("Nada")], 0),
            ]), questions: 3),
        FoundationLesson(
            id: "comp-acompanar", title: L("Elige el acompañamiento"), subtitle: L("La mano izquierda pinta el fondo"),
            symbol: "hands.sparkles.fill",
            pages: [
                IntroPage(title: L("Cuatro fondos"),
                          text: L("Acorde largo (tranquilo), bajo y acorde (vals o pop), bajo Alberti (clásico, fluido) y arpegio (romántico). En el Estudio los cambias en «Acompañamiento» y oyes la diferencia al momento."),
                          visual: .hands(HandClips.alberti)),
                IntroPage(title: L("El truco"),
                          text: L("Cuanto más se mueve la melodía, más quieto el acompañamiento, y al revés. Si la melodía tiene notas largas, un arpegio le da vida."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Qué acompañamiento es más clásico y fluido?"), [L("Bajo Alberti"), L("Acorde largo")], 0),
                q(L("Melodía con muchas notas rápidas. ¿Qué fondo?"), [L("Algo tranquilo, como acordes largos"), L("Un arpegio muy rápido")], 0),
                q(L("Melodía de notas largas. ¿Qué fondo?"), [L("Un arpegio que le dé movimiento"), L("Nada")], 0),
            ]), questions: 3),
        FoundationLesson(
            id: "comp-emocion", title: L("Emoción"), subtitle: L("Mayor, menor, tempo y registro"),
            symbol: "heart.fill",
            pages: [
                IntroPage(title: L("Las cuatro palancas"),
                          text: L("Mayor suena luminoso; menor, triste o misterioso. Tempo rápido da energía; lento, calma. Registro agudo es ligero; grave, oscuro. Combínalas: ¿aventura? Mayor, rápido y agudo. ¿Nostalgia? Menor, lento y medio."),
                          visual: .sound(chords([[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]], each: 1.2), low: 48)),
                IntroPage(title: L("Pruébalo"),
                          text: L("Copia tu composición en otra tonalidad (de Do mayor a La menor) en el Estudio y escúchalas seguidas: las mismas ideas cuentan otra historia."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Qué combinación suena a aventura?"), [L("Mayor, rápido y agudo"), L("Menor, lento y grave")], 0),
                q(L("Escucha: ¿alegre o triste?"), [L("Alegre"), L("Triste")], 1,
                  sound: SoundClip(notes: [57, 60, 64, 62, 60, 59, 57], length: 0.7, gap: 0.65)),
                q(L("El registro grave suena…"), [L("Más oscuro"), L("Más ligero")], 0),
            ]), questions: 3),
        FoundationLesson(
            id: "comp-final", title: L("Cómo terminar"), subtitle: L("Que suene a final de verdad"),
            symbol: "flag.checkered",
            pages: [
                IntroPage(title: L("Tres ingredientes"),
                          text: L("1. Acordes V → I. 2. La melodía acaba en la tónica, mejor llegando por un paso (re → do o si → do). 3. Una nota larga y, si quieres, frenar un poco (ritardando)."),
                          visual: .sound(SoundClip(notes: [67, 65, 64, 62, 71, 72], length: 0.5, durations: [0.5, 0.5, 0.5, 0.5, 0.9, 2.0]), low: 60)),
                IntroPage(title: L("Pruébalo"),
                          text: L("En el Estudio pon V – I en los dos últimos compases y termina la melodía en la tónica con una redonda. El análisis te dirá «cadencia perfecta»."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Qué acordes cierran mejor?"), ["V → I", "I → V", L("IV → vi")], 0),
                q(L("¿En qué nota acaba la melodía para sonar a final?"), [L("En la tónica"), L("En la nota más aguda"), L("En cualquiera")], 0),
                q(L("Escucha: ¿suena a final?"), [L("Sí"), L("No")], 0, sound: SoundClip(notes: [62, 71, 72], length: 0.6, durations: [0.6, 0.6, 1.6])),
                q(L("Escucha: ¿suena a final?"), [L("Sí"), L("No")], 1, sound: SoundClip(notes: [64, 65, 67, 69], length: 0.6, gap: 0.55)),
            ]), questions: 4),
    ]
}
