import Foundation

/// Animaciones de técnica que usan las lecciones
enum HandClips {
    static let fiveRight = HandClip(L("Posición de do · mano derecha"), bpm: 90,
        right: "do4:1:1 re4:1:2 mi4:1:3 fa4:1:4 sol4:1:5 fa4:1:4 mi4:1:3 re4:1:2 do4:2:1",
        tips: [ClipTip(beat: 0, text: L("Un dedo encima de cada tecla, desde el pulgar en el do central.")),
               ClipTip(beat: 4, text: L("La mano no se mueve: solo baja el dedo que toca."))])

    static let fiveLeft = HandClip(L("Posición de do · mano izquierda"), bpm: 90,
        left: "do3:1:5 re3:1:4 mi3:1:3 fa3:1:2 sol3:1:1 fa3:1:2 mi3:1:3 re3:1:4 do3:2:5",
        tips: [ClipTip(beat: 0, text: L("En la izquierda el meñique (5) va en el do y el pulgar (1) en el sol.")),
               ClipTip(beat: 4, text: L("Dedos redondos: el 4 y el 5 suelen quedarse planos, vigílalos."))])

    static let thumbUnder = HandClip(L("Pasar el pulgar · escala de do"), bpm: 80,
        right: "do4:1:1 re4:1:2 mi4:1:3 fa4:1:1 sol4:1:2 la4:1:3 si4:1:4 do5:1:5 si4:1:4 la4:1:3 sol4:1:2 fa4:1:1 mi4:1:3 re4:1:2 do4:2:1",
        tips: [ClipTip(beat: 0, text: L("Mientras el 3 toca el mi, el pulgar ya va por debajo hacia el fa.")),
               ClipTip(beat: 3, text: L("El pulgar pasa por debajo; la muñeca se queda plana, sin girar.")),
               ClipTip(beat: 8, text: L("Bajando, el 3 pasa por encima del pulgar para caer en el mi.")),
               ClipTip(beat: 12, text: L("El codo acompaña de lado: es el brazo el que viaja, no solo los dedos."))])

    static let arpeggioRight = HandClip(L("Arpegio de do · mano derecha"), bpm: 72,
        right: "do4:1:1 mi4:1:2 sol4:1:3 do5:1:1 mi5:1:2 sol5:1:3 do6:1:5 sol5:1:3 mi5:1:2 do5:1:1 sol4:1:3 mi4:1:2 do4:2:1",
        tips: [ClipTip(beat: 0, text: L("Dedos 1-2-3 sobre do-mi-sol: la mano abierta, pero relajada.")),
               ClipTip(beat: 2, text: L("Mientras el 3 toca el sol, el pulgar viaja por debajo hacia el siguiente do.")),
               ClipTip(beat: 3, text: L("La muñeca hace un pequeño arco de lado, como una ola: nunca un salto brusco.")),
               ClipTip(beat: 7, text: L("Bajando, el 3 cruza por encima del pulgar. Codo suelto, siempre por delante de la mano."))])

    static let arpeggioLeft = HandClip(L("Arpegio de do · mano izquierda"), bpm: 72,
        left: "do3:1:5 mi3:1:4 sol3:1:2 do4:1:1 mi4:1:4 sol4:1:2 do5:1:1 sol4:1:2 mi4:1:4 do4:1:1 sol3:1:2 mi3:1:4 do3:2:5",
        tips: [ClipTip(beat: 0, text: L("En la izquierda, subiendo: 5-4-2-1 y el 4 cruza por encima del pulgar.")),
               ClipTip(beat: 4, text: L("El 4 salta por encima del pulgar: el brazo guía hacia la derecha.")),
               ClipTip(beat: 9, text: L("Bajando, el pulgar pasa por debajo del 4."))])

    static let chordsCFG = HandClip(L("Do, fa y sol sin saltos"), bpm: 60,
        right: "do4+mi4+sol4:2:1+3+5 do4+fa4+la4:2:1+3+5 si3+re4+sol4:2:1+2+5 do4+mi4+sol4:2:1+3+5",
        tips: [ClipTip(beat: 0, text: L("Do mayor con 1-3-5. Baja los tres dedos a la vez, como un solo golpe.")),
               ClipTip(beat: 2, text: L("Para fa, el pulgar se queda en el do: solo se mueven el 3 y el 5.")),
               ClipTip(beat: 4, text: L("Para sol, el pulgar baja al si y el 5 vuelve al sol. La mano casi no viaja.")),
               ClipTip(beat: 6, text: L("Y vuelta a do. Así se encadenan acordes en las canciones."))])

    static let alberti = HandClip(L("Bajo Alberti · mano izquierda"), bpm: 90,
        left: "do3:0.5:5 sol3:0.5:1 mi3:0.5:3 sol3:0.5:1 do3:0.5:5 sol3:0.5:1 mi3:0.5:3 sol3:0.5:1 si2:0.5:5 sol3:0.5:1 re3:0.5:3 sol3:0.5:1 do3:0.5:5 sol3:0.5:1 mi3:0.5:3 sol3:0.5:1",
        tips: [ClipTip(beat: 0, text: L("Grave (5) – agudo (1) – medio (3) – agudo (1). La mano no cambia de sitio.")),
               ClipTip(beat: 2, text: L("Truco: rota un poco la muñeca, como al girar un pomo. Los dedos se cansan menos.")),
               ClipTip(beat: 4, text: L("Para el acorde de sol, solo el meñique baja al si."))])

    static let handsTogether = HandClip(L("Manos juntas: melodía y nota larga"), bpm: 70,
        right: "do4:1:1 re4:1:2 mi4:1:3 fa4:1:4 sol4:2:5 mi4:2:3 fa4:1:4 mi4:1:3 re4:1:2 si3:1:1 do4:4:1",
        left: "do3+sol3:4:5+1 do3+sol3:4:5+1 sol2+sol3:4:5+1 do3+sol3:4:5+1",
        tips: [ClipTip(beat: 0, text: L("La izquierda toca una vez y aguanta. La derecha va a lo suyo.")),
               ClipTip(beat: 4, text: L("Cuenta en voz alta 1-2-3-4: la izquierda cae siempre en el 1.")),
               ClipTip(beat: 8, text: L("Primero sin metrónomo y muy lento. Cuando salga sin pensar, súbelo."))])
}
