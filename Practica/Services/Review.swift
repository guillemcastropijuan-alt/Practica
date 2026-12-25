import Foundation

/// Un trozo que se le resiste y cuándo toca volver a verlo
struct WeakSpot: Codable, Hashable {
    var song: String
    var chunk: Int
    /// Mano con la que falló («Las dos», «Derecha», «Izquierda»)
    var hand: String
    /// Repasos seguidos bien hechos
    var box = 0
    /// Día (yyyy-MM-dd) en que toca
    var due: String
    var misses = 1
}

/// Algo para el repaso de hoy
struct ReviewItem: Identifiable, Hashable {
    let song: String
    /// nil = una canción que ya se sabe: el trozo se elige al abrirla
    let chunk: Int?
    let hand: String
    var id: String { "\(song)|\(chunk ?? -1)" }
}

extension Store {
    /// Días hasta el siguiente repaso, según las veces seguidas que ha salido bien
    private static let waits = [1, 3, 7, 15, 30]

    static func day(after days: Int, from date: Date = Date()) -> String {
        dayKey(Calendar.current.date(byAdding: .day, value: days, to: date) ?? date.addingTimeInterval(Double(days) * 86_400))
    }

    /// Ha fallado en estos trozos: mañana, otra vez
    func addWeakSpots(_ song: String, chunks: [Int: Int], hand: String) {
        guard !chunks.isEmpty else { return }
        mutate {
            for (chunk, count) in chunks {
                if let i = $0.settings.weakSpots.firstIndex(where: { $0.song == song && $0.chunk == chunk }) {
                    $0.settings.weakSpots[i].box = 0
                    $0.settings.weakSpots[i].misses = min(99, $0.settings.weakSpots[i].misses + count)
                    $0.settings.weakSpots[i].hand = hand
                    $0.settings.weakSpots[i].due = Self.day(after: 1)
                } else {
                    $0.settings.weakSpots.append(WeakSpot(song: song, chunk: chunk, hand: hand, due: Self.day(after: 1), misses: count))
                }
            }
            if $0.settings.weakSpots.count > 80 { $0.settings.weakSpots.removeFirst($0.settings.weakSpots.count - 80) }
        }
    }

    /// Un trozo ha salido bien o mal al repasarlo
    func reviewed(_ song: String, chunk: Int, hand: String, ok: Bool) {
        guard ok else {
            addWeakSpots(song, chunks: [chunk: 1], hand: hand)
            return
        }
        mutate {
            guard let i = $0.settings.weakSpots.firstIndex(where: { $0.song == song && $0.chunk == chunk }) else { return }
            let box = $0.settings.weakSpots[i].box + 1
            if box >= Self.waits.count {
                $0.settings.weakSpots.remove(at: i)       // un mes sin fallar: se lo sabe
            } else {
                $0.settings.weakSpots[i].box = box
                $0.settings.weakSpots[i].due = Self.day(after: Self.waits[box])
            }
        }
    }

    /// Apunta una canción tocada entera: los fallos van al repaso y lo que tocaba y ha salido bien, avanza
    func notePlayed(_ song: String, errors: [Int: Int], chunks: Int, hand: String) {
        let worst = errors.sorted { ($1.value, $0.key) < ($0.value, $1.key) }.prefix(3)
        addWeakSpots(song, chunks: Dictionary(uniqueKeysWithValues: worst.map { ($0.key, $0.value) }), hand: hand)
        let today = Self.dayKey()
        for spot in data.settings.weakSpots where spot.song == song && spot.due <= today && errors[spot.chunk] == nil && spot.hand == hand {
            reviewed(song, chunk: spot.chunk, hand: hand, ok: true)
        }
        touch(song)
    }

    func touch(_ song: String) {
        mutate { $0.settings.lastPlayed[song] = Self.dayKey() }
    }

    /// Lo de hoy: hasta tres trozos que se resisten y una canción que hace tiempo que no toca
    func reviewToday(library: Bool) -> [ReviewItem] {
        let today = Self.dayKey()
        func usable(_ id: String) -> Bool {
            if let item = LibraryCatalog.piece(id) { return item.level == .beginner || library }
            if id.hasPrefix("propia-") { return UUID(uuidString: String(id.dropFirst(7))).map { piece($0) != nil && OwnScore.exists($0) } ?? false }
            return Songs.all.contains { $0.scoreID == id }
        }
        let spots = data.settings.weakSpots.filter { $0.due <= today && usable($0.song) }
            .sorted { ($1.misses, $0.due, $0.song, $0.chunk) < ($0.misses, $1.due, $1.song, $1.chunk) }
            .prefix(3).map { ReviewItem(song: $0.song, chunk: $0.chunk, hand: $0.hand) }
        let limit = Self.day(after: -14)
        let played = data.settings.fragmentProgress.filter { $0.hasSuffix("|tocada") }.map { String($0.dropLast(7)) }
        let old = played.filter { id in (data.settings.lastPlayed[id] ?? "") <= limit && usable(id) && !spots.contains { $0.song == id } }
            .min { (data.settings.lastPlayed[$0] ?? "", $0) < (data.settings.lastPlayed[$1] ?? "", $1) }
        return Array(spots) + (old.map { [ReviewItem(song: $0, chunk: nil, hand: HandFilter.both.rawValue)] } ?? [])
    }

    var reviewDoneToday: Bool { data.settings.reviewDays.contains(Self.dayKey()) }

    func markReviewDone() {
        let key = Self.dayKey()
        mutate(immediate: true) {
            if !$0.settings.reviewDays.contains(key) { $0.settings.reviewDays.append(key) }
            if !$0.settings.lessonDays.contains(key) { $0.settings.lessonDays.append(key) }
        }
    }

    // MARK: Dedos a su gusto

    func fingers(_ song: String) -> [String: Int] { data.settings.customFingers[song] ?? [:] }

    func setFingers(_ song: String, _ map: [String: Int]) {
        mutate(immediate: true) { $0.settings.customFingers[song] = map.isEmpty ? nil : map }
    }
}
