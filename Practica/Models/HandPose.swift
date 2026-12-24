import CoreGraphics

/// Mano con medidas reales. La unidad es el ancho de una tecla blanca (23,5 mm).
/// x crece hacia el meñique; y crece hacia el pianista (0 = borde de las teclas).
/// Los huesos no cambian de largo: si un dedo no llega, se mueve y gira la mano entera.
struct HandPose {
    var x: CGFloat
    var y: CGFloat
    var turn: CGFloat           // giro en radianes

    /// Nudillos del índice al meñique
    static let knuckles: [CGPoint] = [CGPoint(x: -0.92, y: 0.12), CGPoint(x: 0, y: 0), CGPoint(x: 0.84, y: 0.16), CGPoint(x: 1.58, y: 0.52)]
    static let thumbBase = CGPoint(x: -0.95, y: 2.15)
    /// Dónde empiezan las teclas negras, desde el borde
    static let blackFront: CGFloat = 2.25

    /// Yemas con la mano relajada
    static let rest: [CGPoint] = [
        CGPoint(x: -2.0000, y: -1.1500),
        CGPoint(x: -1.0535, y: -2.4265),
        CGPoint(x: 0.0000, y: -2.8000),
        CGPoint(x: 0.9750, y: -2.4165),
        CGPoint(x: 1.9116, y: -1.5739),
    ]
    private static let restPolar: [(angle: CGFloat, length: CGFloat)] = (0..<5).map { polar($0, rest[$0]) }
    private static let spread: [ClosedRange<CGFloat>] = {
        let limits: [(CGFloat, CGFloat)] = [(0, 0), (-0.42, 0.30), (-0.30, 0.30), (-0.30, 0.38), (-0.25, 0.55)]
        return (0..<5).map { i in
            i == 0 ? -1.12...0.85 : (restPolar[i].angle + limits[i].0)...(restPolar[i].angle + limits[i].1)
        }
    }()
    private static let reach: [ClosedRange<CGFloat>] = [2.200...4.050, 1.976...3.572, 2.132...3.854, 2.002...3.619, 1.716...3.102]
    private static let angleEase: [CGFloat] = [0.55, 0.20, 0.17, 0.18, 0.30]
    private static let lengthEase: [CGFloat] = [0.75, 0.55, 0.60, 0.55, 0.45]

    static func origin(_ finger: Int) -> CGPoint { finger == 0 ? thumbBase : knuckles[finger - 1] }

    static func polar(_ finger: Int, _ p: CGPoint) -> (angle: CGFloat, length: CGFloat) {
        let o = origin(finger)
        let dx: CGFloat = p.x - o.x
        let dy: CGFloat = p.y - o.y
        return (atan2(dx, -dy), (dx * dx + dy * dy).squareRoot())
    }

    static func point(_ finger: Int, angle: CGFloat, length: CGFloat) -> CGPoint {
        let o = origin(finger)
        let a = min(spread[finger].upperBound, max(spread[finger].lowerBound, angle))
        let l = min(reach[finger].upperBound, max(reach[finger].lowerBound, length))
        return CGPoint(x: o.x + l * sin(a), y: o.y - l * cos(a))
    }

    /// Lleva la yema a donde un dedo de verdad puede llegar
    static func limited(_ finger: Int, _ p: CGPoint) -> CGPoint {
        let q = polar(finger, p)
        return point(finger, angle: q.angle, length: q.length)
    }

    func world(_ p: CGPoint) -> CGPoint {
        let c = cos(turn), s = sin(turn)
        return CGPoint(x: x + p.x * c - p.y * s, y: y + p.x * s + p.y * c)
    }

    func local(_ p: CGPoint) -> CGPoint {
        let c = cos(turn), s = sin(turn)
        let dx: CGFloat = p.x - x
        let dy: CGFloat = p.y - y
        return CGPoint(x: dx * c + dy * s, y: dy * c - dx * s)
    }

    func mixed(with other: HandPose, _ u: CGFloat) -> HandPose {
        HandPose(x: x + (other.x - x) * u, y: y + (other.y - y) * u, turn: turn + (other.turn - turn) * u)
    }

    // MARK: Colocar la mano

    /// Una tecla que tiene que tocar un dedo (x ya en el sentido de la mano)
    struct Target {
        let finger: Int
        let x: CGFloat
        let black: Bool
        let weight: CGFloat     // 1 = toca ahora; menos = se prepara
    }

    /// A qué profundidad de la tecla apoya
    static func depth(_ finger: Int, black: Bool, near y: CGFloat) -> CGFloat {
        if black { return max(-blackFront - 1.7, min(-blackFront - 0.38, y)) }
        return finger == 0 ? max(-1.55, min(-0.42, y)) : max(-2.0, min(-0.55, y))
    }

    private func cost(_ targets: [Target], previous: HandPose?, stay: Bool) -> CGFloat {
        let a: CGFloat = (turn + 0.07) / 0.15
        let b: CGFloat = (y - 0.72) / 0.5
        var total: CGFloat = a * a + b * b
        if let p = previous {
            let dx: CGFloat = x - p.x
            let dy: CGFloat = y - p.y
            let dt: CGFloat = (turn - p.turn) / 0.3
            total += 0.05 * dx * dx + 0.6 * dt * dt + 0.1 * dy * dy
            if stay { total += 0.8 * (dx - 0.5) * (dx - 0.5) }
        }
        for t in targets {
            let i = t.finger
            let near = world(Self.rest[i]).y
            let q = Self.polar(i, local(CGPoint(x: t.x, y: Self.depth(i, black: t.black, near: near))))
            let r = Self.restPolar[i]
            let da: CGFloat = (q.angle - r.angle) / Self.angleEase[i]
            let dl: CGFloat = (q.length - r.length) / Self.lengthEase[i]
            total += t.weight * (da * da + dl * dl)
            if t.weight > 0.5 {
                let oa: CGFloat = max(0, Self.spread[i].lowerBound - q.angle, q.angle - Self.spread[i].upperBound)
                let ol: CGFloat = max(0, Self.reach[i].lowerBound - q.length, q.length - Self.reach[i].upperBound)
                total += 400 * (oa * oa + ol * ol)
            }
        }
        return total
    }

    /// Busca la postura más cómoda que deja los dedos en sus teclas
    static func solve(_ targets: [Target], previous: HandPose?, stay: Bool) -> HandPose {
        var sum: CGFloat = 0, count: CGFloat = 0
        for t in targets {
            let k: CGFloat = t.weight > 0.5 ? 6 : 1
            sum += k * (t.x - rest[t.finger].x)
            count += k
        }
        var best = HandPose(x: sum / max(1, count), y: 0.72, turn: -0.07)
        var bestCost = best.cost(targets, previous: previous, stay: stay)
        var sx: CGFloat = 1.2, sy: CGFloat = 0.6, st: CGFloat = 0.24
        let wide: [CGFloat] = [-1, -0.5, 0, 0.5, 1]
        let short: [CGFloat] = [-1, 0, 1]
        for _ in 0..<7 {
            let from = best
            for a in wide {
                for b in short {
                    for g in wide {
                        let pose = HandPose(x: from.x + a * sx, y: from.y + b * sy, turn: from.turn + g * st)
                        guard abs(pose.turn) <= 0.5 else { continue }
                        let c = pose.cost(targets, previous: previous, stay: stay)
                        if c < bestCost {
                            bestCost = c
                            best = pose
                        }
                    }
                }
            }
            sx *= 0.6
            sy *= 0.6
            st *= 0.6
        }
        return best
    }

    /// Yemas (respecto a la mano): las que tocan, en su tecla; el resto acompaña relajado
    func tips(for targets: [Target]) -> [CGPoint] {
        var result = Self.rest
        var change: [Int: (angle: CGFloat, length: CGFloat)] = [:]
        for t in targets where t.weight > 0.5 {
            let i = t.finger
            let y = Self.depth(i, black: t.black, near: world(Self.rest[i]).y)
            result[i] = Self.limited(i, local(CGPoint(x: t.x, y: y)))
            let q = Self.polar(i, result[i])
            change[i] = (q.angle - Self.restPolar[i].angle, q.length - Self.restPolar[i].length)
        }
        let playing = change.keys.filter { $0 > 0 }.sorted()
        for i in 1..<5 where change[i] == nil {
            var angle: CGFloat = 0
            var length: CGFloat = 0
            let below = playing.last { $0 < i }
            let above = playing.first { $0 > i }
            if let below, let above, let p = change[below], let q = change[above] {
                let u = CGFloat(i - below) / CGFloat(above - below)
                angle = p.angle + (q.angle - p.angle) * u
                length = p.length + (q.length - p.length) * u
            } else if let k = below ?? above, let p = change[k] {
                angle = p.angle * pow(0.6, CGFloat(abs(k - i)))
                length = p.length * pow(0.5, CGFloat(abs(k - i)))
            }
            result[i] = Self.point(i, angle: Self.restPolar[i].angle + angle, length: Self.restPolar[i].length + length * 0.7)
        }
        return result
    }
}
