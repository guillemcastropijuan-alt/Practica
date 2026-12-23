import Foundation

/// Un movimiento de la mano que hay que aprender
struct HandMove: Hashable, Identifiable {
    enum Kind: Hashable { case thumbUnder, crossOver, shift, stretch }
    let beat: Double
    let hand: Hand
    let kind: Kind
    let text: String
    var id: String { "\(hand.rawValue)-\(beat)" }

    var symbol: String {
        switch kind {
        case .thumbUnder: return "arrow.turn.down.right"
        case .crossOver: return "arrow.uturn.right"
        case .shift: return "arrow.left.and.right"
        case .stretch: return "arrow.up.left.and.arrow.down.right"
        }
    }
}

/// Recorrido de una mano: dónde está cada dedo en cada instante.
/// Las posiciones van en «teclas blancas» (do = 0,5 · do♯ = 1 · re = 1,5 …).
struct HandTrack {
    struct Frame {
        var x: [Double]             // un valor por dedo (0 = pulgar)
        var black: [Double]         // 0 = sobre blanca, 1 = sobre negra
        var down: Set<Int>          // dedos (1-5) que están tocando
    }

    private struct Step {
        let beat: Double
        let notes: [HandNote]
        let x: [Double]
        let black: [Double]
        let anchored: [Int: Int]    // dedo → tecla
        let release: [Double]       // cuándo suelta cada dedo (0 = no toca)
        var thumbUnder = false
    }

    let hand: Hand
    let notes: [HandNote]
    let moves: [HandMove]
    let minX: Double
    let maxX: Double
    private let steps: [Step]

    static func unit(_ midi: Int) -> Double {
        let table: [Double] = [0.5, 1, 1.5, 2, 2.5, 3.5, 4, 4.5, 5, 5.5, 6, 6.5]
        return Double((midi / 12) * 7) + table[midi % 12]
    }

    init?(clip: HandClip, hand: Hand) {
        let mine = clip.notes.filter { $0.hand == hand }.sorted { ($0.beat, $0.midi) < ($1.beat, $1.midi) }
        guard !mine.isEmpty else { return nil }
        self.hand = hand
        notes = mine
        let d = Double(hand.direction)

        // Grupos que empiezan a la vez y notas que siguen sonando
        var groups: [[HandNote]] = []
        for note in mine {
            if let last = groups.last?.first, abs(last.beat - note.beat) < 0.001 {
                groups[groups.count - 1].append(note)
            } else {
                groups.append([note])
            }
        }
        var built: [Step] = []
        var sounding: [HandNote] = []
        for (i, group) in groups.enumerated() {
            let beat = group[0].beat
            let used = Set(group.map(\.finger))
            sounding = sounding.filter { $0.beat + $0.duration > beat + 0.06 && !used.contains($0.finger) }
            var anchors: [Int: Int] = [:]
            for note in group + sounding where anchors[note.finger] == nil { anchors[note.finger] = note.midi }
            // Los dedos que no tocan se preparan sobre las teclas que tocarán (o acaban de tocar)
            for offset in [1, -1, 2, -2, 3, -3] {
                let j = i + offset
                guard groups.indices.contains(j), abs(groups[j][0].beat - beat) <= 4 else { continue }
                for note in groups[j] where anchors[note.finger] == nil {
                    let x = Self.unit(note.midi)
                    let fits = anchors.allSatisfy { finger, key in
                        let fingers = Double(abs(note.finger - finger))
                        let gap = d * (x - Self.unit(key)) * (note.finger > finger ? 1 : -1)
                        return gap >= 0.55 * fingers && gap <= 1.9 * fingers + 0.6
                    }
                    if fits { anchors[note.finger] = note.midi }
                }
            }
            var release = [Double](repeating: 0, count: 5)
            for note in group + sounding { release[note.finger - 1] = max(release[note.finger - 1], note.beat + note.duration) }
            built.append(Step(beat: beat, notes: group, x: Self.spread(anchors, d),
                              black: (1...5).map { f in anchors[f].map { HandClip.isBlack($0) ? 1.0 : 0.0 } ?? 0 },
                              anchored: anchors, release: release))
            sounding += group
        }

        var found: [HandMove] = []
        for i in built.indices {
            let previous = i > 0 ? built[i - 1] : nil
            guard let move = Self.move(from: previous, to: built[i], hand: hand) else { continue }
            if move.kind == .thumbUnder { built[i - 1].thumbUnder = true }
            found.append(move)
        }
        moves = found
        steps = built
        minX = built.flatMap(\.x).min() ?? 0
        maxX = built.flatMap(\.x).max() ?? 7
    }

    /// Coloca los cinco dedos: los que tienen tecla, en ella; el resto, repartidos entre medias
    private static func spread(_ anchors: [Int: Int], _ d: Double) -> [Double] {
        let keys = anchors.keys.sorted()
        return (1...5).map { finger in
            if let midi = anchors[finger] { return unit(midi) }
            let below = keys.last { $0 < finger }
            let above = keys.first { $0 > finger }
            if let below, let above, let a = anchors[below], let b = anchors[above] {
                return unit(a) + (unit(b) - unit(a)) * Double(finger - below) / Double(above - below)
            }
            if let below, let a = anchors[below] { return unit(a) + d * Double(finger - below) }
            if let above, let b = anchors[above] { return unit(b) - d * Double(above - finger) }
            return 0
        }
    }

    private static func move(from old: Step?, to new: Step, hand: Hand) -> HandMove? {
        func make(_ kind: HandMove.Kind, _ text: String) -> HandMove {
            HandMove(beat: new.beat, hand: hand, kind: kind, text: text)
        }
        func name(_ note: HandNote) -> String { NoteNames.name(note.midi) }

        if let old, old.notes.count == 1, new.notes.count == 1 {
            let a = old.notes[0], b = new.notes[0]
            let distance = hand.direction * (b.midi - a.midi)
            if b.finger == 1 && a.finger > 1 && distance > 0 {
                return make(.thumbUnder, "El pulgar pasa por debajo del \(a.finger) hasta el \(name(b))")
            }
            if a.finger == 1 && b.finger > 1 && distance < 0 {
                return make(.crossOver, "El \(b.finger) pasa por encima del pulgar hasta el \(name(b))")
            }
        }
        if let old {
            // Desplazamiento: cuánto se mueve la mano entera (dedo 3)
            let shift = new.x[2] - old.x[2]
            if abs(shift) >= 2, let guide = new.notes.max(by: { $0.finger < $1.finger }) {
                let keys = Int(abs(shift).rounded())
                return make(.shift, "Mueve la mano \(keys) teclas a la \(shift > 0 ? "derecha" : "izquierda"): el \(guide.finger) va al \(name(guide))")
            }
        }
        // Mano muy abierta (séptima o más), solo la primera vez que se abre
        func width(_ step: Step) -> Double {
            let xs = step.notes.map { unit($0.midi) }
            return (xs.max() ?? 0) - (xs.min() ?? 0)
        }
        let open = width(new)
        if open >= 6, (old.map(width) ?? 0) < 6 {
            return make(.stretch, open >= 7 ? "Abre la mano: de pulgar a meñique hay una octava o más" : "Abre la mano: séptima entre los dedos de fuera")
        }
        return nil
    }

    // MARK: En un instante

    private static func smooth(_ u: Double) -> Double {
        let v = max(0, min(1, u))
        return v * v * (3 - 2 * v)
    }

    func frame(at t: Double) -> Frame {
        let index = max(0, (steps.firstIndex { $0.beat > t + 0.0001 } ?? steps.count) - 1)
        let step = steps[index]
        var x = step.x
        var black = step.black
        var down = Set<Int>()
        for note in notes where note.beat <= t + 0.0001 && t < note.beat + note.duration * 0.92 { down.insert(note.finger) }

        // Entre una nota y la siguiente, los dedos libres viajan a su próxima tecla
        if index + 1 < steps.count, t >= step.beat {
            let next = steps[index + 1]
            let gap = next.beat - step.beat
            for i in 0..<5 {
                var start = next.beat - min(gap * 0.6, 0.8)
                var end = next.beat - 0.02 * gap
                if step.thumbUnder {
                    if i == 0 {
                        start = step.beat + gap * 0.15      // el pulgar se prepara pronto…
                        end = next.beat - gap * 0.25
                    } else {
                        start = next.beat - gap * 0.22      // …y el resto de la mano llega después
                    }
                }
                if step.release[i] > step.beat {
                    start = max(start, min(step.release[i], next.beat - gap * 0.15))
                }
                let u = Self.smooth((t - start) / max(0.01, end - start))
                x[i] += (next.x[i] - x[i]) * u
                black[i] += (next.black[i] - black[i]) * u
            }
            // Los dedos no se cruzan entre ellos: el que va delante espera al que aún toca
            let d = Double(hand.direction)
            if d * (next.x.reduce(0, +) - step.x.reduce(0, +)) > 0 {
                for i in [3, 2, 1] { x[i] = d * min(d * x[i], d * x[i + 1] - 0.5) }
            } else {
                for i in [2, 3, 4] { x[i] = d * max(d * x[i], d * x[i - 1] + 0.5) }
            }
        }
        return Frame(x: x, black: black, down: down)
    }

    func center(at t: Double) -> Double { frame(at: t).x.reduce(0, +) / 5 }

    /// «1 en sol, 2 en la…»: cómo se coloca la mano al empezar
    var startText: String {
        guard let first = steps.first else { return "" }
        let whites = ["do", "re", "mi", "fa", "sol", "la", "si"]
        return (1...5).map { finger in
            if let midi = first.anchored[finger] { return "\(finger) en \(NoteNames.name(midi))" }
            let white = Int(first.x[finger - 1].rounded(.down))
            return "\(finger) en \(whites[((white % 7) + 7) % 7])"
        }.joined(separator: " · ")
    }

    /// Separación típica entre notas (para que las que caen no se amontonen)
    var typicalGap: Double {
        let gaps = zip(steps, steps.dropFirst()).map { $1.beat - $0.beat }.sorted()
        return gaps.isEmpty ? 1 : gaps[gaps.count / 10]
    }
}

/// Nombres de nota para los textos de las animaciones
enum NoteNames {
    static func name(_ midi: Int) -> String {
        let names = ["do", "do♯", "re", "mi♭", "mi", "fa", "fa♯", "sol", "la♭", "la", "si♭", "si"]
        return names[((midi % 12) + 12) % 12]
    }
}
