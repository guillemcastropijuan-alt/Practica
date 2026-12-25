import Foundation

/// Calcula qué dedo toca cada nota.
/// Busca la combinación más cómoda para toda la pieza (distancias cómodas entre dedos de
/// Parncutt et al., 1997, pasos de pulgar, teclas negras y mano lo más quieta posible).
enum Fingering {
    struct Note {
        let start: Double       // en tiempos (negra = 1)
        let duration: Double
        let midi: Int
        var end: Double { start + duration }
    }

    private struct Group {
        let time: Double
        let members: [Int]      // índices de notas, del pulgar hacia el meñique
        let new: Set<Int>
    }

    /// minPrac, minComf, minRel, maxRel, maxComf, maxPrac (semitonos)
    // Los números están ajustados con 7.000 dedos puestos por editores en unas 45 obras de la biblioteca
    // (herramientas/dedos): coincide con ellos bastante más que la tabla original.
    private static let spans: [[Double]] = [
        [-5.33, -3.16, 0.98, 5.47, 8, 10],    // 1-2
        [-4.01, -1.92, 2.15, 7.72, 9.95, 12.97],    // 1-3
        [-3.09, -0.87, 3.74, 10.76, 11.51, 14.07],    // 1-4
        [-0.98, 1.24, 7.15, 10.26, 12.97, 14.89],    // 1-5
        [0.98, 1.02, 1.07, 2.36, 4.44, 5.09],    // 2-3
        [0.71, 0.97, 2.67, 5.82, 5.87, 8.61],    // 2-4
        [2, 2, 4.39, 5.35, 8.51, 10.01],    // 2-5
        [0.99, 1, 1.03, 2, 2.03, 4.09],    // 3-4
        [0.88, 2.24, 3.07, 5.18, 6.1, 9.24],    // 3-5
        [1, 1.01, 1.12, 1.91, 3.1, 5],    // 4-5
    ]
    private static let home: [Double] = [0.14, 2.43, 4, 5.57, 7.71]
    private static let crossing: [Double] = [0, 0, 3.23, 3.6, 4.91, 9.27]

    private static func pairIndex(_ a: Int, _ b: Int) -> Int {
        switch a {
        case 1: return b - 2
        case 2: return b + 1
        case 3: return b + 3
        default: return 9
        }
    }

    private static func spanCost(_ fingerA: Int, _ fingerB: Int, _ distance: Double, chord: Bool) -> Double {
        var a = fingerA, b = fingerB, s = distance
        if a > b {
            swap(&a, &b)
            s = -s
        }
        let t = spans[pairIndex(a, b)]
        let weight: Double = a == 1 ? 0.91 : 2
        var cost = 0.0
        if s < t[2] { cost += (t[2] - s) * weight }
        if s > t[3] { cost += (s - t[3]) * weight }
        if s < t[1] { cost += (t[1] - s) * 0.6 }
        if s > t[4] { cost += (s - t[4]) * 0.6 }
        if s < t[0] || s > t[5] { cost += 10.06 }
        return chord ? cost : min(cost, 9.81)
    }

    /// Pasar de una nota a la siguiente (alturas ya orientadas: el pulgar siempre es el lado grave)
    private static func moveCost(_ f1: Int, _ p1: Double, _ f2: Int, _ p2: Double, black1: Bool, black2: Bool) -> Double {
        let s = p2 - p1
        if s == 0 { return f1 == f2 ? 0 : 3.86 }
        if f1 == f2 { return 9.42 + min(abs(s), 12) * 0.6 }
        var cost: Double
        let under = f2 == 1 && s > 0
        let over = f1 == 1 && s < 0
        if under || over {
            let other = under ? f1 : f2
            cost = abs(s) * 0.29 + crossing[other]
            if abs(s) > 5 { cost += 9.24 }
            if (under && black2) || (over && black1) { cost += 8.18 }
        } else {
            cost = spanCost(f1, f2, s, chord: false)
            // El 3 en negra y el 4 en blanca al lado: incómodo
            if (f1 == 3 && f2 == 4 && black1 && !black2) || (f1 == 4 && f2 == 3 && black2 && !black1) { cost += 0.01 }
        }
        let shift = abs((p2 - home[f2 - 1]) - (p1 - home[f1 - 1]))
        return cost + 0.58 * max(0, shift - 0.95)
    }

    /// Combinaciones crecientes de dedos para tocar n notas a la vez
    private static let combinations: [[[Int]]] = {
        var out = Array(repeating: [[Int]](), count: 6)
        for mask in 1..<32 {
            let fingers = (1...5).filter { mask & (1 << ($0 - 1)) != 0 }
            out[fingers.count].append(fingers)
        }
        return out
    }()

    /// Un dedo (1-5) por nota. `locked` fija el dedo de algunas notas (las de la clase guiada).
    static func assign(_ notes: [Note], hand: Hand, locked: [Int: Int] = [:]) -> [Int] {
        guard !notes.isEmpty else { return [] }
        let d = Double(hand.direction)
        func pos(_ i: Int) -> Double { d * Double(notes[i].midi) }
        func black(_ i: Int) -> Bool { HandClip.isBlack(notes[i].midi) }

        // 1. Notas que empiezan juntas, más las que siguen sonando
        let order = notes.indices.sorted { notes[$0].start < notes[$1].start }
        var onsets: [[Int]] = []
        for i in order {
            if let last = onsets.last?.first, abs(notes[last].start - notes[i].start) < 0.001 {
                onsets[onsets.count - 1].append(i)
            } else {
                onsets.append([i])
            }
        }
        var groups: [Group] = []
        var active: [Int] = []
        for onset in onsets {
            let time = notes[onset[0]].start
            var seen = Set<Int>()
            var new: [Int] = []
            for i in onset.sorted(by: { pos($0) < pos($1) }) where !seen.contains(notes[i].midi) {
                seen.insert(notes[i].midi)
                new.append(i)
            }
            if new.count > 5 { new = Array(new.prefix(2)) + Array(new.suffix(3)) }
            active = active.filter { notes[$0].end > time + 0.06 && !seen.contains(notes[$0].midi) }
            var held: [Int] = []
            for i in active.sorted(by: { notes[$0].start > notes[$1].start }) {
                let all = (new + held + [i]).map(pos)
                if all.count <= 5, (all.max() ?? 0) - (all.min() ?? 0) <= 12 { held.append(i) }
            }
            groups.append(Group(time: time, members: (new + held).sorted { pos($0) < pos($1) }, new: Set(new)))
            active += new
        }

        // 2. Camino de menor coste
        var back: [[Int]] = []
        var costs: [Double] = []
        for (g, group) in groups.enumerated() {
            let states = combinations[group.members.count]
            var next = [Double](repeating: 0, count: states.count)
            var from = [Int](repeating: 0, count: states.count)
            for (s, state) in states.enumerated() {
                let own = chordCost(state, group.members, pos: pos, black: black, locked: locked)
                guard g > 0 else {
                    next[s] = own
                    continue
                }
                let previous = groups[g - 1]
                let previousStates = combinations[previous.members.count]
                let end = previous.members.map { notes[$0].end }.max() ?? group.time
                let relax = group.time - end >= 0.45 ? 0.06 : 1.0
                var best = Double.infinity
                for (q, old) in previousStates.enumerated() where costs[q] < best {
                    var sum = 0.0
                    var count = 0.0
                    for (a, i) in previous.members.enumerated() {
                        for (b, j) in group.members.enumerated() {
                            if !group.new.contains(j) {
                                if i == j && old[a] != state[b] { sum += 60 }   // nota mantenida: mismo dedo
                                continue
                            }
                            // En los acordes manda que las voces de fuera vayan unidas
                            var weight = 1.0
                            if group.members.count > 1 || previous.members.count > 1 {
                                let top = a == previous.members.count - 1 && b == group.members.count - 1
                                weight = top ? 1.29 : a == 0 && b == 0 ? 0.82 : 0.77
                            }
                            if group.members.count > 1 && previous.members.count > 1 && old[a] == state[b] {
                                sum += weight * min(abs(pos(i) - pos(j)), 12) * 3.3
                            } else {
                                sum += weight * moveCost(old[a], pos(i), state[b], pos(j), black1: black(i), black2: black(j))
                            }
                            count += weight
                        }
                    }
                    let single = group.members.count * previous.members.count <= 1
                    let total = costs[q] + (count > 0 ? sum / count : sum) * relax * (single ? 1 : 1.19)
                    if total < best {
                        best = total
                        from[s] = q
                    }
                }
                next[s] = best + own
            }
            costs = next
            back.append(from)
        }

        // 3. Recuperar el camino
        var result = [Int](repeating: 0, count: notes.count)
        var state = costs.indices.min { costs[$0] < costs[$1] } ?? 0
        for g in groups.indices.reversed() {
            let fingers = combinations[groups[g].members.count][state]
            for (k, i) in groups[g].members.enumerated() where groups[g].new.contains(i) { result[i] = fingers[k] }
            state = back[g][state]
        }
        // Notas repetidas o de más en un acorde: el dedo de la vecina
        for onset in onsets {
            let done = onset.filter { result[$0] > 0 }
            for i in onset where result[i] == 0 {
                let near = done.min { abs(notes[$0].midi - notes[i].midi) < abs(notes[$1].midi - notes[i].midi) }
                result[i] = near.map { result[$0] } ?? 1
            }
        }
        return result
    }

    private static func chordCost(_ state: [Int], _ members: [Int], pos: (Int) -> Double, black: (Int) -> Bool,
                                  locked: [Int: Int]) -> Double {
        var cost = 0.0
        let last = members.count - 1
        for (a, i) in members.enumerated() {
            let finger = state[a]
            if black(i) && finger == 1 { cost += 6.09 }
            if black(i) && finger == 5 { cost += 0.79 }
            if finger == 4 { cost += 0.61 }
            if finger == 5 { cost += 0.35 }
            if let wanted = locked[i], wanted != finger { cost += 40 }
            guard a < last else { continue }
            for b in (a + 1)...last {
                let outer = b == a + 1 || (a == 0 && b == last)
                cost += spanCost(finger, state[b], pos(members[b]) - pos(i), chord: true) * (outer ? 1 : 0.3)
            }
        }
        return cost
    }
}
