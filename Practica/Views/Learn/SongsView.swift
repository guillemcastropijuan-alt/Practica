import SwiftUI

/// Canciones populares para tocar con las dos manos
struct SongsView: View {
    var body: some View {
        List {
            let christmas = Songs.all.filter(\.christmas)
            Section {
                ForEach(christmas) { song in
                    NavigationLink { SongView(song: song) } label: { SongRow(song: song) }
                }
            } header: {
                Label("Navidad", systemImage: "snowflake").font(.headline).textCase(nil)
            }
            Section {
                ForEach(Songs.all.filter { !$0.christmas }) { song in
                    NavigationLink { SongView(song: song) } label: { SongRow(song: song) }
                }
            } header: {
                Label("Clásicos para empezar", systemImage: "music.note").font(.headline).textCase(nil)
            } footer: {
                Text("Melodías de dominio público con su digitación. La izquierda toca quintas sencillas (meñique y pulgar).")
            }
        }
        .navigationTitle("Canciones")
    }
}

struct SongRow: View {
    let song: Song

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: song.christmas ? "snowflake" : "music.note")
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(song.christmas ? Color.red.opacity(0.8) : Theme.purple, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(song.title).font(.headline)
                Text(song.origin).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 2) {
                ForEach(1...3, id: \.self) { i in
                    Circle().fill(i <= song.level ? Theme.purple : Theme.purple.opacity(0.15)).frame(width: 6, height: 6)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

struct SongView: View {
    let song: Song

    private var followed: HandClip {
        var clip = song.clip
        clip.score = ClipScore(id: song.scoreID, start: 0)
        return clip
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(song.origin).font(.subheadline).foregroundStyle(.secondary)
                Text(song.about)
                Label("Empieza con «Derecha» y deja que la app toque la izquierda. Luego pulsa «Tócala tú».",
                      systemImage: "hand.tap.fill")
                    .font(.subheadline)
                    .foregroundStyle(Theme.purple)
                NavigationLink { PerformanceView(song: song) } label: {
                    Label("Partitura y manos a la vez", systemImage: "music.note.list")
                }
                .buttonStyle(PillButtonStyle(color: Theme.green))
                HandGuideView(clip: followed, filter: .right)
                VStack(alignment: .leading, spacing: 10) {
                    Label("Trucos", systemImage: "lightbulb.fill").font(.headline).foregroundStyle(Theme.purpleDark)
                    ForEach(song.tips, id: \.self) { tip in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.green)
                            Text(tip).font(.subheadline)
                        }
                    }
                }
                .softCard()
            }
            .padding(16)
        }
        .themedBackground()
        .navigationTitle(song.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
