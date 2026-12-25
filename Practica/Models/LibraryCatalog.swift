import Foundation

/// Niveles de la biblioteca
enum LibraryLevel: Int, CaseIterable, Identifiable {
    case beginner = 1, elementary, intermediate, advanced

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .beginner: return L("Iniciación")
        case .elementary: return L("Elemental")
        case .intermediate: return L("Intermedio")
        case .advanced: return L("Avanzado")
        }
    }

    var subtitle: String {
        switch self {
        case .beginner: return L("Primeros años: lectura, independencia de manos y pulso.")
        case .elementary: return L("Piezas cortas con más velocidad, articulación y carácter.")
        case .intermediate: return L("Repertorio clásico: polifonía, pedal y sonido cantabile.")
        case .advanced: return L("Obras de concierto: virtuosismo, rubato y control del sonido.")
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
    /// En castellano, como están en el catálogo
    let titleES: String
    let composerES: String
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

    var title: String { L(titleES) }
    var composer: String { L(composerES) }

    var artist: String {
        if let author { return author }
        if composerES.hasPrefix("J. S. Bach") { return L("Johann Sebastian Bach") }
        return composer == "W. A. Mozart" ? L("Wolfgang Amadeus Mozart") : composer
    }

    var isVisible: Bool { festival?.isOn() ?? true }

    static func == (a: LibraryPiece, b: LibraryPiece) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    var pdfURL: URL? { Bundle.main.url(forResource: id, withExtension: "pdf") }
    var hasAudio: Bool { ScorePlayer.midiURL(for: id) != nil }

    /// Pasos de la clase, de leer la partitura a tocarla entera
    var steps: [LessonStep] {
        var list: [LessonStep] = [
            LessonStep(title: L("Primer contacto"),
                       detail: L("Escúchala con el botón Escuchar mientras sigues la partitura (también más lenta o con una sola mano). Marca los compases que te parezcan difíciles.")),
            LessonStep(title: L("Manos separadas"),
                       detail: L("Mano derecha y luego izquierda, a {0} BPM, en trozos de cuatro compases. Fíjate en la digitación desde el principio.", startBPM)),
        ]
        for (i, tip) in tips.enumerated() {
            list.append(LessonStep(title: i == 0 ? L("Lo importante de esta obra") : L("Detalle"), detail: tip))
        }
        list += [
            LessonStep(title: L("Manos juntas, despacio"),
                       detail: L("Junta las manos a {0} BPM, trozo a trozo. Si fallas dos veces seguidas, baja 10 BPM.", startBPM)),
            LessonStep(title: L("Sube el tempo"),
                       detail: L("Cuando te salga limpio tres veces seguidas, sube 4 BPM. Objetivo: {0} BPM.", targetBPM)),
            LessonStep(title: L("Interpretación"),
                       detail: L("Tócala entera con dinámicas y fraseo, sin parar aunque falles. Grábate y escúchate al día siguiente.")),
        ]
        return list
    }
}

struct LessonStep: Hashable {
    let title: String
    let detail: String
}

private let pd = L("Dominio público")
private let bysa = L("CC BY-SA")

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
            return LibraryPiece(id: e.id, titleES: e.title, composerES: e.composer, level: level, startBPM: e.start, targetBPM: e.target,
                                minutesPerDay: e.minutes, about: L(e.about), focus: e.focus.map { L($0) }, tips: e.tips.map { L($0) }, license: L(e.license),
                                mutopiaID: e.source ?? "", editor: e.editor, family: e.family, festival: e.festival.flatMap(Festival.init), author: e.artist)
        }
    }()

    struct Author: Identifiable, Hashable {
        let name: String
        let count: Int
        var id: String { name }
        var title: String { name == LibraryCatalog.popular ? L("Canciones populares") : L(name) }
    }

    static let popular = "Popular"

    /// Autores con obras que se ven ahora: primero los que más tienen
    static func authors() -> [Author] {
        Dictionary(grouping: all.filter(\.isVisible), by: \.artist)
            .map { Author(name: $0.key, count: $0.value.count) }
            .sorted { ($1.count, $0.title) < ($0.count, $1.title) }
    }

    private static let byArtist = Dictionary(grouping: all, by: \.artist)

    static func pieces(by author: String, level: LibraryLevel) -> [LibraryPiece] {
        (byArtist[author] ?? []).filter { $0.level == level && $0.isVisible }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    private static let byID = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })

    private static let featured: [LibraryPiece] = [
        // MARK: Iniciación
        LibraryPiece(id: "schumann-melodia", titleES: "Melodía, op. 68 n.º 1", composerES: "Robert Schumann", level: .beginner,
                     startBPM: 60, targetBPM: 92, minutesPerDay: 10,
                     about: L("La primera pieza del Álbum para la juventud: una melodía cantada sobre un acompañamiento tranquilo."),
                     focus: [L("Legato"), L("Melodía y acompañamiento")],
                     tips: [L("La mano derecha canta y la izquierda acompaña más suave: toca la izquierda sola muy piano antes de juntar.")],
                     license: bysa + " 2.5", mutopiaID: "Mutopia-2007/02/11-647"),
        LibraryPiece(id: "schumann-marcha", titleES: "Marcha del soldado, op. 68 n.º 2", composerES: "Robert Schumann", level: .beginner,
                     startBPM: 72, targetBPM: 112, minutesPerDay: 10,
                     about: L("Una marcha alegre con acordes y ritmo con puntillo."),
                     focus: [L("Ritmo"), L("Staccato"), L("Acordes")],
                     tips: [L("El puntillo tiene que ser exacto: cuenta en voz alta «un-y-dos-y» con el metrónomo."),
                            L("Staccato ligero desde la muñeca, sin golpear.")],
                     license: bysa + " 2.5", mutopiaID: "Mutopia-2007/02/11-650"),
        LibraryPiece(id: "schumann-cancion-tarareada", titleES: "Canción tarareada, op. 68 n.º 3", composerES: "Robert Schumann", level: .beginner,
                     startBPM: 56, targetBPM: 80, minutesPerDay: 10,
                     about: L("Una melodía tranquila que pasa de una mano a otra."),
                     focus: [L("Legato"), L("Fraseo")],
                     tips: [L("Cada frase respira al final como si cantaras: deja un pequeño hueco antes de la siguiente.")],
                     license: bysa + " 3.0", mutopiaID: "Mutopia-2011/09/18-651"),
        LibraryPiece(id: "schumann-pequena-pieza", titleES: "Pequeña pieza, op. 68 n.º 5", composerES: "Robert Schumann", level: .beginner,
                     startBPM: 60, targetBPM: 96, minutesPerDay: 10,
                     about: L("Pieza breve a dos voces, perfecta para trabajar la independencia de manos."),
                     focus: [L("Independencia"), L("Legato")],
                     tips: [L("Las dos manos tienen melodía: tócalas juntas muy despacio escuchando las dos líneas.")],
                     license: bysa + " 2.5", mutopiaID: "Mutopia-2007/02/11-653"),
        LibraryPiece(id: "bach-minueto-sol", titleES: "Minueto en sol mayor, BWV Anh. 114", composerES: "J. S. Bach (atrib. Petzold)", level: .beginner,
                     startBPM: 72, targetBPM: 120, minutesPerDay: 15,
                     about: L("El minueto más famoso del Cuaderno de Ana Magdalena Bach."),
                     focus: [L("Lectura"), L("Digitación"), L("Compás de 3/4")],
                     tips: [L("Siente el 3/4: el primer tiempo de cada compás un poco más marcado."),
                            L("En las escalas de la mano derecha, respeta la digitación para pasar el pulgar sin saltos.")],
                     license: pd, mutopiaID: "Mutopia-2017/01/19-75"),
        LibraryPiece(id: "bach-minueto-sol-menor", titleES: "Minueto en sol menor, BWV Anh. 115", composerES: "J. S. Bach (atrib. Petzold)", level: .beginner,
                     startBPM: 72, targetBPM: 116, minutesPerDay: 15,
                     about: L("La pareja en modo menor del minueto en sol: más seria y expresiva."),
                     focus: [L("Lectura"), L("Articulación")],
                     tips: [L("Distingue las notas ligadas de las sueltas: la articulación es lo que da vida a esta pieza.")],
                     license: pd, mutopiaID: "Mutopia-2015/08/21-76"),
        LibraryPiece(id: "mozart-minueto-k2", titleES: "Minueto en fa mayor, K. 2", composerES: "W. A. Mozart", level: .beginner,
                     startBPM: 72, targetBPM: 112, minutesPerDay: 10,
                     about: L("Compuesto por Mozart con seis años: corto, elegante y muy claro."),
                     focus: [L("Pulso"), L("Elegancia")],
                     tips: [L("Toca ligero y sin pesar: piensa en un baile cortesano, no en una marcha.")],
                     license: pd, mutopiaID: "Mutopia-2016/11/30-1770"),
        LibraryPiece(id: "burgmuller-candor", titleES: "La candeur, op. 100 n.º 1", composerES: "Friedrich Burgmüller", level: .beginner,
                     startBPM: 72, targetBPM: 120, minutesPerDay: 10,
                     about: L("El primero de los 25 estudios fáciles: melodía legato en la mano derecha."),
                     focus: [L("Legato"), L("Igualdad")],
                     tips: [L("Que todas las notas de la melodía suenen iguales de fuertes: escucha que ninguna sobresalga.")],
                     license: pd, mutopiaID: "Mutopia-2013/01/12-202"),
        LibraryPiece(id: "czerny-821-1", titleES: "Ejercicio de ocho compases, op. 821 n.º 1", composerES: "Carl Czerny", level: .beginner,
                     startBPM: 60, targetBPM: 120, minutesPerDay: 5,
                     about: L("Ejercicio técnico muy corto: ideal como calentamiento diario."),
                     focus: [L("Técnica"), L("Velocidad")],
                     tips: [L("Úsalo de calentamiento: cinco minutos al día, subiendo el tempo poco a poco cada semana.")],
                     license: pd, mutopiaID: "Mutopia-2015/11/06-2060"),

        // MARK: Elemental
        LibraryPiece(id: "burgmuller-arabesca", titleES: "La arabesca, op. 100 n.º 2", composerES: "Friedrich Burgmüller", level: .elementary,
                     startBPM: 80, targetBPM: 152, minutesPerDay: 15,
                     about: L("Estudio rápido y juguetón con grupos de semicorcheas en las dos manos."),
                     focus: [L("Velocidad"), L("Staccato"), L("Dinámicas")],
                     tips: [L("Los grupos de semicorcheas van ligados y los acordes, cortos: exagera el contraste."),
                            L("Practica los grupos en ritmos (largo-corto y corto-largo) para igualarlos.")],
                     license: pd, mutopiaID: "Mutopia-2013/01/12-203"),
        LibraryPiece(id: "burgmuller-pastoral", titleES: "La pastoral, op. 100 n.º 3", composerES: "Friedrich Burgmüller", level: .elementary,
                     startBPM: 60, targetBPM: 96, minutesPerDay: 15,
                     about: L("Pieza tranquila de carácter campestre, con adornos en la melodía."),
                     focus: [L("Ornamentos"), L("Legato")],
                     tips: [L("Los adornos van ligeros y sin prisa: tócalos primero como notas normales y luego más rápidos.")],
                     license: pd, mutopiaID: "Mutopia-2013/01/12-218"),
        LibraryPiece(id: "burgmuller-inocencia", titleES: "Inocencia, op. 100 n.º 5", composerES: "Friedrich Burgmüller", level: .elementary,
                     startBPM: 72, targetBPM: 132, minutesPerDay: 15,
                     about: L("Un vals delicado con escalas y adornos en la mano derecha."),
                     focus: [L("Escalas"), L("Vals"), L("Delicadeza")],
                     tips: [L("La izquierda lleva el vals: bajo un poco marcado y los acordes suaves.")],
                     license: pd, mutopiaID: "Mutopia-2013/01/12-214"),
        LibraryPiece(id: "burgmuller-balada", titleES: "Balada, op. 100 n.º 15", composerES: "Friedrich Burgmüller", level: .elementary,
                     startBPM: 80, targetBPM: 144, minutesPerDay: 15,
                     about: L("Pieza dramática en modo menor con acordes repetidos y la melodía en el bajo."),
                     focus: [L("Carácter"), L("Acordes repetidos"), L("Dinámicas")],
                     tips: [L("En la primera parte la melodía está en la mano izquierda: que se oiga por encima de los acordes."),
                            L("Acordes repetidos desde la muñeca relajada, sin tensar el brazo.")],
                     license: pd, mutopiaID: "Mutopia-2013/01/12-227"),
        LibraryPiece(id: "schumann-jinete", titleES: "El jinete salvaje, op. 68 n.º 8", composerES: "Robert Schumann", level: .elementary,
                     startBPM: 80, targetBPM: 138, minutesPerDay: 10,
                     about: L("Pieza enérgica con la melodía saltando entre las dos manos."),
                     focus: [L("Staccato"), L("Energía"), L("Melodía en la izquierda")],
                     tips: [L("Cuando la melodía pasa a la izquierda, la derecha acompaña mucho más suave.")],
                     license: bysa + " 2.5", mutopiaID: "Mutopia-2007/02/11-655"),
        LibraryPiece(id: "schumann-campesino", titleES: "El alegre campesino, op. 68 n.º 10", composerES: "Robert Schumann", level: .elementary,
                     startBPM: 72, targetBPM: 116, minutesPerDay: 10,
                     about: L("La melodía va en la mano izquierda mientras la derecha acompaña con acordes."),
                     focus: [L("Melodía en la izquierda"), L("Equilibrio")],
                     tips: [L("Toca la melodía de la izquierda sola y cantando antes de añadir los acordes de la derecha.")],
                     license: bysa + " 2.5", mutopiaID: "Mutopia-2007/02/11-659"),
        LibraryPiece(id: "clementi-sonatina-1", titleES: "Sonatina op. 36 n.º 1", composerES: "Muzio Clementi", level: .elementary,
                     startBPM: 76, targetBPM: 132, minutesPerDay: 20,
                     about: L("La sonatina más tocada por estudiantes: forma sonata en miniatura y estilo clásico."),
                     focus: [L("Estilo clásico"), L("Escalas"), L("Bajo de Alberti")],
                     tips: [L("El bajo de Alberti (acordes partidos de la izquierda) va muy suave e igual."),
                            L("Primer movimiento con claridad y ligereza; segundo cantando; tercero brillante.")],
                     license: pd, mutopiaID: "Mutopia-2016/11/30-804"),
        LibraryPiece(id: "kuhlau-sonatina-1", titleES: "Sonatina op. 20 n.º 1, Allegro", composerES: "Friedrich Kuhlau", level: .elementary,
                     startBPM: 76, targetBPM: 132, minutesPerDay: 20,
                     about: L("Movimiento alegre con escalas y arpegios rápidos."),
                     focus: [L("Escalas"), L("Arpegios"), L("Claridad")],
                     tips: [L("Practica las escalas aparte, en todas las tonalidades que salen en la pieza.")],
                     license: pd, mutopiaID: "Mutopia-2013/02/21-232"),
        LibraryPiece(id: "bach-musette", titleES: "Musette en re mayor, BWV Anh. 126", composerES: "J. S. Bach (atrib.)", level: .elementary,
                     startBPM: 80, targetBPM: 132, minutesPerDay: 15,
                     about: L("Imita una gaita: saltos de octava en la izquierda bajo una melodía alegre."),
                     focus: [L("Saltos"), L("Independencia")],
                     tips: [L("Los saltos de octava de la izquierda: mira el teclado lo menos posible y sigue el pulso.")],
                     license: pd, mutopiaID: "Mutopia-2013/01/06-79"),
        LibraryPiece(id: "beethoven-minueto-woo82", titleES: "Minueto en mi bemol, WoO 82", composerES: "Ludwig van Beethoven", level: .elementary,
                     startBPM: 72, targetBPM: 120, minutesPerDay: 15,
                     about: L("Minueto elegante con un trío central de carácter distinto."),
                     focus: [L("Estilo clásico"), L("Contraste")],
                     tips: [L("Diferencia bien el minueto y el trío: cambia el color del sonido entre las dos partes.")],
                     license: pd, mutopiaID: "Mutopia-2007/01/07-904"),

        // MARK: Intermedio
        LibraryPiece(id: "bach-preludio-do", titleES: "Preludio en do mayor, BWV 846", composerES: "J. S. Bach", level: .intermediate,
                     startBPM: 50, targetBPM: 72, minutesPerDay: 15,
                     about: L("El primer preludio de El clave bien temperado: acordes desplegados que cambian de armonía en cada compás."),
                     focus: [L("Armonía"), L("Igualdad"), L("Sonido")],
                     tips: [L("Toca cada compás como un acorde plaqué para aprender la armonía antes de desplegarlo."),
                            L("Que el sonido crezca y decrezca con la tensión de los acordes, sin acentos.")],
                     license: pd, mutopiaID: "Mutopia-2011/09/12-5"),
        LibraryPiece(id: "bach-invencion-1", titleES: "Invención n.º 1 en do mayor, BWV 772", composerES: "J. S. Bach", level: .intermediate,
                     startBPM: 52, targetBPM: 80, minutesPerDay: 20,
                     about: L("Pequeña obra a dos voces construida sobre un único motivo que pasa de una mano a otra."),
                     focus: [L("Polifonía"), L("Articulación")],
                     tips: [L("Localiza el motivo de las primeras notas cada vez que aparece y hazlo oír."),
                            L("Decide una articulación (ligado/suelto) y mantenla igual en las dos manos.")],
                     license: bysa + " 3.0", mutopiaID: "Mutopia-2008/06/15-40"),
        LibraryPiece(id: "bach-invencion-8", titleES: "Invención n.º 8 en fa mayor, BWV 779", composerES: "J. S. Bach", level: .intermediate,
                     startBPM: 60, targetBPM: 100, minutesPerDay: 20,
                     about: L("Una invención alegre en canon: la izquierda imita a la derecha un compás después."),
                     focus: [L("Polifonía"), L("Canon"), L("Velocidad")],
                     tips: [L("Toca la izquierda sola hasta que tenga el mismo carácter que la derecha."),
                            L("Las corcheas sueltas y las semicorcheas ligadas: así se entiende el canon.")],
                     license: pd, mutopiaID: "Mutopia-2008/06/15-61"),
        LibraryPiece(id: "beethoven-para-elisa", titleES: "Para Elisa, WoO 59", composerES: "Ludwig van Beethoven", level: .intermediate,
                     startBPM: 54, targetBPM: 76, minutesPerDay: 20,
                     about: L("Un rondó: el tema famoso vuelve tres veces entre dos episodios más difíciles."),
                     focus: [L("Pedal"), L("Arpegios"), L("Episodios")],
                     tips: [L("Aprende primero el tema, pero no dejes los episodios para el final: practícalos desde el primer día."),
                            L("El pedal se cambia con cada armonía, nunca a mitad de un arpegio.")],
                     license: pd, mutopiaID: "Mutopia-2015/08/18-931"),
        LibraryPiece(id: "beethoven-sonata-49-2", titleES: "Sonata op. 49 n.º 2, Allegro ma non troppo", composerES: "Ludwig van Beethoven", level: .intermediate,
                     startBPM: 72, targetBPM: 120, minutesPerDay: 20,
                     about: L("Una de las «sonatas fáciles» de Beethoven: tresillos, escalas y estilo clásico."),
                     focus: [L("Tresillos"), L("Escalas"), L("Forma sonata")],
                     tips: [L("Tresillos exactos contra corcheas: practica con el metrónomo en subdivisión de tresillo.")],
                     license: pd, mutopiaID: "Mutopia-2006/06/05-776"),
        LibraryPiece(id: "satie-gymnopedie-1", titleES: "Gymnopédie n.º 1", composerES: "Erik Satie", level: .intermediate,
                     startBPM: 54, targetBPM: 72, minutesPerDay: 15,
                     about: L("Lenta y suspendida: bajo y acorde en la izquierda, melodía tranquila arriba."),
                     focus: [L("Saltos"), L("Pedal"), L("Sonido")],
                     tips: [L("El salto de la izquierda (bajo → acorde): practícalo solo hasta poder hacerlo sin mirar."),
                            L("Toca muy piano pero con sonido redondo: el peso del brazo, no los dedos.")],
                     license: pd, mutopiaID: "Mutopia-2014/12/14-37"),
        LibraryPiece(id: "satie-gnossienne-1", titleES: "Gnossienne n.º 1", composerES: "Erik Satie", level: .intermediate,
                     startBPM: 54, targetBPM: 66, minutesPerDay: 15,
                     about: L("Sin compases ni barras: una melodía misteriosa con adornos de sabor oriental."),
                     focus: [L("Ritmo libre"), L("Adornos"), L("Ambiente")],
                     tips: [L("Aunque no hay compases, mantén un pulso interior estable en la izquierda.")],
                     license: bysa + " 4.0", mutopiaID: "Mutopia-2015/07/23-2035"),
        LibraryPiece(id: "chopin-preludio-4", titleES: "Preludio en mi menor, op. 28 n.º 4", composerES: "Frédéric Chopin", level: .intermediate,
                     startBPM: 52, targetBPM: 60, minutesPerDay: 15,
                     about: L("Melodía triste sobre acordes que cambian nota a nota en la izquierda."),
                     focus: [L("Sonido cantabile"), L("Acordes"), L("Pedal")],
                     tips: [L("Acordes de la izquierda muy suaves y ligados: escucha qué nota cambia en cada uno."),
                            L("La melodía canta por encima: un poco más de peso en el dedo que la toca.")],
                     license: pd, mutopiaID: "Mutopia-2016/10/28-468"),
        LibraryPiece(id: "chopin-preludio-7", titleES: "Preludio en la mayor, op. 28 n.º 7", composerES: "Frédéric Chopin", level: .intermediate,
                     startBPM: 50, targetBPM: 60, minutesPerDay: 10,
                     about: L("Muy corto: una mazurca suave con acordes en las dos manos."),
                     focus: [L("Acordes"), L("Voz superior")],
                     tips: [L("En cada acorde de la derecha, la nota de arriba es la melodía: que destaque.")],
                     license: pd, mutopiaID: "Mutopia-2015/01/17-470"),
        LibraryPiece(id: "chopin-preludio-20", titleES: "Preludio en do menor, op. 28 n.º 20", composerES: "Frédéric Chopin", level: .intermediate,
                     startBPM: 40, targetBPM: 52, minutesPerDay: 10,
                     about: L("Una marcha fúnebre de acordes grandes, de fortissimo a pianissimo."),
                     focus: [L("Acordes"), L("Dinámicas"), L("Peso")],
                     tips: [L("Acordes con el peso del brazo, todas las notas a la vez."),
                            L("Gradúa bien los tres planos: ff, p y pp.")],
                     license: pd, mutopiaID: "Mutopia-2011/06/19-472"),
        LibraryPiece(id: "grieg-hoja-album", titleES: "Hoja de álbum, op. 12 n.º 7", composerES: "Edvard Grieg", level: .intermediate,
                     startBPM: 72, targetBPM: 108, minutesPerDay: 15,
                     about: L("De las Piezas líricas: una melodía nostálgica y delicada."),
                     focus: [L("Fraseo"), L("Melodía"), L("Rubato")],
                     tips: [L("Deja respirar las frases con un poco de rubato, volviendo siempre al pulso.")],
                     license: bysa + " 4.0", mutopiaID: "Mutopia-2017/10/15-2194"),
        LibraryPiece(id: "schumann-ensueno", titleES: "Ensueño (Träumerei), op. 15 n.º 7", composerES: "Robert Schumann", level: .intermediate,
                     startBPM: 56, targetBPM: 72, minutesPerDay: 15,
                     about: L("De Escenas de niños: varias voces entrelazadas y una melodía que sube una y otra vez."),
                     focus: [L("Polifonía"), L("Pedal"), L("Sonido cantabile")],
                     tips: [L("Hay varias voces repartidas entre las manos: aprende cuál lleva la melodía en cada compás."),
                            L("Cambios de pedal frecuentes y limpios.")],
                     license: pd, mutopiaID: "Mutopia-2005/12/27-504"),
        LibraryPiece(id: "schumann-paises-lejanos", titleES: "De países y gentes lejanos, op. 15 n.º 1", composerES: "Robert Schumann", level: .intermediate,
                     startBPM: 60, targetBPM: 80, minutesPerDay: 15,
                     about: L("Melodía tranquila sobre tresillos en el medio y bajo en la izquierda."),
                     focus: [L("Tres planos sonoros"), L("Tresillos")],
                     tips: [L("Tres planos: melodía clara, tresillos muy suaves y bajo presente.")],
                     license: pd, mutopiaID: "Mutopia-2006/01/01-354"),
        LibraryPiece(id: "mozart-k545", titleES: "Sonata K. 545, I. Allegro", composerES: "W. A. Mozart", level: .intermediate,
                     startBPM: 76, targetBPM: 132, minutesPerDay: 20,
                     about: L("La «sonata facile»: clara, brillante y llena de escalas."),
                     focus: [L("Escalas"), L("Bajo de Alberti"), L("Estilo clásico")],
                     tips: [L("Las escalas, igualadas y sin acentos: practícalas con ritmos y con el metrónomo."),
                            L("El bajo de Alberti siempre por debajo de la melodía.")],
                     license: bysa + " 3.0", mutopiaID: "Mutopia-2013/09/01-998"),

        // MARK: Avanzado
        LibraryPiece(id: "chopin-nocturno-9-2", titleES: "Nocturno op. 9 n.º 2", composerES: "Frédéric Chopin", level: .advanced,
                     startBPM: 72, targetBPM: 108, minutesPerDay: 25,
                     about: L("El nocturno más famoso: melodía muy ornamentada sobre un acompañamiento en 12/8 (tempo en corcheas)."),
                     focus: [L("Ornamentos"), L("Rubato"), L("Pedal"), L("Saltos")],
                     tips: [L("El acompañamiento de la izquierda (bajo y acorde) tiene que ir solo y suave antes de juntar."),
                            L("Los adornos largos se reparten sobre el acompañamiento: cuenta dónde cae cada grupo.")],
                     license: bysa + " 3.0", mutopiaID: "Mutopia-2014/12/18-1590"),
        LibraryPiece(id: "chopin-vals-64-1", titleES: "Vals del minuto, op. 64 n.º 1", composerES: "Frédéric Chopin", level: .advanced,
                     startBPM: 100, targetBPM: 176, minutesPerDay: 20,
                     about: L("Vals rápido y brillante: la mano derecha gira sin parar sobre el vals de la izquierda."),
                     focus: [L("Velocidad"), L("Ligereza"), L("Vals")],
                     tips: [L("La velocidad sale de la ligereza: dedos cerca de las teclas y muñeca suelta."),
                            L("El vals de la izquierda nunca se acelera aunque la derecha corra.")],
                     license: pd, mutopiaID: "Mutopia-2015/01/17-483"),
        LibraryPiece(id: "chopin-preludio-15", titleES: "Preludio «Gota de agua», op. 28 n.º 15", composerES: "Frédéric Chopin", level: .advanced,
                     startBPM: 50, targetBPM: 66, minutesPerDay: 20,
                     about: L("Una nota repetida (la «gota») atraviesa toda la obra; la parte central se vuelve sombría y enorme."),
                     focus: [L("Nota repetida"), L("Planos sonoros"), L("Pedal")],
                     tips: [L("La nota repetida siempre en segundo plano, sin acentos."),
                            L("En la parte central, el crescendo se construye poco a poco: no llegues al ff demasiado pronto.")],
                     license: pd, mutopiaID: "Mutopia-2015/01/16-471"),
        LibraryPiece(id: "beethoven-claro-de-luna", titleES: "Sonata «Claro de luna», op. 27 n.º 2", composerES: "Ludwig van Beethoven", level: .advanced,
                     startBPM: 46, targetBPM: 56, minutesPerDay: 25,
                     about: L("Sonata completa: un primer movimiento lento de tresillos, un allegretto y un final muy virtuoso."),
                     focus: [L("Tresillos"), L("Pedal"), L("Planos sonoros")],
                     tips: [L("Empieza por el primer movimiento: tresillos muy iguales y la melodía de arriba bien cantada."),
                            L("El tercer movimiento es mucho más difícil: trabájalo aparte, por secciones.")],
                     license: bysa, mutopiaID: "Mutopia-2007/02/11-276"),
        LibraryPiece(id: "beethoven-patetica-2", titleES: "Sonata «Patética», op. 13, II. Adagio cantabile", composerES: "Ludwig van Beethoven", level: .advanced,
                     startBPM: 40, targetBPM: 52, minutesPerDay: 20,
                     about: L("Una de las melodías más bellas de Beethoven, con acompañamiento en semicorcheas."),
                     focus: [L("Sonido cantabile"), L("Legato"), L("Planos sonoros")],
                     tips: [L("La melodía y el acompañamiento van en la misma mano: el pulgar acompaña suave y los dedos 4-5 cantan.")],
                     license: pd, mutopiaID: "Mutopia-2011/10/25-295"),
        LibraryPiece(id: "debussy-claro-de-luna", titleES: "Clair de lune (Suite bergamasque)", composerES: "Claude Debussy", level: .advanced,
                     startBPM: 40, targetBPM: 52, minutesPerDay: 25,
                     about: L("Impresionismo puro: colores, pedal y una parte central con arpegios que fluyen (tempo en negra con puntillo)."),
                     focus: [L("Pedal"), L("Color"), L("Arpegios"), L("Rubato")],
                     tips: [L("Al principio, las dos manos forman una sola línea: escúchalas como un único instrumento."),
                            L("En los arpegios centrales, el pedal se cambia con la armonía y la melodía sale del pulgar.")],
                     license: pd, mutopiaID: "Mutopia-2010/12/21-1778"),
        LibraryPiece(id: "debussy-arabesca-1", titleES: "Arabesca n.º 1", composerES: "Claude Debussy", level: .advanced,
                     startBPM: 56, targetBPM: 80, minutesPerDay: 20,
                     about: L("Arpegios que fluyen entre las manos y tresillos contra corcheas."),
                     focus: [L("Polirritmia"), L("Arpegios"), L("Fluidez")],
                     tips: [L("Tresillos contra corcheas: practica la combinación lentamente hasta que salga sola."),
                            L("Los arpegios repartidos entre manos tienen que sonar como uno solo, sin costuras.")],
                     license: pd, mutopiaID: "Mutopia-2011/10/25-1777"),
        LibraryPiece(id: "mozart-marcha-turca", titleES: "Marcha turca (Sonata K. 331, III)", composerES: "W. A. Mozart", level: .advanced,
                     startBPM: 80, targetBPM: 132, minutesPerDay: 20,
                     about: L("El famoso rondó «alla turca»: semicorcheas rápidas y acordes arpegiados que imitan la percusión."),
                     focus: [L("Velocidad"), L("Acordes arpegiados"), L("Claridad")],
                     tips: [L("Las semicorcheas del tema, ligeras y claras, sin pedal."),
                            L("Los acordes arpegiados de la izquierda, rápidos y desde abajo, como un golpe de tambor.")],
                     license: pd, mutopiaID: "Mutopia-2015/08/13-108"),
        LibraryPiece(id: "chopin-fantasia-impromptu", titleES: "Fantasía-Impromptu, op. 66", composerES: "Frédéric Chopin", level: .advanced,
                     startBPM: 60, targetBPM: 84, minutesPerDay: 30,
                     about: L("Virtuosismo: semicorcheas en la derecha contra tresillos en la izquierda, con una parte central lenta y cantabile (tempo en blanca)."),
                     focus: [L("Polirritmia 4 contra 3"), L("Velocidad"), L("Cantabile")],
                     tips: [L("El 4 contra 3: practica solo las dos primeras notas de cada parte hasta sentir dónde coinciden."),
                            L("Trabaja la parte central lenta aparte: es otra forma de tocar, cantando.")],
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
