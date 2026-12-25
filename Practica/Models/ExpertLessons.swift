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
            LessonSection(id: "color", title: "Armonía con color", symbol: "paintpalette.fill",
                          footer: "Los acordes que hacen que una canción suene cara.", lessons: color),
            LessonSection(id: "modos", title: "Modos y otras escalas", symbol: "globe.europe.africa.fill",
                          footer: "Sonar a película, a Irlanda o a Debussy.", lessons: modes),
            LessonSection(id: "contrapunto", title: "Varias voces a la vez", symbol: "person.2.wave.2.fill",
                          footer: "Cánones, fugas y notas de paso.", lessons: counterpoint),
            LessonSection(id: "ritmos-raros", title: "Ritmos raros", symbol: "metronome.fill",
                          footer: "Cinco, siete, hemiolas y swing.", lessons: rhythm),
            LessonSection(id: "analisis", title: "Entender una partitura", symbol: "magnifyingglass",
                          footer: "Ver qué hay detrás de las notas.", lessons: analysis),
        ]
    }

    // MARK: Armonía con color

    static let color: [FoundationLesson] = [
        FoundationLesson(
            id: "x-voces", title: "Enlazar acordes", subtitle: "Que la mano casi no se mueva",
            symbol: "link",
            pages: [
                IntroPage(title: "El camino más corto",
                          text: "Imagina que cada nota del acorde es una persona. Al cambiar de acorde, la que pueda se queda quieta y las demás dan un paso pequeño. De do (do-mi-sol) a la menor (do-mi-la) solo se mueve una: sol sube a la.",
                          visual: .sound(chords([[60, 64, 67], [60, 64, 69], [60, 65, 69], [59, 62, 67], [60, 64, 67]]), low: 48)),
                IntroPage(title: "Pruébalo",
                          text: "Do – la menor – fa – sol sin levantar la mano. Compáralo con saltar siempre a la posición de libro: suena mucho más suave.",
                          visual: .hands(HandClip("Enlaces suaves", bpm: 60, right: "do4+mi4+sol4:2:1+2+4 do4+mi4+la4:2:1+2+5 do4+fa4+la4:2:1+3+5 si3+re4+sol4:2:1+2+5 do4+mi4+sol4:2:1+2+4"))),
                IntroPage(title: "Lo que se evita",
                          text: "En armonía clásica no se mueven dos voces en quintas u octavas paralelas: dejan de sonar como dos personas y parecen una sola. En el rock, en cambio, se busca justo eso.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("De do mayor a la menor, ¿cuántas notas se mueven?", ["Una", "Dos", "Las tres"]),
                q("Una nota que está en los dos acordes…", ["Se queda quieta", "Salta una octava", "Se quita"]),
                q("¿Cuál suena más suave?", ["Mover cada nota lo mínimo", "Saltar con toda la mano", "Dejar huecos"]),
                q("En la armonía clásica se evitan las…", ["Quintas paralelas", "Terceras", "Notas repetidas"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-sus", title: "Acordes suspendidos", subtitle: "Sus2, sus4 y add9",
            symbol: "pause.circle.fill",
            pages: [
                IntroPage(title: "Ni alegre ni triste",
                          text: "La tercera decide si un acorde es mayor o menor. Quítala y pon la nota de al lado: sus4 (do-fa-sol) o sus2 (do-re-sol). El acorde se queda flotando.",
                          visual: .sound(chords([[60, 65, 67], [60, 64, 67], [60, 62, 67], [60, 64, 67]]), low: 60)),
                IntroPage(title: "Add9: la versión pop",
                          text: "Si dejas la tercera y además añades el re, tienes Cadd9 (do-mi-sol-re). Está en media música pop: suena abierto y bonito sin complicarse.",
                          visual: .sound(chords([[60, 64, 67, 74], [57, 60, 64, 71], [53, 57, 60, 67]]), low: 48)),
            ],
            exercise: .buildChord([
                ChordTarget(name: "Csus4", midis: [60, 65, 67]),
                ChordTarget(name: "Csus2", midis: [60, 62, 67]),
                ChordTarget(name: "Gsus4", midis: [67, 72, 74]),
                ChordTarget(name: "Cadd9", midis: [60, 62, 64, 67]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-novenas", title: "Novenas, oncenas y trecenas", subtitle: "Seguir apilando terceras",
            symbol: "square.stack.fill",
            pages: [
                IntroPage(title: "Un piso más",
                          text: "Do-mi-sol-si… y si sigues subiendo de tercera en tercera: re (novena), fa (oncena) y la (trecena). Son las mismas notas de siempre, pero una octava más arriba: 9 = 2, 11 = 4, 13 = 6.",
                          visual: .sound(line([48, 52, 55, 58, 62, 65, 69], gap: 0.4), low: 48)),
                IntroPage(title: "No hace falta tocarlas todas",
                          text: "Para un G9 basta con el bajo (sol), la tercera (si), la séptima (fa) y la novena (la). La quinta sobra: nadie la echa de menos.",
                          visual: .hands(HandClip("G9 – Cmaj9", bpm: 54,
                              right: "fa4+la4+si4:2:1+3+4 mi4+si4+re5:2:1+4+5", left: "sol2:2:5 do3:2:3"))),
            ],
            exercise: .quiz([
                q("La novena es la misma nota que…", ["La segunda", "La cuarta", "La sexta"]),
                q("La trecena es la misma nota que…", ["La sexta", "La tercera", "La quinta"]),
                q("En un acorde de novena, ¿qué nota puedes quitar?", ["La quinta", "La tercera", "La séptima"]),
                q("La novena de do es…", ["Re", "Si", "Fa"]),
                q("¿Cuál es más rico, el primero o el segundo?", ["El segundo", "El primero"], sound: chords([[48, 60, 64, 67], [48, 59, 62, 64]], each: 1.4)),
            ]), questions: 5),
        FoundationLesson(
            id: "x-disminuido", title: "El acorde disminuido", subtitle: "El de las películas de miedo",
            symbol: "eye.trianglebadge.exclamationmark.fill",
            pages: [
                IntroPage(title: "Todo a la misma distancia",
                          text: "Cuatro notas separadas siempre por tres semitonos: si-re-fa-la♭. Como todas están igual de lejos, no se sabe cuál manda. Por eso inquieta.",
                          visual: .sound(chords([[59, 62, 65, 68]], each: 1.6), low: 48)),
                IntroPage(title: "Un pasadizo secreto",
                          text: "Ponlo entre dos acordes y sube medio tono: do – do♯dim – re menor. El bajo camina do, do♯, re. También es una puerta: resuelve a sitios muy distintos.",
                          visual: .sound(chords([[48, 60, 64, 67], [49, 58, 64, 67], [50, 57, 65, 69]]), low: 48)),
                IntroPage(title: "Solo hay tres",
                          text: "Si subes tres semitonos vuelves a tener las mismas notas. Así que en todo el piano solo existen tres distintos. Apréndete tres posiciones y los sabes todos.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Qué distancia hay entre sus notas?", ["Tres semitonos", "Dos semitonos", "Cuatro semitonos"]),
                q("¿Cuántos acordes disminuidos de séptima distintos hay?", ["Tres", "Doce", "Siete"]),
                q("¿Es disminuido?", ["Sí", "No"], sound: chords([[60, 63, 66, 69]], each: 1.4)),
                q("¿Y este?", ["No, es mayor", "Sí"], sound: chords([[60, 64, 67, 72]], each: 1.4)),
                q("Se usa mucho para…", ["Pasar de un acorde al siguiente", "Terminar una pieza", "Marcar el pulso"]),
            ]), questions: 5),
        FoundationLesson(
            id: "x-prestados", title: "Acordes prestados", subtitle: "Un poco de menor en una canción mayor",
            symbol: "arrow.left.arrow.right.circle.fill",
            pages: [
                IntroPage(title: "Pedirle uno al vecino",
                          text: "Estás en do mayor y le pides un acorde a do menor. El favorito es fa menor en lugar de fa: la baja a la♭ y de repente la canción se pone nostálgica.",
                          visual: .sound(chords([[60, 64, 67], [60, 65, 69], [60, 65, 68], [60, 64, 67]], each: 1.3), low: 60)),
                IntroPage(title: "Los otros dos famosos",
                          text: "La♭ y si♭ mayores también vienen de do menor. La♭ – si♭ – do es el final heroico de un montón de videojuegos y películas.",
                          visual: .sound(chords([[56, 60, 63], [58, 62, 65], [60, 64, 67]], each: 1.1), low: 48)),
            ],
            exercise: .quiz([
                q("En do mayor, ¿de dónde viene fa menor?", ["De do menor", "De sol mayor", "De re menor"]),
                q("Al cambiar fa por fa menor, ¿qué nota baja?", ["La a la♭", "Do a si", "Fa a mi"]),
                q("¿Qué final suena heroico en do?", ["La♭ – si♭ – do", "Re – mi – fa", "Si – la – sol"]),
                q("¿Es fa mayor o fa menor?", ["Fa menor", "Fa mayor"], sound: chords([[60, 65, 68]], each: 1.4)),
            ]), questions: 4),
        FoundationLesson(
            id: "x-napolitana", title: "La sexta napolitana", subtitle: "El truco dramático de Beethoven",
            symbol: "theatermasks.fill",
            pages: [
                IntroPage(title: "Medio tono por encima de casa",
                          text: "En la menor, el acorde de si♭ mayor no toca nada… y por eso impresiona. Se pone con el re en el bajo (primera inversión) y va al V: mi mayor. Luego, a casa.",
                          visual: .sound(chords([[57, 60, 64, 69], [50, 58, 65, 70], [52, 56, 64, 71], [45, 60, 64, 69]], each: 1.4), low: 36)),
                IntroPage(title: "Dónde oírla",
                          text: "Está casi al principio de la sonata «Claro de luna», en el compás 3. Cuando la toques, no pases de largo: es el momento en que cambia la luz.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("El acorde napolitano está…", ["Medio tono por encima de la tónica", "Una quinta por encima", "Una tercera por debajo"]),
                q("En la menor, es el acorde de…", ["Si♭ mayor", "Sol mayor", "Do mayor"]),
                q("Después suele venir…", ["El V", "El IV", "Silencio"]),
                q("¿En qué obra famosa aparece enseguida?", ["Claro de luna de Beethoven", "Minueto en sol", "Marcha turca"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-sexta-aumentada", title: "La sexta aumentada", subtitle: "Dos notas que se abren hacia la octava",
            symbol: "arrow.up.and.down",
            pages: [
                IntroPage(title: "Una puerta que se abre",
                          text: "En do: la♭ abajo y fa♯ arriba. La de abajo baja a sol, la de arriba sube a sol. Las dos empujan hacia el mismo sitio, el V, y no hay manera de pararlas.",
                          visual: .sound(chords([[56, 60, 66], [55, 59, 67], [48, 60, 64]], each: 1.4), low: 48)),
                IntroPage(title: "Tres sabores",
                          text: "Italiana: la♭-do-fa♯. Alemana: añade mi♭, y suena igual que un la♭7 de jazz. Francesa: añade re, y es la más rara. Las tres hacen lo mismo: anunciar el V.",
                          visual: .sound(chords([[56, 60, 60, 66], [56, 60, 63, 66], [56, 60, 62, 66]], each: 1.5), low: 48)),
            ],
            exercise: .quiz([
                q("¿A qué acorde lleva la sexta aumentada?", ["Al V", "Al I", "Al vi"]),
                q("Sus dos notas clave se mueven…", ["En direcciones contrarias", "Las dos hacia arriba", "Se quedan quietas"]),
                q("La alemana suena igual que…", ["Un acorde de séptima de jazz", "Un acorde menor", "Un sus4"]),
                q("La que añade un re es la…", ["Francesa", "Italiana", "Alemana"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-tritono", title: "La sustitución de tritono", subtitle: "El atajo del jazz",
            symbol: "shuffle",
            pages: [
                IntroPage(title: "Dos acordes gemelos",
                          text: "Lo importante de un G7 son si y fa. Pues D♭7 tiene las mismas dos: fa y do♭ (que es si). Así que puedes cambiar uno por otro y el oído lo acepta.",
                          visual: .sound(chords([[43, 59, 62, 65], [49, 59, 65, 68]], each: 1.5), low: 36)),
                IntroPage(title: "El bajo se desliza",
                          text: "Dm7 – G7 – C se convierte en Dm7 – D♭7 – C. El bajo baja re, re♭, do: de semitono en semitono. Suena a club de jazz al instante.",
                          visual: .hands(HandClip("Dm7 – D♭7 – Cmaj7", bpm: 54,
                              right: "fa4+la4+do5:2:1+3+5 fa4+lab4+si4:2:1+3+5 mi4+sol4+si4:2:1+2+4", left: "re3:2:1 reb3:2:2 do3:2:3"))),
            ],
            exercise: .quiz([
                q("¿Por qué acorde se cambia G7?", ["D♭7", "D7", "F7"]),
                q("¿Qué tienen en común?", ["La tercera y la séptima", "El bajo", "Nada"]),
                q("En Dm7 – D♭7 – C, el bajo se mueve…", ["De semitono en semitono", "De quinta en quinta", "No se mueve"]),
                q("La distancia entre sol y re♭ es…", ["Un tritono", "Una quinta justa", "Una octava"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-cadencia-rota", title: "La cadencia rota", subtitle: "Cuando esperas el final y no llega",
            symbol: "arrow.uturn.right.circle.fill",
            pages: [
                IntroPage(title: "El engaño",
                          text: "Todo apunta a casa: sol7… y en vez de do aparece la menor. Es la cadencia rota. Sirve para alargar una frase o para dar un pellizco justo antes del final de verdad.",
                          visual: .sound(chords([[53, 60, 65, 69], [55, 59, 62, 65], [57, 60, 64, 69]], each: 1.3), low: 48)),
                IntroPage(title: "La andaluza",
                          text: "La menor – sol – fa – mi: baja escalón a escalón y se queda en el V. Es el sonido del flamenco y de mil canciones de rock.",
                          visual: .sound(chords([[57, 60, 64], [55, 59, 62], [53, 57, 60], [52, 56, 59]], each: 1.0), low: 48)),
            ],
            exercise: .quiz([
                q("En la cadencia rota, el V va al…", ["vi", "I", "IV"]),
                q("¿Llega a casa o engaña?", ["Engaña", "Llega a casa"], sound: chords([[55, 59, 62, 65], [57, 60, 64, 69]], each: 1.3)),
                q("¿Y ahora?", ["Llega a casa", "Engaña"], sound: chords([[55, 59, 62, 65], [48, 60, 64, 67]], each: 1.3)),
                q("La cadencia andaluza en la menor es…", ["La m – sol – fa – mi", "La m – re – sol – do", "Mi – fa – sol – la"]),
            ]), questions: 4),
    ]

    // MARK: Modos

    static let modes: [FoundationLesson] = [
        FoundationLesson(
            id: "x-modos", title: "Qué son los modos", subtitle: "Las mismas teclas, otra casa",
            symbol: "house.and.flag.fill",
            pages: [
                IntroPage(title: "Solo teclas blancas",
                          text: "Toca las blancas de do a do: escala mayor. Ahora las mismas, pero de re a re, y con re de bajo: suena distinto. No has cambiado de teclas, has cambiado de casa. Eso es un modo.",
                          visual: .sound(line([62, 64, 65, 67, 69, 71, 72, 74]), low: 60)),
                IntroPage(title: "Los siete",
                          text: "Desde do, jónico (la mayor de siempre). Re, dórico. Mi, frigio. Fa, lidio. Sol, mixolidio. La, eólico (la menor natural). Si, locrio, que casi no se usa.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("Blancas de re a re es el modo…", ["Dórico", "Frigio", "Lidio"]),
                q("La escala mayor también se llama…", ["Jónico", "Eólico", "Locrio"]),
                q("La menor natural es el modo…", ["Eólico", "Dórico", "Mixolidio"]),
                q("¿Qué cambia de un modo a otro?", ["La nota que hace de casa", "La velocidad", "El número de notas"]),
                q("Blancas de fa a fa es…", ["Lidio", "Mixolidio", "Frigio"]),
            ]), questions: 5),
        FoundationLesson(
            id: "x-dorico", title: "Dórico y eólico", subtitle: "Dos maneras de ser menor",
            symbol: "leaf.fill",
            pages: [
                IntroPage(title: "Menor, pero con esperanza",
                          text: "El dórico es una escala menor con la sexta más alta. En re: si natural en vez de si♭. Esa nota le quita pena: suena a música celta, a folk y a jazz tranquilo.",
                          visual: .sound(line([62, 65, 69, 71, 69, 67, 65, 64, 62]), low: 60)),
                IntroPage(title: "Úsalo para improvisar",
                          text: "Repite con la izquierda re menor y sol mayor, y con la derecha pasea por las teclas blancas. No hay nota mala.",
                          visual: .hands(HandClip("Vamp dórico", bpm: 84,
                              right: "la4:1:5 si4:1:5 la4:1:4 sol4:1:3 fa4:1:2 sol4:1:3 re4:2:1", left: "re3+fa3+la3:4:5+3+1 re3+sol3+si3:4:5+2+1"))),
            ],
            exercise: .quiz([
                q("¿Qué nota tiene más alta el dórico que la menor natural?", ["La sexta", "La tercera", "La segunda"]),
                q("En re dórico, la sexta es…", ["Si", "Si♭", "La"]),
                q("El dórico es de carácter…", ["Menor", "Mayor"]),
                q("¿Qué acordes usa mucho?", ["Re menor y sol mayor", "Re mayor y la mayor", "Do y do♯"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-lidio", title: "Lidio y mixolidio", subtitle: "Dos maneras de ser mayor",
            symbol: "sparkles",
            pages: [
                IntroPage(title: "Lidio: volar",
                          text: "Mayor con la cuarta subida. En do: fa♯. Esa nota hace que todo flote. Es la escala de la magia y el asombro en el cine.",
                          visual: .sound(line([60, 64, 67, 66, 64, 62, 60, 72]), low: 60)),
                IntroPage(title: "Mixolidio: bailar",
                          text: "Mayor con la séptima bajada. En do: si♭. Suena a rock, a gaita y a fiesta de pueblo, porque nunca pide volver a casa con tanta fuerza.",
                          visual: .sound(line([60, 64, 67, 70, 69, 67, 65, 64, 60]), low: 60)),
            ],
            exercise: .quiz([
                q("¿Qué nota cambia en do lidio?", ["Fa pasa a fa♯", "Si pasa a si♭", "Mi pasa a mi♭"]),
                q("¿Y en do mixolidio?", ["Si pasa a si♭", "Fa pasa a fa♯", "La pasa a la♭"]),
                q("Para una escena mágica elegirías…", ["Lidio", "Frigio", "Eólico"]),
                q("¿Lidio o mixolidio?", ["Lidio", "Mixolidio"], sound: line([60, 62, 64, 66, 67, 69, 71, 72])),
                q("¿Y este?", ["Mixolidio", "Lidio"], sound: line([60, 62, 64, 65, 67, 69, 70, 72])),
            ]), questions: 5),
        FoundationLesson(
            id: "x-frigio", title: "Frigio", subtitle: "El sabor español",
            symbol: "flame.fill",
            pages: [
                IntroPage(title: "Empieza con medio tono",
                          text: "De mi a mi en teclas blancas. La gracia está en el fa: queda pegado a la casa y tira hacia abajo, mi – fa – mi.",
                          visual: .sound(line([64, 65, 67, 65, 64, 62, 64]), low: 60)),
                IntroPage(title: "El truco flamenco",
                          text: "Si subes el sol a sol♯ (solo al hacer el acorde de mi), tienes el frigio mayor. Fa – mi, una y otra vez, y ya estás en Andalucía. Albéniz lo usó muchísimo en el piano.",
                          visual: .sound(chords([[52, 56, 59, 64], [53, 57, 60, 65], [52, 56, 59, 64]], each: 1.0), low: 48)),
            ],
            exercise: .quiz([
                q("¿Qué distancia hay entre las dos primeras notas del frigio?", ["Medio tono", "Un tono", "Tono y medio"]),
                q("Mi frigio usa…", ["Solo teclas blancas", "Un sostenido", "Dos bemoles"]),
                q("El frigio mayor lleva…", ["Sol♯ en vez de sol", "Si♭ en vez de si", "Fa♯ en vez de fa"]),
                q("¿A qué música recuerda?", ["Al flamenco", "Al vals", "Al minueto"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-tonos-enteros", title: "La escala de tonos enteros", subtitle: "La niebla de Debussy",
            symbol: "cloud.fog.fill",
            pages: [
                IntroPage(title: "Seis notas y ningún semitono",
                          text: "Do – re – mi – fa♯ – sol♯ – la♯. Todas a la misma distancia, así que ninguna manda y no se sabe dónde está casa. Suena a sueño.",
                          visual: .sound(line([60, 62, 64, 66, 68, 70, 72], gap: 0.45), low: 60)),
                IntroPage(title: "Solo hay dos",
                          text: "La que empieza en do y la que empieza en do♯. Las demás son estas mismas. Úsala con pedal, muy suave, para un momento de duda.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Cuántas notas tiene?", ["Seis", "Siete", "Cinco"]),
                q("¿Cuántas escalas de tonos enteros hay?", ["Dos", "Doce", "Tres"]),
                q("¿Es de tonos enteros?", ["Sí", "No"], sound: line([60, 62, 64, 66, 68, 70, 72])),
                q("¿Quién la hizo famosa en el piano?", ["Debussy", "Mozart", "Bach"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-octatonica", title: "La escala octatónica", subtitle: "Tono, semitono, tono, semitono",
            symbol: "8.circle.fill",
            pages: [
                IntroPage(title: "Ocho notas en vez de siete",
                          text: "Vas alternando pasos: semitono, tono, semitono, tono… Do – do♯ – re♯ – mi – fa♯ – sol – la – si♭. Dentro caben muchos acordes que normalmente no se juntan.",
                          visual: .sound(line([60, 61, 63, 64, 66, 67, 69, 70, 72], gap: 0.32), low: 60)),
                IntroPage(title: "Para qué sirve",
                          text: "En jazz se toca encima de un acorde de séptima para darle picante. Stravinski y las bandas sonoras la usan para la tensión y lo misterioso.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("¿Cuántas notas distintas tiene?", ["Ocho", "Siete", "Seis"]),
                q("Los pasos son…", ["Alternos: semitono y tono", "Todos de un tono", "Todos de un semitono"]),
                q("En jazz se usa sobre…", ["Acordes de séptima", "Acordes sus2", "Silencios"]),
                q("Lo que da es…", ["Tensión y misterio", "Calma", "Ritmo"]),
            ]), questions: 4),
    ]

    // MARK: Contrapunto

    static let counterpoint: [FoundationLesson] = [
        FoundationLesson(
            id: "x-notas-paso", title: "Notas que no son del acorde", subtitle: "De paso, bordaduras y retardos",
            symbol: "figure.walk",
            pages: [
                IntroPage(title: "De paso y de ida y vuelta",
                          text: "Do – re – mi sobre un acorde de do: el re solo pasa por allí, es una nota de paso. Mi – fa – mi: el fa sale a mirar y vuelve, es una bordadura. Casi todas las melodías están hechas con esto.",
                          visual: .sound(line([60, 62, 64, 65, 64, 62, 60], gap: 0.4), low: 60)),
                IntroPage(title: "Apoyatura y retardo",
                          text: "La apoyatura cae en el tiempo fuerte, choca y se resuelve: es el suspiro de Mozart. El retardo es una nota que se queda del acorde anterior y llega tarde a su sitio.",
                          visual: .sound(chords([[60, 65, 69], [59, 65, 67], [59, 62, 67], [60, 64, 67]], each: 1.1), low: 48)),
            ],
            exercise: .quiz([
                q("Do – re – mi sobre un acorde de do. El re es…", ["Nota de paso", "Bordadura", "Retardo"]),
                q("Mi – fa – mi. El fa es…", ["Bordadura", "Nota de paso", "La tónica"]),
                q("La que choca en el tiempo fuerte y se resuelve es la…", ["Apoyatura", "Nota de paso", "Fermata"]),
                q("Un retardo es una nota que…", ["Se queda del acorde anterior", "Se adelanta", "Va más grave"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-contrapunto", title: "El contrapunto", subtitle: "Dos melodías que se llevan bien",
            symbol: "point.3.connected.trianglepath.dotted",
            pages: [
                IntroPage(title: "Tres maneras de moverse juntas",
                          text: "Contrario: una sube y la otra baja; es la que más independencia da. Oblicuo: una se queda quieta. Paralelo: las dos van igual, mejor en terceras o sextas.",
                          visual: .hands(HandClip("Movimiento contrario", bpm: 70,
                              right: "do4:1:1 re4:1:2 mi4:1:3 fa4:1:4 sol4:2:5", left: "do3:1:1 si2:1:2 la2:1:3 sol2:1:4 mi2:2:5"))),
                IntroPage(title: "La regla de oro",
                          text: "Cada voz tiene que sonar bien sola. Cántalas por separado: si una es aburrida o imposible de cantar, el conjunto también lo será.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("Una voz sube y la otra baja. Es movimiento…", ["Contrario", "Paralelo", "Oblicuo"]),
                q("Una se queda quieta y la otra se mueve…", ["Oblicuo", "Contrario", "Paralelo"]),
                q("En paralelo, lo mejor es ir en…", ["Terceras o sextas", "Quintas", "Segundas"]),
                q("¿Cuál hace que se oigan más independientes?", ["El contrario", "El paralelo"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-canon", title: "El canon", subtitle: "La misma melodía, con retraso",
            symbol: "repeat",
            pages: [
                IntroPage(title: "Martinillo a dos voces",
                          text: "Uno empieza y, dos compases después, entra el otro con lo mismo. Si la melodía está bien pensada, encaja sola. La has tocado ya: prueba ahora con la izquierda entrando tarde.",
                          visual: .hands(HandClip("Martinillo en canon", bpm: 84,
                              right: "do5:1:1 re5:1:2 mi5:1:3 do5:1:1 do5:1:1 re5:1:2 mi5:1:3 do5:1:1 mi5:1:3 fa5:1:4 sol5:2:5 mi5:1:3 fa5:1:4 sol5:2:5",
                              left: "-:8 do3:1:5 re3:1:4 mi3:1:3 do3:1:5 do3:1:5 re3:1:4 mi3:1:3 do3:1:5"))),
                IntroPage(title: "Trucos de Bach",
                          text: "La segunda voz puede ir más lenta (aumentación), al revés (retrógrado) o boca abajo (inversión): donde una sube, la otra baja lo mismo.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("En un canon, la segunda voz…", ["Repite lo mismo más tarde", "Hace acordes", "Toca solo el bajo"]),
                q("Tocar una melodía «boca abajo» es una…", ["Inversión", "Aumentación", "Modulación"]),
                q("Con las notas el doble de largas es…", ["Aumentación", "Retrógrado", "Trino"]),
                q("¿Qué canción popular es un canon?", ["Martinillo", "Noche de paz", "Cumpleaños feliz"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-fuga", title: "La fuga", subtitle: "Una conversación entre varias voces",
            symbol: "bubble.left.and.bubble.right.fill",
            pages: [
                IntroPage(title: "Sujeto y respuesta",
                          text: "Una voz sola presenta el tema: el sujeto. Entra la segunda con lo mismo una quinta más arriba: la respuesta. Mientras, la primera sigue con otra melodía, el contrasujeto. Así hasta que han hablado todas.",
                          visual: .sound(line([60, 62, 64, 65, 67, 65, 64, 62, 67, 69, 71, 72, 74], gap: 0.28), low: 60)),
                IntroPage(title: "Y luego, a jugar",
                          text: "Tras la exposición vienen episodios (descansos del tema) y nuevas entradas en otros tonos. Al final las voces se pisan entrando antes de tiempo: es el stretto, el momento de más emoción.",
                          visual: .none),
                IntroPage(title: "Cómo se estudia",
                          text: "Toca cada voz sola. Luego, de dos en dos. Marca todas las entradas del sujeto con un color: son las que tienen que oírse.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("El tema de una fuga se llama…", ["Sujeto", "Estribillo", "Coda"]),
                q("La respuesta suele entrar…", ["Una quinta por encima", "En la misma nota", "Un semitono por debajo"]),
                q("Cuando las entradas se pisan es un…", ["Stretto", "Episodio", "Calderón"]),
                q("Para estudiarla, primero…", ["Cada voz sola", "Todo junto y rápido", "Solo los acordes"]),
            ]), questions: 4),
    ]

    // MARK: Ritmos raros

    static let rhythm: [FoundationLesson] = [
        FoundationLesson(
            id: "x-irregulares", title: "Compases de 5 y de 7", subtitle: "Sumar grupos de dos y de tres",
            symbol: "5.circle.fill",
            pages: [
                IntroPage(title: "No cuentes hasta siete",
                          text: "Cuenta en grupos. 5/8 es 3+2 o 2+3. 7/8 es 2+2+3, por ejemplo. Dilo con palabras: «ca-fé, ca-fé, plá-ta-no», sin pararte entre una y otra.",
                          visual: .sound(SoundClip(notes: [72, 60, 72, 60, 72, 60, 60, 72, 60, 72, 60, 72, 60, 60], length: 0.18, gap: 0.24), low: 60)),
                IntroPage(title: "El acento manda",
                          text: "Marca solo la primera nota de cada grupo. Si el cuerpo siente el largo y el corto, ya lo tienes. Bartók y la música de los Balcanes están llenos de esto.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("5/8 se puede dividir en…", ["3 + 2", "4 + 4", "2 + 2"]),
                q("7/8 se puede dividir en…", ["2 + 2 + 3", "3 + 3 + 3", "4 + 4"]),
                q("Lo mejor es contar…", ["En grupos de 2 y 3", "Hasta 7 seguido", "Sin contar"]),
                q("¿Cuántas corcheas tiene un compás de 7/8?", ["Siete", "Ocho", "Tres"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-hemiola", title: "La hemiola", subtitle: "Tres que parecen dos",
            symbol: "triangle.lefthalf.filled",
            pages: [
                IntroPage(title: "El engaño del vals",
                          text: "Dos compases de 3/4 son seis negras. Normalmente van 1-2-3, 1-2-3. Si las acentúas 1-2, 1-2, 1-2, parece que el compás se ensancha. Seis notas, otro reparto.",
                          visual: .sound(SoundClip(notes: [72, 60, 60, 72, 60, 60, 72, 60, 72, 60, 72, 60, 72], length: 0.25, gap: 0.33), low: 60)),
                IntroPage(title: "Dónde está",
                          text: "Justo antes de los finales en el barroco, en Brahms a todas horas y en mucha música latina. «America», de West Side Story, alterna 6/8 y 3/4 todo el rato.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("En una hemiola, dos compases de 3/4 suenan como…", ["Tres grupos de dos", "Dos grupos de cuatro", "Uno de cinco"]),
                q("¿Cambia el número de notas?", ["No, cambian los acentos", "Sí, hay más", "Sí, hay menos"]),
                q("En el barroco sale mucho…", ["Antes del final", "En la primera nota", "Nunca"]),
                q("Alternar 6/8 y 3/4 da…", ["El mismo efecto", "Un vals normal", "Una marcha"]),
            ]), questions: 4),
        FoundationLesson(
            id: "x-swing", title: "Swing y habanera", subtitle: "Lo que no se escribe del todo",
            symbol: "music.quarternote.3",
            pages: [
                IntroPage(title: "Swing: largo-corto",
                          text: "En jazz ves corcheas iguales, pero se tocan como un tresillo sin la nota de en medio: laaargo-corto. Cuanto más rápido, más iguales se vuelven.",
                          visual: .sound(SoundClip(notes: [60, 62, 64, 67, 69, 67, 64, 62, 60], length: 0.3,
                                                   durations: [0.4, 0.2, 0.4, 0.2, 0.4, 0.2, 0.4, 0.2]), low: 60)),
                IntroPage(title: "Habanera",
                          text: "Corchea con puntillo, semicorchea, corchea, corchea. Vino de Cuba y está en Carmen, en el tango y, debajo de todo, en el reguetón.",
                          visual: .hands(HandClip("Bajo de habanera", bpm: 76, left: "do3:0.75:5 sol3:0.25:2 do4:0.5:1 sol3:0.5:2 do3:0.75:5 sol3:0.25:2 do4:0.5:1 sol3:0.5:2 do3:2:5"))),
            ],
            exercise: .quiz([
                q("Las corcheas con swing suenan…", ["Largo – corto", "Corto – largo", "Exactamente iguales"]),
                q("El swing se parece a…", ["Un tresillo sin la de en medio", "Cuatro semicorcheas", "Un trino"]),
                q("La habanera viene de…", ["Cuba", "Austria", "Rusia"]),
                q("¿Con swing o iguales?", ["Con swing", "Iguales"], sound: SoundClip(notes: [60, 62, 64, 65, 67, 65, 64, 62, 60], length: 0.3, durations: [0.4, 0.2, 0.4, 0.2, 0.4, 0.2, 0.4, 0.2])),
                q("¿Y aquí?", ["Iguales", "Con swing"], sound: SoundClip(notes: [60, 62, 64, 65, 67, 65, 64, 62, 60], length: 0.3, gap: 0.3)),
            ]), questions: 5),
        FoundationLesson(
            id: "x-rubato", title: "El rubato", subtitle: "Robar tiempo y devolverlo",
            symbol: "hourglass",
            pages: [
                IntroPage(title: "Como al hablar",
                          text: "Nadie habla como un metrónomo. En Chopin la melodía se estira en lo importante y luego recupera. La izquierda es el árbol: el tronco casi no se mueve, las hojas sí.",
                          visual: .none),
                IntroPage(title: "Cómo hacerlo sin que parezca un error",
                          text: "Primero, tócalo exacto con metrónomo. Después elige un solo sitio por frase para estirar, casi siempre la nota más alta o la más disonante. Y vuelve al pulso: si no lo devuelves, es ir lento.",
                          visual: .none),
            ],
            exercise: .quiz([
                q("Rubato significa…", ["Robado", "Rápido", "Repetido"]),
                q("En Chopin, ¿qué mano suele guardar el pulso?", ["La izquierda", "La derecha", "Ninguna"]),
                q("Antes de hacer rubato conviene…", ["Saber tocarlo exacto", "Quitar notas", "Pisar el pedal"]),
                q("¿Dónde se estira más?", ["En la nota importante de la frase", "En todas", "En los silencios"]),
            ]), questions: 4),
    ]

    // MARK: Análisis

    static let analysis: [FoundationLesson] = [
        FoundationLesson(
            id: "x-romanos", title: "Analizar con números romanos", subtitle: "Ver la canción por dentro",
            symbol: "text.magnifyingglass",
            pages: [
                IntroPage(title: "El número dice el papel",
                          text: "En vez de «do, la menor, fa, sol» escribes I – vi – IV – V. Mayúscula si es mayor, minúscula si es menor. Así ves que mil canciones son la misma en otro tono.",
                          visual: .sound(chords([[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]], each: 1.0), low: 48)),
                IntroPage(title: "Las inversiones",
                          text: "Un 6 al lado quiere decir primera inversión (la tercera en el bajo). Un 6/4, segunda inversión (la quinta en el bajo). I⁶ en do es mi-sol-do.",
                          visual: .sound(chords([[60, 64, 67], [64, 67, 72], [67, 72, 76]], each: 1.0), low: 60)),
                IntroPage(title: "En cuatro pasos",
                          text: "1. ¿En qué tono estoy? 2. ¿Qué notas hay en el tiempo fuerte? 3. Ordénalas en terceras: la de abajo da nombre. 4. ¿Qué número es en esta escala?",
                          visual: .none),
            ],
            exercise: .quiz([
                q("En sol mayor, el V es…", ["Re", "Do", "La"]),
                q("Un número en minúscula es un acorde…", ["Menor", "Mayor", "De séptima"]),
                q("I⁶ significa que en el bajo está…", ["La tercera", "La quinta", "La sexta"]),
                q("Do – la m – fa – sol en do es…", ["I – vi – IV – V", "I – ii – V – I", "IV – I – V – vi"]),
                q("En fa mayor, el IV es…", ["Si♭", "Do", "Re menor"]),
            ]), questions: 5),
    ]
}
