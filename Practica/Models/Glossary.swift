import Foundation

/// Diccionario musical: palabras que salen en partituras y lecciones
enum Glossary {
    struct Term: Identifiable, Hashable {
        let word: String
        let meaning: String
        var id: String { word }
    }

    /// En orden alfabético en cualquier idioma
    static let sorted = terms.sorted { $0.word.compare($1.word, options: [.caseInsensitive, .diacriticInsensitive], locale: Language.locale) == .orderedAscending }

    static let terms: [Term] = [
        Term(word: L("Accelerando"), meaning: L("Ir acelerando poco a poco. Abreviado «accel.».")),
        Term(word: L("Acento"), meaning: L("Signo «>» encima o debajo de una nota: esa nota va más fuerte que las de alrededor.")),
        Term(word: L("Acorde"), meaning: L("Tres o más notas que suenan a la vez. El más común es la tríada: una nota, su tercera y su quinta (do-mi-sol).")),
        Term(word: L("Adagio"), meaning: L("Tempo lento y tranquilo.")),
        Term(word: L("Allegro"), meaning: L("Tempo rápido y alegre.")),
        Term(word: L("Alteración"), meaning: L("Signo que sube o baja una nota: sostenido (♯) sube un semitono, bemol (♭) lo baja, becuadro (♮) lo anula.")),
        Term(word: L("Anacrusa"), meaning: L("Notas que van antes del primer tiempo fuerte de la pieza, en un compás incompleto.")),
        Term(word: L("Andante"), meaning: L("Tempo a paso tranquilo, ni lento ni rápido.")),
        Term(word: L("Armadura"), meaning: L("Sostenidos o bemoles que se ponen al principio de cada pentagrama y valen para toda la pieza.")),
        Term(word: L("Arpegio"), meaning: L("Las notas de un acorde tocadas una detrás de otra en vez de a la vez.")),
        Term(word: L("Bajo Alberti"), meaning: L("Acompañamiento de mano izquierda con las notas del acorde en orden grave-agudo-medio-agudo. Muy usado por Mozart.")),
        Term(word: L("Becuadro"), meaning: L("Signo ♮: anula un sostenido o un bemol y la nota vuelve a ser natural.")),
        Term(word: L("Bemol"), meaning: L("Signo ♭: baja la nota un semitono (la tecla de la izquierda).")),
        Term(word: L("Blanca"), meaning: L("Figura que dura 2 tiempos (en compases de negra). Cabeza hueca con plica.")),
        Term(word: "BPM", meaning: L("Pulsos por minuto: la velocidad del metrónomo. 60 BPM es un pulso por segundo.")),
        Term(word: L("Cadencia"), meaning: L("Final de una frase musical, como un punto. La más típica es sol (o sol7) → do.")),
        Term(word: L("Calderón"), meaning: L("Signo de un arco con un punto (fermata): la nota se alarga lo que quieras.")),
        Term(word: L("Cifrado americano"), meaning: L("Acordes escritos con letras: A = la, B = si, C = do, D = re, E = mi, F = fa, G = sol. «m» es menor y «7» añade la séptima.")),
        Term(word: L("Clave de fa"), meaning: L("Clave que se usa para las notas graves (normalmente la mano izquierda). Sus dos puntos rodean la línea del fa.")),
        Term(word: L("Clave de sol"), meaning: L("Clave para las notas agudas (normalmente la mano derecha). Su espiral nace en la segunda línea, la del sol.")),
        Term(word: L("Coda"), meaning: L("Final aparte de una pieza. Signo de un círculo cruzado: al llegar, saltas al otro signo de coda.")),
        Term(word: L("Compás"), meaning: L("Grupo de tiempos entre dos barras verticales. 4/4 son cuatro negras, 3/4 tres negras.")),
        Term(word: L("Corchea"), meaning: L("Figura que dura medio tiempo. Lleva un corchete, o una barra si van en grupo.")),
        Term(word: L("Crescendo"), meaning: L("Ir subiendo el volumen poco a poco. Se escribe «cresc.» o con el signo «<».")),
        Term(word: L("Da capo (D.C.)"), meaning: L("Vuelve al principio de la pieza.")),
        Term(word: L("Dal segno (D.S.)"), meaning: L("Vuelve al signo (segno), una S cruzada con dos puntos.")),
        Term(word: L("Digitación"), meaning: L("Qué dedo toca cada nota. Los dedos se numeran del 1 (pulgar) al 5 (meñique) en las dos manos.")),
        Term(word: L("Diminuendo"), meaning: L("Ir bajando el volumen poco a poco. Se escribe «dim.», «decresc.» o con el signo «>» alargado.")),
        Term(word: L("Dinámica"), meaning: L("Cómo de fuerte o suave se toca: pp, p, mp, mf, f, ff.")),
        Term(word: L("Escala"), meaning: L("Notas seguidas de una nota hasta su octava. La mayor sigue el patrón tono-tono-semitono-tono-tono-tono-semitono.")),
        Term(word: L("Forte (f)"), meaning: L("Fuerte. «ff» (fortissimo) es muy fuerte.")),
        Term(word: L("Frase"), meaning: L("Trozo de música con sentido propio, como una frase hablada. Suele durar 4 u 8 compases.")),
        Term(word: L("Intervalo"), meaning: L("Distancia entre dos notas. Se cuentan las dos: de do a mi hay una tercera.")),
        Term(word: L("Inversión"), meaning: L("El mismo acorde con otra nota abajo: mi-sol-do es una inversión de do-mi-sol.")),
        Term(word: L("Legato"), meaning: L("Tocar las notas unidas, sin cortes entre ellas.")),
        Term(word: L("Ligadura"), meaning: L("Curva entre notas. Si son iguales, se suman (solo tocas la primera). Si son distintas, se tocan ligadas.")),
        Term(word: L("Línea adicional"), meaning: L("Rayita corta para escribir notas fuera de las cinco líneas, como el do central.")),
        Term(word: L("Mayor"), meaning: L("Tonalidad o acorde de sonido luminoso. Do mayor = do-mi-sol.")),
        Term(word: L("Menor"), meaning: L("Tonalidad o acorde de sonido más triste. Do menor = do-mi♭-sol.")),
        Term(word: L("Metrónomo"), meaning: L("Aparato (o la herramienta de la app) que marca el pulso para tocar a tempo.")),
        Term(word: L("Mezzoforte (mf)"), meaning: L("Medio fuerte. «mp» es medio suave.")),
        Term(word: "m.d. / m.i.", meaning: L("Mano derecha / mano izquierda.")),
        Term(word: L("Negra"), meaning: L("Figura que dura 1 tiempo: cabeza rellena con plica.")),
        Term(word: L("Octava"), meaning: L("Distancia de una nota a la siguiente con el mismo nombre (de do a do). «8va» = tocar una octava más aguda.")),
        Term(word: L("Pedal"), meaning: L("El pedal derecho mantiene el sonido al soltar las teclas. Se marca con «Ped.» y un asterisco o una línea.")),
        Term(word: L("Pentagrama"), meaning: L("Las cinco líneas donde se escriben las notas.")),
        Term(word: L("Piano (p)"), meaning: L("Suave. «pp» (pianissimo) es muy suave.")),
        Term(word: L("Pulso"), meaning: L("El latido regular de la música, lo que marcas con el pie.")),
        Term(word: L("Puntillo"), meaning: L("Punto después de una nota: suma la mitad de su valor. Negra con puntillo = 1 tiempo y medio.")),
        Term(word: L("Redonda"), meaning: L("Figura que dura 4 tiempos: cabeza hueca sin plica.")),
        Term(word: L("Ritardando"), meaning: L("Ir frenando poco a poco. Abreviado «rit.» o «ritard.».")),
        Term(word: L("Rubato"), meaning: L("Libertad para adelantar o retrasar un poco el tempo y expresar más. Típico de Chopin.")),
        Term(word: L("Semicorchea"), meaning: L("Figura que dura un cuarto de tiempo: dos corchetes o dos barras.")),
        Term(word: L("Semitono"), meaning: L("La distancia más pequeña del piano: de una tecla a la de al lado.")),
        Term(word: L("Sforzando (sf)"), meaning: L("Un golpe fuerte y repentino en una sola nota.")),
        Term(word: L("Silencio"), meaning: L("Signo de no tocar durante un tiempo. Hay uno para cada figura.")),
        Term(word: L("Síncopa"), meaning: L("Acento a contratiempo: una nota empieza en parte débil y se alarga sobre la fuerte.")),
        Term(word: L("Sostenido"), meaning: L("Signo ♯: sube la nota un semitono (la tecla de la derecha).")),
        Term(word: L("Staccato"), meaning: L("Punto encima o debajo de la nota: corta y separada.")),
        Term(word: L("Tempo"), meaning: L("La velocidad de la música. Se indica con palabras italianas o con BPM.")),
        Term(word: L("Tonalidad"), meaning: L("La «casa» de una pieza: la nota y la escala sobre las que se construye (do mayor, la menor…).")),
        Term(word: L("Tono"), meaning: L("Dos semitonos: de do a re hay un tono.")),
        Term(word: L("Tresillo"), meaning: L("Tres notas en el tiempo de dos. Se marca con un 3.")),
        Term(word: L("Tríada"), meaning: L("Acorde de tres notas: fundamental, tercera y quinta.")),
    ]
}
