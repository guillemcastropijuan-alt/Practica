import Foundation

/// Niveles de la biblioteca
enum LibraryLevel: Int, CaseIterable, Identifiable {
    case beginner = 1, elementary, intermediate, advanced

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .beginner: return "Iniciación"
        case .elementary: return "Elemental"
        case .intermediate: return "Intermedio"
        case .advanced: return "Avanzado"
        }
    }

    var subtitle: String {
        switch self {
        case .beginner: return "Primeros años: lectura, independencia de manos y pulso."
        case .elementary: return "Piezas cortas con más velocidad, articulación y carácter."
        case .intermediate: return "Repertorio clásico: polifonía, pedal y sonido cantabile."
        case .advanced: return "Obras de concierto: virtuosismo, rubato y control del sonido."
        }
    }

    var symbol: String {
        switch self {
        case .beginner: return "1.circle.fill"
        case .elementary: return "2.circle.fill"
        case .intermediate: return "3.circle.fill"
        case .advanced: return "4.circle.fill"
        }
    }
}

/// Una obra de la biblioteca con su clase
struct LibraryPiece: Identifiable, Hashable {
    let id: String
    let title: String
    let composer: String
    let level: LibraryLevel
    /// Tempo para empezar y tempo final (negra, salvo que se indique en los consejos)
    let startBPM: Int
    let targetBPM: Int
    let minutesPerDay: Int
    let about: String
    let focus: [String]
    /// Consejos concretos de esta obra
    let tips: [String]
    let license: String
    let mutopiaID: String
    /// Quien pasó la partitura a limpio
    var editor: String? = nil
    /// Arreglo nuestro de una canción popular: las versiones fácil, media y difícil comparten familia
    var family: String? = nil
    /// Canción de una fiesta: solo se ve cuando toca
    var festival: Festival? = nil
    /// Nombre completo del autor, para agrupar sus obras
    var author: String? = nil

    var artist: String {
        if let author { return author }
        if composer.hasPrefix("J. S. Bach") { return "Johann Sebastian Bach" }
        return composer == "W. A. Mozart" ? "Wolfgang Amadeus Mozart" : composer
    }

    var isVisible: Bool { festival?.isOn() ?? true }

    static func == (a: LibraryPiece, b: LibraryPiece) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    var pdfURL: URL? { Bundle.main.url(forResource: id, withExtension: "pdf") }
    var hasAudio: Bool { ScorePlayer.midiURL(for: id) != nil }

    /// Pasos de la clase, de leer la partitura a tocarla entera
    var steps: [LessonStep] {
        var list: [LessonStep] = [
            LessonStep(title: "Primer contacto",
                       detail: "Escúchala con el botón Escuchar mientras sigues la partitura (también más lenta o con una sola mano). Marca los compases que te parezcan difíciles."),
            LessonStep(title: "Manos separadas",
                       detail: "Mano derecha y luego izquierda, a \(startBPM) BPM, en trozos de cuatro compases. Fíjate en la digitación desde el principio."),
        ]
        for (i, tip) in tips.enumerated() {
            list.append(LessonStep(title: i == 0 ? "Lo importante de esta obra" : "Detalle", detail: tip))
        }
        list += [
            LessonStep(title: "Manos juntas, despacio",
                       detail: "Junta las manos a \(startBPM) BPM, trozo a trozo. Si fallas dos veces seguidas, baja 10 BPM."),
            LessonStep(title: "Sube el tempo",
                       detail: "Cuando te salga limpio tres veces seguidas, sube 4 BPM. Objetivo: \(targetBPM) BPM."),
            LessonStep(title: "Interpretación",
                       detail: "Tócala entera con dinámicas y fraseo, sin parar aunque falles. Grábate y escúchate al día siguiente."),
        ]
        return list
    }
}

struct LessonStep: Hashable {
    let title: String
    let detail: String
}

private let pd = "Dominio público"
private let bysa = "CC BY-SA"

/// Obras de Mutopia Project (mutopiaproject.org), con licencias libres que permiten el uso comercial.
/// Las partituras están en Practica/Biblioteca (las baja .github/workflows/partituras.yml).
enum LibraryCatalog {
    /// Las obras con clase, más las del archivo catalogo.json (obras nuevas y canciones populares)
    static let all: [LibraryPiece] = featured + extra

    private struct Entry: Decodable {
        let id: String, title: String, composer: String
        let level: Int, start: Int, target: Int, minutes: Int
        let about: String
        let focus: [String], tips: [String]
        let license: String
        let source: String?, editor: String?, family: String?, festival: String?, artist: String?
    }

    private static let extra: [LibraryPiece] = {
        guard let url = Bundle.main.url(forResource: "catalogo", withExtension: "json"), let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([Entry].self, from: data) else { return [] }
        return list.compactMap { e in
            guard let level = LibraryLevel(rawValue: e.level) else { return nil }
            return LibraryPiece(id: e.id, title: e.title, composer: e.composer, level: level, startBPM: e.start, targetBPM: e.target,
                                minutesPerDay: e.minutes, about: e.about, focus: e.focus, tips: e.tips, license: e.license,
                                mutopiaID: e.source ?? "", editor: e.editor, family: e.family, festival: e.festival.flatMap(Festival.init), author: e.artist)
        }
    }()

    struct Author: Identifiable, Hashable {
        let name: String
        let count: Int
        var id: String { name }
        var title: String { name == LibraryCatalog.popular ? "Canciones populares" : name }
    }

    static let popular = "Popular"

    /// Autores con obras que se ven ahora: primero los que más tienen
    static func authors() -> [Author] {
        Dictionary(grouping: all.filter(\.isVisible), by: \.artist)
            .map { Author(name: $0.key, count: $0.value.count) }
            .sorted { ($1.count, $0.name) < ($0.count, $1.name) }
    }

    private static let byArtist = Dictionary(grouping: all, by: \.artist)

    static func pieces(by author: String, level: LibraryLevel) -> [LibraryPiece] {
        (byArtist[author] ?? []).filter { $0.level == level && $0.isVisible }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    private static let byID = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })

    private static let featured: [LibraryPiece] = [
        // MARK: Iniciación
        LibraryPiece(id: "schumann-melodia", title: "Melodía, op. 68 n.º 1", composer: "Robert Schumann", level: .beginner,
                     startBPM: 60, targetBPM: 92, minutesPerDay: 10,
                     about: "La primera pieza del Álbum para la juventud: una melodía cantada sobre un acompañamiento tranquilo.",
                     focus: ["Legato", "Melodía y acompañamiento"],
                     tips: ["La mano derecha canta y la izquierda acompaña más suave: toca la izquierda sola muy piano antes de juntar."],
                     license: bysa + " 2.5", mutopiaID: "Mutopia-2007/02/11-647"),
        LibraryPiece(id: "schumann-marcha", title: "Marcha del soldado, op. 68 n.º 2", composer: "Robert Schumann", level: .beginner,
                     startBPM: 72, targetBPM: 112, minutesPerDay: 10,
                     about: "Una marcha alegre con acordes y ritmo con puntillo.",
                     focus: ["Ritmo", "Staccato", "Acordes"],
                     tips: ["El puntillo tiene que ser exacto: cuenta en voz alta «un-y-dos-y» con el metrónomo.",
                            "Staccato ligero desde la muñeca, sin golpear."],
                     license: bysa + " 2.5", mutopiaID: "Mutopia-2007/02/11-650"),
        LibraryPiece(id: "schumann-cancion-tarareada", title: "Canción tarareada, op. 68 n.º 3", composer: "Robert Schumann", level: .beginner,
                     startBPM: 56, targetBPM: 80, minutesPerDay: 10,
                     about: "Una melodía tranquila que pasa de una mano a otra.",
                     focus: ["Legato", "Fraseo"],
                     tips: ["Cada frase respira al final como si cantaras: deja un pequeño hueco antes de la siguiente."],
                     license: bysa + " 3.0", mutopiaID: "Mutopia-2011/09/18-651"),
        LibraryPiece(id: "schumann-pequena-pieza", title: "Pequeña pieza, op. 68 n.º 5", composer: "Robert Schumann", level: .beginner,
                     startBPM: 60, targetBPM: 96, minutesPerDay: 10,
                     about: "Pieza breve a dos voces, perfecta para trabajar la independencia de manos.",
                     focus: ["Independencia", "Legato"],
                     tips: ["Las dos manos tienen melodía: tócalas juntas muy despacio escuchando las dos líneas."],
                     license: bysa + " 2.5", mutopiaID: "Mutopia-2007/02/11-653"),
        LibraryPiece(id: "bach-minueto-sol", title: "Minueto en sol mayor, BWV Anh. 114", composer: "J. S. Bach (atrib. Petzold)", level: .beginner,
                     startBPM: 72, targetBPM: 120, minutesPerDay: 15,
                     about: "El minueto más famoso del Cuaderno de Ana Magdalena Bach.",
                     focus: ["Lectura", "Digitación", "Compás de 3/4"],
                     tips: ["Siente el 3/4: el primer tiempo de cada compás un poco más marcado.",
                            "En las escalas de la mano derecha, respeta la digitación para pasar el pulgar sin saltos."],
                     license: pd, mutopiaID: "Mutopia-2017/01/19-75"),
        LibraryPiece(id: "bach-minueto-sol-menor", title: "Minueto en sol menor, BWV Anh. 115", composer: "J. S. Bach (atrib. Petzold)", level: .beginner,
                     startBPM: 72, targetBPM: 116, minutesPerDay: 15,
                     about: "La pareja en modo menor del minueto en sol: más seria y expresiva.",
                     focus: ["Lectura", "Articulación"],
                     tips: ["Distingue las notas ligadas de las sueltas: la articulación es lo que da vida a esta pieza."],
                     license: pd, mutopiaID: "Mutopia-2015/08/21-76"),
        LibraryPiece(id: "mozart-minueto-k2", title: "Minueto en fa mayor, K. 2", composer: "W. A. Mozart", level: .beginner,
                     startBPM: 72, targetBPM: 112, minutesPerDay: 10,
                     about: "Compuesto por Mozart con seis años: corto, elegante y muy claro.",
                     focus: ["Pulso", "Elegancia"],
                     tips: ["Toca ligero y sin pesar: piensa en un baile cortesano, no en una marcha."],
                     license: pd, mutopiaID: "Mutopia-2016/11/30-1770"),
        LibraryPiece(id: "burgmuller-candor", title: "La candeur, op. 100 n.º 1", composer: "Friedrich Burgmüller", level: .beginner,
                     startBPM: 72, targetBPM: 120, minutesPerDay: 10,
                     about: "El primero de los 25 estudios fáciles: melodía legato en la mano derecha.",
                     focus: ["Legato", "Igualdad"],
                     tips: ["Que todas las notas de la melodía suenen iguales de fuertes: escucha que ninguna sobresalga."],
                     license: pd, mutopiaID: "Mutopia-2013/01/12-202"),
        LibraryPiece(id: "czerny-821-1", title: "Ejercicio de ocho compases, op. 821 n.º 1", composer: "Carl Czerny", level: .beginner,
                     startBPM: 60, targetBPM: 120, minutesPerDay: 5,
                     about: "Ejercicio técnico muy corto: ideal como calentamiento diario.",
                     focus: ["Técnica", "Velocidad"],
                     tips: ["Úsalo de calentamiento: cinco minutos al día, subiendo el tempo poco a poco cada semana."],
                     license: pd, mutopiaID: "Mutopia-2015/11/06-2060"),

        // MARK: Elemental
        LibraryPiece(id: "burgmuller-arabesca", title: "La arabesca, op. 100 n.º 2", composer: "Friedrich Burgmüller", level: .elementary,
                     startBPM: 80, targetBPM: 152, minutesPerDay: 15,
                     about: "Estudio rápido y juguetón con grupos de semicorcheas en las dos manos.",
                     focus: ["Velocidad", "Staccato", "Dinámicas"],
                     tips: ["Los grupos de semicorcheas van ligados y los acordes, cortos: exagera el contraste.",
                            "Practica los grupos en ritmos (largo-corto y corto-largo) para igualarlos."],
                     license: pd, mutopiaID: "Mutopia-2013/01/12-203"),
        LibraryPiece(id: "burgmuller-pastoral", title: "La pastoral, op. 100 n.º 3", composer: "Friedrich Burgmüller", level: .elementary,
                     startBPM: 60, targetBPM: 96, minutesPerDay: 15,
                     about: "Pieza tranquila de carácter campestre, con adornos en la melodía.",
                     focus: ["Ornamentos", "Legato"],
                     tips: ["Los adornos van ligeros y sin prisa: tócalos primero como notas normales y luego más rápidos."],
                     license: pd, mutopiaID: "Mutopia-2013/01/12-218"),
        LibraryPiece(id: "burgmuller-inocencia", title: "Inocencia, op. 100 n.º 5", composer: "Friedrich Burgmüller", level: .elementary,
                     startBPM: 72, targetBPM: 132, minutesPerDay: 15,
                     about: "Un vals delicado con escalas y adornos en la mano derecha.",
                     focus: ["Escalas", "Vals", "Delicadeza"],
                     tips: ["La izquierda lleva el vals: bajo un poco marcado y los acordes suaves."],
                     license: pd, mutopiaID: "Mutopia-2013/01/12-214"),
        LibraryPiece(id: "burgmuller-balada", title: "Balada, op. 100 n.º 15", composer: "Friedrich Burgmüller", level: .elementary,
                     startBPM: 80, targetBPM: 144, minutesPerDay: 15,
                     about: "Pieza dramática en modo menor con acordes repetidos y la melodía en el bajo.",
                     focus: ["Carácter", "Acordes repetidos", "Dinámicas"],
                     tips: ["En la primera parte la melodía está en la mano izquierda: que se oiga por encima de los acordes.",
                            "Acordes repetidos desde la muñeca relajada, sin tensar el brazo."],
                     license: pd, mutopiaID: "Mutopia-2013/01/12-227"),
        LibraryPiece(id: "schumann-jinete", title: "El jinete salvaje, op. 68 n.º 8", composer: "Robert Schumann", level: .elementary,
                     startBPM: 80, targetBPM: 138, minutesPerDay: 10,
                     about: "Pieza enérgica con la melodía saltando entre las dos manos.",
                     focus: ["Staccato", "Energía", "Melodía en la izquierda"],
                     tips: ["Cuando la melodía pasa a la izquierda, la derecha acompaña mucho más suave."],
                     license: bysa + " 2.5", mutopiaID: "Mutopia-2007/02/11-655"),
        LibraryPiece(id: "schumann-campesino", title: "El alegre campesino, op. 68 n.º 10", composer: "Robert Schumann", level: .elementary,
                     startBPM: 72, targetBPM: 116, minutesPerDay: 10,
                     about: "La melodía va en la mano izquierda mientras la derecha acompaña con acordes.",
                     focus: ["Melodía en la izquierda", "Equilibrio"],
                     tips: ["Toca la melodía de la izquierda sola y cantando antes de añadir los acordes de la derecha."],
                     license: bysa + " 2.5", mutopiaID: "Mutopia-2007/02/11-659"),
        LibraryPiece(id: "clementi-sonatina-1", title: "Sonatina op. 36 n.º 1", composer: "Muzio Clementi", level: .elementary,
                     startBPM: 76, targetBPM: 132, minutesPerDay: 20,
                     about: "La sonatina más tocada por estudiantes: forma sonata en miniatura y estilo clásico.",
                     focus: ["Estilo clásico", "Escalas", "Bajo de Alberti"],
                     tips: ["El bajo de Alberti (acordes partidos de la izquierda) va muy suave e igual.",
                            "Primer movimiento con claridad y ligereza; segundo cantando; tercero brillante."],
                     license: pd, mutopiaID: "Mutopia-2016/11/30-804"),
        LibraryPiece(id: "kuhlau-sonatina-1", title: "Sonatina op. 20 n.º 1, Allegro", composer: "Friedrich Kuhlau", level: .elementary,
                     startBPM: 76, targetBPM: 132, minutesPerDay: 20,
                     about: "Movimiento alegre con escalas y arpegios rápidos.",
                     focus: ["Escalas", "Arpegios", "Claridad"],
                     tips: ["Practica las escalas aparte, en todas las tonalidades que salen en la pieza."],
                     license: pd, mutopiaID: "Mutopia-2013/02/21-232"),
        LibraryPiece(id: "bach-musette", title: "Musette en re mayor, BWV Anh. 126", composer: "J. S. Bach (atrib.)", level: .elementary,
                     startBPM: 80, targetBPM: 132, minutesPerDay: 15,
                     about: "Imita una gaita: saltos de octava en la izquierda bajo una melodía alegre.",
                     focus: ["Saltos", "Independencia"],
                     tips: ["Los saltos de octava de la izquierda: mira el teclado lo menos posible y sigue el pulso."],
                     license: pd, mutopiaID: "Mutopia-2013/01/06-79"),
        LibraryPiece(id: "beethoven-minueto-woo82", title: "Minueto en mi bemol, WoO 82", composer: "Ludwig van Beethoven", level: .elementary,
                     startBPM: 72, targetBPM: 120, minutesPerDay: 15,
                     about: "Minueto elegante con un trío central de carácter distinto.",
                     focus: ["Estilo clásico", "Contraste"],
                     tips: ["Diferencia bien el minueto y el trío: cambia el color del sonido entre las dos partes."],
                     license: pd, mutopiaID: "Mutopia-2007/01/07-904"),

        // MARK: Intermedio
        LibraryPiece(id: "bach-preludio-do", title: "Preludio en do mayor, BWV 846", composer: "J. S. Bach", level: .intermediate,
                     startBPM: 50, targetBPM: 72, minutesPerDay: 15,
                     about: "El primer preludio de El clave bien temperado: acordes desplegados que cambian de armonía en cada compás.",
                     focus: ["Armonía", "Igualdad", "Sonido"],
                     tips: ["Toca cada compás como un acorde plaqué para aprender la armonía antes de desplegarlo.",
                            "Que el sonido crezca y decrezca con la tensión de los acordes, sin acentos."],
                     license: pd, mutopiaID: "Mutopia-2011/09/12-5"),
        LibraryPiece(id: "bach-invencion-1", title: "Invención n.º 1 en do mayor, BWV 772", composer: "J. S. Bach", level: .intermediate,
                     startBPM: 52, targetBPM: 80, minutesPerDay: 20,
                     about: "Pequeña obra a dos voces construida sobre un único motivo que pasa de una mano a otra.",
                     focus: ["Polifonía", "Articulación"],
                     tips: ["Localiza el motivo de las primeras notas cada vez que aparece y hazlo oír.",
                            "Decide una articulación (ligado/suelto) y mantenla igual en las dos manos."],
                     license: bysa + " 3.0", mutopiaID: "Mutopia-2008/06/15-40"),
        LibraryPiece(id: "bach-invencion-8", title: "Invención n.º 8 en fa mayor, BWV 779", composer: "J. S. Bach", level: .intermediate,
                     startBPM: 60, targetBPM: 100, minutesPerDay: 20,
                     about: "Una invención alegre en canon: la izquierda imita a la derecha un compás después.",
                     focus: ["Polifonía", "Canon", "Velocidad"],
                     tips: ["Toca la izquierda sola hasta que tenga el mismo carácter que la derecha.",
                            "Las corcheas sueltas y las semicorcheas ligadas: así se entiende el canon."],
                     license: pd, mutopiaID: "Mutopia-2008/06/15-61"),
        LibraryPiece(id: "beethoven-para-elisa", title: "Para Elisa, WoO 59", composer: "Ludwig van Beethoven", level: .intermediate,
                     startBPM: 54, targetBPM: 76, minutesPerDay: 20,
                     about: "Un rondó: el tema famoso vuelve tres veces entre dos episodios más difíciles.",
                     focus: ["Pedal", "Arpegios", "Episodios"],
                     tips: ["Aprende primero el tema, pero no dejes los episodios para el final: practícalos desde el primer día.",
                            "El pedal se cambia con cada armonía, nunca a mitad de un arpegio."],
                     license: pd, mutopiaID: "Mutopia-2015/08/18-931"),
        LibraryPiece(id: "beethoven-sonata-49-2", title: "Sonata op. 49 n.º 2, Allegro ma non troppo", composer: "Ludwig van Beethoven", level: .intermediate,
                     startBPM: 72, targetBPM: 120, minutesPerDay: 20,
                     about: "Una de las «sonatas fáciles» de Beethoven: tresillos, escalas y estilo clásico.",
                     focus: ["Tresillos", "Escalas", "Forma sonata"],
                     tips: ["Tresillos exactos contra corcheas: practica con el metrónomo en subdivisión de tresillo."],
                     license: pd, mutopiaID: "Mutopia-2006/06/05-776"),
        LibraryPiece(id: "satie-gymnopedie-1", title: "Gymnopédie n.º 1", composer: "Erik Satie", level: .intermediate,
                     startBPM: 54, targetBPM: 72, minutesPerDay: 15,
                     about: "Lenta y suspendida: bajo y acorde en la izquierda, melodía tranquila arriba.",
                     focus: ["Saltos", "Pedal", "Sonido"],
                     tips: ["El salto de la izquierda (bajo → acorde): practícalo solo hasta poder hacerlo sin mirar.",
                            "Toca muy piano pero con sonido redondo: el peso del brazo, no los dedos."],
                     license: pd, mutopiaID: "Mutopia-2014/12/14-37"),
        LibraryPiece(id: "satie-gnossienne-1", title: "Gnossienne n.º 1", composer: "Erik Satie", level: .intermediate,
                     startBPM: 54, targetBPM: 66, minutesPerDay: 15,
                     about: "Sin compases ni barras: una melodía misteriosa con adornos de sabor oriental.",
                     focus: ["Ritmo libre", "Adornos", "Ambiente"],
                     tips: ["Aunque no hay compases, mantén un pulso interior estable en la izquierda."],
                     license: bysa + " 4.0", mutopiaID: "Mutopia-2015/07/23-2035"),
        LibraryPiece(id: "chopin-preludio-4", title: "Preludio en mi menor, op. 28 n.º 4", composer: "Frédéric Chopin", level: .intermediate,
                     startBPM: 52, targetBPM: 60, minutesPerDay: 15,
                     about: "Melodía triste sobre acordes que cambian nota a nota en la izquierda.",
                     focus: ["Sonido cantabile", "Acordes", "Pedal"],
                     tips: ["Acordes de la izquierda muy suaves y ligados: escucha qué nota cambia en cada uno.",
                            "La melodía canta por encima: un poco más de peso en el dedo que la toca."],
                     license: pd, mutopiaID: "Mutopia-2016/10/28-468"),
        LibraryPiece(id: "chopin-preludio-7", title: "Preludio en la mayor, op. 28 n.º 7", composer: "Frédéric Chopin", level: .intermediate,
                     startBPM: 50, targetBPM: 60, minutesPerDay: 10,
                     about: "Muy corto: una mazurca suave con acordes en las dos manos.",
                     focus: ["Acordes", "Voz superior"],
                     tips: ["En cada acorde de la derecha, la nota de arriba es la melodía: que destaque."],
                     license: pd, mutopiaID: "Mutopia-2015/01/17-470"),
        LibraryPiece(id: "chopin-preludio-20", title: "Preludio en do menor, op. 28 n.º 20", composer: "Frédéric Chopin", level: .intermediate,
                     startBPM: 40, targetBPM: 52, minutesPerDay: 10,
                     about: "Una marcha fúnebre de acordes grandes, de fortissimo a pianissimo.",
                     focus: ["Acordes", "Dinámicas", "Peso"],
                     tips: ["Acordes con el peso del brazo, todas las notas a la vez.",
                            "Gradúa bien los tres planos: ff, p y pp."],
                     license: pd, mutopiaID: "Mutopia-2011/06/19-472"),
        LibraryPiece(id: "grieg-hoja-album", title: "Hoja de álbum, op. 12 n.º 7", composer: "Edvard Grieg", level: .intermediate,
                     startBPM: 72, targetBPM: 108, minutesPerDay: 15,
                     about: "De las Piezas líricas: una melodía nostálgica y delicada.",
                     focus: ["Fraseo", "Melodía", "Rubato"],
                     tips: ["Deja respirar las frases con un poco de rubato, volviendo siempre al pulso."],
                     license: bysa + " 4.0", mutopiaID: "Mutopia-2017/10/15-2194"),
        LibraryPiece(id: "schumann-ensueno", title: "Ensueño (Träumerei), op. 15 n.º 7", composer: "Robert Schumann", level: .intermediate,
                     startBPM: 56, targetBPM: 72, minutesPerDay: 15,
                     about: "De Escenas de niños: varias voces entrelazadas y una melodía que sube una y otra vez.",
                     focus: ["Polifonía", "Pedal", "Sonido cantabile"],
                     tips: ["Hay varias voces repartidas entre las manos: aprende cuál lleva la melodía en cada compás.",
                            "Cambios de pedal frecuentes y limpios."],
                     license: pd, mutopiaID: "Mutopia-2005/12/27-504"),
        LibraryPiece(id: "schumann-paises-lejanos", title: "De países y gentes lejanos, op. 15 n.º 1", composer: "Robert Schumann", level: .intermediate,
                     startBPM: 60, targetBPM: 80, minutesPerDay: 15,
                     about: "Melodía tranquila sobre tresillos en el medio y bajo en la izquierda.",
                     focus: ["Tres planos sonoros", "Tresillos"],
                     tips: ["Tres planos: melodía clara, tresillos muy suaves y bajo presente."],
                     license: pd, mutopiaID: "Mutopia-2006/01/01-354"),
        LibraryPiece(id: "mozart-k545", title: "Sonata K. 545, I. Allegro", composer: "W. A. Mozart", level: .intermediate,
                     startBPM: 76, targetBPM: 132, minutesPerDay: 20,
                     about: "La «sonata facile»: clara, brillante y llena de escalas.",
                     focus: ["Escalas", "Bajo de Alberti", "Estilo clásico"],
                     tips: ["Las escalas, igualadas y sin acentos: practícalas con ritmos y con el metrónomo.",
                            "El bajo de Alberti siempre por debajo de la melodía."],
                     license: bysa + " 3.0", mutopiaID: "Mutopia-2013/09/01-998"),

        // MARK: Avanzado
        LibraryPiece(id: "chopin-nocturno-9-2", title: "Nocturno op. 9 n.º 2", composer: "Frédéric Chopin", level: .advanced,
                     startBPM: 72, targetBPM: 108, minutesPerDay: 25,
                     about: "El nocturno más famoso: melodía muy ornamentada sobre un acompañamiento en 12/8 (tempo en corcheas).",
                     focus: ["Ornamentos", "Rubato", "Pedal", "Saltos"],
                     tips: ["El acompañamiento de la izquierda (bajo y acorde) tiene que ir solo y suave antes de juntar.",
                            "Los adornos largos se reparten sobre el acompañamiento: cuenta dónde cae cada grupo."],
                     license: bysa + " 3.0", mutopiaID: "Mutopia-2014/12/18-1590"),
        LibraryPiece(id: "chopin-vals-64-1", title: "Vals del minuto, op. 64 n.º 1", composer: "Frédéric Chopin", level: .advanced,
                     startBPM: 100, targetBPM: 176, minutesPerDay: 20,
                     about: "Vals rápido y brillante: la mano derecha gira sin parar sobre el vals de la izquierda.",
                     focus: ["Velocidad", "Ligereza", "Vals"],
                     tips: ["La velocidad sale de la ligereza: dedos cerca de las teclas y muñeca suelta.",
                            "El vals de la izquierda nunca se acelera aunque la derecha corra."],
                     license: pd, mutopiaID: "Mutopia-2015/01/17-483"),
        LibraryPiece(id: "chopin-preludio-15", title: "Preludio «Gota de agua», op. 28 n.º 15", composer: "Frédéric Chopin", level: .advanced,
                     startBPM: 50, targetBPM: 66, minutesPerDay: 20,
                     about: "Una nota repetida (la «gota») atraviesa toda la obra; la parte central se vuelve sombría y enorme.",
                     focus: ["Nota repetida", "Planos sonoros", "Pedal"],
                     tips: ["La nota repetida siempre en segundo plano, sin acentos.",
                            "En la parte central, el crescendo se construye poco a poco: no llegues al ff demasiado pronto."],
                     license: pd, mutopiaID: "Mutopia-2015/01/16-471"),
        LibraryPiece(id: "beethoven-claro-de-luna", title: "Sonata «Claro de luna», op. 27 n.º 2", composer: "Ludwig van Beethoven", level: .advanced,
                     startBPM: 46, targetBPM: 56, minutesPerDay: 25,
                     about: "Sonata completa: un primer movimiento lento de tresillos, un allegretto y un final muy virtuoso.",
                     focus: ["Tresillos", "Pedal", "Planos sonoros"],
                     tips: ["Empieza por el primer movimiento: tresillos muy iguales y la melodía de arriba bien cantada.",
                            "El tercer movimiento es mucho más difícil: trabájalo aparte, por secciones."],
                     license: bysa, mutopiaID: "Mutopia-2007/02/11-276"),
        LibraryPiece(id: "beethoven-patetica-2", title: "Sonata «Patética», op. 13, II. Adagio cantabile", composer: "Ludwig van Beethoven", level: .advanced,
                     startBPM: 40, targetBPM: 52, minutesPerDay: 20,
                     about: "Una de las melodías más bellas de Beethoven, con acompañamiento en semicorcheas.",
                     focus: ["Sonido cantabile", "Legato", "Planos sonoros"],
                     tips: ["La melodía y el acompañamiento van en la misma mano: el pulgar acompaña suave y los dedos 4-5 cantan."],
                     license: pd, mutopiaID: "Mutopia-2011/10/25-295"),
        LibraryPiece(id: "debussy-claro-de-luna", title: "Clair de lune (Suite bergamasque)", composer: "Claude Debussy", level: .advanced,
                     startBPM: 40, targetBPM: 52, minutesPerDay: 25,
                     about: "Impresionismo puro: colores, pedal y una parte central con arpegios que fluyen (tempo en negra con puntillo).",
                     focus: ["Pedal", "Color", "Arpegios", "Rubato"],
                     tips: ["Al principio, las dos manos forman una sola línea: escúchalas como un único instrumento.",
                            "En los arpegios centrales, el pedal se cambia con la armonía y la melodía sale del pulgar."],
                     license: pd, mutopiaID: "Mutopia-2010/12/21-1778"),
        LibraryPiece(id: "debussy-arabesca-1", title: "Arabesca n.º 1", composer: "Claude Debussy", level: .advanced,
                     startBPM: 56, targetBPM: 80, minutesPerDay: 20,
                     about: "Arpegios que fluyen entre las manos y tresillos contra corcheas.",
                     focus: ["Polirritmia", "Arpegios", "Fluidez"],
                     tips: ["Tresillos contra corcheas: practica la combinación lentamente hasta que salga sola.",
                            "Los arpegios repartidos entre manos tienen que sonar como uno solo, sin costuras."],
                     license: pd, mutopiaID: "Mutopia-2011/10/25-1777"),
        LibraryPiece(id: "mozart-marcha-turca", title: "Marcha turca (Sonata K. 331, III)", composer: "W. A. Mozart", level: .advanced,
                     startBPM: 80, targetBPM: 132, minutesPerDay: 20,
                     about: "El famoso rondó «alla turca»: semicorcheas rápidas y acordes arpegiados que imitan la percusión.",
                     focus: ["Velocidad", "Acordes arpegiados", "Claridad"],
                     tips: ["Las semicorcheas del tema, ligeras y claras, sin pedal.",
                            "Los acordes arpegiados de la izquierda, rápidos y desde abajo, como un golpe de tambor."],
                     license: pd, mutopiaID: "Mutopia-2015/08/13-108"),
        LibraryPiece(id: "chopin-fantasia-impromptu", title: "Fantasía-Impromptu, op. 66", composer: "Frédéric Chopin", level: .advanced,
                     startBPM: 60, targetBPM: 84, minutesPerDay: 30,
                     about: "Virtuosismo: semicorcheas en la derecha contra tresillos en la izquierda, con una parte central lenta y cantabile (tempo en blanca).",
                     focus: ["Polirritmia 4 contra 3", "Velocidad", "Cantabile"],
                     tips: ["El 4 contra 3: practica solo las dos primeras notas de cada parte hasta sentir dónde coinciden.",
                            "Trabaja la parte central lenta aparte: es otra forma de tocar, cantando."],
                     license: pd, mutopiaID: "Mutopia-2009/09/05-1693"),
    ]

    static func piece(_ id: String?) -> LibraryPiece? {
        guard let id else { return nil }
        return byID[id]
    }

    static func pieces(in level: LibraryLevel) -> [LibraryPiece] {
        all.filter { $0.level == level && $0.isVisible && $0.pdfURL != nil }
    }
}
