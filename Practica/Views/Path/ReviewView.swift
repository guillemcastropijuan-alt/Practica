import SwiftUI

/// El repaso de hoy: los trozos que se le resisten y una canción que hace tiempo que no toca
struct ReviewView: View {
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    @Environment(\.dismiss) private var dismiss
    @State private var items: [ReviewItem] = []
    @State private var songs: [String: Playable] = [:]
    @State private var index: Int?
    @State private var ready: (song: Playable, data: PlayableData, chunk: Int)?
    @State private var good: [Bool] = []
    @State private var began = Date()

    var body: some View {
        Group {
            if let index, index < items.count {
                if let ready {
                    LearnView(song: ready.song, data: ready.data, chunk: ready.chunk,
                              review: LearnReview(hand: HandFilter(rawValue: items[index].hand) ?? .both, position: index + 1, total: items.count) { ok in
                                  finish(items[index], ready.chunk, ok)
                              }) { _ in close() }
                        .id(index)
                } else {
                    VStack(spacing: 12) {
                        ProgressView().tint(.white)
                        Text(L("Preparando el trozo…")).strong(.headline).foregroundStyle(Theme.onEbony)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else if index != nil {
                end
            } else {
                start
            }
        }
        .foregroundStyle(.white)
        .background(Theme.ebony.ignoresSafeArea())
        .onAppear {
            guard items.isEmpty, index == nil else { return }
            for item in store.reviewToday(library: pro.canUse(.library)) {
                guard let song = songs[item.song] ?? Playable.find(item.song, in: store) else { continue }
                songs[item.song] = song
                items.append(item)
            }
        }
    }

    // MARK: Pantallas

    private var start: some View {
        VStack(spacing: 0) {
            HStack {
                RoundIconButton(symbol: "xmark", label: L("Salir"), onDark: true) { dismiss() }
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.top, 6)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(items.isEmpty ? L("Hoy no hay nada que repasar") : L("El repaso de hoy")).heavy(.largeTitle).accessibilityAddTraits(.isHeader)
                    Text(items.isEmpty ? L("Cuando falles en un trozo de una canción, lo guardo y te lo pongo aquí al día siguiente.")
                         : L("Son {0}. Te pongo lo que se te resiste, y cada vez que te salga tardo más en volver a sacarlo.", minutes))
                        .strong(.title3)
                        .foregroundStyle(Theme.onEbony)
                        .fixedSize(horizontal: false, vertical: true)
                    ForEach(items) { item in
                        HStack(spacing: 14) {
                            Image(systemName: item.chunk == nil ? "clock.arrow.circlepath" : "target")
                                .font(.system(size: 21, weight: .black))
                                .foregroundStyle(.white)
                                .frame(width: 50, height: 50)
                                .background(item.chunk == nil ? KeyTone.green.face : KeyTone.purple.face, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(songs[item.song]?.title ?? "").heavy(.headline).foregroundStyle(Theme.ink)
                                Text(item.chunk.map { L("Trozo {0}: se te resistió", $0 + 1) } ?? L("Para que no se te olvide"))
                                    .strong(.subheadline).foregroundStyle(Theme.grey)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(12)
                        .keyShape(.white, radius: 20)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
            }
            Button(items.isEmpty ? L("Vale") : L("Empezar")) {
                if items.isEmpty { dismiss() } else { go(0) }
            }
            .buttonStyle(KeyButtonStyle(tone: .red))
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
    }

    private var minutes: String {
        let n = max(2, Int((Double(items.count) * 1.3).rounded()))
        return L("unos {0} minutos", n)
    }

    private var end: some View {
        let hits = good.filter { $0 }.count
        return VStack(spacing: 20) {
            Spacer()
            BigStars(stars: hits == good.count ? 3 : hits > 0 ? 2 : 1)
            Text(L("¡Repaso hecho!")).heavy(.largeTitle)
            Text(hits == good.count ? L("Todo bien. Tardaré unos días en volver a sacártelo.")
                 : L("{0} de {1} {2}. Lo demás, mañana otra vez.", hits, good.count, hits == 1 ? L("ha salido") : L("han salido")))
                .strong(.title3)
                .foregroundStyle(Theme.onEbony)
                .multilineTextAlignment(.center)
            Spacer()
            Button(L("Listo")) { dismiss() }.buttonStyle(KeyButtonStyle(tone: .red))
        }
        .frame(maxWidth: .infinity)
        .padding(24)
    }

    // MARK: Pasos

    private func go(_ next: Int) {
        ready = nil
        index = next
        guard next < items.count, let song = songs[items[next].song] else {
            store.logPractice(L("Repaso"), since: began)
            store.markReviewDone()
            return
        }
        let item = items[next]
        let fingers = store.fingers(song.id)
        Task {
            let data = await Task.detached { PlayableData.load(song, fingers: fingers) }.value
            guard index == next else { return }
            guard let data else {
                go(next + 1)
                return
            }
            // De una canción que ya se sabe, cada vez un trozo distinto
            let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
            ready = (song, data, min(item.chunk ?? day % max(1, data.chunks.count), data.chunks.count - 1))
        }
    }

    private func finish(_ item: ReviewItem, _ chunk: Int, _ ok: Bool) {
        store.reviewed(item.song, chunk: chunk, hand: item.hand, ok: ok)
        store.touch(item.song)
        good.append(ok)
        go((index ?? 0) + 1)
    }

    private func close() {
        store.logPractice(L("Repaso"), since: began)
        dismiss()
    }
}
