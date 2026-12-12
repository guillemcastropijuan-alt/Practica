import Foundation

/// Una nota escrita: pasos diatónicos desde el do central (0 = do4, 1 = re4, -1 = si3…)
struct WrittenNote: Hashable {
    let step: Int

    static let names = ["Do", "Re", "Mi", "Fa", "Sol", "La", "Si"]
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

    var name: String { self == .treble ? "clave de sol" : "clave de fa" }
}

/// Figuras: duración en tiempos de negra
enum NoteFigure: CaseIterable, Hashable {
    case whole, half, quarter, eighth

    var name: String {
        switch self {
        case .whole: return "Redonda"
        case .half: return "Blanca"
        case .quarter: return "Negra"
        case .eighth: return "Corchea"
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
        case .whole: return "4 tiempos"
        case .half: return "2 tiempos"
        case .quarter: return "1 tiempo"
        case .eighth: return "Medio tiempo"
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
    case keyboard(highlight: [Int], labels: Bool)
    case staff(Clef, [WrittenNote], labels: Bool)
    case figures
    case rests
    case timeSignatures
    case none
}

struct IntroPage: Hashable {
    let title: String
    let text: String
    let visual: IntroVisual
}

/// Tipo de ejercicio al final de la lección
enum ExerciseKind: Hashable {
    /// Te dicen el nombre y tocas la tecla
    case findKey
    /// Ves una nota en el pentagrama y eliges su nombre
    case readNote(Clef, ClosedRange<Int>)
    /// Ves una nota y tocas la tecla
    case noteToKey(Clef, ClosedRange<Int>)
    /// Ves una figura y eliges cuánto dura
    case figureBeats
    /// Ves un compás y dices cuántos tiempos tiene
    case barBeats
    /// Escuchas un ritmo y lo tocas tú
    case tapRhythm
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

/// «Primeros pasos»: leer notas y ritmo antes de la primera obra
enum Foundations {
    static let all: [FoundationLesson] = [
        FoundationLesson(
            id: "f-teclado", title: "Las notas del piano", subtitle: "Do, re, mi… en el teclado",
            symbol: "pianokeys",
            pages: [
                IntroPage(title: "Siete notas que se repiten",
                          text: "La música usa siete notas: do, re, mi, fa, sol, la y si. Después del si vuelve a empezar otro do, más agudo. En el piano se repiten de izquierda (grave) a derecha (agudo).",
                          visual: .keyboard(highlight: [], labels: true)),
                IntroPage(title: "Las teclas negras te guían",
                          text: "Las teclas negras van en grupos de 2 y de 3. El do es siempre la tecla blanca justo a la izquierda del grupo de 2 negras. Desde ahí cuentas: do, re, mi…",
                          visual: .keyboard(highlight: [60], labels: false)),
                IntroPage(title: "El do central",
                          text: "El do que queda en medio del piano, delante de ti, se llama do central. Es tu punto de partida: casi todas las piezas para empezar se mueven a su alrededor.",
                          visual: .keyboard(highlight: [60], labels: true)),
            ],
            exercise: .findKey, questions: 10),
        FoundationLesson(
            id: "f-sol", title: "La clave de sol", subtitle: "Leer las notas de la mano derecha",
            symbol: "music.note",
            pages: [
                IntroPage(title: "El pentagrama",
                          text: "La música se escribe en cinco líneas: el pentagrama. Las notas van en las líneas o en los espacios entre ellas. Cuanto más arriba, más aguda suena.",
                          visual: .staff(.treble, [], labels: false)),
                IntroPage(title: "La clave de sol",
                          text: "La clave de sol se enrosca en la segunda línea: la nota de esa línea es sol. Se usa para la mano derecha, las notas agudas.",
                          visual: .staff(.treble, [WrittenNote(step: 4)], labels: true)),
                IntroPage(title: "Del do central hacia arriba",
                          text: "El do central va en una rayita por debajo del pentagrama. Desde ahí, cada nota sube un paso: línea, espacio, línea, espacio…",
                          visual: .staff(.treble, (0...7).map { WrittenNote(step: $0) }, labels: true)),
                IntroPage(title: "Un truco para recordarlas",
                          text: "Las líneas, de abajo arriba, son mi, sol, si, re, fa. Los espacios son fa, la, do, mi. Con estas dos listas ya puedes leer casi todo lo de la mano derecha.",
                          visual: .staff(.treble, [2, 4, 6, 8, 10].map { WrittenNote(step: $0) }, labels: true)),
            ],
            exercise: .readNote(.treble, 0...10), questions: 10),
        FoundationLesson(
            id: "f-fa", title: "La clave de fa", subtitle: "Leer las notas de la mano izquierda",
            symbol: "music.note.list",
            pages: [
                IntroPage(title: "La clave de fa",
                          text: "La mano izquierda toca notas graves y se lee en clave de fa. Sus dos puntos rodean la cuarta línea: la nota de esa línea es fa.",
                          visual: .staff(.bass, [WrittenNote(step: -4)], labels: true)),
                IntroPage(title: "Del do central hacia abajo",
                          text: "Aquí el do central va en una rayita por encima del pentagrama. Desde él bajas: si, la, sol, fa…",
                          visual: .staff(.bass, (-7...0).reversed().map { WrittenNote(step: $0) }, labels: true)),
                IntroPage(title: "Truco para la clave de fa",
                          text: "Las líneas, de abajo arriba, son sol, si, re, fa, la. Los espacios son la, do, mi, sol. Fíjate: no son las mismas que en clave de sol.",
                          visual: .staff(.bass, [-10, -8, -6, -4, -2].map { WrittenNote(step: $0) }, labels: true)),
            ],
            exercise: .readNote(.bass, -10...0), questions: 10),
        FoundationLesson(
            id: "f-figuras", title: "Figuras y silencios", subtitle: "Cuánto dura cada nota",
            symbol: "metronome",
            pages: [
                IntroPage(title: "El pulso",
                          text: "La música tiene un pulso constante, como un reloj o el latido del corazón. Cada golpe es un tiempo. El metrónomo te marca ese pulso.",
                          visual: .none),
                IntroPage(title: "Las figuras",
                          text: "La forma de la nota dice cuánto dura: la redonda, 4 tiempos; la blanca, 2; la negra, 1; y la corchea, medio tiempo (dos corcheas caben en una negra).",
                          visual: .figures),
                IntroPage(title: "Los silencios",
                          text: "Los silencios son momentos en los que no tocas, pero el pulso sigue. Cada figura tiene su silencio, que dura lo mismo.",
                          visual: .rests),
            ],
            exercise: .figureBeats, questions: 8),
        FoundationLesson(
            id: "f-compas", title: "El compás", subtitle: "Contar 1, 2, 3, 4",
            symbol: "number",
            pages: [
                IntroPage(title: "Tiempos agrupados",
                          text: "Los tiempos se agrupan en compases, separados por una barra vertical. El número de arriba del principio dice cuántos tiempos tiene cada compás.",
                          visual: .timeSignatures),
                IntroPage(title: "4/4 y 3/4",
                          text: "En 4/4 cuentas 1-2-3-4 (marchas, casi todo el pop). En 3/4 cuentas 1-2-3 (valses y minuetos). El 1 siempre es un poco más fuerte.",
                          visual: .timeSignatures),
            ],
            exercise: .barBeats, questions: 8),
        FoundationLesson(
            id: "f-ritmo", title: "Toca el ritmo", subtitle: "Escuchar y repetir",
            symbol: "hand.tap",
            pages: [
                IntroPage(title: "Ahora tú",
                          text: "Vas a escuchar un ritmo corto con el metrónomo. Después, tras cuatro clics de entrada, lo repites tocando el botón grande. No hace falta ser perfecto: cuenta en voz alta y sigue el pulso.",
                          visual: .figures),
            ],
            exercise: .tapRhythm, questions: 5),
        FoundationLesson(
            id: "f-leer-tocar", title: "De la partitura al teclado", subtitle: "Ver una nota y tocarla",
            symbol: "arrow.down.to.line",
            pages: [
                IntroPage(title: "Juntarlo todo",
                          text: "Esto es leer música de verdad: ves una nota en el pentagrama y encuentras su tecla. Empieza despacio: primero di el nombre en voz alta y luego búscala desde el do central.",
                          visual: .staff(.treble, [WrittenNote(step: 0), WrittenNote(step: 2), WrittenNote(step: 4)], labels: true)),
            ],
            exercise: .noteToKey(.treble, 0...6), questions: 10),
    ]

    static func lesson(_ id: String?) -> FoundationLesson? {
        guard let id else { return nil }
        return all.first { $0.id == id }
    }
}
