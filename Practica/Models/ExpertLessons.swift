import Foundation

/// Teoría de nivel alto contada fácil: armonía con color, modos, contrapunto, ritmos raros, análisis y estilos
enum ExpertLessons {
    private static func q(_ text: String, _ options: [String], sound: SoundClip? = nil, keys: [Int]? = nil) -> QuizQuestion {
        AdvancedLessons.question(text, options, 0, sound: sound, keys: keys)
    }

    /// Acordes seguidos, todos con el mismo número de notas
    private static func chords(_ list: [[Int]], each: Double = 1.1) -> SoundClip {
        SoundClip(notes: list.flatMap { $0 }, length: each * 0.95, gap: each, chordSize: list.first?.count ?? 3)
    }

    private static func line(_ notes: [Int], gap: Double = 0.35) -> SoundClip { SoundClip(notes: notes, length: gap * 1.2, gap: gap) }

    static var sections: [LessonSection] {
        [
            LessonSection(id: "color", title: L("Armonía con color"), symbol: "paintpalette.fill",
                          footer: L("Los acordes que hacen que una canción suene cara."), lessons: color),
            LessonSection(id: "modos", title: L("Modos y otras escalas"), symbol: "globe.europe.africa.fill",
                          footer: L("Sonar a película, a Irlanda o a Debussy."), lessons: modes),
            LessonSection(id: "contrapunto", title: L("Varias voces a la vez"), symbol: "person.2.wave.2.fill",
                          footer: L("Cánones, fugas y notas de paso."), lessons: counterpoint),
            LessonSection(id: "ritmos-raros", title: L("Ritmos raros"), symbol: "metronome.fill",
                          footer: L("Cinco, siete, hemiolas y swing."), lessons: rhythm),
            LessonSection(id: "analisis", title: L("Entender una partitura"), symbol: "magnifyingglass",
                          footer: L("Ver qué hay detrás de las notas."), lessons: analysis),
        ]
    }

    // MARK: Armonía con color

    static let color: [FoundationLesson] = [
        FoundationLesson(
            id: "x-voces", title: L("Enlazar acordes"), subtitle: L("Que la mano casi no se mueva"),
            symbol: "link",
            pages: [
                IntroPage(title: L("El camino más corto"),
                          text: L("Imagina que cada nota del acorde es una persona. Al cambiar de acorde, la que pueda se queda quieta y las demás dan un paso pequeño. De do (do-mi-sol) a la menor (do-mi-la) solo se mueve una: sol sube a la."),
                          visual: .sound(chords([[60, 64, 67], [60, 64, 69], [60, 65, 69], [59, 62, 67], [60, 64, 67]]), low: 48)),
                IntroPage(title: L("Pruébalo"),
                          text: L("Do – la menor – fa – sol sin levantar la mano. Compáralo con saltar siempre a la posición de libro: suena mucho más suave."),
                          visual: .hands(HandClip(L("Enlaces suaves"), bpm: 60, right: "do4+mi4+sol4:2:1+2+4 do4+mi4+la4:2:1+2+5 do4+fa4+la4:2:1+3+5 si3+re4+sol4:2:1+2+5 do4+mi4+sol4:2:1+2+4"))),
                IntroPage(title: L("Lo que se evita"),
                          text: L("En armonía clásica no se mueven dos voces en quintas u octavas paralelas: dejan de sonar como dos personas y parecen una sola. En el rock, en cambio, se busca justo eso."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("De do mayor a la menor, ¿cuántas notas se mueven?"), [L("Una"), L("Dos"), L("Las tres")]),
                q(L("Una nota que está en los dos acordes…"), [L("Se queda quieta"), L("Salta una octava"), L("Se quita")]),
                q(L("¿Cuál suena más suave?"), [L("Mover cada nota lo mínimo"), L("Saltar con toda la mano"), L("Dejar huecos")]),
                q(L("En la armonía clásica se evitan las…"), [L("Quintas paralelas"), L("Terceras"), L("Notas repetidas")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-sus", title: L("Acordes suspendidos"), subtitle: L("Sus2, sus4 y add9"),
            symbol: "pause.circle.fill",
            pages: [
                IntroPage(title: L("Ni alegre ni triste"),
                          text: L("La tercera decide si un acorde es mayor o menor. Quítala y pon la nota de al lado: sus4 (do-fa-sol) o sus2 (do-re-sol). El acorde se queda flotando."),
                          visual: .sound(chords([[60, 65, 67], [60, 64, 67], [60, 62, 67], [60, 64, 67]]), low: 60)),
                IntroPage(title: L("Add9: la versión pop"),
                          text: L("Si dejas la tercera y además añades el re, tienes Cadd9 (do-mi-sol-re). Está en media música pop: suena abierto y bonito sin complicarse."),
                          visual: .sound(chords([[60, 64, 67, 74], [57, 60, 64, 71], [53, 57, 60, 67]]), low: 48)),
            ],
            exercise: .buildChord([
                ChordTarget(name: L("Csus4"), midis: [60, 65, 67]),
                ChordTarget(name: L("Csus2"), midis: [60, 62, 67]),
                ChordTarget(name: L("Gsus4"), midis: [67, 72, 74]),
                ChordTarget(name: L("Cadd9"), midis: [60, 62, 64, 67]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-novenas", title: L("Novenas, oncenas y trecenas"), subtitle: L("Seguir apilando terceras"),
            symbol: "square.stack.fill",
            pages: [
                IntroPage(title: L("Un piso más"),
                          text: L("Do-mi-sol-si… y si sigues subiendo de tercera en tercera: re (novena), fa (oncena) y la (trecena). Son las mismas notas de siempre, pero una octava más arriba: 9 = 2, 11 = 4, 13 = 6."),
                          visual: .sound(line([48, 52, 55, 58, 62, 65, 69], gap: 0.4), low: 48)),
                IntroPage(title: L("No hace falta tocarlas todas"),
                          text: L("Para un G9 basta con el bajo (sol), la tercera (si), la séptima (fa) y la novena (la). La quinta sobra: nadie la echa de menos."),
                          visual: .hands(HandClip("G9 – Cmaj9", bpm: 54,
                              right: "fa4+la4+si4:2:1+3+4 mi4+si4+re5:2:1+4+5", left: "sol2:2:5 do3:2:3"))),
            ],
            exercise: .quiz([
                q(L("La novena es la misma nota que…"), [L("La segunda"), L("La cuarta"), L("La sexta")]),
                q(L("La trecena es la misma nota que…"), [L("La sexta"), L("La tercera"), L("La quinta")]),
                q(L("En un acorde de novena, ¿qué nota puedes quitar?"), [L("La quinta"), L("La tercera"), L("La séptima")]),
                q(L("La novena de do es…"), [L("Re"), L("Si"), L("Fa")]),
                q(L("¿Cuál es más rico, el primero o el segundo?"), [L("El segundo"), L("El primero")], sound: chords([[48, 60, 64, 67], [48, 59, 62, 64]], each: 1.4)),
            ]), questions: 5),
        FoundationLesson(
            id: "x-disminuido", title: L("El acorde disminuido"), subtitle: L("El de las películas de miedo"),
            symbol: "eye.trianglebadge.exclamationmark.fill",
            pages: [
                IntroPage(title: L("Todo a la misma distancia"),
                          text: L("Cuatro notas separadas siempre por tres semitonos: si-re-fa-la♭. Como todas están igual de lejos, no se sabe cuál manda. Por eso inquieta."),
                          visual: .sound(chords([[59, 62, 65, 68]], each: 1.6), low: 48)),
                IntroPage(title: L("Un pasadizo secreto"),
                          text: L("Ponlo entre dos acordes y sube medio tono: do – do♯dim – re menor. El bajo camina do, do♯, re. También es una puerta: resuelve a sitios muy distintos."),
                          visual: .sound(chords([[48, 60, 64, 67], [49, 58, 64, 67], [50, 57, 65, 69]]), low: 48)),
                IntroPage(title: L("Solo hay tres"),
                          text: L("Si subes tres semitonos vuelves a tener las mismas notas. Así que en todo el piano solo existen tres distintos. Apréndete tres posiciones y los sabes todos."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Qué distancia hay entre sus notas?"), [L("Tres semitonos"), L("Dos semitonos"), L("Cuatro semitonos")]),
                q(L("¿Cuántos acordes disminuidos de séptima distintos hay?"), [L("Tres"), L("Doce"), L("Siete")]),
                q(L("¿Es disminuido?"), [L("Sí"), L("No")], sound: chords([[60, 63, 66, 69]], each: 1.4)),
                q(L("¿Y este?"), [L("No, es mayor"), L("Sí")], sound: chords([[60, 64, 67, 72]], each: 1.4)),
                q(L("Se usa mucho para…"), [L("Pasar de un acorde al siguiente"), L("Terminar una pieza"), L("Marcar el pulso")]),
            ]), questions: 5),
        FoundationLesson(
            id: "x-prestados", title: L("Acordes prestados"), subtitle: L("Un poco de menor en una canción mayor"),
            symbol: "arrow.left.arrow.right.circle.fill",
            pages: [
                IntroPage(title: L("Pedirle uno al vecino"),
                          text: L("Estás en do mayor y le pides un acorde a do menor. El favorito es fa menor en lugar de fa: la baja a la♭ y de repente la canción se pone nostálgica."),
                          visual: .sound(chords([[60, 64, 67], [60, 65, 69], [60, 65, 68], [60, 64, 67]], each: 1.3), low: 60)),
                IntroPage(title: L("Los otros dos famosos"),
                          text: L("La♭ y si♭ mayores también vienen de do menor. La♭ – si♭ – do es el final heroico de un montón de videojuegos y películas."),
                          visual: .sound(chords([[56, 60, 63], [58, 62, 65], [60, 64, 67]], each: 1.1), low: 48)),
            ],
            exercise: .quiz([
                q(L("En do mayor, ¿de dónde viene fa menor?"), [L("De do menor"), L("De sol mayor"), L("De re menor")]),
                q(L("Al cambiar fa por fa menor, ¿qué nota baja?"), [L("La a la♭"), L("Do a si"), L("Fa a mi")]),
                q(L("¿Qué final suena heroico en do?"), [L("La♭ – si♭ – do"), L("Re – mi – fa"), L("Si – la – sol")]),
                q(L("¿Es fa mayor o fa menor?"), [L("Fa menor"), L("Fa mayor")], sound: chords([[60, 65, 68]], each: 1.4)),
            ]), questions: 4),
        FoundationLesson(
            id: "x-napolitana", title: L("La sexta napolitana"), subtitle: L("El truco dramático de Beethoven"),
            symbol: "theatermasks.fill",
            pages: [
                IntroPage(title: L("Medio tono por encima de casa"),
                          text: L("En la menor, el acorde de si♭ mayor no toca nada… y por eso impresiona. Se pone con el re en el bajo (primera inversión) y va al V: mi mayor. Luego, a casa."),
                          visual: .sound(chords([[57, 60, 64, 69], [50, 58, 65, 70], [52, 56, 64, 71], [45, 60, 64, 69]], each: 1.4), low: 36)),
                IntroPage(title: L("Dónde oírla"),
                          text: L("Está casi al principio de la sonata «Claro de luna», en el compás 3. Cuando la toques, no pases de largo: es el momento en que cambia la luz."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("El acorde napolitano está…"), [L("Medio tono por encima de la tónica"), L("Una quinta por encima"), L("Una tercera por debajo")]),
                q(L("En la menor, es el acorde de…"), [L("Si♭ mayor"), L("Sol mayor"), L("Do mayor")]),
                q(L("Después suele venir…"), [L("El V"), L("El IV"), L("Silencio")]),
                q(L("¿En qué obra famosa aparece enseguida?"), [L("Claro de luna de Beethoven"), L("Minueto en sol"), L("Marcha turca")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-sexta-aumentada", title: L("La sexta aumentada"), subtitle: L("Dos notas que se abren hacia la octava"),
            symbol: "arrow.up.and.down",
            pages: [
                IntroPage(title: L("Una puerta que se abre"),
                          text: L("En do: la♭ abajo y fa♯ arriba. La de abajo baja a sol, la de arriba sube a sol. Las dos empujan hacia el mismo sitio, el V, y no hay manera de pararlas."),
                          visual: .sound(chords([[56, 60, 66], [55, 59, 67], [48, 60, 64]], each: 1.4), low: 48)),
                IntroPage(title: L("Tres sabores"),
                          text: L("Italiana: la♭-do-fa♯. Alemana: añade mi♭, y suena igual que un la♭7 de jazz. Francesa: añade re, y es la más rara. Las tres hacen lo mismo: anunciar el V."),
                          visual: .sound(chords([[56, 60, 60, 66], [56, 60, 63, 66], [56, 60, 62, 66]], each: 1.5), low: 48)),
            ],
            exercise: .quiz([
                q(L("¿A qué acorde lleva la sexta aumentada?"), [L("Al V"), L("Al I"), L("Al vi")]),
                q(L("Sus dos notas clave se mueven…"), [L("En direcciones contrarias"), L("Las dos hacia arriba"), L("Se quedan quietas")]),
                q(L("La alemana suena igual que…"), [L("Un acorde de séptima de jazz"), L("Un acorde menor"), L("Un sus4")]),
                q(L("La que añade un re es la…"), [L("Francesa"), L("Italiana"), L("Alemana")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-tritono", title: L("La sustitución de tritono"), subtitle: L("El atajo del jazz"),
            symbol: "shuffle",
            pages: [
                IntroPage(title: L("Dos acordes gemelos"),
                          text: L("Lo importante de un G7 son si y fa. Pues D♭7 tiene las mismas dos: fa y do♭ (que es si). Así que puedes cambiar uno por otro y el oído lo acepta."),
                          visual: .sound(chords([[43, 59, 62, 65], [49, 59, 65, 68]], each: 1.5), low: 36)),
                IntroPage(title: L("El bajo se desliza"),
                          text: L("Dm7 – G7 – C se convierte en Dm7 – D♭7 – C. El bajo baja re, re♭, do: de semitono en semitono. Suena a club de jazz al instante."),
                          visual: .hands(HandClip(L("Dm7 – D♭7 – Cmaj7"), bpm: 54,
                              right: "fa4+la4+do5:2:1+3+5 fa4+lab4+si4:2:1+3+5 mi4+sol4+si4:2:1+2+4", left: "re3:2:1 reb3:2:2 do3:2:3"))),
            ],
            exercise: .quiz([
                q(L("¿Por qué acorde se cambia G7?"), ["D♭7", "D7", "F7"]),
                q(L("¿Qué tienen en común?"), [L("La tercera y la séptima"), L("El bajo"), L("Nada")]),
                q(L("En Dm7 – D♭7 – C, el bajo se mueve…"), [L("De semitono en semitono"), L("De quinta en quinta"), L("No se mueve")]),
                q(L("La distancia entre sol y re♭ es…"), [L("Un tritono"), L("Una quinta justa"), L("Una octava")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-cadencia-rota", title: L("La cadencia rota"), subtitle: L("Cuando esperas el final y no llega"),
            symbol: "arrow.uturn.right.circle.fill",
            pages: [
                IntroPage(title: L("El engaño"),
                          text: L("Todo apunta a casa: sol7… y en vez de do aparece la menor. Es la cadencia rota. Sirve para alargar una frase o para dar un pellizco justo antes del final de verdad."),
                          visual: .sound(chords([[53, 60, 65, 69], [55, 59, 62, 65], [57, 60, 64, 69]], each: 1.3), low: 48)),
                IntroPage(title: L("La andaluza"),
                          text: L("La menor – sol – fa – mi: baja escalón a escalón y se queda en el V. Es el sonido del flamenco y de mil canciones de rock."),
                          visual: .sound(chords([[57, 60, 64], [55, 59, 62], [53, 57, 60], [52, 56, 59]], each: 1.0), low: 48)),
            ],
            exercise: .quiz([
                q(L("En la cadencia rota, el V va al…"), ["vi", "I", "IV"]),
                q(L("¿Llega a casa o engaña?"), [L("Engaña"), L("Llega a casa")], sound: chords([[55, 59, 62, 65], [57, 60, 64, 69]], each: 1.3)),
                q(L("¿Y ahora?"), [L("Llega a casa"), L("Engaña")], sound: chords([[55, 59, 62, 65], [48, 60, 64, 67]], each: 1.3)),
                q(L("La cadencia andaluza en la menor es…"), [L("La m – sol – fa – mi"), L("La m – re – sol – do"), L("Mi – fa – sol – la")]),
            ]), questions: 4),
    ]

    // MARK: Modos

    static let modes: [FoundationLesson] = [
        FoundationLesson(
            id: "x-modos", title: L("Qué son los modos"), subtitle: L("Las mismas teclas, otra casa"),
            symbol: "house.and.flag.fill",
            pages: [
                IntroPage(title: L("Solo teclas blancas"),
                          text: L("Toca las blancas de do a do: escala mayor. Ahora las mismas, pero de re a re, y con re de bajo: suena distinto. No has cambiado de teclas, has cambiado de casa. Eso es un modo."),
                          visual: .sound(line([62, 64, 65, 67, 69, 71, 72, 74]), low: 60)),
                IntroPage(title: L("Los siete"),
                          text: L("Desde do, jónico (la mayor de siempre). Re, dórico. Mi, frigio. Fa, lidio. Sol, mixolidio. La, eólico (la menor natural). Si, locrio, que casi no se usa."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("Blancas de re a re es el modo…"), [L("Dórico"), L("Frigio"), L("Lidio")]),
                q(L("La escala mayor también se llama…"), [L("Jónico"), L("Eólico"), L("Locrio")]),
                q(L("La menor natural es el modo…"), [L("Eólico"), L("Dórico"), L("Mixolidio")]),
                q(L("¿Qué cambia de un modo a otro?"), [L("La nota que hace de casa"), L("La velocidad"), L("El número de notas")]),
                q(L("Blancas de fa a fa es…"), [L("Lidio"), L("Mixolidio"), L("Frigio")]),
            ]), questions: 5),
        FoundationLesson(
            id: "x-dorico", title: L("Dórico y eólico"), subtitle: L("Dos maneras de ser menor"),
            symbol: "leaf.fill",
            pages: [
                IntroPage(title: L("Menor, pero con esperanza"),
                          text: L("El dórico es una escala menor con la sexta más alta. En re: si natural en vez de si♭. Esa nota le quita pena: suena a música celta, a folk y a jazz tranquilo."),
                          visual: .sound(line([62, 65, 69, 71, 69, 67, 65, 64, 62]), low: 60)),
                IntroPage(title: L("Úsalo para improvisar"),
                          text: L("Repite con la izquierda re menor y sol mayor, y con la derecha pasea por las teclas blancas. No hay nota mala."),
                          visual: .hands(HandClip(L("Vamp dórico"), bpm: 84,
                              right: "la4:1:5 si4:1:5 la4:1:4 sol4:1:3 fa4:1:2 sol4:1:3 re4:2:1", left: "re3+fa3+la3:4:5+3+1 re3+sol3+si3:4:5+2+1"))),
            ],
            exercise: .quiz([
                q(L("¿Qué nota tiene más alta el dórico que la menor natural?"), [L("La sexta"), L("La tercera"), L("La segunda")]),
                q(L("En re dórico, la sexta es…"), [L("Si"), L("Si♭"), L("La")]),
                q(L("El dórico es de carácter…"), [L("Menor"), L("Mayor")]),
                q(L("¿Qué acordes usa mucho?"), [L("Re menor y sol mayor"), L("Re mayor y la mayor"), L("Do y do♯")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-lidio", title: L("Lidio y mixolidio"), subtitle: L("Dos maneras de ser mayor"),
            symbol: "sparkles",
            pages: [
                IntroPage(title: L("Lidio: volar"),
                          text: L("Mayor con la cuarta subida. En do: fa♯. Esa nota hace que todo flote. Es la escala de la magia y el asombro en el cine."),
                          visual: .sound(line([60, 64, 67, 66, 64, 62, 60, 72]), low: 60)),
                IntroPage(title: L("Mixolidio: bailar"),
                          text: L("Mayor con la séptima bajada. En do: si♭. Suena a rock, a gaita y a fiesta de pueblo, porque nunca pide volver a casa con tanta fuerza."),
                          visual: .sound(line([60, 64, 67, 70, 69, 67, 65, 64, 60]), low: 60)),
            ],
            exercise: .quiz([
                q(L("¿Qué nota cambia en do lidio?"), [L("Fa pasa a fa♯"), L("Si pasa a si♭"), L("Mi pasa a mi♭")]),
                q(L("¿Y en do mixolidio?"), [L("Si pasa a si♭"), L("Fa pasa a fa♯"), L("La pasa a la♭")]),
                q(L("Para una escena mágica elegirías…"), [L("Lidio"), L("Frigio"), L("Eólico")]),
                q(L("¿Lidio o mixolidio?"), [L("Lidio"), L("Mixolidio")], sound: line([60, 62, 64, 66, 67, 69, 71, 72])),
                q(L("¿Y este?"), [L("Mixolidio"), L("Lidio")], sound: line([60, 62, 64, 65, 67, 69, 70, 72])),
            ]), questions: 5),
        FoundationLesson(
            id: "x-frigio", title: L("Frigio"), subtitle: L("El sabor español"),
            symbol: "flame.fill",
            pages: [
                IntroPage(title: L("Empieza con medio tono"),
                          text: L("De mi a mi en teclas blancas. La gracia está en el fa: queda pegado a la casa y tira hacia abajo, mi – fa – mi."),
                          visual: .sound(line([64, 65, 67, 65, 64, 62, 64]), low: 60)),
                IntroPage(title: L("El truco flamenco"),
                          text: L("Si subes el sol a sol♯ (solo al hacer el acorde de mi), tienes el frigio mayor. Fa – mi, una y otra vez, y ya estás en Andalucía. Albéniz lo usó muchísimo en el piano."),
                          visual: .sound(chords([[52, 56, 59, 64], [53, 57, 60, 65], [52, 56, 59, 64]], each: 1.0), low: 48)),
            ],
            exercise: .quiz([
                q(L("¿Qué distancia hay entre las dos primeras notas del frigio?"), [L("Medio tono"), L("Un tono"), L("Tono y medio")]),
                q(L("Mi frigio usa…"), [L("Solo teclas blancas"), L("Un sostenido"), L("Dos bemoles")]),
                q(L("El frigio mayor lleva…"), [L("Sol♯ en vez de sol"), L("Si♭ en vez de si"), L("Fa♯ en vez de fa")]),
                q(L("¿A qué música recuerda?"), [L("Al flamenco"), L("Al vals"), L("Al minueto")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-tonos-enteros", title: L("La escala de tonos enteros"), subtitle: L("La niebla de Debussy"),
            symbol: "cloud.fog.fill",
            pages: [
                IntroPage(title: L("Seis notas y ningún semitono"),
                          text: L("Do – re – mi – fa♯ – sol♯ – la♯. Todas a la misma distancia, así que ninguna manda y no se sabe dónde está casa. Suena a sueño."),
                          visual: .sound(line([60, 62, 64, 66, 68, 70, 72], gap: 0.45), low: 60)),
                IntroPage(title: L("Solo hay dos"),
                          text: L("La que empieza en do y la que empieza en do♯. Las demás son estas mismas. Úsala con pedal, muy suave, para un momento de duda."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Cuántas notas tiene?"), [L("Seis"), L("Siete"), L("Cinco")]),
                q(L("¿Cuántas escalas de tonos enteros hay?"), [L("Dos"), L("Doce"), L("Tres")]),
                q(L("¿Es de tonos enteros?"), [L("Sí"), L("No")], sound: line([60, 62, 64, 66, 68, 70, 72])),
                q(L("¿Quién la hizo famosa en el piano?"), [L("Debussy"), L("Mozart"), L("Bach")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-octatonica", title: L("La escala octatónica"), subtitle: L("Tono, semitono, tono, semitono"),
            symbol: "8.circle.fill",
            pages: [
                IntroPage(title: L("Ocho notas en vez de siete"),
                          text: L("Vas alternando pasos: semitono, tono, semitono, tono… Do – do♯ – re♯ – mi – fa♯ – sol – la – si♭. Dentro caben muchos acordes que normalmente no se juntan."),
                          visual: .sound(line([60, 61, 63, 64, 66, 67, 69, 70, 72], gap: 0.32), low: 60)),
                IntroPage(title: L("Para qué sirve"),
                          text: L("En jazz se toca encima de un acorde de séptima para darle picante. Stravinski y las bandas sonoras la usan para la tensión y lo misterioso."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("¿Cuántas notas distintas tiene?"), [L("Ocho"), L("Siete"), L("Seis")]),
                q(L("Los pasos son…"), [L("Alternos: semitono y tono"), L("Todos de un tono"), L("Todos de un semitono")]),
                q(L("En jazz se usa sobre…"), [L("Acordes de séptima"), L("Acordes sus2"), L("Silencios")]),
                q(L("Lo que da es…"), [L("Tensión y misterio"), L("Calma"), L("Ritmo")]),
            ]), questions: 4),
    ]

    // MARK: Contrapunto

    static let counterpoint: [FoundationLesson] = [
        FoundationLesson(
            id: "x-notas-paso", title: L("Notas que no son del acorde"), subtitle: L("De paso, bordaduras y retardos"),
            symbol: "figure.walk",
            pages: [
                IntroPage(title: L("De paso y de ida y vuelta"),
                          text: L("Do – re – mi sobre un acorde de do: el re solo pasa por allí, es una nota de paso. Mi – fa – mi: el fa sale a mirar y vuelve, es una bordadura. Casi todas las melodías están hechas con esto."),
                          visual: .sound(line([60, 62, 64, 65, 64, 62, 60], gap: 0.4), low: 60)),
                IntroPage(title: L("Apoyatura y retardo"),
                          text: L("La apoyatura cae en el tiempo fuerte, choca y se resuelve: es el suspiro de Mozart. El retardo es una nota que se queda del acorde anterior y llega tarde a su sitio."),
                          visual: .sound(chords([[60, 65, 69], [59, 65, 67], [59, 62, 67], [60, 64, 67]], each: 1.1), low: 48)),
            ],
            exercise: .quiz([
                q(L("Do – re – mi sobre un acorde de do. El re es…"), [L("Nota de paso"), L("Bordadura"), L("Retardo")]),
                q(L("Mi – fa – mi. El fa es…"), [L("Bordadura"), L("Nota de paso"), L("La tónica")]),
                q(L("La que choca en el tiempo fuerte y se resuelve es la…"), [L("Apoyatura"), L("Nota de paso"), L("Fermata")]),
                q(L("Un retardo es una nota que…"), [L("Se queda del acorde anterior"), L("Se adelanta"), L("Va más grave")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-contrapunto", title: L("El contrapunto"), subtitle: L("Dos melodías que se llevan bien"),
            symbol: "point.3.connected.trianglepath.dotted",
            pages: [
                IntroPage(title: L("Tres maneras de moverse juntas"),
                          text: L("Contrario: una sube y la otra baja; es la que más independencia da. Oblicuo: una se queda quieta. Paralelo: las dos van igual, mejor en terceras o sextas."),
                          visual: .hands(HandClip(L("Movimiento contrario"), bpm: 70,
                              right: "do4:1:1 re4:1:2 mi4:1:3 fa4:1:4 sol4:2:5", left: "do3:1:1 si2:1:2 la2:1:3 sol2:1:4 mi2:2:5"))),
                IntroPage(title: L("La regla de oro"),
                          text: L("Cada voz tiene que sonar bien sola. Cántalas por separado: si una es aburrida o imposible de cantar, el conjunto también lo será."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("Una voz sube y la otra baja. Es movimiento…"), [L("Contrario"), L("Paralelo"), L("Oblicuo")]),
                q(L("Una se queda quieta y la otra se mueve…"), [L("Oblicuo"), L("Contrario"), L("Paralelo")]),
                q(L("En paralelo, lo mejor es ir en…"), [L("Terceras o sextas"), L("Quintas"), L("Segundas")]),
                q(L("¿Cuál hace que se oigan más independientes?"), [L("El contrario"), L("El paralelo")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-canon", title: L("El canon"), subtitle: L("La misma melodía, con retraso"),
            symbol: "repeat",
            pages: [
                IntroPage(title: L("Martinillo a dos voces"),
                          text: L("Uno empieza y, dos compases después, entra el otro con lo mismo. Si la melodía está bien pensada, encaja sola. La has tocado ya: prueba ahora con la izquierda entrando tarde."),
                          visual: .hands(HandClip(L("Martinillo en canon"), bpm: 84,
                              right: "do5:1:1 re5:1:2 mi5:1:3 do5:1:1 do5:1:1 re5:1:2 mi5:1:3 do5:1:1 mi5:1:3 fa5:1:4 sol5:2:5 mi5:1:3 fa5:1:4 sol5:2:5",
                              left: "-:8 do3:1:5 re3:1:4 mi3:1:3 do3:1:5 do3:1:5 re3:1:4 mi3:1:3 do3:1:5"))),
                IntroPage(title: L("Trucos de Bach"),
                          text: L("La segunda voz puede ir más lenta (aumentación), al revés (retrógrado) o boca abajo (inversión): donde una sube, la otra baja lo mismo."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("En un canon, la segunda voz…"), [L("Repite lo mismo más tarde"), L("Hace acordes"), L("Toca solo el bajo")]),
                q(L("Tocar una melodía «boca abajo» es una…"), [L("Inversión"), L("Aumentación"), L("Modulación")]),
                q(L("Con las notas el doble de largas es…"), [L("Aumentación"), L("Retrógrado"), L("Trino")]),
                q(L("¿Qué canción popular es un canon?"), [L("Martinillo"), L("Noche de paz"), L("Cumpleaños feliz")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-fuga", title: L("La fuga"), subtitle: L("Una conversación entre varias voces"),
            symbol: "bubble.left.and.bubble.right.fill",
            pages: [
                IntroPage(title: L("Sujeto y respuesta"),
                          text: L("Una voz sola presenta el tema: el sujeto. Entra la segunda con lo mismo una quinta más arriba: la respuesta. Mientras, la primera sigue con otra melodía, el contrasujeto. Así hasta que han hablado todas."),
                          visual: .sound(line([60, 62, 64, 65, 67, 65, 64, 62, 67, 69, 71, 72, 74], gap: 0.28), low: 60)),
                IntroPage(title: L("Y luego, a jugar"),
                          text: L("Tras la exposición vienen episodios (descansos del tema) y nuevas entradas en otros tonos. Al final las voces se pisan entrando antes de tiempo: es el stretto, el momento de más emoción."),
                          visual: .none),
                IntroPage(title: L("Cómo se estudia"),
                          text: L("Toca cada voz sola. Luego, de dos en dos. Marca todas las entradas del sujeto con un color: son las que tienen que oírse."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("El tema de una fuga se llama…"), [L("Sujeto"), L("Estribillo"), L("Coda")]),
                q(L("La respuesta suele entrar…"), [L("Una quinta por encima"), L("En la misma nota"), L("Un semitono por debajo")]),
                q(L("Cuando las entradas se pisan es un…"), [L("Stretto"), L("Episodio"), L("Calderón")]),
                q(L("Para estudiarla, primero…"), [L("Cada voz sola"), L("Todo junto y rápido"), L("Solo los acordes")]),
            ]), questions: 4),
    ]

    // MARK: Ritmos raros

    static let rhythm: [FoundationLesson] = [
        FoundationLesson(
            id: "x-irregulares", title: L("Compases de 5 y de 7"), subtitle: L("Sumar grupos de dos y de tres"),
            symbol: "5.circle.fill",
            pages: [
                IntroPage(title: L("No cuentes hasta siete"),
                          text: L("Cuenta en grupos. 5/8 es 3+2 o 2+3. 7/8 es 2+2+3, por ejemplo. Dilo con palabras: «ca-fé, ca-fé, plá-ta-no», sin pararte entre una y otra."),
                          visual: .sound(SoundClip(notes: [72, 60, 72, 60, 72, 60, 60, 72, 60, 72, 60, 72, 60, 60], length: 0.18, gap: 0.24), low: 60)),
                IntroPage(title: L("El acento manda"),
                          text: L("Marca solo la primera nota de cada grupo. Si el cuerpo siente el largo y el corto, ya lo tienes. Bartók y la música de los Balcanes están llenos de esto."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("5/8 se puede dividir en…"), ["3 + 2", "4 + 4", "2 + 2"]),
                q(L("7/8 se puede dividir en…"), ["2 + 2 + 3", "3 + 3 + 3", "4 + 4"]),
                q(L("Lo mejor es contar…"), [L("En grupos de 2 y 3"), L("Hasta 7 seguido"), L("Sin contar")]),
                q(L("¿Cuántas corcheas tiene un compás de 7/8?"), [L("Siete"), L("Ocho"), L("Tres")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-hemiola", title: L("La hemiola"), subtitle: L("Tres que parecen dos"),
            symbol: "triangle.lefthalf.filled",
            pages: [
                IntroPage(title: L("El engaño del vals"),
                          text: L("Dos compases de 3/4 son seis negras. Normalmente van 1-2-3, 1-2-3. Si las acentúas 1-2, 1-2, 1-2, parece que el compás se ensancha. Seis notas, otro reparto."),
                          visual: .sound(SoundClip(notes: [72, 60, 60, 72, 60, 60, 72, 60, 72, 60, 72, 60, 72], length: 0.25, gap: 0.33), low: 60)),
                IntroPage(title: L("Dónde está"),
                          text: L("Justo antes de los finales en el barroco, en Brahms a todas horas y en mucha música latina. «America», de West Side Story, alterna 6/8 y 3/4 todo el rato."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("En una hemiola, dos compases de 3/4 suenan como…"), [L("Tres grupos de dos"), L("Dos grupos de cuatro"), L("Uno de cinco")]),
                q(L("¿Cambia el número de notas?"), [L("No, cambian los acentos"), L("Sí, hay más"), L("Sí, hay menos")]),
                q(L("En el barroco sale mucho…"), [L("Antes del final"), L("En la primera nota"), L("Nunca")]),
                q(L("Alternar 6/8 y 3/4 da…"), [L("El mismo efecto"), L("Un vals normal"), L("Una marcha")]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-swing", title: L("Swing y habanera"), subtitle: L("Lo que no se escribe del todo"),
            symbol: "music.quarternote.3",
            pages: [
                IntroPage(title: L("Swing: largo-corto"),
                          text: L("En jazz ves corcheas iguales, pero se tocan como un tresillo sin la nota de en medio: laaargo-corto. Cuanto más rápido, más iguales se vuelven."),
                          visual: .sound(SoundClip(notes: [60, 62, 64, 67, 69, 67, 64, 62, 60], length: 0.3,
                                                   durations: [0.4, 0.2, 0.4, 0.2, 0.4, 0.2, 0.4, 0.2]), low: 60)),
                IntroPage(title: L("Habanera"),
                          text: L("Corchea con puntillo, semicorchea, corchea, corchea. Vino de Cuba y está en Carmen, en el tango y, debajo de todo, en el reguetón."),
                          visual: .hands(HandClip(L("Bajo de habanera"), bpm: 76, left: "do3:0.75:5 sol3:0.25:2 do4:0.5:1 sol3:0.5:2 do3:0.75:5 sol3:0.25:2 do4:0.5:1 sol3:0.5:2 do3:2:5"))),
            ],
            exercise: .quiz([
                q(L("Las corcheas con swing suenan…"), [L("Largo – corto"), L("Corto – largo"), L("Exactamente iguales")]),
                q(L("El swing se parece a…"), [L("Un tresillo sin la de en medio"), L("Cuatro semicorcheas"), L("Un trino")]),
                q(L("La habanera viene de…"), [L("Cuba"), L("Austria"), L("Rusia")]),
                q(L("¿Con swing o iguales?"), [L("Con swing"), L("Iguales")], sound: SoundClip(notes: [60, 62, 64, 65, 67, 65, 64, 62, 60], length: 0.3, durations: [0.4, 0.2, 0.4, 0.2, 0.4, 0.2, 0.4, 0.2])),
                q(L("¿Y aquí?"), [L("Iguales"), L("Con swing")], sound: SoundClip(notes: [60, 62, 64, 65, 67, 65, 64, 62, 60], length: 0.3, gap: 0.3)),
            ]), questions: 5),
        FoundationLesson(
            id: "x-rubato", title: L("El rubato"), subtitle: L("Robar tiempo y devolverlo"),
            symbol: "hourglass",
            pages: [
                IntroPage(title: L("Como al hablar"),
                          text: L("Nadie habla como un metrónomo. En Chopin la melodía se estira en lo importante y luego recupera. La izquierda es el árbol: el tronco casi no se mueve, las hojas sí."),
                          visual: .none),
                IntroPage(title: L("Cómo hacerlo sin que parezca un error"),
                          text: L("Primero, tócalo exacto con metrónomo. Después elige un solo sitio por frase para estirar, casi siempre la nota más alta o la más disonante. Y vuelve al pulso: si no lo devuelves, es ir lento."),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("Rubato significa…"), [L("Robado"), L("Rápido"), L("Repetido")]),
                q(L("En Chopin, ¿qué mano suele guardar el pulso?"), [L("La izquierda"), L("La derecha"), L("Ninguna")]),
                q(L("Antes de hacer rubato conviene…"), [L("Saber tocarlo exacto"), L("Quitar notas"), L("Pisar el pedal")]),
                q(L("¿Dónde se estira más?"), [L("En la nota importante de la frase"), L("En todas"), L("En los silencios")]),
            ]), questions: 4),
    ]

    // MARK: Análisis

    static let analysis: [FoundationLesson] = [
        FoundationLesson(
            id: "x-romanos", title: L("Analizar con números romanos"), subtitle: L("Ver la canción por dentro"),
            symbol: "text.magnifyingglass",
            pages: [
                IntroPage(title: L("El número dice el papel"),
                          text: L("En vez de «do, la menor, fa, sol» escribes I – vi – IV – V. Mayúscula si es mayor, minúscula si es menor. Así ves que mil canciones son la misma en otro tono."),
                          visual: .sound(chords([[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]], each: 1.0), low: 48)),
                IntroPage(title: L("Las inversiones"),
                          text: L("Un 6 al lado quiere decir primera inversión (la tercera en el bajo). Un 6/4, segunda inversión (la quinta en el bajo). I⁶ en do es mi-sol-do."),
                          visual: .sound(chords([[60, 64, 67], [64, 67, 72], [67, 72, 76]], each: 1.0), low: 60)),
                IntroPage(title: L("En cuatro pasos"),
                          text: L("1. ¿En qué tono estoy? 2. ¿Qué notas hay en el tiempo fuerte? 3. Ordénalas en terceras: la de abajo da nombre. 4. ¿Qué número es en esta escala?"),
                          visual: .none),
            ],
            exercise: .quiz([
                q(L("En sol mayor, el V es…"), [L("Re"), L("Do"), L("La")]),
                q(L("Un número en minúscula es un acorde…"), [L("Menor"), L("Mayor"), L("De séptima")]),
                q(L("I⁶ significa que en el bajo está…"), [L("La tercera"), L("La quinta"), L("La sexta")]),
                q(L("Do – la m – fa – sol en do es…"), [L("I – vi – IV – V"), L("I – ii – V – I"), L("IV – I – V – vi")]),
                q(L("En fa mayor, el IV es…"), [L("Si♭"), L("Do"), L("Re menor")]),
            ]), questions: 5),
    ]
}
