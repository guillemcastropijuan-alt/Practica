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
        [LessonSection(id: "pedal-pie", title: L("El pedal, paso a paso"), symbol: "shoe.fill",
                       footer: L("El pie también toca el piano."), lessons: all)]
    }

    static let all: [FoundationLesson] = [
        FoundationLesson(
            id: "d-pie", title: L("Dónde va el pie"), subtitle: L("Talón en el suelo"), symbol: "shoe.fill",
            pages: [
                IntroPage(title: L("El de la derecha"),
                          text: L("De los dos o tres pedales, el que se usa casi siempre es el de la derecha, y se pisa con el pie derecho. El izquierdo descansa en el suelo."),
                          visual: .none),
                IntroPage(title: L("El talón no se mueve"),
                          text: L("Apoya el talón en el suelo y pon encima del pedal la parte ancha del pie, donde nacen los dedos. Se mueve solo el tobillo. Si levantas toda la pierna, te cansas y se oyen golpes."),
                          visual: .none),
                IntroPage(title: L("Pegado al pedal"),
                          text: L("Al soltar, el zapato no se separa: sube con el pedal. Así no hace ruido y estás listo para volver a pisar."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Dónde va el talón?"), [L("En el suelo, quieto"), L("En el aire"), L("Encima del pedal")]),
                q(L("¿Qué se mueve al pisar?"), [L("El tobillo"), L("Toda la pierna"), L("Los dedos de la mano")]),
                q(L("Al soltar, el pie…"), [L("Sube tocando el pedal"), L("Se separa bastante"), L("Se va al suelo")]),
                q(L("¿Qué pedal se usa casi siempre?"), [L("El de la derecha"), L("El de la izquierda"), L("El de en medio")]),
            ]), questions: 4),
        FoundationLesson(
            id: "d-pisar-soltar", title: L("Pisa y suelta"), subtitle: L("Tus primeros cambios de pedal"), symbol: "arrow.up.arrow.down",
            pages: [
                IntroPage(title: L("La barra dorada es tu pie"),
                          text: L("Cuando la barra toca la raya blanca, el pie está abajo. En el hueco entre dos barras, sube un momento y vuelve a bajar."),
                          visual: .none),
                IntroPage(title: L("Suelta con el acorde nuevo"),
                          text: L("Parece raro, pero el pie sube justo cuando bajan las manos. Si sueltas antes, se queda un hueco; si sueltas después, se mezclan los dos acordes."),
                          visual: .sound(passage(clean: true), low: 36)),
            ],
            exercise: .pedal([
                drill([(L("Do"), c, 4), (L("Do"), c, 4), (L("Do"), c, 4)], bpm: 60),
                drill([(L("Do"), c, 4), (L("Fa"), f, 4), (L("Do"), c, 4)], bpm: 60),
                drill([(L("Do"), c, 4), (L("Sol"), g, 4), (L("Do"), c, 4), (L("Do"), c, 4)], bpm: 63),
            ]), questions: 3),
        FoundationLesson(
            id: "d-partitura", title: L("El pedal en la partitura"), subtitle: L("Ped., asteriscos y rayas"), symbol: "doc.text.magnifyingglass",
            pages: [
                IntroPage(title: L("Dos maneras de escribirlo"),
                          text: L("La antigua: «Ped.» para pisar y un asterisco para soltar. La moderna: una raya por debajo; donde hace un piquito, se cambia."),
                          visual: .symbols([MusicSymbol(glyph: Glyph.pedal, name: L("Pisa")), MusicSymbol(glyph: Glyph.pedalUp, name: L("Suelta"))])),
                IntroPage(title: L("Y muchas veces, nada"),
                          text: L("«Con pedale» significa: ponlo tú donde haga falta. «Senza pedale», sin pedal. Y si no pone nada en una pieza romántica, casi siempre lleva: lo decides con el oído."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Qué indica este signo?"), [L("Pisar"), L("Soltar"), L("Repetir")], glyph: Glyph.pedal),
                q(L("¿Y este?"), [L("Soltar"), L("Pisar más fuerte"), L("Tocar una octava más arriba")], glyph: Glyph.pedalUp),
                q(L("«Con pedale» quiere decir…"), [L("Usa el pedal donde haga falta"), L("Pisa y no sueltes"), L("Usa el pedal izquierdo")]),
                q(L("En la raya moderna, el piquito es…"), [L("Un cambio de pedal"), L("Un acento"), L("Un silencio")]),
            ]), questions: 4),
        FoundationLesson(
            id: "d-cambio", title: L("El cambio limpio"), subtitle: L("Un pedal por acorde"), symbol: "arrow.triangle.2.circlepath",
            pages: [
                IntroPage(title: L("Escucha la diferencia"),
                          text: L("Aquí se cambia con cada acorde: todo queda unido y a la vez claro."),
                          visual: .sound(passage(clean: true), low: 36)),
                IntroPage(title: L("Y aquí no se cambia"),
                          text: L("Lo mismo con el pie abajo todo el rato. Es el error más común al empezar."),
                          visual: .sound(passage(clean: false), low: 36)),
                IntroPage(title: L("En tu piano"),
                          text: L("Toca do y fa con un solo dedo cada uno, muy lentos, intentando que no se oiga ni un hueco ni una mezcla. Eso lo hace el pie, no el dedo."),
                          visual: .none),
            ],
            exercise: .pedal([
                drill([(L("Do"), c, 4), (L("Fa"), f, 4), (L("Sol"), g, 4), (L("Do"), c, 4)]),
                drill([(L("Lam"), am, 4), (L("Fa"), f, 4), (L("Do"), c, 4), (L("Sol"), g, 4)], bpm: 72),
                drill([(L("Do"), c, 2), (L("Sol"), g, 2), (L("Lam"), am, 2), (L("Fa"), f, 2), (L("Do"), c, 4)], bpm: 63),
            ]), questions: 3),
        FoundationLesson(
            id: "d-armonia", title: L("¿Cuándo cambio?"), subtitle: L("Sigue al bajo"), symbol: "ear.fill",
            pages: [
                IntroPage(title: L("Manda el acorde"),
                          text: L("No se cambia en cada compás porque sí, sino cuando cambia el acorde. Hay compases con un pedal y compases con tres."),
                          visual: .none),
                IntroPage(title: L("El truco: el bajo"),
                          text: L("La nota más grave casi siempre avisa: si el bajo es nuevo, pedal nuevo. Y las notas graves son las que más ensucian si se mezclan."),
                          visual: .sound(SoundClip(notes: [48, 41, 43, 48], length: 1.1, gap: 1.1), low: 36)),
                IntroPage(title: L("Si la melodía va por pasos"),
                          text: L("Do, re, mi, fa pisados a la vez suenan a niebla. Cuando la melodía va nota a nota en la zona media, cambia más a menudo."),
                          visual: .sound(scaleWet, low: 60)),
            ],
            exercise: .pedal([
                drill([(L("Do"), c, 4), (L("Fa"), f, 2), (L("Sol"), g, 2), (L("Do"), c, 4)]),
                drill([(L("Lam"), am, 3), (L("Rem"), dm, 3), (L("Mi7"), e7, 3), (L("Lam"), am, 3)], bpm: 80),
                drill([(L("Do"), c, 2), (L("Do"), c, 2), (L("Fa"), f, 1), (L("Sol"), g, 1), (L("Do"), c, 2)], bpm: 54),
            ]), questions: 3),
        FoundationLesson(
            id: "d-bajo", title: L("Atrapa el bajo"), subtitle: L("El pedal en los valses"), symbol: "figure.dance",
            pages: [
                IntroPage(title: L("Una mano que está en dos sitios"),
                          text: L("En un vals, la izquierda toca un bajo grave y salta a los acordes. El dedo tiene que irse, pero el pedal guarda el bajo sonando."),
                          visual: .sound(SoundClip(notes: [48, 64, 67, 43, 59, 65, 48, 64, 67], length: 0.6, gap: 0.45), low: 36)),
                IntroPage(title: L("Pisa antes de saltar"),
                          text: L("Orden exacto: tocas el bajo, pisas, y entonces saltas. Si saltas antes de pisar, el bajo se pierde."),
                          visual: .none),
                IntroPage(title: L("Arriba en el tres"),
                          text: L("En los valses rápidos de Chopin se pisa en el uno y se suelta en el tres. Así respira y se puede bailar."),
                          visual: .none),
            ],
            exercise: .pedal([
                drill([(L("Do"), [48, 64, 67], 3), (L("Sol"), [43, 59, 65], 3), (L("Do"), [48, 64, 67], 3)], bpm: 84, broken: true),
                drill([(L("Lam"), [45, 60, 64], 3), (L("Rem"), [50, 62, 65], 3), (L("Mi7"), [40, 59, 62], 3), (L("Lam"), [45, 60, 64], 3)], bpm: 96, broken: true),
            ]), questions: 2),
        FoundationLesson(
            id: "d-sin", title: L("Cuándo no se pone"), subtitle: L("Bach, escalas y notas cortas"), symbol: "nosign",
            pages: [
                IntroPage(title: L("Bach no tenía"),
                          text: L("Sus instrumentos no tenían este pedal. En su música, unir las notas es trabajo de los dedos. Si pones pedal, que casi no se note."),
                          visual: .none),
                IntroPage(title: L("Las escalas, limpias"),
                          text: L("Compara esta escala con la de la página siguiente."),
                          visual: .sound(scaleDry, low: 60)),
                IntroPage(title: L("Con el pie abajo"),
                          text: L("Las notas vecinas chocan. Por eso en Mozart y en las escalas rápidas se toca seco o con toques cortísimos."),
                          visual: .sound(scaleWet, low: 60)),
                IntroPage(title: L("Si hay puntitos, pie quieto"),
                          text: L("Un staccato con el pedal pisado deja de ser corto. Y en el ragtime de Joplin pasa igual: la gracia es que salte."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Cuál de estas lleva más pedal?"), [L("Un nocturno de Chopin"), L("Una invención de Bach"), L("Una escala de Mozart")]),
                q(L("Escucha: ¿cómo está tocada?"), [L("Con el pedal pisado"), L("Sin pedal")], sound: scaleWet),
                q(L("Escucha: ¿y esta?"), [L("Sin pedal"), L("Con el pedal pisado")], sound: scaleDry),
                q(L("Con notas en staccato, el pedal…"), [L("Mejor quieto"), L("Siempre abajo"), L("Se pisa dos veces por nota")]),
                q(L("En Bach, unir las notas lo hacen…"), [L("Los dedos"), L("El pie"), L("El afinador")]),
            ]), questions: 5),
        FoundationLesson(
            id: "d-ritmico", title: L("Pedal con el golpe"), subtitle: L("El otro tipo de pedal"), symbol: "bolt.fill",
            pages: [
                IntroPage(title: L("Dos pedales distintos"),
                          text: L("El que ya sabes va después de la nota: une. El rítmico va a la vez que la nota: pisas y tocas juntos, y sueltas enseguida. No une, da fuerza."),
                          visual: .none),
                IntroPage(title: L("Para qué"),
                          text: L("Para acentos, marchas y el primer tiempo de un baile. El pedal abre todas las cuerdas y el acorde suena más grande."),
                          visual: .sound(SoundClip(notes: c + f + g + c, length: 0.55, gap: 0.9, chordSize: 4), low: 36)),
            ],
            exercise: .quiz([
                q(L("El pedal rítmico se pisa…"), [L("A la vez que la nota"), L("Después de la nota"), L("Antes de sentarte")]),
                q(L("¿Para unir dos acordes?"), [L("El que va después de la nota"), L("El rítmico"), L("Ninguno")]),
                q(L("¿Para dar fuerza a un acento?"), [L("El rítmico"), L("El izquierdo"), L("Soltar todos")]),
            ]), questions: 3),
        FoundationLesson(
            id: "d-nocturno", title: L("El pedal de los nocturnos"), subtitle: L("Un solo gesto por acorde"), symbol: "moon.stars.fill",
            pages: [
                IntroPage(title: L("El bajo sostiene todo"),
                          text: L("En un nocturno, la izquierda abre un arpegio muy ancho desde un bajo grave. El pedal lo convierte en un solo acorde enorme."),
                          visual: .sound(SoundClip(notes: [36, 48, 55, 64, 60, 55], length: 2, gap: 0.33), low: 36)),
                IntroPage(title: L("Cambia con el bajo, no con la melodía"),
                          text: L("La melodía puede llevar notas que no son del acorde: arriba, en los agudos, molestan poco. Lo que no perdona es mezclar dos bajos."),
                          visual: .none),
                IntroPage(title: L("El oído decide"),
                          text: L("Cada piano y cada sala resuenan distinto. Un pianista no cambia el pedal igual en casa que en un teatro: escucha y corrige sobre la marcha."),
                          visual: .none),
            ],
            exercise: .pedal([
                drill([(L("Do"), [36, 48, 55, 64, 60, 55], 3), (L("Fa"), [41, 53, 60, 69, 65, 60], 3), (L("Do"), [36, 48, 55, 64, 60, 55], 3)], bpm: 60, broken: true),
                drill([(L("Lam"), [45, 52, 60, 64, 60, 52], 3), (L("Rem"), [38, 50, 57, 65, 62, 57], 3), (L("Mi7"), [40, 52, 59, 68, 62, 59], 3), (L("Lam"), [45, 52, 60, 64, 60, 52], 3)], bpm: 66, broken: true),
            ]), questions: 2),
    ]
}
