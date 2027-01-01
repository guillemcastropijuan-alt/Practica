import Foundation

/// Una nota escrita: pasos diatónicos desde el do central (0 = do4, 1 = re4, -1 = si3…)
struct WrittenNote: Hashable {
    let step: Int

    static let names = [L("Do"), L("Re"), L("Mi"), L("Fa"), L("Sol"), L("La"), L("Si")]
    private static let semitones = [0, 2, 4, 5, 7, 9, 11]

    var nameIndex: Int { ((step % 7) + 7) % 7 }
    var name: String { Self.names[nameIndex] }
    var octave: Int { 4 + Int(floor(Double(step) / 7)) }
    var midi: Int { 60 + (octave - 4) * 12 + Self.semitones[nameIndex] }

    /// Posición en el pentagrama: 0 = primera línea (abajo), 1 = primer espacio, 2 = segunda línea…
    func staffPosition(_ clef: Clef) -> Int {
        switch clef {
        case .treble: return step - 2   // mi4 en la primera línea
        case .bass: return step + 10    // sol2 en la primera línea
        }
    }
}

enum Clef: String, Hashable {
    case treble, bass

    var name: String { self == .treble ? L("clave de sol") : L("clave de fa") }
}

/// Figuras: duración en tiempos de negra
enum NoteFigure: CaseIterable, Hashable {
    case whole, half, quarter, eighth

    var name: String {
        switch self {
        case .whole: return L("Redonda")
        case .half: return L("Blanca")
        case .quarter: return L("Negra")
        case .eighth: return L("Corchea")
        }
    }

    var beats: Double {
        switch self {
        case .whole: return 4
        case .half: return 2
        case .quarter: return 1
        case .eighth: return 0.5
        }
    }

    var beatsText: String {
        switch self {
        case .whole: return L("4 tiempos")
        case .half: return L("2 tiempos")
        case .quarter: return L("1 tiempo")
        case .eighth: return L("Medio tiempo")
        }
    }

    /// Glifos SMuFL (fuente Bravura)
    var glyph: String {
        switch self {
        case .whole: return "\u{E1D2}"
        case .half: return "\u{E1D3}"
        case .quarter: return "\u{E1D5}"
        case .eighth: return "\u{E1D7}"
        }
    }

    var restGlyph: String {
        switch self {
        case .whole: return "\u{E4E3}"
        case .half: return "\u{E4E4}"
        case .quarter: return "\u{E4E5}"
        case .eighth: return "\u{E4E6}"
        }
    }
}

/// Qué se ve en una página de explicación
enum IntroVisual: Hashable {
    case keyboard(low: Int, highlight: [Int], labels: Bool)
    case staff(Clef, [WrittenNote], labels: Bool)
    case figures
    case rests
    case timeSignatures
    /// Teclado con las teclas en blanco y botón para escucharlas
    case sound(SoundClip, low: Int)
    /// Notas una encima de otra (acorde) o seguidas (arpegio), con botón para escucharlas
    case chord(Clef, [Int], arpeggio: Bool)
    /// Teclado con el número de dedo encima de cada tecla (1 = pulgar … 5 = meñique)
    case fingers(low: Int, keys: [Int], fingers: [Int])
    /// Las dos claves juntas (pentagrama del piano)
    case grandStaff(treble: [Int], bass: [Int])
    /// Símbolos de la partitura con su nombre
    case symbols([MusicSymbol])
    /// Animación de las manos tocando (dedos, posición y movimiento)
    case hands(HandClip)
    /// La mano de perfil: bien colocada y errores típicos
    case posture
    /// El pase del pulgar desde arriba: bien y los dos fallos típicos
    case thumbPass
    case none
}

/// Un símbolo de la partitura (glifo de Bravura) con nombre y qué significa
struct MusicSymbol: Hashable {
    let glyph: String
    let name: String
    var meaning = ""
}

/// Glifos SMuFL que usan las lecciones
enum Glyph {
    static let sharp = "\u{E262}", flat = "\u{E260}", natural = "\u{E261}"
    static let repeatStart = "\u{E040}", repeatEnd = "\u{E041}"
    static let segno = "\u{E047}", coda = "\u{E048}"
    static let fermata = "\u{E4C0}", accent = "\u{E4A0}", staccato = "\u{E4A2}", tenuto = "\u{E4A4}"
    static let ottava = "\u{E511}"
    static let dottedQuarter = "\u{E1D5}\u{E1E7}", dottedHalf = "\u{E1D3}\u{E1E7}"
    static let pedal = "\u{E650}", pedalUp = "\u{E655}"
    static let crescendo = "\u{E53E}", diminuendo = "\u{E53F}"
    static let piano = "\u{E520}", forte = "\u{E522}", mezzoForte = "\u{E52D}"
}

/// Un acorde para construir tocando sus teclas
struct ChordTarget: Hashable {
    let name: String
    let midis: [Int]
}

/// Un trocito de sonido para explicar teoría: notas a la vez o seguidas
struct SoundClip: Hashable {
    var notes: [Int]
    var together = false
    var velocity: UInt8 = 90
    /// Duración de cada nota y separación entre notas (segundos)
    var length = 0.6
    var gap = 0.5
    /// Si se indica, el tiempo (en segundos) que dura cada nota antes de la siguiente; sustituye a gap
    var durations: [Double]? = nil
    /// Notas que suenan juntas en cada golpe (3 = acordes de tres notas seguidos)
    var chordSize = 1
}

/// Melodía con nombre para las lecciones de leer y tocar
struct Tune: Hashable {
    let title: String
    let steps: [Int]
}

/// Pregunta tipo test (teoría), con sonido o pentagrama opcional
struct QuizQuestion: Hashable {
    let text: String
    let options: [String]
    let correct: Int
    var sound: SoundClip? = nil
    var chord: [Int]? = nil
    var arpeggio = false
    /// Símbolo grande encima de la pregunta
    var glyph: String? = nil
    /// Teclado con estas teclas marcadas
    var keys: [Int]? = nil
}

struct IntroPage: Hashable {
    let title: String
    let text: String
    let visual: IntroVisual
}

/// Unos acordes para practicar el pie: la app los toca y tú pones el pedal
struct PedalDrill: Hashable {
    struct Chord: Hashable {
        let name: String
        let midis: [Int]
        var beats = 4.0
        /// Las notas de una en una (la primera es el bajo)
        var broken = false
    }

    var bpm = 66.0
    let chords: [Chord]
}

/// Tipo de ejercicio al final de la lección (las notas, en pasos desde el do central)
enum ExerciseKind: Hashable {
    /// Te dicen el nombre y tocas la tecla
    case findKey([Int])
    /// Ves una nota en el pentagrama y eliges su nombre
    case readNote(Clef, [Int])
    /// Ves una nota y tocas la tecla
    case noteToKey(Clef, [Int])
    /// Lees una partitura corta y la tocas nota a nota (primero las melodías fijas, luego inventadas)
    case melody(Clef, [Int], [Tune])
    /// Ves una figura (o silencio) y eliges cuánto dura
    case figureBeats([NoteFigure], rests: Bool)
    /// Ves un compás y dices cuántos tiempos suma
    case barBeats
    /// Construye el acorde tocando sus teclas (vale cualquier octava, y también arpegiado por micrófono)
    case buildChord([ChordTarget])
    /// Escuchas un ritmo y lo tocas tú
    case tapRhythm([[Double]])
    /// Los acordes suenan solos y tú pisas y sueltas el pedal
    case pedal([PedalDrill])
    /// Ejercicios de técnica con las manos a la vista: la app espera cada nota y mide dónde te frenas
    case travel([HandClip])
    /// Preguntas de teoría (en el orden en que están)
    case quiz([QuizQuestion])

    /// Teclas que hacen falta para el ejercicio: desde el do de abajo, en octavas
    var keyboard: (low: Int, octaves: Int) {
        let steps: [Int]
        switch self {
        case .findKey(let s): steps = s
        case .noteToKey(_, let s): steps = s
        case .melody(_, let s, _): steps = s
        case .buildChord: return (48, 2)
        default: steps = [0]
        }
        let midis = steps.map { WrittenNote(step: $0).midi }
        let low = 12 * Int(floor(Double(midis.min() ?? 60) / 12))
        let high = midis.max() ?? 60
        return (low, max(1, Int(ceil(Double(high - low) / 12))))
    }
}

struct FoundationLesson: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let symbol: String
    let pages: [IntroPage]
    let exercise: ExerciseKind
    let questions: Int

    var passMark: Int { Int((Double(questions) * 0.8).rounded(.up)) }
}

private func notes(_ steps: [Int]) -> [WrittenNote] { steps.map { WrittenNote(step: $0) } }

/// «Primeros pasos»: leer notas y ritmo antes de la primera obra, poco a poco
enum Foundations {
    static let all: [FoundationLesson] = [
        // MARK: Do, re, mi
        FoundationLesson(
            id: "p-teclado-dremi", title: L("Do, re y mi en el teclado"), subtitle: L("Tus tres primeras notas"),
            symbol: "pianokeys",
            pages: [
                IntroPage(title: L("Siete notas que se repiten"),
                          text: L("La música usa siete notas: do, re, mi, fa, sol, la y si. Después del si vuelve a empezar otro do. En el piano se repiten de izquierda (grave) a derecha (agudo)."),
                          visual: .keyboard(low: 60, highlight: [], labels: true)),
                IntroPage(title: L("Encuentra el do"),
                          text: L("Mira las teclas negras: van en grupos de 2 y de 3. El do es la tecla blanca justo a la izquierda del grupo de 2. Todos los do del piano están en ese mismo sitio."),
                          visual: .keyboard(low: 60, highlight: [60, 72], labels: false)),
                IntroPage(title: L("Do, re, mi"),
                          text: L("Desde el do, la siguiente blanca es re y la siguiente, mi. Las tres quedan debajo del grupo de 2 negras. Tócalas y escucha cómo suben."),
                          visual: .keyboard(low: 60, highlight: [60, 62, 64], labels: true)),
            ],
            exercise: .findKey([0, 1, 2]), questions: 8),
        FoundationLesson(
            id: "p-pentagrama-dremi", title: L("Do, re y mi en la partitura"), subtitle: L("Leer tus primeras notas"),
            symbol: "music.note",
            pages: [
                IntroPage(title: L("El pentagrama"),
                          text: L("La música se escribe en cinco líneas: el pentagrama. Las notas van en las líneas o en los espacios. Cuanto más arriba, más aguda suena."),
                          visual: .staff(.treble, [], labels: false)),
                IntroPage(title: L("La clave de sol"),
                          text: L("Este símbolo es la clave de sol. Se usa para la mano derecha. Ya la irás conociendo; por ahora, fíjate en las notas de abajo."),
                          visual: .staff(.treble, [], labels: false)),
                IntroPage(title: L("Do, re, mi escritos"),
                          text: L("El do va en una rayita por debajo del pentagrama. El re, justo debajo de la primera línea. El mi, en la primera línea. Toca el pentagrama para oírlas."),
                          visual: .staff(.treble, notes([0, 1, 2]), labels: true)),
            ],
            exercise: .readNote(.treble, [0, 1, 2]), questions: 8),
        FoundationLesson(
            id: "p-melodias-dremi", title: L("Tus primeras melodías"), subtitle: L("Partituras con do, re y mi"),
            symbol: "music.quarternote.3",
            pages: [
                IntroPage(title: L("Leer y tocar"),
                          text: L("Ahora vas a leer partituras de verdad, solo con do, re y mi. La nota marcada en violeta es la que toca: búscala en el teclado y la app pasa a la siguiente. Si quieres, pulsa Escuchar antes."),
                          visual: .staff(.treble, notes([2, 1, 0, 1, 2, 2, 2]), labels: false)),
            ],
            exercise: .melody(.treble, [0, 1, 2], [
                Tune(title: L("Sube y baja"), steps: [0, 1, 2, 1, 0]),
                Tune(title: L("Mary tenía un corderito"), steps: [2, 1, 0, 1, 2, 2, 2]),
                Tune(title: L("Escalera"), steps: [0, 0, 1, 1, 2, 2]),
                Tune(title: L("De vuelta a casa"), steps: [2, 2, 1, 1, 0]),
            ]),
            questions: 6),

        // MARK: Fa y sol
        FoundationLesson(
            id: "p-fa-sol", title: L("Fa y sol"), subtitle: L("Cinco notas: do, re, mi, fa, sol"),
            symbol: "hand.raised.fingers.spread",
            pages: [
                IntroPage(title: L("En el teclado"),
                          text: L("Después del mi viene el fa, la primera blanca del grupo de 3 negras, y luego el sol. Con do, re, mi, fa y sol tienes una nota para cada dedo de la mano derecha."),
                          visual: .keyboard(low: 60, highlight: [60, 62, 64, 65, 67], labels: true)),
                IntroPage(title: L("En la partitura"),
                          text: L("El fa va en el primer espacio y el sol en la segunda línea, justo donde se enrosca la clave de sol. Por eso se llama así."),
                          visual: .staff(.treble, notes([0, 1, 2, 3, 4]), labels: true)),
            ],
            exercise: .noteToKey(.treble, [0, 1, 2, 3, 4]), questions: 10),
        FoundationLesson(
            id: "p-melodias-5", title: L("Melodías con cinco notas"), subtitle: L("Incluye la Oda a la alegría"),
            symbol: "music.quarternote.3",
            pages: [
                IntroPage(title: L("Un dedo para cada nota"),
                          text: L("Pon el pulgar en el do y deja cada dedo encima de su tecla: do, re, mi, fa, sol. Así no tienes que mover la mano. La primera melodía es el comienzo de la Oda a la alegría de Beethoven."),
                          visual: .staff(.treble, notes([2, 2, 3, 4, 4, 3, 2, 1]), labels: true)),
            ],
            exercise: .melody(.treble, [0, 1, 2, 3, 4], [
                Tune(title: L("Oda a la alegría (1)"), steps: [2, 2, 3, 4, 4, 3, 2, 1]),
                Tune(title: L("Oda a la alegría (2)"), steps: [0, 0, 1, 2, 2, 1, 1]),
                Tune(title: L("Bajando"), steps: [4, 3, 2, 1, 0]),
                Tune(title: L("Saltitos"), steps: [0, 2, 4, 2, 0]),
            ]),
            questions: 6),

        // MARK: La, si, do
        FoundationLesson(
            id: "p-la-si-do", title: L("La, si y el do agudo"), subtitle: L("Una octava entera"),
            symbol: "music.note.list",
            pages: [
                IntroPage(title: L("Completa la escala"),
                          text: L("Después del sol vienen el la, el si y otra vez do, más agudo. De do a do hay ocho notas: eso es una octava."),
                          visual: .keyboard(low: 60, highlight: [69, 71, 72], labels: true)),
                IntroPage(title: L("En la partitura"),
                          text: L("El la va en el segundo espacio, el si en la tercera línea (la del medio) y el do agudo en el tercer espacio."),
                          visual: .staff(.treble, notes([0, 1, 2, 3, 4, 5, 6, 7]), labels: true)),
            ],
            exercise: .readNote(.treble, [0, 1, 2, 3, 4, 5, 6, 7]), questions: 10),
        FoundationLesson(
            id: "p-melodias-8", title: L("Melodías con toda la octava"), subtitle: L("Incluye Frère Jacques"),
            symbol: "music.quarternote.3",
            pages: [
                IntroPage(title: L("Más notas, más música"),
                          text: L("Ya puedes leer de do a do. La primera melodía es Frère Jacques, una canción popular francesa. Ve despacio: primero di el nombre de la nota y luego tócala."),
                          visual: .staff(.treble, notes([0, 1, 2, 0, 0, 1, 2, 0]), labels: true)),
            ],
            exercise: .melody(.treble, [0, 1, 2, 3, 4, 5, 6, 7], [
                Tune(title: L("Frère Jacques (1)"), steps: [0, 1, 2, 0, 0, 1, 2, 0]),
                Tune(title: L("Frère Jacques (2)"), steps: [2, 3, 4, 2, 3, 4]),
                Tune(title: L("Paseo"), steps: [4, 5, 4, 3, 2, 0]),
                Tune(title: L("La escala hacia abajo"), steps: [7, 6, 5, 4, 3, 2, 1, 0]),
            ]),
            questions: 6),

        // MARK: Ritmo
        FoundationLesson(
            id: "p-figuras-1", title: L("Negra, blanca y redonda"), subtitle: L("Cuánto dura cada nota"),
            symbol: "metronome",
            pages: [
                IntroPage(title: L("El pulso"),
                          text: L("La música tiene un pulso constante, como el tictac de un reloj. Cada golpe es un tiempo. El metrónomo te marca ese pulso."),
                          visual: .none),
                IntroPage(title: L("Tres figuras"),
                          text: L("La forma de la nota dice cuánto dura. La negra dura 1 tiempo; la blanca (hueca, con plica) dura 2; la redonda (hueca, sin plica) dura 4."),
                          visual: .figures),
            ],
            exercise: .figureBeats([.quarter, .half, .whole], rests: false), questions: 6),
        FoundationLesson(
            id: "p-ritmo-1", title: L("Tus primeros ritmos"), subtitle: L("Con negras, blancas y redondas"),
            symbol: "hand.tap",
            pages: [
                IntroPage(title: L("Escuchar y repetir"),
                          text: L("Escucharás un ritmo con el metrónomo. Después, tras cuatro clics de entrada, lo repites tocando el botón grande. Cuenta en voz alta: 1, 2, 3, 4."),
                          visual: .figures),
            ],
            exercise: .tapRhythm([[1, 1, 1, 1], [2, 2], [2, 1, 1], [1, 1, 2], [4], [1, 2, 1]]), questions: 5),
        FoundationLesson(
            id: "p-corcheas", title: L("Corcheas y silencios"), subtitle: L("Medio tiempo y pausas"),
            symbol: "music.note",
            pages: [
                IntroPage(title: L("La corchea"),
                          text: L("La corchea es una negra con una banderita: dura medio tiempo. Dos corcheas caben en una negra: «ti-ti»."),
                          visual: .figures),
                IntroPage(title: L("Los silencios"),
                          text: L("Los silencios son momentos en los que no tocas, pero el pulso sigue. Cada figura tiene su silencio, que dura lo mismo."),
                          visual: .rests),
            ],
            exercise: .figureBeats(NoteFigure.allCases, rests: true), questions: 8),
        FoundationLesson(
            id: "p-ritmo-2", title: L("Ritmos con corcheas"), subtitle: L("Ti-ti, ta"),
            symbol: "hand.tap",
            pages: [
                IntroPage(title: L("Más rápido"),
                          text: L("Ahora aparecen corcheas: dos golpes en un mismo tiempo. Di «ti-ti» en las corcheas y «ta» en las negras mientras tocas."),
                          visual: .figures),
            ],
            exercise: .tapRhythm([[1, 0.5, 0.5, 1, 1], [0.5, 0.5, 1, 2], [1, 1, 0.5, 0.5, 1], [0.5, 0.5, 0.5, 0.5, 2]]),
            questions: 5),
        FoundationLesson(
            id: "p-compas", title: L("El compás"), subtitle: L("Contar 1, 2, 3, 4"),
            symbol: "number",
            pages: [
                IntroPage(title: L("Tiempos agrupados"),
                          text: L("Los tiempos se agrupan en compases, separados por una barra. El número de arriba del principio dice cuántos tiempos tiene cada compás."),
                          visual: .timeSignatures),
                IntroPage(title: "4/4 y 3/4",
                          text: L("En 4/4 cuentas 1-2-3-4. En 3/4 cuentas 1-2-3, como en los valses y los minuetos. El 1 siempre suena un poco más fuerte."),
                          visual: .timeSignatures),
            ],
            exercise: .barBeats, questions: 8),

        // MARK: Clave de fa
        FoundationLesson(
            id: "p-fa-dosila", title: L("Clave de fa: do, si y la"), subtitle: L("Las notas de la mano izquierda"),
            symbol: "music.note",
            pages: [
                IntroPage(title: L("La clave de fa"),
                          text: L("La mano izquierda toca notas graves y se lee en clave de fa. Sus dos puntos rodean la cuarta línea: esa nota es fa."),
                          visual: .staff(.bass, notes([-4]), labels: true)),
                IntroPage(title: L("Del do central hacia abajo"),
                          text: L("Aquí el do central va en una rayita por encima del pentagrama. Debajo están el si (encima de la quinta línea) y el la (en la quinta línea)."),
                          visual: .staff(.bass, notes([0, -1, -2]), labels: true)),
                IntroPage(title: L("En el teclado"),
                          text: L("Son las mismas teclas que ya conoces, pero bajando desde el do central hacia la izquierda."),
                          visual: .keyboard(low: 48, highlight: [60, 59, 57], labels: true)),
            ],
            exercise: .readNote(.bass, [0, -1, -2]), questions: 8),
        FoundationLesson(
            id: "p-fa-solfa", title: L("Clave de fa: sol y fa"), subtitle: L("Cinco notas para la izquierda"),
            symbol: "music.note.list",
            pages: [
                IntroPage(title: L("Dos notas más"),
                          text: L("Bajando: do, si, la, sol (cuarto espacio) y fa (cuarta línea, la de los dos puntos). Con la mano izquierda, el pulgar va en el do y el meñique en el fa."),
                          visual: .staff(.bass, notes([0, -1, -2, -3, -4]), labels: true)),
            ],
            exercise: .noteToKey(.bass, [0, -1, -2, -3, -4]), questions: 10),
        FoundationLesson(
            id: "p-melodias-fa", title: L("Melodías para la izquierda"), subtitle: L("Leer en clave de fa"),
            symbol: "music.quarternote.3",
            pages: [
                IntroPage(title: L("Ahora la izquierda"),
                          text: L("Las mismas melodías de antes, pero en clave de fa y más graves. Usa la mano izquierda."),
                          visual: .staff(.bass, notes([0, -1, -2, -1, 0]), labels: false)),
            ],
            exercise: .melody(.bass, [0, -1, -2, -3, -4], [
                Tune(title: L("Baja y sube"), steps: [0, -1, -2, -1, 0]),
                Tune(title: L("Subiendo desde el fa"), steps: [-4, -3, -2, -1, 0]),
                Tune(title: L("Paso lento"), steps: [-2, -2, -3, -4]),
            ]),
            questions: 5),
        FoundationLesson(
            id: "p-fa-octava", title: L("Clave de fa: la octava"), subtitle: L("De do a do en la izquierda"),
            symbol: "music.note.list",
            pages: [
                IntroPage(title: L("Hasta el do grave"),
                          text: L("Siguiendo hacia abajo desde el fa: mi (tercer espacio), re (tercera línea) y do (segundo espacio). Toca el pentagrama para oírlas."),
                          visual: .staff(.bass, notes([0, -1, -2, -3, -4, -5, -6, -7]), labels: true)),
            ],
            exercise: .readNote(.bass, [0, -1, -2, -3, -4, -5, -6, -7]), questions: 10),
        FoundationLesson(
            id: "p-agudas", title: L("Notas agudas"), subtitle: L("Por encima del do agudo"),
            symbol: "arrow.up",
            pages: [
                IntroPage(title: L("Seguimos subiendo"),
                          text: L("Por encima del do agudo (tercer espacio) vienen re (cuarta línea), mi (cuarto espacio), fa (quinta línea) y sol (encima del pentagrama)."),
                          visual: .staff(.treble, notes([7, 8, 9, 10, 11]), labels: true)),
            ],
            exercise: .readNote(.treble, [5, 6, 7, 8, 9, 10, 11]), questions: 10),
    ]

    static func lesson(_ id: String?) -> FoundationLesson? {
        guard let id else { return nil }
        return all.first { $0.id == id }
    }
}
