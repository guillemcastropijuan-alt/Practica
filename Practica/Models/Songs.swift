import Foundation

/// Canción popular de dominio público, con digitación y mano izquierda sencilla (quintas: 5 y 1)
struct Song: Identifiable {
    let id: String
    let title: String
    let origin: String
    let level: Int          // 1 = muy fácil, 2 = fácil, 3 = algo más larga
    var festival: Festival? = nil
    let about: String
    let tips: [String]
    let clip: HandClip
    var scoreID: String { "cancion-\(id)" }
}

enum Songs {
    // Acordes de la izquierda (quinta: meñique y pulgar)
    private static let C = "do3+sol3", F = "fa2+do3", G = "sol2+re3"
    private static func lh(_ chord: String, _ beats: Double) -> String { "\(chord):\(beats):5+1" }

    static let all: [Song] = [
        Song(id: "estrellita", title: L("Estrellita, ¿dónde estás?"), origin: L("Canción popular francesa (s. XVIII)"),
             level: 1,
             about: L("La misma melodía que usó Mozart para sus variaciones «Ah, vous dirai-je, maman». Ideal para la primera canción con las dos manos."),
             tips: [L("Las notas repetidas, con el mismo dedo y sin levantar la mano."),
                    L("La izquierda solo cambia entre do, fa y sol: mira el teclado una vez y luego no la mires."),
                    L("Empieza con «La app toca la otra mano» y, cuando la derecha salga sola, toca tú las dos.")],
             clip: HandClip(L("Estrellita"), bpm: 90,
                right: "do4:1:1 do4:1:1 sol4:1:4 sol4:1:4 la4:1:5 la4:1:5 sol4:2:4 fa4:1:4 fa4:1:4 mi4:1:3 mi4:1:3 re4:1:2 re4:1:2 do4:2:1 sol4:1:5 sol4:1:5 fa4:1:4 fa4:1:4 mi4:1:3 mi4:1:3 re4:2:2 sol4:1:5 sol4:1:5 fa4:1:4 fa4:1:4 mi4:1:3 mi4:1:3 re4:2:2 do4:1:1 do4:1:1 sol4:1:4 sol4:1:4 la4:1:5 la4:1:5 sol4:2:4 fa4:1:4 fa4:1:4 mi4:1:3 mi4:1:3 re4:1:2 re4:1:2 do4:2:1",
                left: [lh(C, 4), lh(F, 2), lh(C, 2), lh(F, 2), lh(C, 2), lh(G, 2), lh(C, 2),
                       lh(C, 2), lh(F, 2), lh(C, 2), lh(G, 2), lh(C, 2), lh(F, 2), lh(C, 2), lh(G, 2),
                       lh(C, 4), lh(F, 2), lh(C, 2), lh(F, 2), lh(C, 2), lh(G, 2), lh(C, 2)].joined(separator: " "),
                tips: [ClipTip(beat: 0, text: L("Pulgar en el do central. Del do al sol: la mano se abre.")),
                       ClipTip(beat: 8, text: L("Ahora la mano vuelve a la posición de do: 4-3-2-1.")),
                       ClipTip(beat: 16, text: L("Sol con el meñique y bajas escalón a escalón."))])),

        Song(id: "oda", title: L("Himno de la alegría"), origin: L("Beethoven, Novena sinfonía (1824)"),
             level: 1,
             about: L("El tema de la Novena de Beethoven, hoy himno de Europa. Casi todo se toca sin mover la mano."),
             tips: [L("Fíjate en el ritmo del final de cada frase: negra con puntillo, corchea y blanca."),
                    L("En el compás 12 el pulgar salta al sol grave: prepáralo antes."),
                    L("Tócala con mucho legato: como si cantaras.")],
             clip: HandClip(L("Himno de la alegría"), bpm: 100,
                right: "mi4:1:3 mi4:1:3 fa4:1:4 sol4:1:5 sol4:1:5 fa4:1:4 mi4:1:3 re4:1:2 do4:1:1 do4:1:1 re4:1:2 mi4:1:3 mi4:1.5:3 re4:0.5:2 re4:2:2 mi4:1:3 mi4:1:3 fa4:1:4 sol4:1:5 sol4:1:5 fa4:1:4 mi4:1:3 re4:1:2 do4:1:1 do4:1:1 re4:1:2 mi4:1:3 re4:1.5:2 do4:0.5:1 do4:2:1 re4:1:2 re4:1:2 mi4:1:3 do4:1:1 re4:1:2 mi4:0.5:3 fa4:0.5:4 mi4:1:3 do4:1:1 re4:1:2 mi4:0.5:3 fa4:0.5:4 mi4:1:3 re4:1:2 do4:1:1 re4:1:2 sol3:2:1 mi4:1:3 mi4:1:3 fa4:1:4 sol4:1:5 sol4:1:5 fa4:1:4 mi4:1:3 re4:1:2 do4:1:1 do4:1:1 re4:1:2 mi4:1:3 re4:1.5:2 do4:0.5:1 do4:2:1",
                left: [lh(C, 4), lh(G, 4), lh(C, 4), lh(G, 4), lh(C, 4), lh(G, 4), lh(C, 4), lh(G, 2), lh(C, 2),
                       lh(G, 4), lh(C, 4), lh(G, 4), lh(C, 2), lh(G, 2), lh(C, 4), lh(G, 4), lh(C, 4), lh(G, 2), lh(C, 2)].joined(separator: " "),
                tips: [ClipTip(beat: 0, text: L("Posición de do: la mano no se mueve en casi toda la canción.")),
                       ClipTip(beat: 44, text: L("El pulgar salta al sol grave y vuelve."))])),

        Song(id: "frere", title: L("Martinillo (Frère Jacques)"), origin: L("Canción popular francesa"),
             level: 1,
             about: L("Una canción para cantar en canon. Cada frase se repite dos veces: perfecta para memorizar."),
             tips: [L("Cada frase va dos veces: apréndela de dos en dos compases."),
                    L("En la tercera frase la mano sube un escalón: el pulgar en el do y el 2 en el mi."),
                    L("La izquierda toca siempre do y sol: concéntrate en la derecha.")],
             clip: HandClip(L("Martinillo"), bpm: 100,
                right: "do4:1:1 re4:1:2 mi4:1:3 do4:1:1 do4:1:1 re4:1:2 mi4:1:3 do4:1:1 mi4:1:3 fa4:1:4 sol4:2:5 mi4:1:3 fa4:1:4 sol4:2:5 sol4:0.5:4 la4:0.5:5 sol4:0.5:4 fa4:0.5:3 mi4:1:2 do4:1:1 sol4:0.5:4 la4:0.5:5 sol4:0.5:4 fa4:0.5:3 mi4:1:2 do4:1:1 do4:1:4 sol3:1:1 do4:2:4 do4:1:4 sol3:1:1 do4:2:4",
                left: Array(repeating: lh(C, 4), count: 8).joined(separator: " "),
                tips: [ClipTip(beat: 16, text: L("Corcheas: sube la mano un poco para llegar al la con el 5.")),
                       ClipTip(beat: 24, text: L("Final: el pulgar baja al sol y el 4 se queda en el do."))])),

        Song(id: "cumple", title: L("Cumpleaños feliz"), origin: L("Hermanas Hill (1893), dominio público"),
             level: 2,
             about: L("La canción más cantada del mundo. Empieza antes del primer tiempo (anacrusa) y va en 3/4."),
             tips: [L("Las dos primeras notas son la anacrusa: entran antes del primer «1»."),
                    L("En «querido/a…» hay un salto de octava: el meñique va directo al sol agudo."),
                    L("Toca la melodía a la velocidad a la que la cantarías.")],
             clip: HandClip(L("Cumpleaños feliz"), bpm: 90,
                right: "sol4:0.75:1 sol4:0.25:1 la4:1:2 sol4:1:1 do5:1:4 si4:2:3 sol4:0.75:1 sol4:0.25:1 la4:1:2 sol4:1:1 re5:1:5 do5:2:4 sol4:0.75:1 sol4:0.25:1 sol5:1:5 mi5:1:4 do5:1:3 si4:1:2 la4:1:1 fa5:0.75:4 fa5:0.25:4 mi5:1:3 do5:1:1 re5:1:2 do5:3:1",
                left: "-:1 " + [lh(C, 3), lh(G, 3), lh(G, 3), lh(C, 3), lh(C, 3), lh(F, 3), lh(C, 2), lh(G, 1), lh(C, 3)].joined(separator: " "),
                tips: [ClipTip(beat: 0, text: L("Anacrusa: «cum-ple» va antes del primer tiempo.")),
                       ClipTip(beat: 13, text: L("Salto: el meñique va al sol agudo y la mano baja nota a nota.")),
                       ClipTip(beat: 19, text: L("Nueva posición: pulgar en el do agudo para terminar."))])),

        Song(id: "jingle", title: L("Jingle Bells"), origin: L("James Lord Pierpont (1857)"),
             level: 2, festival: .christmas,
             about: L("El estribillo del villancico más famoso. Toda la derecha está en la posición de do: no hay que mover la mano."),
             tips: [L("Las notas repetidas (mi-mi-mi), ligeras y con el mismo dedo."),
                    L("Ritmo con puntillo en «do-re»: largo-corto."),
                    L("Cuando salga, súbele el tempo: tiene que sonar alegre, como un trineo.")],
             clip: HandClip(L("Jingle Bells"), bpm: 110,
                right: "mi4:1:3 mi4:1:3 mi4:2:3 mi4:1:3 mi4:1:3 mi4:2:3 mi4:1:3 sol4:1:5 do4:1.5:1 re4:0.5:2 mi4:4:3 fa4:1:4 fa4:1:4 fa4:1.5:4 fa4:0.5:4 fa4:1:4 mi4:1:3 mi4:1:3 mi4:0.5:3 mi4:0.5:3 mi4:1:3 re4:1:2 re4:1:2 mi4:1:3 re4:2:2 sol4:2:5 mi4:1:3 mi4:1:3 mi4:2:3 mi4:1:3 mi4:1:3 mi4:2:3 mi4:1:3 sol4:1:5 do4:1.5:1 re4:0.5:2 mi4:4:3 fa4:1:4 fa4:1:4 fa4:1.5:4 fa4:0.5:4 fa4:1:4 mi4:1:3 mi4:1:3 mi4:0.5:3 mi4:0.5:3 sol4:1:5 sol4:1:5 fa4:1:4 re4:1:2 do4:4:1",
                left: [lh(C, 4), lh(C, 4), lh(C, 4), lh(C, 4), lh(F, 4), lh(C, 4), lh(G, 4), lh(G, 4),
                       lh(C, 4), lh(C, 4), lh(C, 4), lh(C, 4), lh(F, 4), lh(C, 4), lh(G, 4), lh(C, 4)].joined(separator: " "),
                tips: [ClipTip(beat: 0, text: L("Posición de do: el 3 en el mi y no te muevas en todo el estribillo.")),
                       ClipTip(beat: 8, text: L("Do-re con puntillo: largo-corto, como un caballo al trote."))])),

        Song(id: "nochedepaz", title: L("Noche de paz"), origin: L("Franz Gruber (1818)"),
             level: 3, festival: .christmas,
             about: L("El villancico «Stille Nacht», compuesto en Austria en 1818. Va en compás de balanceo (6/8): muy tranquilo y cantado."),
             tips: [L("Piensa cada frase en dos compases: «No-che de paz» / «no-che de amor»."),
                    L("En «sol-mi» el 3 cruza por encima del pulgar: suave, sin golpe."),
                    L("Al final la mano baja paso a paso hasta el do: no corras.")],
             clip: HandClip(L("Noche de paz"), bpm: 66,
                right: "sol4:1.5:3 la4:0.5:4 sol4:1:3 mi4:3:1 sol4:1.5:3 la4:0.5:4 sol4:1:3 mi4:3:1 re5:2:5 re5:1:5 si4:3:3 do5:2:4 do5:1:4 sol4:3:1 la4:2:2 la4:1:2 do5:1.5:4 si4:0.5:3 la4:1:2 sol4:1.5:1 la4:0.5:2 sol4:1:1 mi4:3:3 la4:2:2 la4:1:2 do5:1.5:4 si4:0.5:3 la4:1:2 sol4:1.5:1 la4:0.5:2 sol4:1:1 mi4:3:3 re5:2:3 re5:1:3 fa5:1.5:5 re5:0.5:3 si4:1:1 do5:3:2 mi5:3:4 do5:1.5:5 sol4:0.5:3 mi4:1:2 sol4:1.5:4 fa4:0.5:3 re4:1:2 do4:6:1",
                left: [lh(C, 3), lh(C, 3), lh(C, 3), lh(C, 3), lh(G, 3), lh(G, 3), lh(C, 3), lh(C, 3),
                       lh(F, 3), lh(F, 3), lh(C, 3), lh(C, 3), lh(F, 3), lh(F, 3), lh(C, 3), lh(C, 3),
                       lh(G, 3), lh(G, 3), lh(C, 3), lh(C, 3), lh(C, 3), lh(G, 3), lh(C, 6)].joined(separator: " "),
                tips: [ClipTip(beat: 0, text: L("Mano sobre mi-fa-sol-la: el 3 en el sol.")),
                       ClipTip(beat: 21, text: L("Cruce: después del pulgar en el sol, el 3 pasa por encima al mi.")),
                       ClipTip(beat: 60, text: L("Final: la mano baja paso a paso hasta el do (5-3-2, 4-3-2, 1)."))])),
    ]
}
