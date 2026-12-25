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
            LessonSection(id: "tecnica", title: "Técnica", symbol: "hand.raised.fingers.spread.fill",
                          footer: "Dedos, posición de la mano, pase del pulgar y manos juntas.", lessons: technique),
            LessonSection(id: "ritmo", title: "Más ritmo", symbol: "metronome.fill",
                          footer: "Puntillo, ligaduras, otros compases, anacrusa, síncopa y tresillo.", lessons: rhythmLessons),
            LessonSection(id: "simbolos", title: "Leer la partitura", symbol: "doc.text.magnifyingglass",
                          footer: "Repeticiones, D.C. y Coda, articulaciones, líneas adicionales y las dos claves.", lessons: symbols),
            LessonSection(id: "teoria", title: "Teoría", symbol: "lightbulb.fill",
                          footer: "Conceptos básicos con sonido: acordes, arpegios, escalas, intervalos, dinámicas…", lessons: Theory.all),
            LessonSection(id: "acordes", title: "Acordes y acompañamiento", symbol: "square.stack.3d.up.fill",
                          footer: "Toca acordes, lee el cifrado y acompaña canciones con la mano izquierda.", lessons: chordLessons),
            LessonSection(id: "escalas", title: "Escalas y armaduras", symbol: "stairs",
                          footer: "Sol mayor, fa mayor, la escala menor y el círculo de quintas.", lessons: scales),
            LessonSection(id: "oido", title: "Oído", symbol: "ear.fill",
                          footer: "Reconocer intervalos, ritmos y melodías solo escuchando.", lessons: ear),
            LessonSection(id: "improvisar", title: "Improvisar", symbol: "sparkles",
                          footer: "Tocar sin partitura: teclas negras y tu primer blues.", lessons: improvise),
            composeSection,
        ] + AdvancedLessons.sections + PedalLessons.sections + ExpertLessons.sections
    }

    static func section(of lessonID: String) -> LessonSection? {
        sections.first { $0.lessons.contains { $0.id == lessonID } }
    }

    // MARK: Técnica

    static let technique: [FoundationLesson] = [
        FoundationLesson(
            id: "c-dedos", title: "Los números de los dedos", subtitle: "Del 1 (pulgar) al 5 (meñique)",
            symbol: "hand.raised.fill",
            pages: [
                IntroPage(title: "Cada dedo, un número",
                          text: "En las partituras verás numeritos encima de las notas: dicen qué dedo usar. En las dos manos el pulgar es el 1, el índice el 2, el corazón el 3, el anular el 4 y el meñique el 5.",
                          visual: .hands(HandClips.fiveRight)),
                IntroPage(title: "La mano izquierda, al revés",
                          text: "En la mano izquierda el pulgar queda a la derecha. Si pones la mano en do-re-mi-fa-sol graves, el meñique (5) va en el do y el pulgar (1) en el sol.",
                          visual: .hands(HandClips.fiveLeft)),
                IntroPage(title: "La postura",
                          text: "Siéntate a una distancia en la que los codos queden un poco por delante del cuerpo. Mano redondeada, como si sujetaras una naranja, y los dedos tocan con la yema. Hombros sueltos: si notas tensión, para y sacude las manos.",
                          visual: .posture),
            ],
            exercise: .quiz([
                q("¿Qué número es el pulgar?", ["1", "3", "5"], 0),
                q("¿Qué número es el meñique?", ["1", "4", "5"], 2),
                q("Mano derecha en do-re-mi-fa-sol: ¿qué dedo toca el mi?", ["2", "3", "4"], 1, keys: [64]),
                q("Mano izquierda en do-re-mi-fa-sol: ¿qué dedo toca el do?", ["1", "5", "3"], 1, keys: [48]),
                q("¿Cómo debe estar la mano?", ["Redondeada y suelta", "Plana y tensa", "Con los dedos estirados"], 0),
            ]), questions: 5),
        FoundationLesson(
            id: "c-cinco", title: "La posición de do", subtitle: "Cinco dedos, cinco notas",
            symbol: "hand.point.up.left.fill",
            pages: [
                IntroPage(title: "Un dedo en cada tecla",
                          text: "Pon el pulgar derecho en el do central y deja cada dedo encima de una tecla: re, mi, fa y sol. Así puedes tocar cinco notas sin mover la mano. Muchas piezas para empezar se tocan entera en esta posición.",
                          visual: .hands(HandClips.fiveRight)),
                IntroPage(title: "Sin mirar las manos",
                          text: "El truco es no mirar el teclado: los ojos en la partitura, la mano quieta en su sitio. Si la nota sube un paso, usas el dedo de al lado. Toca las melodías con el micrófono o en la pantalla.",
                          visual: .staff(.treble, n([0, 1, 2, 3, 4, 3, 2, 1, 0]), labels: true)),
            ],
            exercise: .melody(.treble, [0, 1, 2, 3, 4], [
                Tune(title: "Escalera 1-2-3-4-5", steps: [0, 1, 2, 3, 4, 3, 2, 1, 0]),
                Tune(title: "Saltitos 1-3-5", steps: [0, 2, 4, 2, 0, 2, 4]),
                Tune(title: "Dedos 2 y 4", steps: [1, 3, 1, 3, 2, 1, 0]),
                Tune(title: "Oda a la alegría", steps: [2, 2, 3, 4, 4, 3, 2, 1, 0, 0, 1, 2, 2, 1, 1]),
            ]), questions: 5),
        FoundationLesson(
            id: "c-pulgar", title: "Pasar el pulgar", subtitle: "La escala de do con una mano",
            symbol: "arrow.uturn.right",
            pages: [
                IntroPage(title: "Ocho notas, cinco dedos",
                          text: "Para tocar la escala de do entera solo tienes cinco dedos. El truco: tocas do-re-mi con 1-2-3 y pasas el pulgar por debajo de la mano hasta el fa. Desde ahí sigues 1-2-3-4-5 hasta el do agudo.",
                          visual: .hands(HandClips.thumbUnder)),
                IntroPage(title: "Bajando, al revés",
                          text: "Al bajar desde el do agudo, cuando el pulgar llega al fa, el dedo 3 pasa por encima hasta el mi. El brazo se desliza de lado, suave, sin dar saltos con el codo. Empieza muy lento.",
                          visual: .staff(.treble, n([0, 1, 2, 3, 4, 5, 6, 7]), labels: true)),
            ],
            exercise: .melody(.treble, [0, 1, 2, 3, 4, 5, 6, 7], [
                Tune(title: "La escala subiendo", steps: [0, 1, 2, 3, 4, 5, 6, 7]),
                Tune(title: "La escala bajando", steps: [7, 6, 5, 4, 3, 2, 1, 0]),
                Tune(title: "Sube y baja", steps: [0, 1, 2, 3, 4, 5, 6, 7, 6, 5, 4, 3, 2, 1, 0]),
                Tune(title: "El pase del pulgar", steps: [1, 2, 3, 4, 3, 2, 3, 4, 5]),
            ]), questions: 4),
        FoundationLesson(
            id: "c-arpegio-mano", title: "Arpegios: cómo mover la mano", subtitle: "Pulgar por debajo y la muñeca en ola",
            symbol: "point.topleft.down.to.point.bottomright.curvepath.fill",
            pages: [
                IntroPage(title: "Mano derecha",
                          text: "Un arpegio recorre las notas de un acorde por todo el teclado. En la derecha se toca 1-2-3 (do-mi-sol) y el pulgar pasa por debajo hasta el siguiente do. Mírala primero muy lento y luego en «Nota a nota».",
                          visual: .hands(HandClips.arpeggioRight)),
                IntroPage(title: "Mano izquierda",
                          text: "En la izquierda, subiendo: 5-4-2 y el pulgar; luego el 4 cruza por encima del pulgar. Bajando es al revés: el pulgar pasa por debajo del 4.",
                          visual: .hands(HandClips.arpeggioLeft)),
                IntroPage(title: "Los tres trucos",
                          text: "1. Prepara el pulgar antes: que viaje mientras el dedo 3 aún toca, no después. 2. La muñeca dibuja una ola de lado, sin subir ni girar hacia fuera. 3. El codo va siempre un poco por delante de la mano, en la dirección a la que vas. Si oyes un «bache» al pasar el pulgar, ve más lento: el bache desaparece con la preparación.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("En el arpegio de do (derecha), ¿qué dedo toca el sol antes de pasar el pulgar?", ["El 3", "El 5", "El 2"], 0),
                q("¿Cuándo empieza a moverse el pulgar?", ["Mientras el 3 aún toca", "Después de soltar el 3", "Cuando acaba el arpegio"], 0),
                q("¿Cómo se mueve la muñeca?", ["En una ola de lado, plana", "Girando hacia fuera", "Subiendo y bajando mucho"], 0),
                q("Bajando con la derecha, ¿qué dedo cruza por encima del pulgar?", ["El 3", "El 5", "Ninguno"], 0),
                q("Oyes un salto al pasar el pulgar. ¿Qué haces?", ["Ir más lento y preparar antes", "Tocar más fuerte", "Usar el pedal"], 0),
            ]), questions: 5),
        FoundationLesson(
            id: "c-izquierda", title: "La mano izquierda", subtitle: "Notas graves en clave de fa",
            symbol: "hand.raised.fill",
            pages: [
                IntroPage(title: "La izquierda también lee",
                          text: "Pon el meñique izquierdo (5) en el do de una octava por debajo del central y cada dedo en una tecla hasta el sol (pulgar). Estas notas se escriben en clave de fa.",
                          visual: .hands(HandClips.fiveLeft)),
                IntroPage(title: "En la partitura",
                          text: "Do grave va en el segundo espacio de la clave de fa, y el sol en la línea de arriba del todo. Lee despacio: la izquierda suele ser la mano que más cuesta al principio.",
                          visual: .staff(.bass, n([-7, -6, -5, -4, -3]), labels: true)),
            ],
            exercise: .melody(.bass, [-7, -6, -5, -4, -3], [
                Tune(title: "Escalera grave", steps: [-7, -6, -5, -4, -3, -4, -5, -6, -7]),
                Tune(title: "Bajo de do y sol", steps: [-7, -3, -7, -3, -7]),
                Tune(title: "Oda grave", steps: [-5, -5, -4, -3, -3, -4, -5, -6, -7]),
            ]), questions: 4),
        FoundationLesson(
            id: "c-manos-juntas", title: "Manos juntas", subtitle: "Cómo empezar a coordinar",
            symbol: "hands.clap.fill",
            pages: [
                IntroPage(title: "Las dos claves a la vez",
                          text: "En las partituras de piano la mano derecha lee la clave de sol (arriba) y la izquierda la clave de fa (abajo). Lo que está alineado en vertical suena a la vez.",
                          visual: .grandStaff(treble: [2, 3, 4, 2], bass: [-7, -7, -3, -7])),
                IntroPage(title: "El método que funciona",
                          text: "1. Cada mano por separado hasta que salga sola. 2. Juntas, muy lento, aunque sea con metrónomo a 50. 3. Empieza con la izquierda haciendo notas largas y la derecha la melodía. 4. Sube el tempo poco a poco. Si te equivocas siempre en el mismo sitio, practica solo ese compás.",
                          visual: .hands(HandClips.handsTogether)),
            ],
            exercise: .quiz([
                q("¿Qué clave lee la mano izquierda?", ["Clave de fa", "Clave de sol"], 0),
                q("Lo que está alineado en vertical…", ["Suena a la vez", "Se toca después", "Es un silencio"], 0),
                q("¿Qué haces primero con una pieza nueva?", ["Cada mano por separado", "Manos juntas rápido", "Tocarla de memoria"], 0),
                q("Te equivocas siempre en el mismo compás. ¿Qué haces?", ["Practicar solo ese compás", "Empezar siempre desde el principio", "Tocarlo más rápido"], 0),
            ]), questions: 4),

        FoundationLesson(
            id: "c-relajar", title: "Tocar sin tensión", subtitle: "El peso del brazo y la muñeca suelta",
            symbol: "figure.mind.and.body",
            pages: [
                IntroPage(title: "El brazo pesa: úsalo",
                          text: "La fuerza no sale de apretar los dedos, sino del peso del brazo que cae en la tecla. Prueba: deja caer el brazo suelto sobre una tecla con el dedo 3 firme. Suena lleno y no cansa.",
                          visual: .sound(SoundClip(notes: [60, 64, 67, 72], velocity: 100, length: 1.2, gap: 1.0), low: 60)),
                IntroPage(title: "Señales de tensión",
                          text: "Hombros subidos, muñeca rígida o bloqueada hacia abajo, pulgar apretado contra la mano, contener la respiración. Si lo notas: para, sacude las manos, respira y vuelve más lento.",
                          visual: .none),
                IntroPage(title: "El truco de la muñeca",
                          text: "Después de cada frase, deja que la muñeca suba un poco, como si respirara. Así la tensión no se acumula. Y nunca toques con dolor: si duele, se para.",
                          visual: .hands(HandClips.fiveRight)),
            ],
            exercise: .quiz([
                q("¿De dónde sale el sonido lleno?", ["Del peso del brazo", "De apretar fuerte los dedos", "De levantar mucho la mano"], 0),
                q("¿Cuál es una señal de tensión?", ["Hombros subidos", "Muñeca a la altura de las teclas", "Respirar con calma"], 0),
                q("Notas tensión. ¿Qué haces?", ["Paro, suelto y voy más lento", "Toco más rápido", "Aprieto más"], 0),
                q("Si te duele al tocar…", ["Paro y descanso", "Sigo hasta que se pase", "Toco más fuerte"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "c-estudiar", title: "Cómo estudiar una pieza nueva", subtitle: "El método que usan los profesores",
            symbol: "list.number",
            pages: [
                IntroPage(title: "1. Escucha y mira",
                          text: "Antes de tocar: escúchala, mira la armadura, el compás y dónde se repite algo. Marca con lápiz las partes que parecen difíciles.",
                          visual: .none),
                IntroPage(title: "2. Trozos pequeños, manos separadas",
                          text: "Divide en trozos de 2-4 compases. Cada mano sola, lento, con la digitación decidida desde el primer día. Empieza por el trozo más difícil, no siempre por el principio.",
                          visual: .none),
                IntroPage(title: "3. Juntas, lento, y une los trozos",
                          text: "Manos juntas al 50-60 % del tempo. Une cada trozo con la primera nota del siguiente (los «puentes»). Sube el metrónomo 4 BPM solo cuando salga tres veces seguidas bien.",
                          visual: .none),
                IntroPage(title: "4. Repasa al día siguiente",
                          text: "Lo que aprendes hoy se fija mientras duermes. Empieza cada día repasando lo de ayer antes de añadir algo nuevo. Mejor 15 minutos cada día que dos horas el domingo.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Por dónde empiezas a estudiar una pieza nueva?", ["Escuchándola y mirando la partitura", "Tocándola entera rápido", "Por el final"], 0),
                q("¿Qué tamaño de trozo es mejor?", ["2-4 compases", "Una página entera", "La pieza completa"], 0),
                q("¿Cuándo subes el metrónomo?", ["Cuando sale 3 veces seguidas bien", "Cada vez que te equivocas", "Nunca"], 0),
                q("¿Qué son los «puentes»?", ["Unir un trozo con la primera nota del siguiente", "Saltarse compases", "Tocar con pedal"], 0),
                q("¿Qué es mejor?", ["15 minutos cada día", "2 horas una vez a la semana"], 0),
            ]), questions: 5),
    ]

    // MARK: Más ritmo

    static let rhythmLessons: [FoundationLesson] = [
        FoundationLesson(
            id: "c-puntillo", title: "El puntillo", subtitle: "Una nota y media",
            symbol: "circle.fill",
            pages: [
                IntroPage(title: "El punto alarga",
                          text: "Un punto a la derecha de la nota le suma la mitad de lo que dura. Una blanca con puntillo dura 2 + 1 = 3 tiempos. Una negra con puntillo, 1 + ½ = 1 tiempo y medio.",
                          visual: .symbols([MusicSymbol(glyph: Glyph.dottedHalf, name: "Blanca con puntillo", meaning: "3 tiempos"),
                                            MusicSymbol(glyph: Glyph.dottedQuarter, name: "Negra con puntillo", meaning: "1 tiempo y medio")])),
                IntroPage(title: "Negra con puntillo y corchea",
                          text: "La pareja más típica: negra con puntillo + corchea, que juntas suman 2 tiempos. Suena «largo-corto», como en el principio de «Cumpleaños feliz».",
                          visual: .sound(rhythm([1.5, 0.5, 1, 1, 1.5, 0.5, 2]), low: 60)),
            ],
            exercise: .tapRhythm([[3, 1], [1.5, 0.5, 1, 1], [1, 1, 1.5, 0.5], [1.5, 0.5, 1.5, 0.5]]), questions: 4),
        FoundationLesson(
            id: "c-ligadura", title: "Ligadura y ligado", subtitle: "Dos curvas que se parecen",
            symbol: "point.topleft.down.to.point.bottomright.curvepath",
            pages: [
                IntroPage(title: "Ligadura de prolongación",
                          text: "Una curva que une dos notas IGUALES suma sus duraciones: tocas la primera y la mantienes sin volver a tocar la segunda. Sirve para alargar una nota más allá de la barra de compás.",
                          visual: .sound(SoundClip(notes: [67], length: 2.3), low: 60)),
                IntroPage(title: "Ligadura de expresión",
                          text: "Una curva sobre notas DISTINTAS significa tocarlas ligadas (legato), sin cortar el sonido entre ellas. Mismo dibujo, otro significado: fíjate si las notas son iguales o no.",
                          visual: .sound(SoundClip(notes: [64, 65, 67, 65, 64], length: 0.6, gap: 0.5), low: 60)),
            ],
            exercise: .quiz([
                q("Curva entre dos notas iguales: ¿qué haces?", ["Tocar una vez y mantener", "Tocar las dos", "Tocarlas picadas"], 0),
                q("Curva sobre notas distintas: ¿qué haces?", ["Tocarlas ligadas", "Tocar solo la primera", "Hacer silencio"], 0),
                q("Negra ligada a negra dura…", ["1 tiempo", "2 tiempos", "3 tiempos"], 1),
                q("Blanca ligada a negra dura…", ["2 tiempos", "3 tiempos", "4 tiempos"], 1),
            ]), questions: 4),
        FoundationLesson(
            id: "c-compases", title: "2/4, 3/4 y 6/8", subtitle: "Marcha, vals y balanceo",
            symbol: "number.square",
            pages: [
                IntroPage(title: "Contar de otra forma",
                          text: "El número de arriba del compás dice cuántos tiempos hay; el de abajo, qué figura es el tiempo (4 = negra, 8 = corchea). 2/4 son dos negras: suena a marcha. 3/4 son tres negras: el vals.",
                          visual: .sound(SoundClip(notes: [48, 64, 64, 43, 62, 62, 48, 64, 64], length: 0.4, gap: 0.5), low: 36)),
                IntroPage(title: "El 6/8",
                          text: "6/8 son seis corcheas agrupadas de tres en tres: se siente en dos grandes golpes, como un balanceo (UN-dos-tres DOS-dos-tres). Muchas canciones de cuna y barcarolas van en 6/8.",
                          visual: .sound(SoundClip(notes: [60, 64, 67, 72, 67, 64, 60, 64, 67, 72, 67, 64], velocity: 80, length: 0.25, gap: 0.22), low: 60)),
            ],
            exercise: .quiz([
                q("¿Cuántas negras caben en un compás de 3/4?", ["2", "3", "4"], 1),
                q("El vals va en…", ["2/4", "3/4", "6/8"], 1),
                q("¿Qué significa el 8 de abajo en 6/8?", ["La corchea es la unidad", "Hay 8 tiempos", "Se toca rápido"], 0),
                q("Escucha: ¿de 2 o de 3?", ["De 2 (marcha)", "De 3 (vals)"], 1,
                  sound: SoundClip(notes: [48, 64, 64, 43, 62, 62, 48, 64, 64], length: 0.4, gap: 0.5)),
                q("Escucha: ¿de 2 o de 3?", ["De 2 (marcha)", "De 3 (vals)"], 0,
                  sound: SoundClip(notes: [48, 64, 43, 62, 48, 64, 43, 62], length: 0.35, gap: 0.5)),
            ]), questions: 5),
        FoundationLesson(
            id: "c-anacrusa", title: "Anacrusa y síncopa", subtitle: "Empezar antes y acentos a contratiempo",
            symbol: "arrow.right.to.line",
            pages: [
                IntroPage(title: "La anacrusa",
                          text: "Algunas melodías empiezan antes del primer tiempo fuerte, con un compás incompleto. Eso es la anacrusa. «Cumpleaños feliz» empieza así: «cum-ple» va antes del primer tiempo fuerte («A-ños»).",
                          visual: .sound(SoundClip(notes: [67, 67, 69, 67, 72, 71], length: 0.4, durations: [0.45, 0.15, 0.6, 0.6, 0.6, 1.2]), low: 60)),
                IntroPage(title: "La síncopa",
                          text: "La síncopa pone el acento donde no lo esperas: una nota empieza a contratiempo y se alarga por encima del tiempo fuerte. Da ese «empujón» típico del pop, el jazz y el ragtime.",
                          visual: .sound(rhythm([0.5, 1, 0.5, 1, 1]), low: 60)),
            ],
            exercise: .quiz([
                q("¿Qué es la anacrusa?", ["Notas antes del primer tiempo fuerte", "Un silencio largo", "El final de la pieza"], 0),
                q("La síncopa…", ["Acentúa a contratiempo", "Toca todo más lento", "Es un tipo de acorde"], 0),
                q("Escucha: ¿hay síncopa?", ["Sí", "No"], 0, sound: rhythm([0.5, 1, 0.5, 1, 0.5, 0.5])),
                q("Escucha: ¿hay síncopa?", ["Sí", "No"], 1, sound: rhythm([1, 1, 1, 1, 2])),
            ]), questions: 4),
        FoundationLesson(
            id: "c-tresillo", title: "El tresillo", subtitle: "Tres en el sitio de dos",
            symbol: "3.circle.fill",
            pages: [
                IntroPage(title: "Tres en un tiempo",
                          text: "Dos corcheas llenan un tiempo. Un tresillo mete tres corcheas en ese mismo tiempo, iguales entre ellas. Se escribe con un 3 encima. Dilo en voz alta: «tri-po-la, tri-po-la».",
                          visual: .sound(SoundClip(notes: [67, 67, 67, 67, 67, 67], length: 0.15, gap: 0.2), low: 60)),
                IntroPage(title: "Corcheas y tresillos",
                          text: "Escucha la diferencia: primero dos corcheas por tiempo, luego tres. El tresillo suena más «redondo», como un galope.",
                          visual: .sound(SoundClip(notes: [60, 60, 60, 60, 64, 64, 64, 64, 64, 64], length: 0.15,
                                                   durations: [0.3, 0.3, 0.3, 0.3, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2]), low: 60)),
            ],
            exercise: .quiz([
                q("¿Cuántas notas tiene un tresillo de corcheas?", ["2", "3", "4"], 1),
                q("Un tresillo de corcheas dura…", ["1 tiempo", "3 tiempos", "Medio tiempo"], 0),
                q("Escucha: ¿corcheas o tresillos?", ["Corcheas (2 por tiempo)", "Tresillos (3 por tiempo)"], 1,
                  sound: SoundClip(notes: [67, 67, 67, 67, 67, 67, 67, 67, 67], length: 0.15, gap: 0.2)),
                q("Escucha: ¿corcheas o tresillos?", ["Corcheas (2 por tiempo)", "Tresillos (3 por tiempo)"], 0,
                  sound: SoundClip(notes: [67, 67, 67, 67, 67, 67], length: 0.15, gap: 0.3)),
            ]), questions: 4),
    ]

    // MARK: Leer la partitura

    static let symbols: [FoundationLesson] = [
        FoundationLesson(
            id: "c-repeticiones", title: "Repeticiones", subtitle: "Barras de repetición y casillas",
            symbol: "repeat",
            pages: [
                IntroPage(title: "Las barras de repetición",
                          text: "Dos puntos junto a una doble barra significan «repite». Vuelves a la barra con los puntos mirando hacia la derecha o, si no hay, al principio.",
                          visual: .symbols([MusicSymbol(glyph: Glyph.repeatStart, name: "Inicio de repetición", meaning: "Aquí vuelves"),
                                            MusicSymbol(glyph: Glyph.repeatEnd, name: "Fin de repetición", meaning: "Vuelve atrás una vez")])),
                IntroPage(title: "Casillas 1ª y 2ª",
                          text: "A veces el final cambia la segunda vez. La 1ª casilla se toca la primera vez; al repetir te la saltas y vas directo a la 2ª. Ejemplo: A-B-[1: C] repite → A-B-[2: D].",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Qué significa este signo?", ["Vuelve atrás y repite", "Final de la pieza", "Silencio"], 0, glyph: Glyph.repeatEnd),
                q("Sin barra de inicio, ¿a dónde vuelves?", ["Al principio", "Al compás anterior", "A ninguna parte"], 0),
                q("Partes A, B, casilla 1 (C), casilla 2 (D). ¿Orden?", ["A B C A B D", "A B C D", "A B D A B C"], 0),
                q("¿Cuántas veces se toca normalmente lo repetido?", ["Una", "Dos", "Tres"], 1),
            ]), questions: 4),
        FoundationLesson(
            id: "c-dacapo", title: "D.C., D.S. y Coda", subtitle: "Los mapas de la partitura",
            symbol: "map.fill",
            pages: [
                IntroPage(title: "Da Capo y Dal Segno",
                          text: "D.C. (da capo) = vuelve al principio. D.S. (dal segno) = vuelve al signo. «Al fine» significa que después terminas donde pone Fine.",
                          visual: .symbols([MusicSymbol(glyph: Glyph.segno, name: "Segno", meaning: "D.S. te manda aquí")])),
                IntroPage(title: "La Coda",
                          text: "La coda es un final aparte. «D.C. al Coda»: vuelves al principio y, al llegar al primer signo de coda, saltas al final donde está el otro signo de coda.",
                          visual: .symbols([MusicSymbol(glyph: Glyph.coda, name: "Coda", meaning: "Salta al final que tiene este signo")])),
            ],
            exercise: .quiz([
                q("¿Qué significa D.C.?", ["Vuelve al principio", "Vuelve al signo", "Más despacio"], 0),
                q("¿Qué es este signo?", ["Segno", "Coda", "Calderón"], 0, glyph: Glyph.segno),
                q("¿Qué es este signo?", ["Segno", "Coda", "Pedal"], 1, glyph: Glyph.coda),
                q("«D.C. al Fine»: ¿dónde acabas?", ["Donde pone Fine", "En la última nota", "En la coda"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "c-articulaciones", title: "Calderón, acentos y 8va", subtitle: "Los signos pequeños",
            symbol: "textformat.abc",
            pages: [
                IntroPage(title: "Encima de las notas",
                          text: "Estos signos cambian cómo suena cada nota.",
                          visual: .symbols([
                            MusicSymbol(glyph: Glyph.fermata, name: "Calderón", meaning: "Para y alarga la nota lo que quieras"),
                            MusicSymbol(glyph: Glyph.accent, name: "Acento", meaning: "Esa nota, más fuerte"),
                            MusicSymbol(glyph: Glyph.staccato, name: "Staccato", meaning: "Corta y suelta"),
                            MusicSymbol(glyph: Glyph.tenuto, name: "Tenuto", meaning: "Mantenla todo su valor"),
                          ])),
                IntroPage(title: "8va",
                          text: "8va encima de unas notas significa tocarlas una octava más aguda de lo escrito, hasta que acabe la línea de puntos. Se usa para no llenar la partitura de líneas adicionales.",
                          visual: .symbols([MusicSymbol(glyph: Glyph.ottava, name: "Octava alta", meaning: "Una octava más aguda")])),
            ],
            exercise: .quiz([
                q("¿Qué es este signo?", ["Calderón", "Acento", "Coda"], 0, glyph: Glyph.fermata),
                q("¿Qué es este signo?", ["Staccato", "Acento", "Tenuto"], 1, glyph: Glyph.accent),
                q("Un punto encima de la nota es…", ["Staccato", "Puntillo", "Calderón"], 0, glyph: Glyph.staccato),
                q("¿Qué significa 8va?", ["Una octava más aguda", "Ocho compases", "Repetir 8 veces"], 0, glyph: Glyph.ottava),
                q("Ante un calderón…", ["Alargas la nota", "Tocas más rápido", "Saltas al final"], 0),
            ]), questions: 5),
        FoundationLesson(
            id: "c-lineas", title: "Líneas adicionales", subtitle: "Notas fuera del pentagrama",
            symbol: "line.3.horizontal",
            pages: [
                IntroPage(title: "Más allá de las cinco líneas",
                          text: "Cuando una nota es muy aguda o muy grave se dibujan rayitas cortas para ella: líneas adicionales. Ya conoces una: el do central, con una rayita debajo de la clave de sol.",
                          visual: .staff(.treble, n([-2, -1, 0]), labels: true)),
                IntroPage(title: "Por arriba",
                          text: "Por encima de la quinta línea siguen sol, la (primera línea adicional), si y do agudo (segunda línea adicional). Cuenta como en la escalera: línea, espacio, línea…",
                          visual: .staff(.treble, n([11, 12, 13, 14]), labels: true)),
            ],
            exercise: .readNote(.treble, [-2, -1, 0, 11, 12, 13, 14]), questions: 8),
        FoundationLesson(
            id: "c-gran-pentagrama", title: "El pentagrama del piano", subtitle: "Las dos claves y el do central",
            symbol: "rectangle.split.1x2",
            pages: [
                IntroPage(title: "Dos pentagramas unidos",
                          text: "La música de piano usa dos pentagramas unidos por una llave: arriba clave de sol, abajo clave de fa. El do central está justo en medio: una rayita por debajo del de arriba o por encima del de abajo.",
                          visual: .grandStaff(treble: [0, 2, 4], bass: [0, -3, -7])),
                IntroPage(title: "No siempre derecha arriba",
                          text: "Normalmente la derecha lee arriba y la izquierda abajo, pero no es una regla fija: a veces la izquierda cruza o las dos manos leen la misma clave. Si pone m.d. es mano derecha; m.i., mano izquierda.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Dónde está el do central?", ["Entre los dos pentagramas", "En la quinta línea", "Abajo del todo"], 0),
                q("Arriba normalmente va…", ["Clave de sol", "Clave de fa"], 0),
                q("¿Qué significa «m.i.»?", ["Mano izquierda", "Muy intenso", "Medio tiempo"], 0),
                q("Notas en clave de fa suenan…", ["Más graves", "Más agudas"], 0),
            ]), questions: 4),
    ]

    // MARK: Acordes y acompañamiento

    static let chordLessons: [FoundationLesson] = [
        FoundationLesson(
            id: "c-acordes-do", title: "Tus tres primeros acordes", subtitle: "Do, fa y sol",
            symbol: "square.stack.3d.up",
            pages: [
                IntroPage(title: "Una sí, una no",
                          text: "Un acorde de tres notas se forma con una tecla sí, una no, una sí. Desde do: do-mi-sol. Desde fa: fa-la-do. Desde sol: sol-si-re. Con estos tres acordes se tocan cientos de canciones.",
                          visual: .sound(chords([C, F, G, C]), low: 60)),
                IntroPage(title: "Dedos 1-3-5",
                          text: "Toca cada acorde con los dedos 1, 3 y 5. Las tres notas a la vez, con la mano redonda. Ahora construye tú los acordes en el teclado (o en tu piano con el micrófono, nota a nota).",
                          visual: .hands(HandClips.chordsCFG)),
            ],
            exercise: .buildChord([
                ChordTarget(name: "Do", midis: C), ChordTarget(name: "Fa", midis: F), ChordTarget(name: "Sol", midis: G),
                ChordTarget(name: "Do", midis: C), ChordTarget(name: "Sol", midis: G), ChordTarget(name: "Fa", midis: F),
            ]), questions: 6),
        FoundationLesson(
            id: "c-cifrado", title: "El cifrado americano", subtitle: "C, Am, G7…",
            symbol: "textformat",
            pages: [
                IntroPage(title: "Letras en vez de nombres",
                          text: "En las canciones de pop los acordes se escriben con letras: A = la, B = si, C = do, D = re, E = mi, F = fa, G = sol. Una letra sola es acorde mayor: C = do mayor.",
                          visual: .none),
                IntroPage(title: "La «m» y el «7»",
                          text: "Una «m» detrás es menor: Am = la menor (la-do-mi). Un 7 añade una cuarta nota: G7 = sol-si-re-fa. Así verás los acordes encima de la letra de las canciones.",
                          visual: .sound(chords([Am, Dm, Em]), low: 48)),
            ],
            exercise: .buildChord([
                ChordTarget(name: "C", midis: C), ChordTarget(name: "Am", midis: Am), ChordTarget(name: "F", midis: F),
                ChordTarget(name: "Dm", midis: Dm), ChordTarget(name: "G", midis: G), ChordTarget(name: "Em", midis: Em),
            ]), questions: 6),
        FoundationLesson(
            id: "c-inversiones", title: "Inversiones", subtitle: "Cambiar de acorde sin saltar",
            symbol: "arrow.up.arrow.down",
            pages: [
                IntroPage(title: "Las mismas notas, otro orden",
                          text: "Do-mi-sol, mi-sol-do y sol-do-mi son el mismo acorde de do: solo cambia qué nota va abajo. Son sus inversiones.",
                          visual: .sound(chords([C, [64, 67, 72], [67, 72, 76]]), low: 60)),
                IntroPage(title: "Para qué sirven",
                          text: "Si tocas do (do-mi-sol) y luego fa como do-fa-la, la mano casi no se mueve: solo dos dedos. Los pianistas eligen la inversión más cercana para que los cambios suenen suaves.",
                          visual: .sound(chords([C, [60, 65, 69], [59, 62, 67], C]), low: 48)),
            ],
            exercise: .quiz([
                q("Mi-sol-do es un acorde de…", ["Do", "Mi", "Sol"], 0, keys: [64, 67, 72]),
                q("Do-fa-la es un acorde de…", ["Do", "Fa", "La"], 1, keys: [60, 65, 69]),
                q("¿Para qué sirven las inversiones?", ["Para mover menos la mano", "Para tocar más fuerte", "Para cambiar de tonalidad"], 0),
                q("Si-re-sol es un acorde de…", ["Si", "Re", "Sol"], 2, keys: [59, 62, 67]),
            ]), questions: 4),
        FoundationLesson(
            id: "c-pop", title: "La progresión de las mil canciones", subtitle: "C – G – Am – F",
            symbol: "music.mic",
            pages: [
                IntroPage(title: "Cuatro acordes",
                          text: "Do, sol, la menor y fa, uno tras otro y en bucle. Esta progresión está en cientos de canciones de pop. Cuando la domines, podrás acompañar muchas melodías solo cambiando el ritmo.",
                          visual: .sound(chords([C, [59, 62, 67], [57, 60, 64], [57, 60, 65], C, [59, 62, 67], [57, 60, 64], [57, 60, 65]], each: 0.9), low: 48)),
                IntroPage(title: "Con el bajo",
                          text: "La izquierda toca solo la nota que da nombre al acorde (do, sol, la, fa), grave. La derecha, el acorde en la inversión más cercana. Ya suena a canción.",
                          visual: .sound(chords([[48, 60, 64, 67], [43, 59, 62, 67], [45, 57, 60, 64], [41, 57, 60, 65]], each: 1.1), low: 36)),
            ],
            exercise: .buildChord([
                ChordTarget(name: "C", midis: C), ChordTarget(name: "G", midis: [59, 62, 67]),
                ChordTarget(name: "Am", midis: [57, 60, 64]), ChordTarget(name: "F", midis: [57, 60, 65]),
            ]), questions: 4),
        FoundationLesson(
            id: "c-acompanar", title: "Acompañar con la izquierda", subtitle: "Bajo-acorde y bajo Alberti",
            symbol: "waveform",
            pages: [
                IntroPage(title: "Bajo y acorde",
                          text: "El patrón más fácil: la izquierda toca la nota grave en el tiempo 1 y el resto del acorde en los otros tiempos. En 3/4 sale un vals: «bum-chas-chas».",
                          visual: .sound(SoundClip(notes: [48, 52, 55, 52, 55, 48, 52, 55, 52, 55], length: 0.35, gap: 0.42, chordSize: 1), low: 36)),
                IntroPage(title: "Bajo Alberti",
                          text: "Las notas del acorde en el orden grave-agudo-medio-agudo, seguidas y suaves. Mozart lo usa muchísimo: lo oirás en la Sonata facile (K. 545) de la biblioteca.",
                          visual: .hands(HandClips.alberti)),
            ],
            exercise: .quiz([
                q("Escucha: ¿qué patrón es?", ["Bajo Alberti", "Bajo y acorde (vals)"], 0,
                  sound: SoundClip(notes: [48, 55, 52, 55, 48, 55, 52, 55], velocity: 75, length: 0.2, gap: 0.2)),
                q("Escucha: ¿qué patrón es?", ["Bajo Alberti", "Bajo y acorde (vals)"], 1,
                  sound: SoundClip(notes: [48, 52, 55, 52, 55, 48, 52, 55, 52, 55], length: 0.35, gap: 0.42)),
                q("El bajo Alberti va en orden…", ["Grave-agudo-medio-agudo", "Agudo-grave-agudo-grave", "Todas a la vez"], 0),
                q("¿Qué mano suele acompañar?", ["La izquierda", "La derecha"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "c-septima", title: "Acordes de séptima", subtitle: "G7 y la tensión que pide resolver",
            symbol: "7.square.fill",
            pages: [
                IntroPage(title: "Una nota más",
                          text: "Añade una tecla sí-una no más al acorde: sol-si-re + fa = G7. Suena con tensión, como una pregunta que pide respuesta.",
                          visual: .chord(.treble, [-3, -1, 1, 3], arpeggio: false)),
                IntroPage(title: "La respuesta: do",
                          text: "Después de G7 el oído quiere ir a do. Ese movimiento (G7 → C) es el final más típico de la música: lo oirás al acabar muchísimas piezas.",
                          visual: .sound(chords([G7, [55, 60, 64, 64]], each: 1.3), low: 48)),
            ],
            exercise: .buildChord([
                ChordTarget(name: "G7", midis: G7), ChordTarget(name: "C", midis: C),
                ChordTarget(name: "G7", midis: G7), ChordTarget(name: "C", midis: C),
            ]), questions: 4),

        FoundationLesson(
            id: "c-menores", title: "Acordes menores", subtitle: "La menor, re menor y mi menor",
            symbol: "moon.stars.fill",
            pages: [
                IntroPage(title: "Los menores de las teclas blancas",
                          text: "Con la regla «una sí, una no» desde re, mi y la salen acordes menores: re-fa-la (Dm), mi-sol-si (Em) y la-do-mi (Am). Suenan más tristes que do, fa y sol.",
                          visual: .sound(chords([Dm, Em, Am]), low: 60)),
                IntroPage(title: "Los seis acordes de do mayor",
                          text: "Con do, re menor, mi menor, fa, sol y la menor puedes acompañar casi cualquier canción en do. El séptimo (si-re-fa) es disminuido: suena tenso y se usa poco al empezar.",
                          visual: .sound(chords([C, Dm, Em, F, G, Am]), low: 60)),
            ],
            exercise: .buildChord([
                ChordTarget(name: "Am", midis: Am), ChordTarget(name: "Dm", midis: Dm), ChordTarget(name: "Em", midis: Em),
                ChordTarget(name: "Am", midis: Am), ChordTarget(name: "Em", midis: Em), ChordTarget(name: "Dm", midis: Dm),
            ]), questions: 6),
        FoundationLesson(
            id: "c-cadencias", title: "Cadencias", subtitle: "Cómo termina una frase",
            symbol: "period",
            pages: [
                IntroPage(title: "El punto final",
                          text: "Una cadencia es el final de una frase, como un punto. La más fuerte es sol → do (V → I): suena a «se acabó». Muchísimas piezas terminan así.",
                          visual: .sound(chords([G, C], each: 1.2), low: 60)),
                IntroPage(title: "La coma y la pregunta",
                          text: "Si la frase acaba en sol (do → sol), suena a coma o a pregunta: pide continuar. Fa → do suena a «amén», más suave. Escúchalas y fíjate en dónde terminan las frases de tus piezas.",
                          visual: .sound(chords([C, G, F, C], each: 1.1), low: 60)),
            ],
            exercise: .quiz([
                q("Escucha: ¿suena a final o a pregunta?", ["Final", "Pregunta"], 0, sound: chords([F, G, C], each: 1.0)),
                q("Escucha: ¿suena a final o a pregunta?", ["Final", "Pregunta"], 1, sound: chords([C, F, G], each: 1.0)),
                q("La cadencia más típica para terminar es…", ["Sol → do", "Do → sol", "Do → re"], 0),
                q("Fa → do suena a…", ["Amén, final suave", "Pregunta", "Error"], 0),
            ]), questions: 4),
    ]

    // MARK: Escalas y armaduras

    static let scales: [FoundationLesson] = [
        FoundationLesson(
            id: "c-sol-mayor", title: "Sol mayor", subtitle: "La escala con fa sostenido",
            symbol: "number",
            pages: [
                IntroPage(title: "El patrón desde sol",
                          text: "Si haces el patrón de la escala mayor (T T S T T T S) desde sol, el séptimo paso no cae en fa sino en fa sostenido, la tecla negra. Escucha cómo suena «bien» con el fa♯.",
                          visual: .sound(SoundClip(notes: [55, 57, 59, 60, 62, 64, 66, 67], length: 0.4, gap: 0.35), low: 48)),
                IntroPage(title: "Y si tocas fa normal…",
                          text: "Con el fa blanco la escala suena rara al final, ¿verdad? Por eso las piezas en sol mayor llevan un ♯ en la línea del fa al principio de cada pentagrama.",
                          visual: .sound(SoundClip(notes: [55, 57, 59, 60, 62, 64, 65, 67], length: 0.4, gap: 0.35), low: 48)),
            ],
            exercise: .quiz([
                q("¿Qué alteración tiene sol mayor?", ["Fa♯", "Si♭", "Ninguna"], 0),
                q("Escucha: ¿está bien la escala de sol mayor?", ["Sí", "No, el fa suena mal"], 1,
                  sound: SoundClip(notes: [55, 57, 59, 60, 62, 64, 65, 67], length: 0.35, gap: 0.3)),
                q("Escucha: ¿está bien la escala de sol mayor?", ["Sí", "No, el fa suena mal"], 0,
                  sound: SoundClip(notes: [55, 57, 59, 60, 62, 64, 66, 67], length: 0.35, gap: 0.3)),
                q("¿Qué tecla es fa♯?", ["La negra a la derecha del fa", "La negra a la izquierda del fa", "El sol"], 0, keys: [66]),
            ]), questions: 4),
        FoundationLesson(
            id: "c-fa-mayor", title: "Fa mayor", subtitle: "La escala con si bemol",
            symbol: "b.circle",
            pages: [
                IntroPage(title: "El patrón desde fa",
                          text: "Desde fa, el cuarto paso tiene que estar a un semitono del tercero (la). Por eso no es si sino si bemol. Fa mayor lleva un ♭.",
                          visual: .sound(SoundClip(notes: [53, 55, 57, 58, 60, 62, 64, 65], length: 0.4, gap: 0.35), low: 48)),
                IntroPage(title: "Dedos en fa mayor",
                          text: "Con la mano derecha: 1-2-3-4 (fa-sol-la-si♭), pasas el pulgar al do y sigues 1-2-3-4 hasta el fa. El 4 cae en la tecla negra.",
                          visual: .fingers(low: 48, keys: [53, 55, 57, 58, 60, 62, 64, 65], fingers: [1, 2, 3, 4, 1, 2, 3, 4])),
            ],
            exercise: .quiz([
                q("¿Qué alteración tiene fa mayor?", ["Si♭", "Fa♯", "Do♯"], 0),
                q("¿Qué tecla es si♭?", ["La negra a la izquierda del si", "La negra a la derecha del si", "El do"], 0, keys: [70]),
                q("Escucha: ¿está bien la escala de fa mayor?", ["Sí", "No, el si suena mal"], 1,
                  sound: SoundClip(notes: [53, 55, 57, 59, 60, 62, 64, 65], length: 0.35, gap: 0.3)),
                q("Escucha: ¿está bien la escala de fa mayor?", ["Sí", "No, el si suena mal"], 0,
                  sound: SoundClip(notes: [53, 55, 57, 58, 60, 62, 64, 65], length: 0.35, gap: 0.3)),
            ]), questions: 4),
        FoundationLesson(
            id: "c-armadura", title: "La armadura", subtitle: "Los sostenidos y bemoles del principio",
            symbol: "key.fill",
            pages: [
                IntroPage(title: "Alteraciones para toda la pieza",
                          text: "En vez de poner ♯ en cada fa, se pone una vez al principio de cada pentagrama, junto a la clave: es la armadura. Vale para todos los fa de la pieza, en cualquier octava.",
                          visual: .symbols([MusicSymbol(glyph: Glyph.sharp, name: "1 sostenido (fa♯)", meaning: "Sol mayor o mi menor"),
                                            MusicSymbol(glyph: Glyph.flat, name: "1 bemol (si♭)", meaning: "Fa mayor o re menor")])),
                IntroPage(title: "Alteraciones accidentales",
                          text: "Si aparece un ♯, ♭ o ♮ junto a una nota en medio de la pieza, solo vale hasta el final de ese compás. En el compás siguiente se vuelve a la armadura.",
                          visual: .symbols([MusicSymbol(glyph: Glyph.natural, name: "Becuadro", meaning: "Anula la alteración en ese compás")])),
            ],
            exercise: .quiz([
                q("La armadura vale…", ["Para toda la pieza", "Solo un compás", "Solo una nota"], 0),
                q("Una alteración en medio del compás vale…", ["Hasta el final del compás", "Para toda la pieza", "Solo esa octava para siempre"], 0),
                q("Armadura con un ♯: ¿qué tonalidad mayor?", ["Sol mayor", "Fa mayor", "Do mayor"], 0, glyph: Glyph.sharp),
                q("Armadura con un ♭: ¿qué tonalidad mayor?", ["Sol mayor", "Fa mayor", "Re mayor"], 1, glyph: Glyph.flat),
                q("Sin nada en la armadura, la pieza suele estar en…", ["Do mayor o la menor", "Sol mayor", "Fa mayor"], 0),
            ]), questions: 5),
        FoundationLesson(
            id: "c-menor", title: "La escala menor", subtitle: "La menor, la hermana de do mayor",
            symbol: "moon.fill",
            pages: [
                IntroPage(title: "Las mismas teclas, otro color",
                          text: "Toca solo teclas blancas pero empezando y acabando en la: es la escala de la menor. Suena más triste o misteriosa que do mayor, aunque usa las mismas notas.",
                          visual: .sound(SoundClip(notes: [57, 59, 60, 62, 64, 65, 67, 69], length: 0.4, gap: 0.35), low: 48)),
                IntroPage(title: "Relativas",
                          text: "Do mayor y la menor comparten armadura (ninguna alteración): son relativas. Cada tonalidad mayor tiene su relativa menor tres semitonos por debajo: sol mayor ↔ mi menor, fa mayor ↔ re menor.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("Escucha: ¿escala mayor o menor?", ["Mayor", "Menor"], 1,
                  sound: SoundClip(notes: [57, 59, 60, 62, 64, 65, 67, 69], length: 0.35, gap: 0.3)),
                q("Escucha: ¿escala mayor o menor?", ["Mayor", "Menor"], 0,
                  sound: SoundClip(notes: [60, 62, 64, 65, 67, 69, 71, 72], length: 0.35, gap: 0.3)),
                q("¿Cuál es la relativa menor de do mayor?", ["La menor", "Do menor", "Mi menor"], 0),
                q("¿Cuál es la relativa menor de sol mayor?", ["Mi menor", "Re menor", "Sol menor"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "c-quintas", title: "El círculo de quintas", subtitle: "El mapa de todas las tonalidades",
            symbol: "circle.dashed",
            pages: [
                IntroPage(title: "De quinta en quinta",
                          text: "Empieza en do y sube de quinta en quinta: do, sol, re, la, mi… Cada paso añade un sostenido: sol mayor tiene 1, re mayor 2 (fa♯ y do♯), la mayor 3…",
                          visual: .sound(SoundClip(notes: [48, 55, 62, 69, 76], length: 0.6, gap: 0.55), low: 48)),
                IntroPage(title: "Y hacia el otro lado",
                          text: "Bajando de quinta en quinta desde do: fa, si♭, mi♭… Cada paso añade un bemol: fa mayor 1, si♭ mayor 2. Las tonalidades vecinas en el círculo comparten casi todas las notas.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Cuántos sostenidos tiene re mayor?", ["1", "2", "3"], 1),
                q("Después de do, sol, re… sigue…", ["La", "Mi", "Fa"], 0),
                q("¿Cuántos bemoles tiene si♭ mayor?", ["1", "2", "3"], 1),
                q("Subir una quinta desde do lleva a…", ["Sol", "Fa", "Mi"], 0),
            ]), questions: 4),

        FoundationLesson(
            id: "c-re-mayor", title: "Re mayor", subtitle: "Dos sostenidos: fa♯ y do♯",
            symbol: "number.circle",
            pages: [
                IntroPage(title: "El patrón desde re",
                          text: "Haz el patrón de la escala mayor (T T S T T T S) desde re y salen dos teclas negras: fa♯ y do♯. Es la tonalidad de la Musette de Bach de la biblioteca.",
                          visual: .hands(HandClip("Escala de re mayor · mano derecha", bpm: 80,
                                                  right: "re4:1:1 mi4:1:2 fa#4:1:3 sol4:1:1 la4:1:2 si4:1:3 do#5:1:4 re5:2:5",
                                                  tips: [ClipTip(beat: 0, text: "Misma digitación que do: 1-2-3, pasa el pulgar, 1-2-3-4-5."),
                                                         ClipTip(beat: 2, text: "El 3 en la tecla negra (fa♯): la mano un poco más adentro.")]))),
            ],
            exercise: .quiz([
                q("¿Cuántos sostenidos tiene re mayor?", ["1", "2", "3"], 1),
                q("¿Cuáles son?", ["Fa♯ y do♯", "Fa♯ y sol♯", "Do♯ y re♯"], 0),
                q("Escucha: ¿está bien la escala de re mayor?", ["Sí", "No, falla una nota"], 1,
                  sound: SoundClip(notes: [62, 64, 66, 67, 69, 71, 72, 74], length: 0.35, gap: 0.3)),
                q("Escucha: ¿está bien la escala de re mayor?", ["Sí", "No, falla una nota"], 0,
                  sound: SoundClip(notes: [62, 64, 66, 67, 69, 71, 73, 74], length: 0.35, gap: 0.3)),
            ]), questions: 4),
        FoundationLesson(
            id: "c-menor-armonica", title: "La menor armónica", subtitle: "El sol♯ que da sabor",
            symbol: "sparkle",
            pages: [
                IntroPage(title: "Subir la séptima",
                          text: "En la menor natural el séptimo paso es sol. Si lo subes a sol♯, la escala se vuelve «armónica»: suena más intensa, casi oriental, y el sol♯ empuja con fuerza hacia el la.",
                          visual: .sound(SoundClip(notes: [57, 59, 60, 62, 64, 65, 68, 69], length: 0.4, gap: 0.35), low: 48)),
                IntroPage(title: "Por qué se usa",
                          text: "Ese sol♯ es la nota del acorde de mi mayor, que lleva a la menor igual que sol lleva a do. Por eso, en piezas en la menor (como Para Elisa), verás sol♯ todo el rato aunque no esté en la armadura.",
                          visual: .sound(SoundClip(notes: [64, 68, 71, 57, 60, 64], together: false, length: 0.8, gap: 0.6, chordSize: 3), low: 48)),
            ],
            exercise: .quiz([
                q("¿Qué nota cambia en la menor armónica?", ["Sol pasa a sol♯", "Fa pasa a fa♯", "Do pasa a do♯"], 0),
                q("Escucha: ¿natural o armónica?", ["Natural", "Armónica"], 1,
                  sound: SoundClip(notes: [57, 59, 60, 62, 64, 65, 68, 69], length: 0.35, gap: 0.3)),
                q("Escucha: ¿natural o armónica?", ["Natural", "Armónica"], 0,
                  sound: SoundClip(notes: [57, 59, 60, 62, 64, 65, 67, 69], length: 0.35, gap: 0.3)),
                q("¿En qué pieza famosa sale mucho el sol♯?", ["Para Elisa", "Minueto en sol", "Marcha del soldado"], 0),
            ]), questions: 4),
    ]

    // MARK: Oído

    static let ear: [FoundationLesson] = [
        FoundationLesson(
            id: "c-oido-intervalos", title: "Intervalos de oído", subtitle: "Segunda, tercera, quinta y octava",
            symbol: "ear",
            pages: [
                IntroPage(title: "Asocia cada intervalo a una canción",
                          text: "El truco de los músicos: una segunda suena como el principio de «Cumpleaños feliz» (cum-ple). Una quinta, como el principio de «Estrellita». Una octava, como «Somewhere over the rainbow». Escúchalas.",
                          visual: .sound(SoundClip(notes: [60, 62, 60, 64, 60, 67, 60, 72], length: 0.45, gap: 0.5), low: 60)),
            ],
            exercise: .quiz([
                q("¿Qué intervalo es?", ["Segunda", "Tercera", "Quinta", "Octava"], 2, sound: SoundClip(notes: [60, 67], gap: 0.7)),
                q("¿Qué intervalo es?", ["Segunda", "Tercera", "Quinta", "Octava"], 0, sound: SoundClip(notes: [62, 64], gap: 0.7)),
                q("¿Qué intervalo es?", ["Segunda", "Tercera", "Quinta", "Octava"], 3, sound: SoundClip(notes: [57, 69], gap: 0.7)),
                q("¿Qué intervalo es?", ["Segunda", "Tercera", "Quinta", "Octava"], 1, sound: SoundClip(notes: [60, 64], gap: 0.7)),
                q("¿Qué intervalo es?", ["Segunda", "Tercera", "Quinta", "Octava"], 2, sound: SoundClip(notes: [62, 69], gap: 0.7)),
                q("¿Qué intervalo es?", ["Segunda", "Tercera", "Quinta", "Octava"], 1, sound: SoundClip(notes: [65, 69], gap: 0.7)),
            ]), questions: 6),
        FoundationLesson(
            id: "c-oido-ritmo", title: "Dictado de ritmo", subtitle: "Escucha y elige",
            symbol: "ear.badge.waveform",
            pages: [
                IntroPage(title: "Escuchar duraciones",
                          text: "Escucharás un compás de 4 tiempos y tendrás que elegir cuál es. Cuenta mentalmente 1-2-3-4: las negras caen en cada número, las blancas duran dos, las corcheas van de dos en dos.",
                          visual: .sound(rhythm([1, 1, 2]), low: 60)),
            ],
            exercise: .quiz([
                q("¿Qué ritmo has oído?", ["Negra · negra · blanca", "Blanca · negra · negra", "Cuatro negras"], 0, sound: rhythm([1, 1, 2])),
                q("¿Qué ritmo has oído?", ["Negra · negra · blanca", "Blanca · negra · negra", "Cuatro negras"], 1, sound: rhythm([2, 1, 1])),
                q("¿Qué ritmo has oído?", ["Dos corcheas · negra · blanca", "Cuatro negras", "Redonda"], 0, sound: rhythm([0.5, 0.5, 1, 2])),
                q("¿Qué ritmo has oído?", ["Blanca con puntillo · negra", "Dos blancas", "Negra · blanca con puntillo"], 0, sound: rhythm([3, 1])),
                q("¿Qué ritmo has oído?", ["Negra con puntillo · corchea · blanca", "Negra · negra · blanca", "Dos blancas"], 0, sound: rhythm([1.5, 0.5, 2])),
            ]), questions: 5),
        FoundationLesson(
            id: "c-oido-melodia", title: "¿Qué melodía es?", subtitle: "Sube, baja o salta",
            symbol: "waveform.path.ecg",
            pages: [
                IntroPage(title: "Seguir la forma",
                          text: "No hace falta saber el nombre de cada nota: fíjate si la melodía sube, baja, repite o salta. Escucharás tres o cuatro notas y elegirás cuáles son.",
                          visual: .sound(SoundClip(notes: [60, 62, 64, 62, 60], length: 0.45, gap: 0.45), low: 60)),
            ],
            exercise: .quiz([
                q("¿Qué has oído?", ["Do-re-mi", "Mi-re-do", "Do-mi-sol"], 0, sound: SoundClip(notes: [60, 62, 64], gap: 0.5)),
                q("¿Qué has oído?", ["Do-re-mi", "Mi-re-do", "Do-do-do"], 1, sound: SoundClip(notes: [64, 62, 60], gap: 0.5)),
                q("¿Qué has oído?", ["Do-re-mi", "Do-mi-sol", "Sol-mi-do"], 1, sound: SoundClip(notes: [60, 64, 67], gap: 0.5)),
                q("¿Qué has oído?", ["Sol-sol-la-sol", "Do-re-mi-fa", "Mi-mi-fa-sol"], 2, sound: SoundClip(notes: [64, 64, 65, 67], gap: 0.5)),
                q("¿Qué has oído?", ["Do-sol-do", "Do-re-do", "Sol-do-sol"], 0, sound: SoundClip(notes: [60, 67, 72], gap: 0.5)),
            ]), questions: 5),

        FoundationLesson(
            id: "c-oido-acordes", title: "Acordes de oído", subtitle: "Mayor, menor o disminuido",
            symbol: "ear.trianglebadge.exclamationmark",
            pages: [
                IntroPage(title: "Tres colores",
                          text: "Mayor suena luminoso, menor triste y disminuido tenso, como de película de suspense. Escucha los tres sobre do.",
                          visual: .sound(chords([[60, 64, 67], [60, 63, 67], [60, 63, 66]], each: 1.4), low: 60)),
            ],
            exercise: .quiz([
                q("¿Qué acorde es?", ["Mayor", "Menor", "Disminuido"], 0, sound: SoundClip(notes: [62, 66, 69], together: true, length: 1.4)),
                q("¿Qué acorde es?", ["Mayor", "Menor", "Disminuido"], 1, sound: SoundClip(notes: [64, 67, 71], together: true, length: 1.4)),
                q("¿Qué acorde es?", ["Mayor", "Menor", "Disminuido"], 2, sound: SoundClip(notes: [59, 62, 65], together: true, length: 1.4)),
                q("¿Qué acorde es?", ["Mayor", "Menor", "Disminuido"], 1, sound: SoundClip(notes: [57, 60, 64], together: true, length: 1.4)),
                q("¿Qué acorde es?", ["Mayor", "Menor", "Disminuido"], 0, sound: SoundClip(notes: [65, 69, 72], together: true, length: 1.4)),
            ]), questions: 5),
        FoundationLesson(
            id: "c-expresion", title: "Tocar con expresión", subtitle: "Frases que respiran",
            symbol: "wind",
            pages: [
                IntroPage(title: "La música habla en frases",
                          text: "Igual que al hablar, una frase musical crece hacia su nota más importante y luego se relaja. Toca un poco más fuerte hacia el punto alto y suaviza al final de la frase.",
                          visual: .sound(SoundClip(notes: [60, 62, 64, 65, 67, 65, 64, 62, 60], velocity: 70, length: 0.5, gap: 0.45), low: 60)),
                IntroPage(title: "Respira entre frases",
                          text: "Al final de cada frase deja un instante mínimo, como quien respira antes de seguir hablando. Y canta la melodía: si sabes cantarla con intención, tus dedos la imitarán.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("Una frase suele…", ["Crecer hacia su punto alto y relajarse", "Ir siempre igual de fuerte", "Acelerar todo el rato"], 0),
                q("Al final de una frase…", ["Suavizas y respiras", "Haces un golpe fuerte", "Aceleras"], 0),
                q("¿Qué ayuda a tocar con expresión?", ["Cantar la melodía", "Tocar más rápido", "No mirar la partitura"], 0),
            ]), questions: 3),
    ]

    // MARK: Improvisar

    static let improvise: [FoundationLesson] = [
        FoundationLesson(
            id: "c-negras", title: "Improvisar con las teclas negras", subtitle: "Imposible que suene mal",
            symbol: "pianokeys.inverse",
            pages: [
                IntroPage(title: "La escala pentatónica",
                          text: "Las cinco teclas negras forman una escala pentatónica: la de la música china, la del blues y la de muchísimas canciones. Como no tiene semitonos, toques lo que toques, suena bien.",
                          visual: .sound(SoundClip(notes: [61, 63, 66, 68, 70, 73], length: 0.4, gap: 0.35), low: 60)),
                IntroPage(title: "Pruébalo",
                          text: "Toca en tu piano solo negras: pasos cortos, alguna nota larga, repite pequeñas ideas. Termina en el fa♯ y sonará a final. Si quieres acompañarte, la izquierda puede tocar fa♯ y do♯ graves juntos.",
                          visual: .sound(SoundClip(notes: [66, 68, 70, 68, 66, 63, 66, 61, 63, 66], length: 0.35, gap: 0.3), low: 60)),
            ],
            exercise: .quiz([
                q("¿Cuántas teclas negras hay en cada octava?", ["5", "7", "12"], 0, keys: [61, 63, 66, 68, 70]),
                q("¿Cómo se llama una escala de 5 notas?", ["Pentatónica", "Cromática", "Menor"], 0),
                q("¿Por qué la pentatónica suena bien siempre?", ["No tiene semitonos que choquen", "Es más aguda", "Tiene más notas"], 0),
                q("¿Qué nota de las negras suena a final?", ["Fa♯", "La♯", "Ninguna"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "c-blues", title: "Tu primer blues", subtitle: "12 compases y la escala de blues",
            symbol: "guitars.fill",
            pages: [
                IntroPage(title: "Los 12 compases",
                          text: "El blues repite siempre el mismo esquema de 12 compases con tres acordes: 4 de do, 2 de fa, 2 de do, 1 de sol, 1 de fa, 2 de do. Con la izquierda tocando esos acordes ya tienes la base.",
                          visual: .sound(chords([[48, 52, 55], [48, 52, 55], [53, 57, 60], [48, 52, 55], [55, 59, 62], [53, 57, 60], [48, 52, 55]], each: 0.8), low: 48)),
                IntroPage(title: "La escala de blues",
                          text: "Do, mi♭, fa, fa♯, sol, si♭ y do. Con la derecha toca estas notas encima de la base: frases cortas, repítelas y deja huecos. La «nota azul» (fa♯) da el sabor.",
                          visual: .sound(SoundClip(notes: [60, 63, 65, 66, 67, 70, 72], length: 0.4, gap: 0.35), low: 60)),
            ],
            exercise: .quiz([
                q("¿Cuántos compases tiene el blues clásico?", ["8", "12", "16"], 1),
                q("¿Cuántos acordes usa?", ["2", "3", "5"], 1),
                q("¿Qué nota NO está en la escala de blues de do?", ["Mi♭", "Fa♯", "Re"], 2),
                q("Escucha: ¿escala de blues o escala mayor?", ["Blues", "Mayor"], 0,
                  sound: SoundClip(notes: [60, 63, 65, 66, 67, 70, 72], length: 0.35, gap: 0.3)),
            ]), questions: 4),
    ]

    // MARK: Componer

    static var composeSection: LessonSection {
        LessonSection(id: "componer", title: "Aprende a componer", symbol: "pencil.and.scribble",
                      footer: "Motivos, frases, acordes, forma y emoción. Cada clase acaba con algo para probar en el Estudio de composición.",
                      lessons: compose)
    }

    static let compose: [FoundationLesson] = [
        FoundationLesson(
            id: "comp-motivo", title: "El motivo", subtitle: "Una idea pequeña que se recuerda",
            symbol: "sparkle",
            pages: [
                IntroPage(title: "Todo empieza con 3 o 4 notas",
                          text: "Un motivo es una idea musical muy corta con un ritmo reconocible. La Quinta de Beethoven empieza con cuatro notas: «ta-ta-ta-taaan». Con eso construyó una sinfonía entera.",
                          visual: .sound(SoundClip(notes: [67, 67, 67, 63], length: 0.25, durations: [0.22, 0.22, 0.22, 1.2]), low: 60)),
                IntroPage(title: "Repetir y variar",
                          text: "El truco de los compositores: repetir el motivo, y luego repetirlo cambiando algo (más agudo, más grave, otro final). Escucha el mismo motivo subiendo un escalón.",
                          visual: .sound(SoundClip(notes: [60, 62, 64, 60, 62, 64, 65, 67, 64, 65, 67], length: 0.3,
                                                   durations: [0.3, 0.3, 0.6, 0.3, 0.3, 0.6, 0.3, 0.3, 0.6, 0.3, 0.3]), low: 60)),
                IntroPage(title: "Pruébalo",
                          text: "En el Estudio (Aprender › Componer), escribe un motivo de 3-4 notas y repítelo dos veces: una igual y otra cambiando la última nota.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Qué es un motivo?", ["Una idea corta y reconocible", "La pieza entera", "Un acorde largo"], 0),
                q("¿Qué hacen los compositores con un motivo?", ["Lo repiten y lo varían", "Lo usan una sola vez", "Lo tocan siempre igual"], 0),
                q("Escucha: ¿se repite el motivo?", ["Sí, con variación", "No, son ideas distintas"], 0,
                  sound: SoundClip(notes: [67, 64, 67, 69, 67, 64, 67, 72], length: 0.3, gap: 0.32)),
                q("¿Cuántas notas suele tener un motivo?", ["De 2 a 6", "Más de 30", "Solo 1"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "comp-pregunta", title: "Pregunta y respuesta", subtitle: "Cómo se construye una frase",
            symbol: "bubble.left.and.bubble.right.fill",
            pages: [
                IntroPage(title: "La pregunta",
                          text: "Una melodía suele tener dos mitades. La primera (pregunta) acaba en una nota que deja en suspenso, normalmente sobre el acorde V (sol en do mayor).",
                          visual: .sound(SoundClip(notes: [60, 64, 67, 65, 64, 62], length: 0.4, durations: [0.4, 0.4, 0.4, 0.4, 0.4, 1.2]), low: 60)),
                IntroPage(title: "La respuesta",
                          text: "La segunda mitad (respuesta) empieza igual o parecido y termina en la tónica (do): cierra la frase. Pregunta + respuesta = una frase completa de 8 compases.",
                          visual: .sound(SoundClip(notes: [60, 64, 67, 65, 64, 62, 60, 64, 67, 65, 62, 60], length: 0.4,
                                                   durations: [0.4, 0.4, 0.4, 0.4, 0.4, 1.2, 0.4, 0.4, 0.4, 0.4, 0.4, 1.2]), low: 60)),
                IntroPage(title: "Pruébalo",
                          text: "En el Estudio pon 8 compases: que el compás 4 tenga el acorde V y el 8 el I. Haz que la melodía del 5 empiece como la del 1.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("Escucha: ¿pregunta o respuesta?", ["Pregunta (queda abierta)", "Respuesta (cierra)"], 0,
                  sound: SoundClip(notes: [60, 62, 64, 65, 67], length: 0.4, durations: [0.4, 0.4, 0.4, 0.4, 1.2])),
                q("Escucha: ¿pregunta o respuesta?", ["Pregunta (queda abierta)", "Respuesta (cierra)"], 1,
                  sound: SoundClip(notes: [67, 65, 64, 62, 60], length: 0.4, durations: [0.4, 0.4, 0.4, 0.4, 1.2])),
                q("¿En qué acaba normalmente la respuesta?", ["En la tónica", "En el acorde V", "En un silencio"], 0),
                q("La respuesta suele empezar…", ["Igual o parecido a la pregunta", "Con algo totalmente distinto"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "comp-melodia-acordes", title: "Melodía sobre acordes", subtitle: "Qué notas encajan en cada compás",
            symbol: "square.stack.3d.up",
            pages: [
                IntroPage(title: "Notas del acorde en los tiempos fuertes",
                          text: "Si el compás tiene el acorde de do (do-mi-sol), pon una de esas notas en el tiempo 1. Así melodía y acompañamiento encajan siempre.",
                          visual: .sound(SoundClip(notes: [48, 64, 65, 67, 65], length: 0.45, durations: [0, 0.5, 0.5, 0.5, 0.5]), low: 48)),
                IntroPage(title: "Notas de paso",
                          text: "Entre dos notas del acorde puedes pasar por las de en medio (notas de paso): mi-fa-sol sobre do suena bien porque el fa va de paso, en tiempo débil.",
                          visual: .none),
                IntroPage(title: "Pruébalo",
                          text: "En el Estudio, en cada compás empieza con una nota del acorde que está escrito encima. El análisis del profe te dirá si encajan.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("Sobre el acorde de do, ¿qué nota va mejor en el tiempo 1?", ["Mi", "Fa", "Si"], 0),
                q("Sobre el acorde de sol (sol-si-re), ¿qué nota encaja en el tiempo 1?", ["Re", "Do", "Fa"], 0),
                q("¿Qué es una nota de paso?", ["Una nota entre dos del acorde, en tiempo débil", "Una nota muy larga", "Un acorde"], 0),
                q("¿Dónde conviene poner las notas del acorde?", ["En los tiempos fuertes", "Nunca", "Solo al final"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "comp-progresiones", title: "Progresiones que funcionan", subtitle: "Los caminos de acordes más usados",
            symbol: "point.3.connected.trianglepath.dotted",
            pages: [
                IntroPage(title: "I – V – vi – IV",
                          text: "Do – Sol – La m – Fa. La progresión del pop: luminosa y emotiva a la vez. En el Estudio está en «Progresiones».",
                          visual: .sound(chords([C, [59, 62, 67], [57, 60, 64], [57, 60, 65]], each: 0.9), low: 48)),
                IntroPage(title: "I – IV – V – I",
                          text: "Do – Fa – Sol – Do. La clásica: sale de casa, se aleja, crea tensión y vuelve. Perfecta para terminar.",
                          visual: .sound(chords([C, [60, 65, 69], [59, 62, 67], C], each: 0.9), low: 48)),
                IntroPage(title: "vi – IV – I – V",
                          text: "La m – Fa – Do – Sol. La misma familia de acordes empezando por el menor: suena más melancólica.",
                          visual: .sound(chords([[57, 60, 64], [57, 60, 65], C, [59, 62, 67]], each: 0.9), low: 48)),
            ],
            exercise: .quiz([
                q("Escucha: ¿suena a final cerrado?", ["Sí", "No, queda abierta"], 0, sound: chords([C, F, G, C], each: 0.8)),
                q("Escucha: ¿empieza alegre o melancólica?", ["Alegre", "Melancólica"], 1, sound: chords([Am, F, C, G], each: 0.8)),
                q("I – V – vi – IV en do mayor es…", ["Do – Sol – La m – Fa", "Do – Fa – Sol – Do", "La m – Fa – Do – Sol"], 0),
                q("¿Qué acorde crea más tensión antes de volver a casa?", ["El V", "El I", "El vi"], 0),
            ]), questions: 4),
        FoundationLesson(
            id: "comp-forma", title: "La forma", subtitle: "A, B y vuelta a A",
            symbol: "rectangle.split.3x1",
            pages: [
                IntroPage(title: "Contraste y regreso",
                          text: "Casi toda la música alterna lo conocido y lo nuevo. Forma ABA: una parte A, una B distinta (otros acordes, otro registro, otro ritmo) y vuelta a A. El oyente disfruta reconociendo el regreso.",
                          visual: .none),
                IntroPage(title: "Estrofa y estribillo",
                          text: "En las canciones: estrofa (cuenta), estribillo (lo que se canta, más agudo y pegadizo), estrofa, estribillo… y un puente distinto antes del último estribillo.",
                          visual: .none),
                IntroPage(title: "Pruébalo",
                          text: "Haz una parte A de 8 compases en el Estudio. Luego crea otra composición como parte B: en menor o con otra progresión. Al tocarlas A-B-A verás el efecto.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Qué es la forma ABA?", ["Parte A, parte distinta B y vuelta a A", "Tres partes iguales", "Solo dos notas"], 0),
                q("¿Cómo haces que B contraste?", ["Cambiando acordes, ritmo o registro", "Tocando lo mismo más rápido", "No se puede"], 0),
                q("En una canción, ¿qué parte suele ser más pegadiza?", ["El estribillo", "La estrofa", "El final"], 0),
            ]), questions: 3),
        FoundationLesson(
            id: "comp-ritmo", title: "El ritmo da carácter", subtitle: "Mismas notas, otra música",
            symbol: "metronome",
            pages: [
                IntroPage(title: "Marcha",
                          text: "Las mismas notas con ritmo de puntillo (largo-corto) suenan a marcha.",
                          visual: .sound(SoundClip(notes: [60, 64, 67, 64, 60], length: 0.3, durations: [0.45, 0.15, 0.45, 0.15, 0.8]), low: 60)),
                IntroPage(title: "Vals",
                          text: "En 3, con la primera nota larga, suenan a vals.",
                          visual: .sound(SoundClip(notes: [60, 64, 67, 64, 60], length: 0.4, durations: [0.8, 0.4, 0.8, 0.4, 1.2]), low: 60)),
                IntroPage(title: "Balada",
                          text: "Lentas y largas, suenan a balada. Antes de escribir notas, decide el carácter y elige el ritmo.",
                          visual: .sound(SoundClip(notes: [60, 64, 67, 64, 60], length: 1.0, gap: 1.0), low: 60)),
            ],
            exercise: .quiz([
                q("Escucha: ¿qué carácter tiene?", ["Marcha", "Balada"], 0,
                  sound: SoundClip(notes: [67, 67, 69, 67, 72], length: 0.25, durations: [0.4, 0.13, 0.4, 0.13, 0.8])),
                q("Escucha: ¿qué carácter tiene?", ["Marcha", "Balada"], 1,
                  sound: SoundClip(notes: [67, 69, 67, 64], length: 1.0, gap: 1.0)),
                q("¿Qué conviene decidir antes de escribir notas?", ["El carácter y el ritmo", "El título", "Nada"], 0),
            ]), questions: 3),
        FoundationLesson(
            id: "comp-acompanar", title: "Elige el acompañamiento", subtitle: "La mano izquierda pinta el fondo",
            symbol: "hands.sparkles.fill",
            pages: [
                IntroPage(title: "Cuatro fondos",
                          text: "Acorde largo (tranquilo), bajo y acorde (vals o pop), bajo Alberti (clásico, fluido) y arpegio (romántico). En el Estudio los cambias en «Acompañamiento» y oyes la diferencia al momento.",
                          visual: .hands(HandClips.alberti)),
                IntroPage(title: "El truco",
                          text: "Cuanto más se mueve la melodía, más quieto el acompañamiento, y al revés. Si la melodía tiene notas largas, un arpegio le da vida.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Qué acompañamiento es más clásico y fluido?", ["Bajo Alberti", "Acorde largo"], 0),
                q("Melodía con muchas notas rápidas. ¿Qué fondo?", ["Algo tranquilo, como acordes largos", "Un arpegio muy rápido"], 0),
                q("Melodía de notas largas. ¿Qué fondo?", ["Un arpegio que le dé movimiento", "Nada"], 0),
            ]), questions: 3),
        FoundationLesson(
            id: "comp-emocion", title: "Emoción", subtitle: "Mayor, menor, tempo y registro",
            symbol: "heart.fill",
            pages: [
                IntroPage(title: "Las cuatro palancas",
                          text: "Mayor suena luminoso; menor, triste o misterioso. Tempo rápido da energía; lento, calma. Registro agudo es ligero; grave, oscuro. Combínalas: ¿aventura? Mayor, rápido y agudo. ¿Nostalgia? Menor, lento y medio.",
                          visual: .sound(chords([[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]], each: 1.2), low: 48)),
                IntroPage(title: "Pruébalo",
                          text: "Copia tu composición en otra tonalidad (de Do mayor a La menor) en el Estudio y escúchalas seguidas: las mismas ideas cuentan otra historia.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Qué combinación suena a aventura?", ["Mayor, rápido y agudo", "Menor, lento y grave"], 0),
                q("Escucha: ¿alegre o triste?", ["Alegre", "Triste"], 1,
                  sound: SoundClip(notes: [57, 60, 64, 62, 60, 59, 57], length: 0.7, gap: 0.65)),
                q("El registro grave suena…", ["Más oscuro", "Más ligero"], 0),
            ]), questions: 3),
        FoundationLesson(
            id: "comp-final", title: "Cómo terminar", subtitle: "Que suene a final de verdad",
            symbol: "flag.checkered",
            pages: [
                IntroPage(title: "Tres ingredientes",
                          text: "1. Acordes V → I. 2. La melodía acaba en la tónica, mejor llegando por un paso (re → do o si → do). 3. Una nota larga y, si quieres, frenar un poco (ritardando).",
                          visual: .sound(SoundClip(notes: [67, 65, 64, 62, 71, 72], length: 0.5, durations: [0.5, 0.5, 0.5, 0.5, 0.9, 2.0]), low: 60)),
                IntroPage(title: "Pruébalo",
                          text: "En el Estudio pon V – I en los dos últimos compases y termina la melodía en la tónica con una redonda. El análisis te dirá «cadencia perfecta».",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Qué acordes cierran mejor?", ["V → I", "I → V", "IV → vi"], 0),
                q("¿En qué nota acaba la melodía para sonar a final?", ["En la tónica", "En la nota más aguda", "En cualquiera"], 0),
                q("Escucha: ¿suena a final?", ["Sí", "No"], 0, sound: SoundClip(notes: [62, 71, 72], length: 0.6, durations: [0.6, 0.6, 1.6])),
                q("Escucha: ¿suena a final?", ["Sí", "No"], 1, sound: SoundClip(notes: [64, 65, 67, 69], length: 0.6, gap: 0.55)),
            ]), questions: 4),
    ]
}
