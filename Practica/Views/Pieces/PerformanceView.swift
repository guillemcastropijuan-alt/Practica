import SwiftUI

/// La pieza entera: la partitura se ilumina arriba y las manos la tocan abajo, a la vez
struct PerformanceView: View {
    let title: String
    let scoreID: String
    /// Prepara las notas (con sus dedos) fuera del hilo principal
    let clip: @Sendable () -> HandClip?
    @State private var player: HandGuidePlayer?
    @State private var score: ScoreFollow?
    @State private var failed = false
    @State private var dragging = false
    @State private var wasPlaying = false

    init(item: LibraryPiece) {
        title = item.title
        scoreID = item.id
        let id = item.id
        let bpm = Double(item.targetBPM)
        clip = {
            guard let url = ScorePlayer.midiURL(for: id), let midi = MIDINotes.piece(id, url: url) else { return nil }
            return midi.clip(fromBar: 0, toBar: midi.bars, bpm: bpm)
        }
    }

    init(song: Song) {
        title = song.title
        scoreID = song.scoreID
        let ready = song.clip
        clip = { ready }
    }

    var body: some View {
        Group {
            if let player, let score {
                content(player, score)
            } else if failed {
                Text("No se ha podido preparar esta pieza.").foregroundStyle(.secondary)
            } else {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Preparando las manos…").font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .themedBackground()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .task { await load() }
        .onDisappear {
            player?.pause()
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    private func content(_ player: HandGuidePlayer, _ score: ScoreFollow) -> some View {
        let stages = stages(player)
        return VStack(spacing: 8) {
            ScoreLinesView(score: score, beat: player.beat, range: 0...max(0.1, player.clip.length), filter: player.filter) { player.jump(to: $0) }
                .frame(maxHeight: .infinity)
            ForEach(stages) { stage in
                HandStage(clip: player.clip, beat: player.beat, filter: stage, height: stages.count > 1 ? 172 : 250,
                          showFalling: false, tracks: player.tracks)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            controls(player)
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, 6)
        .onChange(of: player.playing) { _, playing in UIApplication.shared.isIdleTimerDisabled = playing }
    }

    /// Las dos manos en un teclado si caben; si no, uno para cada una
    private func stages(_ player: HandGuidePlayer) -> [HandFilter] {
        guard player.filter == .both else { return [player.filter] }
        guard let r = player.tracks[.right], let l = player.tracks[.left] else { return [.both] }
        return max(r.maxX, l.maxX) - min(r.minX, l.minX) > 21 ? [.right, .left] : [.both]
    }

    private func controls(_ player: HandGuidePlayer) -> some View {
        @Bindable var player = player
        let position = Binding<Double>(
            get: { max(0, min(player.beat, player.clip.length)) },
            set: { player.jump(to: $0) }
        )
        return VStack(spacing: 2) {
            Slider(value: position, in: 0...max(0.1, player.clip.length)) { editing in
                if editing {
                    wasPlaying = player.playing
                    player.pause()
                } else if wasPlaying {
                    player.play()
                }
            }
            .tint(Theme.purple)
            .accessibilityLabel("Posición")
            HStack(spacing: 14) {
                Button {
                    player.jump(to: 0)
                } label: {
                    Image(systemName: "backward.end.fill").frame(width: 40, height: 40)
                }
                .accessibilityLabel("Volver al principio")
                Button { player.toggle() } label: {
                    Image(systemName: player.playing ? "pause.fill" : "play.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(Theme.purple, in: Circle())
                }
                .accessibilityLabel(player.playing ? "Pausa" : "Tocar")
                if let bar = player.clip.barText(at: player.beat) {
                    Text(bar).font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Menu {
                    Picker("Manos", selection: $player.filter) {
                        ForEach(HandFilter.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Toggle("Que suene la otra mano", isOn: $player.accompany)
                } label: {
                    Image(systemName: "hands.sparkles.fill").frame(width: 40, height: 40)
                }
                .accessibilityLabel("Manos")
                Menu {
                    Picker("Velocidad", selection: $player.speed) {
                        Text("Muy lento").tag(0.4)
                        Text("Lento").tag(0.6)
                        Text("Casi a tempo").tag(0.8)
                        Text("A tempo").tag(1.0)
                    }
                    Toggle("Repetir", isOn: $player.loop)
                } label: {
                    Text("\(Int((player.speed * 100).rounded())) %")
                        .font(.footnote.weight(.bold))
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                        .background(Theme.purpleSoft, in: Capsule())
                }
                .accessibilityLabel("Velocidad")
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.purple)
        }
    }

    private func load() async {
        guard player == nil else { return }
        let id = scoreID
        let make = clip
        let began = Date()
        let ready = await Task.detached { () -> (ScoreFollow, HandClip, [Hand: HandTrack])? in
            guard let score = ScoreFollow.load(id), let clip = make() else { return nil }
            var tracks: [Hand: HandTrack] = [:]
            for hand in clip.hands { tracks[hand] = HandTrack(clip: clip, hand: hand) }
            return (score, clip, tracks)
        }.value
        guard let ready else {
            failed = true
            return
        }
        let new = HandGuidePlayer(clip: ready.1, tracks: ready.2)
        new.speed = 0.8
        #if DEBUG
        NSLog("PRACTICA preparada %@ en %.2f s", id, Date().timeIntervalSince(began))
        if DemoData.requestedScreen != nil { new.beat = min(ready.1.length * 0.5, 13.1) }
        #endif
        score = ready.0
        player = new
    }
}
