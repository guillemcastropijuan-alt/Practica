import Foundation

/// Propone el pedal de una partitura que no lo trae: un pedal por acorde, cambiando con el bajo.
/// Busca el reparto con menos choques de notas. Con los nocturnos y valses que sí lo traen escrito
/// acierta entre el 65 % y casi todos los cambios del editor (herramientas/dedos/ped.py).
enum PedalGuess {
    static func spans(_ notes: [HandNote], bars: [(beat: Double, length: Double)], beat step: Double) -> [PedalSpan] {
        let sorted = notes.sorted { $0.beat < $1.beat }
        guard let last = bars.last, !sorted.isEmpty, step > 0 else { return [] }
        let end = max(last.beat + last.length, sorted.map { $0.beat + $0.duration }.max() ?? 0)

        // Rejilla de pulsos, con el número de compás de cada uno
        var grid: [(beat: Double, bar: Int, first: Bool)] = []
        for (i, bar) in bars.enumerated() {
            var t = 0.0
            while t < bar.length - 0.01 {
                grid.append((bar.beat + t, i, t == 0))
                t += step
            }
        }
        grid.append((end, bars.count, true))
        let count = grid.count - 1
        guard count > 0, count < 4000 else { return [] }

        func cost(_ i: Int, _ j: Int) -> (value: Double, sounds: Bool) {
            let a = grid[i].beat, b = grid[j].beat
            var low = 0, high = sorted.count
            while low < high {
                let mid = (low + high) / 2
                if sorted[mid].beat < a - 0.001 { low = mid + 1 } else { high = mid }
            }
            var pitches: Set<Int> = []
            var bass = Int.max, opening = Int.max, first = Double.infinity
            var k = low
            while k < sorted.count, sorted[k].beat < b - 0.001 {
                let n = sorted[k]
                first = min(first, n.beat)
                pitches.insert(n.midi)
                bass = min(bass, n.midi)
                if n.beat <= a + step * 0.51 { opening = min(opening, n.midi) }
                k += 1
            }
            guard !pitches.isEmpty else { return (0.6, false) }
            guard first <= a + step * 0.99 else { return (1.5, true) }
            let list = pitches.sorted()
            var sum = 0.0
            for u in list.indices {
                let r = list[u]
                let w = r < 48 ? 1.6 : r < 57 ? 1.2 : r < 69 ? 0.8 : 0.35
                for v in (u + 1)..<max(u + 1, list.count) {
                    let gap = list[v] - r
                    switch gap {
                    case 1: sum += 1.7 * w
                    case 2: sum += 0.75 * w
                    default:
                        if [1, 11].contains(gap % 12) { sum += 0.5 * w } else if [2, 10].contains(gap % 12) { sum += 0.12 * w }
                    }
                }
            }
            if opening != Int.max, opening > bass { sum += opening - bass > 2 ? 1.1 : 1.6 }
            return (sum, true)
        }

        var best = [0.0] + [Double](repeating: .infinity, count: count)
        var from = [Int](repeating: 0, count: count + 1)
        for j in 1...count {
            var i = j - 1
            while i >= 0 {
                // Como mucho un compás, y sin cruzar la barra salvo que salga de ella
                if grid[i].bar < grid[j - 1].bar { break }
                let value = best[i] + cost(i, j).value + 1.9 + (grid[i].first ? 0 : 0.5)
                if value < best[j] {
                    best[j] = value
                    from[j] = i
                }
                i -= 1
            }
        }
        var out: [PedalSpan] = []
        var j = count
        while j > 0 {
            let i = from[j]
            if cost(i, j).sounds { out.append(PedalSpan(down: grid[i].beat, up: grid[j].beat)) }
            j = i
        }
        return out.reversed()
    }
}
