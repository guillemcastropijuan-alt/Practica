import SwiftUI

/// Colores de cada mano (fijos: el teclado siempre es claro)
struct HandInk {
    let base: Color
    let edge: Color
    let deep: Color
    let key: Color
    let cuff: Color
    let cuffShade: Color

    private init(_ r: Double, _ g: Double, _ b: Double) {
        func tint(_ k: Double) -> Color { Color(red: 1 - (1 - r) * k, green: 1 - (1 - g) * k, blue: 1 - (1 - b) * k) }
        func shade(_ k: Double) -> Color { Color(red: r * k, green: g * k, blue: b * k) }
        base = tint(1)
        edge = shade(0.75)
        deep = shade(0.8)
        key = tint(0.4)
        cuff = tint(0.72)
        cuffShade = tint(0.86)
    }

    private static let right = HandInk(0.435, 0.357, 0.847)
    private static let left = HandInk(0.086, 0.596, 0.424)
    static func of(_ hand: Hand) -> HandInk { hand == .right ? right : left }
}

/// Colores del piano
enum PianoInk {
    static let body = Color(red: 0.17, green: 0.17, blue: 0.185)
    static let panel = Color(red: 0.13, green: 0.13, blue: 0.145)
    static let slip = Color(red: 0.09, green: 0.09, blue: 0.10)
    static let ebony = Color(red: 0.20, green: 0.20, blue: 0.21)
    static let ivory = Color(red: 0.955, green: 0.955, blue: 0.965)
    static let felt = Color(red: 0.80, green: 0.16, blue: 0.22)
}

/// Teclado visto desde arriba con las manos encima en un instante concreto.
/// Arriba caen las próximas notas con el número del dedo que las toca.
struct HandStage: View {
    let clip: HandClip
    let beat: Double
    var filter: HandFilter = .both
    var height: CGFloat = 325
    var showFalling = true
    /// Recorridos ya calculados (si no, se calculan al dibujar)
    var tracks: [Hand: HandTrack]? = nil
    /// Modo espera: teclas que tocan ahora y la última equivocada
    var targets: [HandNote] = []
    var wrongKey: Int? = nil
    /// Con un teclado para cada mano: si la otra mano pasa por aquí, también se ve
    var showsOther = false
    /// iPhone en horizontal: más teclas a la vista
    var wide = false
    /// Retoca la mano antes de dibujarla (para enseñar cómo no ponerla)
    var adjust: ((HandTrack.Frame) -> HandTrack.Frame)? = nil
    var onTap: ((Int) -> Void)? = nil

    var body: some View {
        let list = tracks(of: [Hand.left, .right].filter { filter.allows($0) })
        let others = showsOther ? tracks(of: [Hand.left, .right].filter { !filter.allows($0) }) : []
        GeometryReader { geo in
            let layout = StageLayout(tracks: list, beat: beat, size: geo.size, falling: showFalling, wide: wide)
            Canvas { context, _ in
                draw(list, others, layout, in: &context)
            }
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { tap in
                if let midi = layout.key(at: tap.location) { onTap?(midi) }
            })
        }
        .frame(height: height)
        .background(PianoInk.body)
        .environment(\.colorScheme, .light)
        .accessibilityLabel(L("Teclado con las manos"))
    }

    /// La izquierda primero: si se cruzan, la derecha queda encima
    private func tracks(of hands: [Hand]) -> [HandTrack] {
        hands.compactMap { (hand: Hand) -> HandTrack? in
            if let tracks { return tracks[hand] }
            return HandTrack(clip: clip, hand: hand)
        }
    }

    // MARK: Dibujo

    private func draw(_ list: [HandTrack], _ others: [HandTrack], _ l: StageLayout, in context: inout GraphicsContext) {
        context.fill(Path(CGRect(x: 0, y: l.rain + l.keyHeight, width: l.size.width, height: 0.55 * l.white)), with: .color(PianoInk.slip))
        if l.rain > 0 { drawFalling(list, l, in: context) }
        drawKeys(others + list, l, in: context)
        // Sombra de la tapa y tira de fieltro rojo, como en un piano
        context.fill(Path(CGRect(x: 0, y: l.rain, width: l.size.width, height: 0.9 * l.white)), with: .color(.black.opacity(0.10)))
        context.fill(Path(CGRect(x: 0, y: l.rain - 1.5, width: l.size.width, height: 3)), with: .color(PianoInk.felt))
        // La otra mano, más suave y por debajo, para no confundirla con la de este teclado
        for track in others {
            var soft = context
            soft.opacity = 0.55
            soft.drawLayer { drawHand(track, l, in: $0) }
        }
        for track in list { drawHand(track, l, in: context) }
    }

    private func drawFalling(_ list: [HandTrack], _ l: StageLayout, in parent: GraphicsContext) {
        var context = parent
        let area = CGRect(x: 0, y: 0, width: l.size.width, height: l.rain)
        context.clip(to: Path(area))
        context.fill(Path(area), with: .color(PianoInk.panel))
        for track in list {
            let ink = HandInk.of(track.hand)
            for note in track.sounding(from: beat, to: beat + l.look) {
                let bottom = l.rain * CGFloat(1 - (note.beat - beat) / l.look)
                let tall = max(17, CGFloat(note.duration / l.look) * l.rain - 2)
                guard bottom > 0, bottom - tall < l.rain - 12 else { continue }
                let black = HandClip.isBlack(note.midi)
                let width = l.white * (black ? 0.62 : 0.84)
                let x = l.x(HandTrack.unit(note.midi))
                context.fill(Path(roundedRect: CGRect(x: x - width / 2, y: bottom - tall, width: width, height: tall), cornerRadius: 5),
                             with: .color(black ? ink.deep : ink.base))
                context.draw(Text("\(note.finger)").font(.system(size: 13, weight: .heavy, design: .rounded)).foregroundColor(.white),
                             at: CGPoint(x: x, y: min(bottom, l.rain) - 8.5))
            }
        }
    }

    private func drawKeys(_ list: [HandTrack], _ l: StageLayout, in context: GraphicsContext) {
        var pressed: [Int: Hand] = [:]
        for track in list {
            for note in track.sounding(from: beat, to: beat) where note.beat <= beat + 0.0001 && beat < note.beat + note.duration * 0.92 {
                pressed[note.midi] = track.hand
            }
        }
        let line = Color(white: 0.72)
        for midi in l.keys where !HandClip.isBlack(midi) {
            let rect = l.rect(midi)
            var fill = PianoInk.ivory
            if let hand = pressed[midi] { fill = HandInk.of(hand).key }
            if wrongKey == midi { fill = Color(red: 1, green: 0.6, blue: 0.6) }
            let path = Path(roundedRect: rect, cornerRadius: 4)
            context.fill(path, with: .color(fill))
            context.stroke(path, with: .color(line), lineWidth: 1)
        }
        for midi in l.keys where HandClip.isBlack(midi) {
            var fill = PianoInk.ebony
            var front = PianoInk.slip
            if let hand = pressed[midi] {
                fill = HandInk.of(hand).base
                front = HandInk.of(hand).deep
            }
            if wrongKey == midi { fill = .red }
            let rect = l.rect(midi)
            let lip: CGFloat = 0.35 * l.white
            context.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(fill))
            context.fill(Path(CGRect(x: rect.minX, y: rect.maxY - lip, width: rect.width, height: lip)), with: .color(front))
        }
        // Nombre de los do, en la parte de arriba para que la mano no los tape
        for midi in l.keys where midi % 12 == 0 {
            // Debajo, el número de octava: el do central es el 4
            let middle = midi == 60
            let label = Text(NoteNames.name(0) + "\n").font(.system(size: 8, weight: .bold, design: .rounded))
                + Text("\(midi / 12 - 1)").font(.system(size: 11, weight: .black, design: .rounded))
            context.draw(label.foregroundColor(middle ? PianoInk.felt : Color(white: 0.4)),
                         at: CGPoint(x: l.rect(midi).midX - l.white * 0.12, y: l.rain + 16))
        }
        // Lo que hay que tocar ahora
        for note in targets where showsOther || filter.allows(note.hand) {
            let rect = l.rect(note.midi).insetBy(dx: 1.5, dy: 1.5)
            context.stroke(Path(roundedRect: rect, cornerRadius: 4), with: .color(HandInk.of(note.hand).edge), lineWidth: 3)
        }
    }

    private func drawHand(_ track: HandTrack, _ l: StageLayout, in parent: GraphicsContext) {
        let direction: CGFloat = track.hand == .right ? 1 : -1
        let frame = track.frame(at: beat)
        let drawing = HandDrawing(hand: track.hand, frame: adjust?(frame) ?? frame, unit: l.white) { p in
            CGPoint(x: l.x(Double(direction * p.x)), y: l.rain + l.keyHeight + p.y * l.white)
        }
        drawing.draw(in: parent, ink: HandInk.of(track.hand))
    }
}

/// Medidas del teclado: qué trozo se ve y dónde cae cada tecla
struct StageLayout {
    let size: CGSize
    let rain: CGFloat           // alto de la zona de notas que caen
    let keyHeight: CGFloat
    let white: CGFloat          // ancho de una tecla blanca
    let origin: Double          // primera tecla visible, en teclas blancas
    let look: Double            // cuántos tiempos se ven venir

    init(tracks: [HandTrack], beat: Double, size: CGSize, falling: Bool, wide: Bool = false) {
        self.size = size
        var low = (tracks.map(\.minX).min() ?? 28).rounded(.down) - 1
        var high = (tracks.map(\.maxX).max() ?? 36).rounded(.up) + 1
        let least = wide ? 28.0 : 14.0
        while high - low < least {
            high += 1
            if high - low < least { low -= 1 }
        }
        let visible = min(high - low, wide ? 52 : tracks.count == 1 ? 16 : 24)
        white = max(1, size.width) / CGFloat(visible)
        // Teclas y mano a la misma escala: lo que sobra es para las notas que caen
        keyHeight = min(4.7 * white, size.height * (wide && !falling ? 0.5 : 0.4))
        rain = falling ? min(size.height * 0.42, max(size.height * 0.2, size.height - keyHeight - 5.6 * white)) : 0
        if high - low > visible {
            // El teclado se desliza con la mano, sin perderla de vista
            var sum = 0.0, count = 0.0, minX = Double.infinity, maxX = -Double.infinity
            for track in tracks {
                for offset in -3...3 {
                    sum += track.center(at: beat + Double(offset) * 0.5)
                    count += 1
                }
                let now = track.across(track.frame(at: beat))
                minX = min(minX, now.min() ?? 0)
                maxX = max(maxX, now.max() ?? 0)
            }
            var start = max(low, min(high - visible, sum / max(1, count) - visible / 2))
            start = min(start, minX - 1)
            start = max(start, maxX + 1 - visible)
            origin = start
        } else {
            origin = low
        }
        let gap = tracks.map(\.typicalGap).min() ?? 1
        look = max(1, min(3, gap * Double(rain) / 19))
    }

    func x(_ unit: Double) -> CGFloat { CGFloat(unit - origin) * white }

    /// Teclas que se ven
    var keys: [Int] {
        let last = origin + Double(size.width / white)
        return (0...127).filter {
            let u = HandTrack.unit($0)
            return u > origin - 0.6 && u < last + 0.6
        }
    }

    func rect(_ midi: Int) -> CGRect {
        let center = x(HandTrack.unit(midi))
        if HandClip.isBlack(midi) {
            return CGRect(x: center - white * 0.3, y: rain, width: white * 0.6, height: max(keyHeight * 0.45, keyHeight - HandPose.blackFront * white))
        }
        return CGRect(x: center - white / 2 + 0.5, y: rain, width: max(1, white - 1), height: keyHeight)
    }

    func key(at point: CGPoint) -> Int? {
        guard point.y >= rain else { return nil }
        let visible = keys
        // Debajo del teclado (sobre la mano) también cuenta, como tecla blanca
        let spot = CGPoint(x: point.x, y: min(point.y, rain + keyHeight - 1))
        return visible.first { HandClip.isBlack($0) && rect($0).contains(spot) }
            ?? visible.first { !HandClip.isBlack($0) && rect($0).insetBy(dx: -0.5, dy: 0).contains(spot) }
    }
}
