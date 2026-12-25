import SwiftUI

extension Playable {
    @MainActor
    func isLocked(_ pro: ProStore) -> Bool {
        guard let item else { return false }
        return item.level != .beginner && !pro.canUse(.library)
    }

    var levelName: String {
        switch item?.level {
        case nil, .beginner: return L("Fácil")
        case .elementary: return L("Medio")
        case .intermediate: return L("Difícil")
        case .advanced: return L("De concierto")
        }
    }
}

/// Una canción en una lista
struct SongRow: View {
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    let song: Playable
    var showLevel = false
    /// Título entero, para distinguir obras del mismo autor
    var full = false

    var body: some View {
        let done = store.isPlayed(song.id)
        let festival = song.item?.festival ?? song.song?.festival
        SongRowBody(title: full ? song.item?.title ?? song.title : song.title,
                    subtitle: full ? (song.item?.about ?? song.author) : showLevel ? "\(song.levelName) · \(song.author)" : song.author,
                    icon: song.isLocked(pro) ? "lock.fill" : done ? "checkmark" : festival?.symbol ?? "music.note",
                    tone: done ? .green : festival != nil ? .red : .purple,
                    stars: done ? store.stars(song.id) : 0,
                    lines: full ? 3 : 1)
    }
}

struct SongRowBody: View {
    let title: String
    let subtitle: String
    let icon: String
    let tone: KeyTone
    let stars: Int
    var lines = 1

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(tone.face, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).heavy(.headline).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                Text(subtitle).strong(.subheadline).foregroundStyle(Theme.grey).lineLimit(lines).multilineTextAlignment(.leading)
            }
            Spacer(minLength: 4)
            if stars > 0 { StarRow(stars: stars, size: 13) }
            Image(systemName: "chevron.right").font(.headline.weight(.black)).foregroundStyle(Theme.lock)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .keyShape(.white, radius: 20)
        .contentShape(Rectangle())
    }
}

/// Todos los autores: primero los que más obras tienen
struct AuthorsView: View {
    @State private var authors: [LibraryCatalog.Author] = []
    let tap: (Playable) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(authors) { author in
                    NavigationLink { AuthorSongsView(author: author, tap: tap) } label: {
                        SongRowBody(title: author.title, subtitle: author.count == 1 ? L("1 pieza") : L("{0} piezas", author.count),
                                    icon: author.name == LibraryCatalog.popular ? "globe.europe.africa.fill" : "person.fill",
                                    tone: .purple, stars: 0)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(L("Autores"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .onAppear { if authors.isEmpty { authors = LibraryCatalog.authors() } }
    }
}

/// Las obras de un autor, de fácil a difícil
struct AuthorSongsView: View {
    let author: LibraryCatalog.Author
    let tap: (Playable) -> Void

    private struct Group: Identifiable {
        let title: String
        let songs: [Playable]
        var id: String { title }
    }

    private var groups: [Group] {
        LibraryLevel.allCases.compactMap { level in
            let songs = LibraryCatalog.pieces(by: author.name, level: level).map(Playable.init)
            return songs.isEmpty ? nil : Group(title: songs[0].levelName, songs: songs)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(groups) { group in
                    Section {
                        ForEach(group.songs) { song in
                            Button { tap(song) } label: { SongRow(song: song, full: true) }.buttonStyle(.plain)
                        }
                    } header: {
                        Text(group.title)
                            .heavy(.title3)
                            .foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 8)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
            }
            .padding(20)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(author.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}
