import Foundation

/// Algo que se puede tocar con la app: una canción sencilla o una obra de la biblioteca
struct Playable: Identifiable {
    let id: String
    let title: String
    let author: String
    let song: Song?
    let item: LibraryPiece?
    /// Partitura añadida por él y leída por la app
    var own: OwnScore? = nil

    init(_ song: Song) {
        id = song.scoreID
        title = song.title
        author = song.origin.components(separatedBy: " (").first ?? song.origin
        self.song = song
        item = nil
    }

    init(_ item: LibraryPiece) {
        id = item.id
        title = item.shortTitle
        author = item.shortComposer
        song = nil
        self.item = item
    }

    init(_ piece: Piece, _ own: OwnScore) {
        id = own.id
        title = piece.title
        author = piece.composer.isEmpty ? L("Añadida por ti") : piece.composer
        song = nil
        item = nil
        self.own = own
    }

    /// Busca una canción por su identificador
    @MainActor
    static func find(_ id: String, in store: Store) -> Playable? {
        if let song = Songs.all.first(where: { $0.scoreID == id }) { return Playable(song) }
        if let item = LibraryCatalog.piece(id) { return Playable(item) }
        guard id.hasPrefix("propia-"), let uuid = UUID(uuidString: String(id.dropFirst(7))),
              let piece = store.piece(uuid), let own = OwnScore.load(uuid) else { return nil }
        return Playable(piece, own)
    }

    init?(_ step: JourneyStep) {
        switch step {
        case .song(let s): self.init(s)
        case .piece(let p): self.init(p)
        default: return nil
        }
    }

    /// Al empezar, mejor una mano: la app toca la otra
    var startsWithOneHand: Bool { song != nil || own != nil || item?.level == .beginner }

    /// Velocidad para aprenderla por trozos
    var slowBPM: Double {
        if let item { return Double(item.startBPM) }
        return (song?.clip.bpm ?? own?.reading.bpm ?? 90) * 0.65
    }

    /// La partitura completa
    var pdfURL: URL? { own.map(\.pdf) ?? LibraryFiles.url(id + ".pdf") }
    var hasSheet: Bool { own?.reading.lines.isEmpty != true }
}

/// Todo lo que hace falta para tocar una canción, preparado fuera del hilo principal
struct PlayableData {
    struct Chunk {
        let start: Double
        let end: Double
        let label: String
    }

    /// Sin partitura (un MIDI o un MusicXML suelto) se ven caer las notas
    let score: ScoreFollow?
    let clip: HandClip
    let tracks: [Hand: HandTrack]
    let chunks: [Chunk]
    var meter = Meter()

    /// Prepara una canción, con los dedos que haya cambiado
    static func load(_ song: Playable, fingers: [String: Int]) -> PlayableData? {
        let ready = song.own.map { load($0) } ?? load(song.id, song: song.song?.clip, bpm: Double(song.item?.targetBPM ?? 90))
        return fingers.isEmpty ? ready : ready?.refingered(fingers)
    }

    func refingered(_ map: [String: Int]) -> PlayableData {
        let new = clip.refingered(map)
        var tracks: [Hand: HandTrack] = [:]
        for hand in new.hands { tracks[hand] = HandTrack(clip: new, hand: hand) }
        return PlayableData(score: score, clip: new, tracks: tracks, chunks: chunks, meter: meter)
    }

    /// Trozo para aprender, al tempo lento
    func part(_ index: Int, bpm: Double) -> HandClip {
        let chunk = chunks[index]
        let cut = clip.slice(from: chunk.start, to: chunk.end, title: chunk.label)
        var slow = HandClip(title: cut.title, bpm: bpm, notes: cut.notes, tips: [])
        slow.score = cut.score
        slow.pedal = cut.pedal
        return slow
    }

    func chunk(at beat: Double) -> Int {
        chunks.lastIndex { $0.start <= beat + 0.001 } ?? 0
    }

    static func load(_ own: OwnScore) -> PlayableData? {
        let r = own.reading
        guard !r.notes.isEmpty else { return nil }
        let notes = MIDINotes.fingered(r.notes.map {
            HandNote(beat: $0.beat, duration: $0.duration, midi: $0.midi, finger: 1, hand: $0.left ? .left : .right)
        }.sorted { ($0.beat, $0.midi) < ($1.beat, $1.midi) })
        var clip = HandClip(title: L("Mi partitura"), bpm: r.bpm, notes: notes, tips: [])
        let score = ScoreFollow(reading: r, id: own.id + "-\(r.revision)", pdf: own.pdf)
        if score != nil { clip.score = ClipScore(id: own.id, start: 0) }
        // La partitura no dice nada del pedal que sepamos leer: se propone uno por acorde
        let step = r.unit == 8 && r.beats % 3 == 0 ? 1.5 : 1
        clip.pedal = PedalGuess.spans(notes, bars: r.bars.map { ($0.beat, $0.length) }, beat: step)
        let full = Double(max(1, r.beats)) * 4 / Double(max(1, r.unit))
        let first = r.bars.first?.length ?? full
        let end = clip.length
        let starts = r.bars.map(\.beat).filter { $0 < end - 0.01 }
        let count = max(1, starts.count)
        var chunks: [Chunk] = []
        for i in stride(from: 0, to: count, by: 4) {
            let from: Double = i < starts.count ? starts[i] : 0
            let to: Double = i + 4 < starts.count ? starts[i + 4] : end
            let last: Int = min(count, i + 4)
            chunks.append(Chunk(start: from, end: to, label: L("Compases {0}-{1}", i + 1, last)))
        }
        var tracks: [Hand: HandTrack] = [:]
        for hand in clip.hands { tracks[hand] = HandTrack(clip: clip, hand: hand) }
        return PlayableData(score: score, clip: clip, tracks: tracks, chunks: chunks,
                            meter: Meter(bar: full, pickup: first < full - 0.05 ? first : 0, beat: min(step, full)))
    }

    static func load(_ id: String, song: HandClip?, bpm: Double) -> PlayableData? {
        guard let score = ScoreFollow.load(id) else { return nil }
        _ = score.pdfURL
        var clip: HandClip
        var bar = 4.0
        var pickup = 0.0
        var compound = false
        if let song {
            clip = song
            clip.score = ClipScore(id: id, start: 0)
            if id.hasSuffix("cumple") { bar = 3; pickup = 1 }
            if id.hasSuffix("nochedepaz") { bar = 3 }
            clip.bars = ClipBars(first: 1, beats: bar, pickup: pickup)
        } else {
            guard let url = ScorePlayer.midiURL(for: id), let midi = MIDINotes.piece(id, url: url) else { return nil }
            clip = midi.clip(fromBar: 0, toBar: midi.bars, bpm: bpm)
            bar = midi.beatsPerBar
            pickup = midi.pickup
            compound = midi.compound
        }
        // Trozos de cuatro compases, igual que se guardan los ya aprendidos
        let bars = max(1, Int(((clip.length - pickup) / bar - 0.01).rounded(.up)))
        var chunks: [Chunk] = []
        for first in stride(from: 0, to: bars, by: 4) {
            let last: Int = min(bars, first + 4)
            let from: Double = first == 0 ? 0 : pickup + Double(first) * bar
            let to: Double = pickup + Double(last) * bar
            chunks.append(Chunk(start: from, end: to, label: L("Compases {0}-{1}", first + 1, last)))
        }
        var tracks: [Hand: HandTrack] = [:]
        for hand in clip.hands { tracks[hand] = HandTrack(clip: clip, hand: hand) }
        return PlayableData(score: score, clip: clip, tracks: tracks, chunks: chunks,
                            meter: Meter(bar: bar, pickup: pickup, beat: compound || bar == 1.5 ? 1.5 : 1))
    }
}
