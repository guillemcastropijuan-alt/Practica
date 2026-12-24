import Foundation

/// Algo que se puede tocar con la app: una canción sencilla o una obra de la biblioteca
struct Playable: Identifiable {
    let id: String
    let title: String
    let author: String
    let song: Song?
    let item: LibraryPiece?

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

    init?(_ step: JourneyStep) {
        switch step {
        case .song(let s): self.init(s)
        case .piece(let p): self.init(p)
        default: return nil
        }
    }

    /// Al empezar, mejor una mano: la app toca la otra
    var startsWithOneHand: Bool { song != nil || item?.level == .beginner }
}

/// Todo lo que hace falta para tocar una canción, preparado fuera del hilo principal
struct PlayableData {
    struct Chunk {
        let start: Double
        let end: Double
        let label: String
    }

    let score: ScoreFollow
    let clip: HandClip
    let tracks: [Hand: HandTrack]
    let chunks: [Chunk]

    /// Trozo para aprender, al tempo lento
    func part(_ index: Int, bpm: Double) -> HandClip {
        let chunk = chunks[index]
        let cut = clip.slice(from: chunk.start, to: chunk.end, title: chunk.label)
        var slow = HandClip(title: cut.title, bpm: bpm, notes: cut.notes, tips: [])
        slow.score = cut.score
        return slow
    }

    func chunk(at beat: Double) -> Int {
        chunks.lastIndex { $0.start <= beat + 0.001 } ?? 0
    }

    static func load(_ id: String, song: HandClip?, bpm: Double) -> PlayableData? {
        guard let score = ScoreFollow.load(id) else { return nil }
        var clip: HandClip
        var bar = 4.0
        var pickup = 0.0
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
        }
        // Trozos de cuatro compases, igual que se guardan los ya aprendidos
        let bars = max(1, Int(((clip.length - pickup) / bar - 0.01).rounded(.up)))
        let chunks = stride(from: 0, to: bars, by: 4).map { first in
            Chunk(start: first == 0 ? 0 : pickup + Double(first) * bar,
                  end: pickup + Double(min(bars, first + 4)) * bar,
                  label: "Compases \(first + 1)-\(min(bars, first + 4))")
        }
        var tracks: [Hand: HandTrack] = [:]
        for hand in clip.hands { tracks[hand] = HandTrack(clip: clip, hand: hand) }
        return PlayableData(score: score, clip: clip, tracks: tracks, chunks: chunks)
    }
}
