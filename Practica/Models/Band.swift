import Foundation

/// Compás de una pieza, para poder acompañarla
struct Meter: Hashable {
    /// Negras por compás, de anacrusa y por pulso (1,5 en 6/8, 9/8 y 12/8)
    var bar = 4.0
    var pickup = 0.0
    var beat = 1.0
}

/// Algo que toca la banda
struct BandEvent {
    enum Player { case bass, strings, drums }
    let beat: Double
    let duration: Double
    let midi: Int
    let velocity: UInt8
    let player: Player
}

/// La banda que acompaña a una pieza. Escucha las notas, deduce los acordes y reparte bajo, cuerdas y batería.
/// Comprobado con las populares, que llevan el cifrado escrito: 94 % de acierto (herramientas/canciones/bandtest.py).
struct Band {
    struct Chord: Equatable {
        var start: Double
        var end: Double
        let root: Int
        let kind: Int
        let bass: Int
    }

    let events: [BandEvent]
    /// Negras de cuenta antes de empezar
    let countIn: Double
    let meter: Meter
    let chords: [Chord]

    private static let kinds = [[0, 4, 7], [0, 3, 7], [0, 4, 7, 10], [0, 3, 6]]
    private static let penalty = [0, 0, 0.35, 0.5]

    init(clip: HandClip, meter: Meter, drums: Bool) {
        let end = clip.length
        let step = max(0.25, meter.beat)
        let bar = max(step, meter.bar)
        let chords = Self.chords(clip.notes, bar: bar, pickup: meter.pickup, step: step, end: end)
        var list = Self.accompany(chords, bar: bar, step: step)
        if drums { list += Self.beat(bar: bar, pickup: meter.pickup, step: step, end: end, bpm: clip.bpm) }
        // La cuenta: un compás, más lo que falte para la anacrusa
        var lead = bar
        if meter.pickup > 0 {
            lead = bar - meter.pickup
            if lead < bar * 0.6 { lead += bar }
        }
        let clicks = Int((lead / step).rounded())
        for i in 0..<max(0, clicks) {
            list.append(BandEvent(beat: -lead + Double(i) * step, duration: 0.2, midi: 37, velocity: i == 0 ? 110 : 88, player: .drums))
        }
        countIn = lead
        events = list.sorted { $0.beat < $1.beat }
        self.meter = meter
        self.chords = chords
    }

    // MARK: Acordes

    /// Un acorde por pulso, eligiendo el camino que mejor explica las notas sin cambiar por cambiar
    private static func chords(_ notes: [HandNote], bar: Double, pickup: Double, step: Double, end: Double) -> [Chord] {
        guard end > 0.1, !notes.isEmpty else { return [] }
        var grid: [Double] = []
        var t = pickup > 0 ? pickup - bar : 0
        while t < end - 0.01 {
            if t + step > 0.01 { grid.append(max(0, t)) }
            t += step
        }
        grid.append(end)
        let count = grid.count - 1
        guard count > 0, count < 6000 else { return [] }
        func isBar(_ x: Double) -> Bool {
            let n = (x - pickup) / bar
            return abs(n - n.rounded()) < 0.01
        }
        func barStart(_ x: Double) -> Double { pickup + ((x - pickup) / bar + 0.001).rounded(.down) * bar }

        let sorted = notes.sorted { ($0.beat, $0.midi) < ($1.beat, $1.midi) }
        let longest = sorted.map(\.duration).max() ?? 0
        var scores: [[Double]] = []
        var lows: [Int?] = []
        for i in 0..<count {
            let a = grid[i], b = grid[i + 1], here = barStart(a)
            var weight = [Double](repeating: 0, count: 12)
            var low: Int?
            // Desde la primera nota que aún puede sonar
            var lo = 0, hi = sorted.count
            let from = min(a - longest, here) - 0.02
            while lo < hi {
                let mid = (lo + hi) / 2
                if sorted[mid].beat < from { lo = mid + 1 } else { hi = mid }
            }
            for n in sorted[lo...] {
                if n.beat >= b - 0.001 { break }
                let overlap = min(b, n.beat + n.duration) - max(a, n.beat)
                if overlap <= 0.02 {
                    // El bajo del compás sigue contando aunque ya no suene
                    if n.midi < 57, n.beat < a, n.beat >= here - 0.01 { weight[n.midi % 12] += 0.4 }
                    continue
                }
                var v = min(overlap, b - a) / (b - a)
                if n.beat <= a + 0.02 { v += 0.35 }
                if n.midi < 57 { v *= 1.3 }
                weight[n.midi % 12] += v
                if n.beat <= a + step * 0.26 { low = min(low ?? 127, n.midi) }
            }
            lows.append(low)
            let all = weight.reduce(0, +)
            let total = all == 0 ? 1 : all
            var row = [Double](repeating: 0, count: 48)
            for root in 0..<12 {
                for k in 0..<4 {
                    let tones = kinds[k].map { (root + $0) % 12 }
                    let inside = tones.reduce(0) { $0 + weight[$1] }
                    var s = inside - (all - inside) + 0.25 * weight[root]
                    if weight[tones[1]] == 0 { s -= 0.12 * total }
                    if let low {
                        if low % 12 == root { s += 0.6 } else if !tones.contains(low % 12) { s -= 0.4 }
                    }
                    if k == 2, weight[(root + 10) % 12] == 0 { s -= 0.5 }
                    row[root * 4 + k] = s - penalty[k]
                }
            }
            scores.append(row)
        }

        func top(_ row: [Double]) -> Int { row.indices.max { row[$0] < row[$1] } ?? 0 }
        var best = scores[0]
        var back: [[Int]] = []
        for i in 1..<max(1, count) {
            let j = top(best)
            let cost = isBar(grid[i]) ? 0.9 : 1.8
            var next = [Double](repeating: 0, count: 48), from = [Int](repeating: 0, count: 48)
            for q in 0..<48 {
                let stays = best[q] >= best[j] - cost
                next[q] = (stays ? best[q] : best[j] - cost) + scores[i][q]
                from[q] = stays ? q : j
            }
            best = next
            back.append(from)
        }
        var q = top(best)
        var path = [q]
        for from in back.reversed() {
            q = from[q]
            path.append(q)
        }
        path.reverse()

        var out: [Chord] = []
        for (i, q) in path.enumerated() {
            let root = q / 4, kind = q % 4
            if let last = out.last, last.root == root, last.kind == kind, !isBar(grid[i]) {
                out[out.count - 1].end = grid[i + 1]
                continue
            }
            let tones = kinds[kind].map { (root + $0) % 12 }
            var bass = root
            if let low = lows[i], low < 60, tones.contains(low % 12) { bass = low % 12 }
            out.append(Chord(start: grid[i], end: grid[i + 1], root: root, kind: kind, bass: bass))
        }
        return out
    }

    // MARK: Instrumentos

    private static func near(_ pc: Int, _ range: ClosedRange<Int>, _ x: Int) -> Int {
        range.filter { $0 % 12 == pc }.min { abs($0 - x) < abs($1 - x) } ?? x
    }

    private static func accompany(_ chords: [Chord], bar: Double, step: Double) -> [BandEvent] {
        var out: [BandEvent] = []
        var last = 36
        for c in chords {
            let length = c.end - c.start
            let x = near(c.bass, 28...43, last)
            last = x
            let half = step == 1.5 ? (bar >= 6 ? 3 : 1.5) : bar >= 4 ? 2 : bar == 2 ? 1 : length
            if length >= 2 * half - 0.01 {
                let other = near(c.bass == c.root ? (c.root + kinds[c.kind][2]) % 12 : c.root, 28...43, x - 3)
                out.append(BandEvent(beat: c.start, duration: half * 0.95, midi: x, velocity: 88, player: .bass))
                out.append(BandEvent(beat: c.start + half, duration: (length - half) * 0.95, midi: other, velocity: 78, player: .bass))
            } else {
                out.append(BandEvent(beat: c.start, duration: length * 0.95, midi: x, velocity: 88, player: .bass))
            }
        }
        // Las cuerdas mantienen el acorde y se mueven lo menos posible al cambiar
        var voices = [60, 64, 67]
        var i = 0
        while i < chords.count {
            var j = i
            while j + 1 < chords.count, chords[j + 1].root == chords[i].root, chords[j + 1].kind == chords[i].kind,
                  chords[j + 1].end - chords[i].start <= bar * 2 + 0.01 { j += 1 }
            let k = kinds[chords[i].kind]
            let t = [k[0], k[1], k[k.count - 1]].map { (chords[i].root + $0) % 12 }
            let orders = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
            let options = orders.map { o in (0..<3).map { near(t[o[$0]], 55...74, voices[$0]) } }
            func move(_ v: [Int]) -> Int { (0..<3).reduce(Set(v).count < 3 ? 100 : 0) { $0 + abs(v[$1] - voices[$1]) } }
            voices = (options.min { move($0) < move($1) } ?? voices).sorted()
            for midi in voices {
                out.append(BandEvent(beat: chords[i].start, duration: (chords[j].end - chords[i].start) * 0.98, midi: midi, velocity: 58, player: .strings))
            }
            i = j + 1
        }
        return out
    }

    private static func beat(bar: Double, pickup: Double, step: Double, end: Double, bpm: Double) -> [BandEvent] {
        var out: [BandEvent] = []
        func hit(_ t: Double, _ midi: Int, _ velocity: UInt8) {
            out.append(BandEvent(beat: t, duration: 0.3, midi: midi, velocity: velocity, player: .drums))
        }
        let fast = bpm >= (step == 1 ? 130 : 200)
        let pulses = max(1, Int((bar / step).rounded()))
        let even = pulses % 2 == 0
        var t = pickup
        var n = 0
        while t < end - 0.01 {
            // El último compás, solo un golpe y que respire
            if t + bar >= end - 0.01 {
                hit(t, 36, 80)
                break
            }
            for q in 0..<pulses {
                let u = t + Double(q) * step
                if even ? q % 2 == 0 : q == 0 { hit(u, 36, q == 0 ? 92 : 74) } else { hit(u, 38, even ? 60 : 40) }
                if step == 1.5 {
                    for h in 0..<3 { hit(u + Double(h) * 0.5, 42, h == 0 ? 52 : 34) }
                } else {
                    hit(u, 42, 52)
                    if !fast { hit(u + step / 2, 42, 34) }
                }
                if n % 8 == 7, q == pulses - 1, !fast { hit(u + (step == 1.5 ? 1 : step / 2), 38, 50) }
            }
            t += bar
            n += 1
        }
        return out
    }
}
