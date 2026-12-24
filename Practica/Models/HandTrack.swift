import CoreGraphics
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
        var pose: HandPose          // dónde está la mano y cuánto gira
        var tips: [CGPoint]         // yemas respecto a la mano (0 = pulgar)
        var down: Set<Int>          // dedos (1-5) que están tocando
    }

    private struct Step {
        let beat: Double
        let notes: [HandNote]
        let x: [Double]
        let anchored: [Int: Int]    // dedo → tecla
        let keys: [Int: Int]        // dedo → tecla que aprieta ahora
        let release: [Double]       // cuándo suelta cada dedo (0 = no toca)
        let pose: HandPose
        let tips: [CGPoint]
        var thumbUnder = false
    }

    let hand: Hand
    let notes: [HandNote]
    let moves: [HandMove]
    let minX: Double
    let maxX: Double
    private let longest: Double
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
        longest = mine.map(\.duration).max() ?? 1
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
            let pressed = anchors
            // Paso del pulgar: la mano espera a que el pulgar llegue por debajo
            let before = i > 0 ? groups[i - 1] : []
            let under = group.count == 1 && before.count == 1 && group[0].finger == 1 && before[0].finger > 1
                && hand.direction * (group[0].midi - before[0].midi) > 0 && beat - before[0].beat <= 4
            func target(_ finger: Int, _ midi: Int, _ weight: CGFloat) -> HandPose.Target {
                HandPose.Target(finger: finger - 1, x: CGFloat(d * Self.unit(midi)), black: HandClip.isBlack(midi), weight: weight)
            }
            var targets = pressed.keys.sorted().map { target($0, pressed[$0] ?? 60, 1) }
            if !under {
                for offset in [1, -1, 2] {
                    let j = i + offset
                    guard groups.indices.contains(j), abs(groups[j][0].beat - beat) <= 3 else { continue }
                    for note in groups[j] where !targets.contains(where: { $0.finger == note.finger - 1 }) {
                        let fits = pressed.allSatisfy { finger, key in
                            let fingers = Double(abs(note.finger - finger))
                            let gap = d * (Self.unit(note.midi) - Self.unit(key)) * (note.finger > finger ? 1 : -1)
                            return gap >= 0.55 * fingers && gap <= 1.6 * fingers + 0.6
                        }
                        if fits { targets.append(target(note.finger, note.midi, 0.12)) }
                    }
                }
            }
            let pose = HandPose.solve(targets, previous: built.last?.pose, stay: under)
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
            built.append(Step(beat: beat, notes: group, x: Self.spread(anchors, d), anchored: anchors, keys: pressed,
                              release: release, pose: pose, tips: pose.tips(for: targets)))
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
        let across = built.flatMap { step in step.tips.map { d * Double(step.pose.world($0).x) } }
        minX = across.min() ?? 0
        maxX = across.max() ?? 7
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

    /// Cuántos elementos del principio cumplen la condición (búsqueda binaria)
    private static func count(_ total: Int, _ holds: (Int) -> Bool) -> Int {
        var low = 0
        var high = total
        while low < high {
            let mid = (low + high) / 2
            if holds(mid) { low = mid + 1 } else { high = mid }
        }
        return low
    }

    /// Notas que pueden sonar entre dos momentos (sin recorrer la pieza entera)
    func sounding(from a: Double, to b: Double) -> ArraySlice<HandNote> {
        let first = Self.count(notes.count) { notes[$0].beat < a - longest - 0.01 }
        let last = Self.count(notes.count) { notes[$0].beat <= b + 0.01 }
        return notes[first..<max(first, last)]
    }

    func frame(at t: Double) -> Frame {
        let index = max(0, Self.count(steps.count) { steps[$0].beat <= t + 0.0001 } - 1)
        let step = steps[index]
        var down = Set<Int>()
        for note in sounding(from: t, to: t) where note.beat <= t + 0.0001 && t < note.beat + note.duration * 0.92 { down.insert(note.finger) }
        guard index + 1 < steps.count, t >= step.beat else { return Frame(pose: step.pose, tips: step.tips, down: down) }

        // Entre una nota y la siguiente viaja la mano entera; los dedos van con ella
        let next = steps[index + 1]
        let gap = next.beat - step.beat
        func progress(_ from: Double, _ to: Double) -> CGFloat { CGFloat(Self.smooth((t - from) / max(0.01, to - from))) }
        func mix(_ a: CGPoint, _ b: CGPoint, _ u: CGFloat) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * u, y: a.y + (b.y - a.y) * u) }

        let u = progress(next.beat - min(gap * 0.7, 1), next.beat - 0.03 * gap)
        let pose = step.pose.mixed(with: next.pose, u)
        let relaxed = (0..<5).map { mix(step.tips[$0], next.tips[$0], u) }
        var tips = relaxed
        for i in 0..<5 {
            if let key = step.keys[i + 1] {
                // Sigue apretando: la yema no se mueve de su tecla aunque la mano ya se vaya
                let stays = next.keys[i + 1] == key && step.release[i] > next.beat + 0.06
                let end = min(step.release[i], next.beat - 0.18 * gap)
                let v = stays ? 0 : progress(end, next.beat)
                tips[i] = pose.local(mix(step.pose.world(step.tips[i]), pose.world(relaxed[i]), v))
            } else if i == 0 && step.thumbUnder {
                // El pulgar se adelanta por debajo de la mano
                let v = progress(step.beat + 0.12 * gap, step.beat + 0.67 * gap)
                tips[0] = pose.local(mix(step.pose.world(step.tips[0]), next.pose.world(next.tips[0]), v))
            }
        }
        // Los vecinos del dedo que se queda en su tecla lo acompañan
        for i in 1..<5 where step.keys[i + 1] == nil {
            let held = (1..<5).filter { step.keys[$0 + 1] != nil }
            guard let j = held.min(by: { abs($0 - i) < abs($1 - i) }) else { continue }
            let pull: CGFloat = pow(0.65, CGFloat(abs(i - j)))
            tips[i].x += pull * (tips[j].x - relaxed[j].x)
            tips[i].y += pull * (tips[j].y - relaxed[j].y) * 0.5
        }
        return Frame(pose: pose, tips: (0..<5).map { HandPose.limited($0, tips[$0]) }, down: down)
    }

    /// Dónde cae cada yema en el teclado, en teclas blancas
    func across(_ frame: Frame) -> [Double] {
        frame.tips.map { Double(hand.direction) * Double(frame.pose.world($0).x) }
    }

    func center(at t: Double) -> Double { across(frame(at: t)).reduce(0, +) / 5 }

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
