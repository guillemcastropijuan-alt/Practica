import Foundation

/// «Viajar por el teclado»: arpegios, acordes rotos y escalas de dos o tres octavas
enum TravelLessons {
    static let section = LessonSection(
        id: "recorrer", title: L("Viajar por el teclado"), symbol: "arrow.left.and.right",
        footer: L("Arpegios y escalas de dos y tres octavas: la mano, los trucos y cómo practicarlos."), lessons: lessons)

    // MARK: Ejercicios

    /// «do4/1 mi4/2 sol4/3» → notas iguales con su dedo; la última, larga
    private static func line(_ text: String, _ beats: Double, last: Double = 2) -> String {
        let all = text.split(separator: " ")
        return all.enumerated().map { i, note in
            let p = note.split(separator: "/")
            return "\(p[0]):\(i == all.count - 1 ? last : beats):\(p[1])"
        }.joined(separator: " ")
    }

    /// Sube y vuelve a bajar con los mismos dedos
    private static func upDown(_ text: String, _ beats: Double = 1, last: Double = 2) -> String {
        let all = text.split(separator: " ")
        return line((all + all.dropLast().reversed()).joined(separator: " "), beats, last: last)
    }

    private static func clip(_ title: String, _ tip: String, bpm: Double = 72, right: String = "", left: String = "") -> HandClip {
        HandClip(title, bpm: bpm, right: right, left: left, tips: [ClipTip(beat: 0, text: tip)])
    }

    private static let right3 = "do4/1 mi4/2 sol4/3 do5/1 mi5/2 sol5/3 do6/5"
    private static let left3 = "do3/5 mi3/4 sol3/2 do4/1 mi4/4 sol4/2 do5/1"
    private static let scaleR = "do4/1 re4/2 mi4/3 fa4/1 sol4/2 la4/3 si4/4 do5/1 re5/2 mi5/3 fa5/1 sol5/2 la5/3 si5/4 do6/5"
    private static let scaleL = "do3/5 re3/4 mi3/3 fa3/2 sol3/1 la3/3 si3/2 do4/1 re4/4 mi4/3 fa4/2 sol4/1 la4/3 si4/2 do5/1"

    private static let blocksR = clip(L("Bloques · derecha"), L("Toca las notas a la vez, suelta y lleva la mano entera al siguiente do."), bpm: 60,
        right: "do4+mi4+sol4:2:1+2+3 do5+mi5+sol5:2:1+2+3 do6+mi6+sol6:2:1+2+3 do5+mi5+sol5:2:1+2+3 do4+mi4+sol4:2:1+2+3")
    private static let blocksL = clip(L("Bloques · izquierda"), L("Lo mismo con la izquierda: 4-2-1 cae siempre en la misma forma."), bpm: 60,
        left: "mi3+sol3+do4:2:4+2+1 mi4+sol4+do5:2:4+2+1 mi3+sol3+do4:2:4+2+1 mi2+sol2+do3:2:4+2+1 mi3+sol3+do4:2:4+2+1")
    private static let hinge = clip(L("La bisagra: sol y do"), L("Solo el pase. Mientras suena el sol, el pulgar ya está encima del do."), bpm: 60,
        right: line("sol4/3 do5/1 sol4/3 do5/1 sol4/3 do5/1 sol4/3 do5/1", 1))
    private static let hinge4 = clip(L("Cuatro notas alrededor del pase"), L("Añade una nota a cada lado. Que el pase suene igual que las demás."), bpm: 66,
        right: line("mi4/2 sol4/3 do5/1 mi5/2 do5/1 sol4/3 mi4/2 sol4/3 do5/1 mi5/2 do5/1 sol4/3 mi4/2", 1))
    private static let hingeL = clip(L("La bisagra con la izquierda"), L("Aquí es el 4 el que salta por encima del pulgar. El pulgar no aprieta: es el eje."), bpm: 60,
        left: line("do4/1 mi4/4 do4/1 mi4/4 do4/1 mi4/4 do4/1", 1))
    private static let hinge4L = clip(L("Izquierda, con una nota a cada lado"), L("Sol, do, mi, sol y vuelta. El brazo lleva la mano, no la lanza."), bpm: 66,
        left: line("sol3/2 do4/1 mi4/4 sol4/2 mi4/4 do4/1 sol3/2 do4/1 mi4/4 sol4/2 mi4/4 do4/1 sol3/2", 1))

    static let twoOctavesR = clip(L("Dos octavas · derecha"), L("Dedos 1-2-3, 1-2-3 y el 5 arriba del todo."), right: upDown(right3))
    private static let minorR = clip(L("La menor · derecha"), L("Otro acorde, los mismos dedos: 1-2-3, 1-2-3, 5."), right: upDown("la3/1 do4/2 mi4/3 la4/1 do5/2 mi5/3 la5/5"))
    private static let twoOctavesL = clip(L("Dos octavas · izquierda"), L("5-4-2-1 y luego 4-2-1."), left: upDown(left3))
    private static let minorL = clip(L("La menor · izquierda"), L("Los mismos dedos: 5-4-2-1, 4-2-1."), left: upDown("la2/5 do3/4 mi3/2 la3/1 do4/4 mi4/2 la4/1"))

    private static let groups3 = clip(L("Grupos de tres"), L("Cada grupo empieza una nota más arriba. Entre grupo y grupo, la mano se cierra un instante."), bpm: 76,
        right: line("do4/1 mi4/3 sol4/5 mi4/1 sol4/2 do5/5 sol4/1 do5/3 mi5/5 do5/1 mi5/3 sol5/5 mi5/5 do5/3 sol4/1 do5/5 sol4/2 mi4/1 sol4/5 mi4/3 do4/1", 1))
    static let groups4 = clip(L("Grupos de cuatro"), L("1-2-3-5 y luego 1-2-4-5: la mano se abre una octava y se vuelve a cerrar."), bpm: 88,
        right: line("do4/1 mi4/2 sol4/3 do5/5 mi4/1 sol4/2 do5/4 mi5/5 sol4/1 do5/2 mi5/4 sol5/5 do5/1 mi5/2 sol5/3 do6/5", 1))
    private static let groups4L = clip(L("Grupos de cuatro · izquierda"), L("5-4-2-1, y en el tercer grupo 5-3-2-1."), bpm: 88,
        left: line("do3/5 mi3/4 sol3/2 do4/1 mi3/5 sol3/4 do4/2 mi4/1 sol3/5 do4/3 mi4/2 sol4/1 do4/5 mi4/4 sol4/2 do5/1", 1))

    private static let seventhR = clip(L("Do7 · derecha"), L("Ahora caben cuatro dedos antes del pase: 1-2-3-4."), bpm: 80,
        right: upDown("do4/1 mi4/2 sol4/3 sib4/4 do5/1 mi5/2 sol5/3 sib5/4 do6/5"))
    private static let seventhL = clip(L("Do7 · izquierda"), L("Cinco dedos seguidos, 5-4-3-2-1, y luego 4-3-2-1."), bpm: 80,
        left: upDown("do3/5 mi3/4 sol3/3 sib3/2 do4/1 mi4/4 sol4/3 sib4/2 do5/1"))
    private static let seventhMinor = clip(L("La menor con séptima"), L("Todo teclas blancas: la-do-mi-sol, 1-2-3-4."), bpm: 80,
        right: upDown("la3/1 do4/2 mi4/3 sol4/4 la4/1 do5/2 mi5/3 sol5/4 la5/5"))

    private static let scaleStops = clip(L("Escala con paradas"), L("Corre y para en cada pulgar. Mientras paras, coloca la mano para el grupo que viene."), bpm: 84,
        right: "do4:0.5:1 re4:0.5:2 mi4:0.5:3 fa4:1.5:1 sol4:0.5:2 la4:0.5:3 si4:0.5:4 do5:1.5:1 re5:0.5:2 mi5:0.5:3 fa5:1.5:1 sol5:0.5:2 la5:0.5:3 si5:0.5:4 do6:2:5")
    private static let scale2R = clip(L("Escala de dos octavas · derecha"), L("Grupos de 3 y de 4: 1-2-3, 1-2-3-4, 1-2-3, 1-2-3-4-5."), bpm: 92, right: upDown(scaleR))
    private static let scale2L = clip(L("Escala de dos octavas · izquierda"), L("5-4-3-2-1, 3-2-1, 4-3-2-1, 3-2-1."), bpm: 92, left: upDown(scaleL))

    private static let dMajor = clip(L("Re mayor · derecha"), L("Empieza en blanca: dedos de siempre. El fa♯ lo toca el 2, sin estirar el brazo."),
        right: upDown("re4/1 fa#4/2 la4/3 re5/1 fa#5/2 la5/3 re6/5"))
    private static let bFlat = clip(L("Si♭ mayor · derecha"), L("Empieza en negra: 2, y el pulgar espera al re."),
        right: upDown("sib3/2 re4/1 fa4/2 sib4/4 re5/1 fa5/2 sib5/4"))
    private static let eFlat = clip(L("Mi♭ mayor · derecha"), L("El pulgar cae en el sol, la única blanca. La mano, metida hacia dentro."),
        right: upDown("mib4/2 sol4/1 sib4/2 mib5/4 sol5/1 sib5/2 mib6/4"))

    private static let shared = clip(L("Una octava cada mano"), L("La izquierda empieza y la derecha sigue. Que no se note el cambio."), bpm: 84,
        right: "-:3 do4:1:1 mi4:1:2 sol4:1:3 do5:1:5 sol4:1:3 mi4:1:2 do4:1:1",
        left: "do3:1:5 mi3:1:3 sol3:1:1 -:7 sol3:1:1 mi3:1:3 do3:2:5")
    private static let sharedLong = clip(L("Tres octavas entre las dos"), L("Cuando la derecha toca, la izquierda ya vuela por encima hacia el siguiente do."), bpm: 76,
        right: "-:3 do4:1:1 mi4:1:3 sol4:1:5 -:3 do6:2:2",
        left: "do3:1:5 mi3:1:3 sol3:1:1 -:3 do5:1:5 mi5:1:3 sol5:1:1")

    private static let addOne = clip(L("Corre y para"), L("Tres notas rápidas y descansa en el pulgar. En la parada, suelta la muñeca."), bpm: 84,
        right: "do4:0.5:1 mi4:0.5:2 sol4:0.5:3 do5:1.5:1 mi5:0.5:2 sol5:0.5:3 do6:1.5:5 sol5:0.5:3 mi5:0.5:2 do5:1.5:1 sol4:0.5:3 mi4:0.5:2 do4:2:1")
    private static let longShort = clip(L("Larga-corta"), L("Cambia el ritmo: larga, corta, larga, corta. Cada pase te toca unas veces lento y otras rápido."), bpm: 84,
        right: "do4:1.5:1 mi4:0.5:2 sol4:1.5:3 do5:0.5:1 mi5:1.5:2 sol5:0.5:3 do6:1.5:5 sol5:0.5:3 mi5:1.5:2 do5:0.5:1 sol4:1.5:3 mi4:0.5:2 do4:2:1")
    private static let shortLong = clip(L("Corta-larga"), L("Al revés: corta, larga. Ahora el pase del sol al do es el rápido."), bpm: 84,
        right: "do4:0.5:1 mi4:1.5:2 sol4:0.5:3 do5:1.5:1 mi5:0.5:2 sol5:1.5:3 do6:0.5:5 sol5:1.5:3 mi5:0.5:2 do5:1.5:1 sol4:0.5:3 mi4:1.5:2 do4:2:1")
    private static let threeOctaves = clip(L("Tres octavas"), L("El premio: el mismo dibujo una vez más. No pienses en diez notas, piensa en tres grupos."),
        right: upDown("do3/1 mi3/2 sol3/3 do4/1 mi4/2 sol4/3 do5/1 mi5/2 sol5/3 do6/5"))

    // MARK: Lecciones

    private static func lesson(_ id: String, _ title: String, _ subtitle: String, _ symbol: String, _ pages: [IntroPage], _ clips: [HandClip]) -> FoundationLesson {
        FoundationLesson(id: id, title: title, subtitle: subtitle, symbol: symbol, pages: pages, exercise: .travel(clips), questions: clips.count)
    }

    static let lessons: [FoundationLesson] = [
        lesson("r-mano", L("La mano que viaja"), L("Posición y bloques"), "hand.raised.fill", [
            IntroPage(title: L("No son muchas notas"),
                      text: L("Do-mi-sol, do-mi-sol, do-mi-sol: un arpegio largo es una sola forma de la mano que se repite más arriba. Lo difícil no son las notas, es llevar la mano de un sitio al siguiente sin que se oiga."),
                      visual: .hands(twoOctavesR)),
            IntroPage(title: L("La mano, de lado"),
                      text: L("Nudillos altos, como una cúpula, para que el pulgar quepa por debajo. Muñeca a la altura de las teclas y suelta. Codo un poco separado del cuerpo, que pueda ir de lado. Siéntate centrado: si vas a subir mucho, inclina el tronco, no estires el brazo."),
                      visual: .posture),
            IntroPage(title: L("No te estires"),
                      text: L("El fallo más común es abrir la mano para llegar al siguiente do. No se llega estirando: se llega moviendo el brazo. Toca, suelta y deja que la mano se cierre un poco mientras viaja. Lo pruebas ahora con bloques: las tres notas a la vez, y salto."),
                      visual: .hands(blocksR)),
        ], [blocksR, blocksL]),
        lesson("r-pulgar", L("El pase sin bache"), L("Solo el momento difícil"), "arrow.turn.down.right", [
            IntroPage(title: L("Así y así no"),
                      text: L("Casi todos los arpegios se atascan en el mismo sitio: el pulgar. Empieza a moverse en cuanto suelta su tecla, no cuando ya le toca. Cuando suena el 3, el pulgar ya va de camino."),
                      visual: .thumbPass),
            IntroPage(title: L("No hace falta que quede pegado"),
                      text: L("Lento, el pulgar llega por debajo. Rápido no da tiempo: la mano entera da un saltito de lado y el pulgar cae en su sitio. Es normal y lo hacen todos los pianistas. Con pedal no se oye el hueco."),
                      visual: .none),
            IntroPage(title: L("Practica solo la bisagra"),
                      text: L("Si repites el arpegio entero, tocas diez notas fáciles por cada pase difícil. Mejor al revés: coge las dos notas del pase y repítelas. Luego añade una a cada lado."),
                      visual: .hands(hinge)),
        ], [hinge, hinge4, hingeL, hinge4L]),
        lesson("r-derecha", L("Dos octavas con la derecha"), L("Do mayor y la menor"), "arrow.up.right", [
            IntroPage(title: L("Subiendo"),
                      text: L("1-2-3, 1-2-3 y arriba del todo el 5. El codo va un poco por delante, como si tirara de la mano hacia la derecha. El pulgar pesa más que los otros dedos: tócalo más suave para que no dé un golpe cada tres notas."),
                      visual: .hands(twoOctavesR)),
            IntroPage(title: L("Bajando"),
                      text: L("Ahora es el 3 el que pasa por encima del pulgar. Al tocar el do con el pulgar, no lo sueltes de golpe: la mano gira sobre él y el 3 cae en el sol. La muñeca guía, los dedos solo se posan."),
                      visual: .none),
        ], [twoOctavesR, minorR]),
        lesson("r-izquierda", L("Dos octavas con la izquierda"), L("El 4 cruza por encima"), "arrow.down.left", [
            IntroPage(title: L("Los dedos"),
                      text: L("Subiendo: 5-4-2-1 y el 4 cruza por encima del pulgar para seguir 4-2-1. Bajando: el pulgar pasa por debajo del 4. Es la mano de los nocturnos y de casi todos los acompañamientos."),
                      visual: .hands(twoOctavesL)),
            IntroPage(title: L("¿4 o 3?"),
                      text: L("Entre el 5 y el 2 hay un dedo que elegir. Si la segunda nota es blanca, como el mi en do mayor, usa el 4. Si es negra, como el fa♯ en re mayor, suele ir mejor el 3. Elige uno y no lo cambies nunca: la mano aprende el camino, no las notas."),
                      visual: .none),
        ], [twoOctavesL, minorL]),
        lesson("r-grupos", L("Grupos que suben"), L("Tres o cuatro notas y te mueves"), "chart.bar.fill", [
            IntroPage(title: L("El mismo acorde, un escalón más"),
                      text: L("Do-mi-sol, mi-sol-do, sol-do-mi… Cada grupo es una inversión del mismo acorde. Aquí no hay pase de pulgar: acabas el grupo, sueltas y la mano se coloca entera en el siguiente."),
                      visual: .hands(groups3)),
            IntroPage(title: L("De cuatro en cuatro"),
                      text: L("Con cuatro notas la mano se abre una octava. Gira un poco el antebrazo del pulgar al meñique, como al abrir una puerta, y el meñique no tendrá que hacer fuerza. Entre grupo y grupo la mano se cierra: si la dejas abierta todo el rato, te cansarás en un minuto."),
                      visual: .hands(groups4)),
        ], [groups3, groups4, groups4L]),
        lesson("r-escala", L("Escalas de dos octavas"), L("Grupos de tres y de cuatro"), "stairs", [
            IntroPage(title: L("Tres, cuatro, tres, cuatro"),
                      text: L("Una escala larga son dos formas que se turnan: tres dedos y cuatro dedos. En do, el pulgar cae siempre en do y en fa. Si sabes dónde cae el pulgar, el resto va solo."),
                      visual: .hands(scale2R)),
            IntroPage(title: L("La izquierda"),
                      text: L("Subiendo: 5-4-3-2-1, pasa el 3, pasa el 4, pasa el 3. Fíjate en que los pulgares caen en sol y en do, no en los mismos sitios que la derecha. Por eso cuesta juntarlas: apréndelas por separado hasta que salgan sin pensar."),
                      visual: .hands(scale2L)),
        ], [scaleStops, scale2R, scale2L]),
        lesson("r-cuatro", L("Acordes de cuatro notas"), L("Arpegios con séptima"), "square.stack.3d.up.fill", [
            IntroPage(title: L("Más dedos, menos pases"),
                      text: L("Un acorde de séptima tiene cuatro notas, así que tocas 1-2-3-4 antes de pasar el pulgar. Las teclas están más juntas y la mano va más cerrada: a mucha gente le sale antes que el de tres."),
                      visual: .hands(seventhR)),
            IntroPage(title: L("El 4, que no se hunda"),
                      text: L("El pulgar pasa justo cuando toca el 4, el dedo más flojo. Mantén los nudillos altos en ese momento: si la mano se cae hacia el meñique, el pulgar no cabe."),
                      visual: .none),
        ], [seventhR, seventhMinor, seventhL]),
        lesson("r-negras", L("Arpegios con teclas negras"), L("Dónde va el pulgar"), "pianokeys", [
            IntroPage(title: L("El pulgar, en blanca"),
                      text: L("Regla de oro: si el acorde mezcla blancas y negras, el pulgar va en una blanca. Por eso si♭ mayor empieza con el 2 y el pulgar espera al re."),
                      visual: .hands(bFlat)),
            IntroPage(title: L("Mano hacia dentro"),
                      text: L("Mete la mano hacia el fondo de las teclas, cerca de las negras. Así no tienes que entrar y salir en cada nota. Y una buena noticia: con negras el pase es más fácil, porque los dedos largos están más altos y dejan sitio al pulgar."),
                      visual: .hands(eFlat)),
        ], [dMajor, bFlat, eFlat]),
        lesson("r-reparto", L("Entre las dos manos"), L("El truco de los pianistas"), "hands.clap.fill", [
            IntroPage(title: L("Repartir es legal"),
                      text: L("Muchísimas cascadas de arpegios se tocan entre las dos manos: una toca tres notas, la otra las tres siguientes, y nadie pasa el pulgar. Suena a tres octavas y es más fácil que dos con una mano."),
                      visual: .hands(sharedLong)),
            IntroPage(title: L("Que parezca una sola"),
                      text: L("El secreto es el relevo: la mano que entra ya está puesta encima de sus teclas antes de que la otra acabe. Con pedal, las notas se quedan sonando y parece que tengas tres manos."),
                      visual: .none),
        ], [shared, sharedLong]),
        lesson("r-rutina", L("Cómo practicarlo"), L("Cinco minutos al día"), "calendar", [
            IntroPage(title: L("La rutina"),
                      text: L("1. Bloques, un minuto: solo llevar la mano.\n2. La bisagra, un minuto.\n3. Dos octavas lentas, una mano, un minuto.\n4. Con ritmos: larga-corta y corta-larga, un minuto.\n5. Entero, a una velocidad a la que no falles.\nCinco minutos cada día valen más que una hora el domingo."),
                      visual: .none),
            IntroPage(title: L("Cuándo subir la velocidad"),
                      text: L("Pon el metrónomo lento, a 60 y una nota por golpe. Si te sale tres veces seguidas limpio, sube 4. Si fallas, baja 8. Cambia de acorde cada semana: do, sol, fa, la menor, re menor."),
                      visual: .none),
            IntroPage(title: L("Si se cansa la mano"),
                      text: L("Cansarse un poco es normal; que duela, no. Si notas tensión en el antebrazo o dolor, para, sacude las manos y vuelve más lento y más suave. Si el dolor sigue otros días, que lo vea un médico o un fisio."),
                      visual: .none),
        ], [addOne, longShort, shortLong, threeOctaves]),
    ]
}

/// Lo regular que va un ejercicio: cuánto tardas entre nota y nota
struct Fluency {
    struct Gap: Identifiable {
        let beat: Double
        /// 1 = como las demás; 2 = el doble
        let ratio: Double
        /// Es un pase del pulgar o un salto de la mano
        let isMove: Bool
        var id: Double { beat }
    }

    let gaps: [Gap]
    let perMinute: Int

    /// El sitio donde más te frenas, si se nota
    var bump: Gap? {
        guard let worst = gaps.max(by: { $0.ratio < $1.ratio }), worst.ratio >= 1.6 else { return nil }
        return worst
    }

    init?(stamps: [(beat: Double, time: TimeInterval)], moves: Set<Double>) {
        let raw = zip(stamps, stamps.dropFirst()).map { a, b in
            (beat: b.beat, pace: max(0.01, b.time - a.time) / max(0.05, b.beat - a.beat), seconds: max(0.01, b.time - a.time))
        }
        guard raw.count >= 4 else { return nil }
        let middle = raw.map(\.pace).sorted()[raw.count / 2]
        gaps = raw.map { Gap(beat: $0.beat, ratio: $0.pace / middle, isMove: moves.contains($0.beat)) }
        perMinute = Int((60 / raw.map(\.seconds).sorted()[raw.count / 2]).rounded())
    }
}
