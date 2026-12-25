import SwiftUI

enum SongMode: String, CaseIterable, Identifiable {
    case watch = "Mira", learn = "Aprende", play = "Toca"
    var id: String { rawValue }
}

/// Resultado de tocar una canción entera
struct SongResult: Identifiable {
    let id = UUID()
    let total: Int
    /// Momento → tecla equivocada
    let errors: [Double: Int]
    let filter: HandFilter

    var good: Int { max(0, total - errors.count) }
    var ratio: Double { total == 0 ? 0 : Double(good) / Double(total) }
    var stars: Int { errors.isEmpty ? 3 : ratio >= 0.85 ? 2 : ratio >= 0.6 ? 1 : 0 }
}

/// Una canción: la miras, la aprendes por trozos y la tocas
struct SongScreen: View {
    let song: Playable
    /// Desde el camino: seguir con lo siguiente al terminar
    var onNext: ((JourneyStep) -> Void)? = nil
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("escucharPiano") private var prefersPiano = false
    @AppStorage("conPedal") private var withPedal = true
    /// 0 = la app espera en cada nota, 1 = con banda, 2 = con orquesta
    @AppStorage("tocarCon") private var company = 0
    @Environment(\.verticalSizeClass) private var vertical
    @State private var bandDone = false
    @State private var turnID = UUID().uuidString
    @State private var mode: SongMode
    @State private var data: PlayableData?
    @State private var player: HandGuidePlayer?
    @State private var failed = false
    @State private var hands: HandFilter
    @State private var learning: LearnTarget?
    @State private var result: SongResult?
    @State private var listening = false
    @State private var sheet: Extra?
    @State private var began = Date()

    private struct LearnTarget: Identifiable {
        let id = UUID()
        let chunk: Int
    }

    private enum Extra: String, Identifiable {
        case tutor, about, score, recorder, review, fingers
        var id: String { rawValue }
    }

    init(song: Playable, mode: SongMode = .watch, onNext: ((JourneyStep) -> Void)? = nil) {
        self.song = song
        self.onNext = onNext
        _mode = State(initialValue: mode)
        _hands = State(initialValue: .both)
    }

    var body: some View {
        VStack(spacing: 0) {
            if wide, let player, let data {
                wideContent(player, data)
            } else {
                header
                modeKeys
            }
            if let player, let data {
                if !wide { content(player, data) }
            } else {
                Spacer()
                if failed {
                    Text(L("No se ha podido preparar esta canción.")).strong(.headline).foregroundStyle(Theme.onEbony)
                } else {
                    ProgressView().tint(.white)
                    Text(L("Preparando las manos…")).strong(.headline).foregroundStyle(Theme.onEbony).padding(.top, 10)
                }
                Spacer()
            }
        }
        .foregroundStyle(.white)
        .background(Theme.ebony.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar, .tabBar)
        .task { await load() }
        .onAppear { Turn.allow(turnID) }
        .onKeyboardPlugged { if !listening { startListening() } }
        .onDisappear {
            Turn.end(turnID)
            player?.pause()
            stopListening()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .fullScreenCover(item: $learning) { target in
            if let data {
                LearnView(song: song, data: data, chunk: target.chunk) { finished in
                    learning = nil
                    if finished { choose(.play) }
                }
                .fontDesign(.rounded)
            }
        }
        .fullScreenCover(item: $result) { result in
            if let data {
                SongResultView(song: song, data: data, result: result, hasNext: onNext != nil,
                               onReview: { chunk in
                                   self.result = nil
                                   after(0.6) { learning = LearnTarget(chunk: chunk) }
                               },
                               onAgain: {
                                   self.result = nil
                                   after(0.6) { startPlaying() }
                               },
                               onClose: {
                                   self.result = nil
                                   choose(.watch)
                               },
                               onNext: { step in
                                   self.result = nil
                                   after(0.6) { onNext?(step) }
                               })
                .fontDesign(.rounded)
            }
        }
        .sheet(item: $sheet) { extra in
            switch extra {
            case .tutor: TutorView(context: L("Está tocando «{0}» de {1}.", song.title, song.author))
            case .about: SongInfoView(song: song).fontDesign(.rounded)
            case .score: BundledScoreViewer(url: song.pdfURL, title: song.title)
            case .review:
                if let own = song.own { ReadingReviewView(own: own, title: song.title) { sheet = nil }.fontDesign(.rounded) }
            case .recorder: RecorderSheet(pieceID: nil)
            case .fingers:
                if let data { FingerEditorView(title: song.title, data: data, custom: store.fingers(song.id)) { saveFingers($0, $1) }.fontDesign(.rounded) }
            }
        }
    }

    private var wide: Bool { vertical == .compact }

    private func after(_ seconds: Double, _ action: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { MainActor.assumeIsolated { action() } }
    }

    // MARK: Partes de la pantalla

    private var header: some View {
        HStack(spacing: 4) {
            RoundIconButton(symbol: "chevron.left", label: L("Volver"), onDark: true) {
                store.logPractice(song.title, since: began)
                dismiss()
            }
            Text(song.title)
                .heavy(.title3)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            menu
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    private var menu: some View {
            Menu {
                if song.own == nil { Button { sheet = .about } label: { Label(L("Trucos y datos"), systemImage: "lightbulb") } }
                if song.hasSheet { Button { sheet = .score } label: { Label(L("Partitura completa"), systemImage: "doc.richtext") } }
                if song.own != nil { Button { sheet = .review } label: { Label(L("Corregir notas y tempo"), systemImage: "pencil") } }
                if data?.score != nil { Button { sheet = .fingers } label: { Label(L("Cambiar los dedos"), systemImage: "hand.raised.fingers.spread") } }
                Button { Turn.to(landscape: !wide) } label: {
                    Label(wide ? L("Poner en vertical") : L("Poner en horizontal"), systemImage: "rotate.right")
                }
                if data?.clip.pedal.isEmpty == false {
                    Toggle(isOn: $withPedal) { Label(song.own == nil ? L("Con pedal") : L("Con pedal (sugerido)"), systemImage: "shoe.fill") }
                }
                Button { sheet = .recorder } label: { Label(L("Grabarme"), systemImage: "mic") }
                Button { sheet = .tutor } label: { Label(L("Preguntar al profe"), systemImage: "questionmark.bubble") }
            } label: {
                RoundIcon(symbol: "ellipsis", filled: true, onDark: true)
            }
            .accessibilityLabel(L("Más cosas de esta canción"))
    }

    private var modeKeys: some View {
        HStack(spacing: 8) {
            ForEach(SongMode.allCases) { m in
                Button(L(m.rawValue)) { choose(m) }
                    .buttonStyle(KeyButtonStyle(tone: mode == m ? .yellow : .ivory, height: wide ? 38 : 48, radius: 14, font: .headline, flatTop: true))
                    .accessibilityAddTraits(mode == m ? .isSelected : [])
            }
        }
        .padding(.horizontal, wide ? 0 : 14)
        .padding(.bottom, wide ? 0 : 12)
    }

    /// iPhone en horizontal: la partitura y los mandos arriba, y un solo teclado con las dos manos
    private func wideContent(_ player: HandGuidePlayer, _ data: PlayableData) -> some View {
        GeometryReader { geo in
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    RoundIconButton(symbol: "chevron.left", label: L("Volver"), onDark: true) {
                        store.logPractice(song.title, since: began)
                        dismiss()
                    }
                    Text(song.title).heavy(.headline).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                    modeKeys.frame(width: 300)
                    menu
                }
                .frame(height: 46)
                .padding(.horizontal, 58)
                HStack(spacing: 14) {
                    VStack(spacing: 6) {
                        if let score = data.score {
                            ScoreLinesView(score: score, beat: player.beat, range: 0...max(0.1, player.clip.length), filter: player.filter) { beat in
                                if mode == .watch { player.jump(to: beat) }
                            }
                        }
                        if withPedal, !player.clip.pedal.isEmpty {
                            PedalStrip(spans: player.clip.pedal, beat: player.beat, down: player.clip.pedalDown(at: player.beat), ahead: 10, height: 26)
                        }
                    }
                    bottom(player, data).frame(width: 290)
                }
                .padding(.horizontal, 58)
                HandStage(clip: player.clip, beat: player.beat, filter: player.filter, height: geo.size.height * (data.score == nil ? 0.62 : 0.51),
                          showFalling: data.score == nil, tracks: player.tracks,
                          targets: player.targets, wrongKey: player.wrongKey, wide: true) { midi in
                    player.input(midi, fromScreen: true)
                }
            }
            .padding(.top, 6)
        }
        .ignoresSafeArea(edges: [.horizontal, .bottom])
        .onChange(of: withPedal) { _, on in player.usesPedal = on }
        .onChange(of: player.playing) { _, playing in
            UIApplication.shared.isIdleTimerDisabled = playing || player.waitMode
        }
    }

    private func content(_ player: HandGuidePlayer, _ data: PlayableData) -> some View {
        let stages = stages(player)
        return VStack(spacing: 8) {
            if let score = data.score {
                ScoreLinesView(score: score, beat: player.beat, range: 0...max(0.1, player.clip.length), filter: player.filter) { beat in
                    if mode == .watch { player.jump(to: beat) }
                }
                .frame(maxHeight: .infinity)
            } else {
                Spacer(minLength: 0)
            }
            KeyProgress(value: max(0, player.beat) / max(0.1, player.clip.length), color: Theme.gold, track: Theme.ebonyKey, height: 6)
            ForEach(stages) { stage in
                HandStage(clip: player.clip, beat: player.beat, filter: stage, height: (stages.count > 1 ? 158 : 235) + (data.score == nil ? 90 : 0),
                          showFalling: data.score == nil, tracks: player.tracks,
                          targets: player.targets, wrongKey: player.wrongKey, showsOther: stages.count > 1) { midi in
                    player.input(midi, fromScreen: true)
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            if withPedal, !player.clip.pedal.isEmpty {
                PedalStrip(spans: player.clip.pedal, beat: player.beat, down: player.clip.pedalDown(at: player.beat))
            }
            bottom(player, data)
        }
        .onChange(of: withPedal) { _, on in player.usesPedal = on }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
        .onChange(of: player.playing) { _, playing in
            UIApplication.shared.isIdleTimerDisabled = playing || player.waitMode
        }
    }

    /// Las dos manos en un teclado si caben; si no, uno para cada una
    private func stages(_ player: HandGuidePlayer) -> [HandFilter] {
        guard player.filter == .both else { return [player.filter] }
        guard let r = player.tracks[.right], let l = player.tracks[.left] else { return [.both] }
        return max(r.maxX, l.maxX) - min(r.minX, l.minX) > 21 ? [.left, .right] : [.both]
    }

    private func bottom(_ player: HandGuidePlayer, _ data: PlayableData) -> some View {
        VStack(spacing: wide ? 6 : 10) {
            if mode == .play, !player.waitMode, !player.withBand {
                HStack(spacing: 8) {
                    ForEach(Array([L("Te espero"), L("Banda"), L("Orquesta")].enumerated()), id: \.offset) { i, name in
                        Button {
                            company = i
                            bandDone = false
                        } label: { Text(name).lineLimit(1) }
                        .buttonStyle(KeyButtonStyle(tone: company == i ? .yellow : .dark, height: wide ? 34 : 40, radius: 12, edge: 4, font: wide ? .footnote : .callout))
                        .accessibilityAddTraits(company == i ? .isSelected : [])
                    }
                }
            }
            Text(phrase(player, data))
                .strong(wide ? .subheadline : .headline)
                .multilineTextAlignment(.center)
                .lineLimit(wide ? 1 : 2)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
            HStack(spacing: wide ? 7 : 10) {
                if player.waitMode {
                    Button { listening ? turnOffPiano() : startListening() } label: {
                        Image(systemName: PianoEar.symbol(listening))
                    }
                    .buttonStyle(KeyButtonStyle(tone: listening ? .green : .dark, height: tall, font: .headline))
                    .frame(width: side)
                    .accessibilityLabel(listening ? L("Dejar de escuchar mi piano") : L("Tocar en mi piano"))
                } else {
                    Button { changeSpeed(player) } label: { Text(speedName(player)).lineLimit(1) }
                        .buttonStyle(KeyButtonStyle(tone: .dark, height: tall, font: wide ? .footnote : .callout))
                        .frame(width: side)
                        .accessibilityLabel(L("Velocidad: {0}", speedName(player)))
                }
                Button { press(player, data) } label: { Text(action(player)).lineLimit(1) }
                    .buttonStyle(KeyButtonStyle(tone: .red, height: tall, font: wide ? .callout : .title3))
                Button { changeHands(player) } label: { Text(handsName).lineLimit(1) }
                    .buttonStyle(KeyButtonStyle(tone: .dark, height: tall, font: wide ? .footnote : .callout))
                    .frame(width: side)
                    .accessibilityLabel(L("Manos: {0}", handsName))
                    .disabled(player.clip.hands.count < 2)
            }
        }
    }

    private var tall: CGFloat { wide ? 42 : 56 }
    private var side: CGFloat { wide ? 82 : 94 }

    // MARK: Textos

    private func phrase(_ player: HandGuidePlayer, _ data: PlayableData) -> String {
        switch mode {
        case .watch: return L("Mira y escucha cómo se toca")
        case .learn:
            let done = data.chunks.indices.filter { store.isFragmentDone(song.id, $0) }.count
            return done == data.chunks.count ? L("Ya te la sabes entera. Repasa cuando quieras")
                : L("Trozo {0} de {1}. Te espero en cada nota", nextChunk(data) + 1, data.chunks.count)
        case .play:
            if player.withBand {
                if player.countLeft > 0 { return "\(player.countLeft)…" }
                return hands == .both ? L("¡Dale! La banda no espera") : L("¡Dale! La otra mano la toco yo")
            }
            if !player.waitMode, company > 0 {
                if bandDone { return L("¡Bien! ¿Otra vez, un poco más rápido?") }
                return company == 1 ? L("Tócala en tu piano con bajo, batería y cuerdas") : L("Tócala en tu piano con bajo y cuerdas")
            }
            guard player.waitMode else { return L("Tócala entera y te digo qué tal") }
            let names = player.targets.sorted { $0.midi < $1.midi }.map { NoteNames.name($0.midi) }
            return L("Nota {0} de {1}: {2}", min(player.waitIndex + 1, player.groupBeats.count), player.groupBeats.count, names.joined(separator: ", "))
        }
    }

    private func action(_ player: HandGuidePlayer) -> String {
        switch mode {
        case .watch: return player.playing ? L("Parar") : L("Escuchar")
        case .learn: return L("Empezar")
        case .play: return player.waitMode || player.withBand ? L("Parar") : L("Tocar")
        }
    }

    private func speedName(_ player: HandGuidePlayer) -> String {
        player.speed < 0.6 ? L("Lento") : player.speed < 0.9 ? L("Medio") : L("Normal")
    }

    private var handsName: String {
        switch hands {
        case .both: return L("2 manos")
        case .right: return L("Derecha")
        case .left: return L("Izquierda")
        }
    }

    // MARK: Acciones

    private func choose(_ new: SongMode) {
        guard let player else {
            mode = new
            return
        }
        player.pause()
        if player.waitMode { player.setWaitMode(false) }
        if player.beat < 0 { player.restart() }
        stopListening()
        bandDone = false
        mode = new
        // Para tocarla la primera vez, una mano: la app pone la otra
        if new == .play, song.startsWithOneHand, !store.isPlayed(song.id), player.clip.hands.count > 1 {
            setHands(.right, player)
        } else if new == .watch {
            setHands(.both, player)
        }
    }

    private func press(_ player: HandGuidePlayer, _ data: PlayableData) {
        switch mode {
        case .watch: player.toggle()
        case .learn:
            player.pause()
            learning = LearnTarget(chunk: nextChunk(data))
        case .play:
            if player.waitMode {
                player.setWaitMode(false)
                stopListening()
            } else if player.withBand {
                player.pause()
                player.restart()
            } else if company > 0 {
                startBand(player, data)
            } else {
                startPlaying()
            }
        }
    }

    /// La banda cuenta un compás y arranca; la mano (o las dos) la pone él en su piano
    private func startBand(_ player: HandGuidePlayer, _ data: PlayableData) {
        stopListening()
        bandDone = false
        player.band = Band(clip: player.clip, meter: data.meter, drums: company == 1)
        player.onBandFinished = { [weak player] in
            player?.restart()
            bandDone = true
            store.touch(song.id)
        }
        UIApplication.shared.isIdleTimerDisabled = true
        player.playWithBand()
    }

    private func saveFingers(_ map: [String: Int], _ new: PlayableData) {
        store.setFingers(song.id, map)
        player?.pause()
        guard !map.isEmpty else {
            // Sin cambios suyos: se vuelve a cargar con los de la app
            player = nil
            data = nil
            Task { await load() }
            return
        }
        use(new)
    }

    private func startPlaying() {
        guard let player else { return }
        mode = .play
        player.onWaitFinished = { [weak player] _, total in
            guard let player else { return }
            let errors = player.errors
            stopListening()
            after(0.7) { finish(SongResult(total: total, errors: errors, filter: player.filter)) }
        }
        player.setWaitMode(true)
        UIApplication.shared.isIdleTimerDisabled = true
        if prefersPiano || MIDIKeyboard.shared.isConnected { startListening() }
    }

    private func finish(_ new: SongResult) {
        player?.setWaitMode(false)
        if new.ratio >= 0.7 {
            store.markPlayed(song.id)
            store.setStars(max(1, new.stars), for: song.id)
        }
        if let data {
            var byChunk: [Int: Int] = [:]
            for beat in new.errors.keys { byChunk[data.chunk(at: beat), default: 0] += 1 }
            store.notePlayed(song.id, errors: byChunk, chunks: data.chunks.count, hand: new.filter.rawValue)
        }
        UINotificationFeedbackGenerator().notificationOccurred(new.ratio >= 0.7 ? .success : .warning)
        result = new
    }

    private func nextChunk(_ data: PlayableData) -> Int {
        data.chunks.indices.first { !store.isFragmentDone(song.id, $0) } ?? 0
    }

    private func changeSpeed(_ player: HandGuidePlayer) {
        player.speed = player.speed < 0.6 ? 0.8 : player.speed < 0.9 ? 1 : 0.5
    }

    private func changeHands(_ player: HandGuidePlayer) {
        setHands(hands == .both ? .right : hands == .right ? .left : .both, player)
    }

    private func setHands(_ new: HandFilter, _ player: HandGuidePlayer) {
        hands = new
        if player.filter != new { player.filter = new }
    }

    private func startListening() {
        guard let player, !listening else { return }
        listening = true
        Task {
            await PitchDetector.shared.start { midi in player.input(midi, fromScreen: false) }
            listening = PitchDetector.shared.isListening
            if !PitchDetector.shared.isExact { prefersPiano = listening }
        }
    }

    private func turnOffPiano() {
        prefersPiano = false
        stopListening()
    }

    private func stopListening() {
        guard listening else { return }
        PitchDetector.shared.stop()
        listening = false
    }

    private func load() async {
        guard player == nil else { return }
        let song = song
        let fingers = store.fingers(song.id)
        let start = Date()
        let ready = await Task.detached { PlayableData.load(song, fingers: fingers) }.value
        guard let ready else {
            failed = true
            return
        }
        use(ready)
        #if DEBUG
        NSLog("PRACTICA preparada %@ en %.2f s", song.id, Date().timeIntervalSince(start))
        if DemoData.requestedScreen != nil && mode == .watch { player?.beat = min(ready.clip.length * 0.5, 13.1) }
        if DemoData.requestedScreen == "banda", let player {
            company = 1
            choose(.play)
            setHands(.both, player)
            startBand(player, ready)
        }
        #endif
    }

    private func use(_ ready: PlayableData) {
        let new = HandGuidePlayer(clip: ready.clip, tracks: ready.tracks)
        new.speed = player?.speed ?? 0.8
        new.usesPedal = withPedal
        new.filter = hands
        data = ready
        player = new
        if mode != .watch { choose(mode) }
    }
}

/// Trucos y datos de la canción
struct SongInfoView: View {
    let song: Playable
    @Environment(\.dismiss) private var dismiss

    private var about: String { song.song?.about ?? song.item?.about ?? "" }
    private var tips: [String] { song.song?.tips ?? song.item?.tips ?? [] }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(song.item?.title ?? song.title).heavy(.title2)
                        Text(song.item?.composer ?? song.author).strong(.headline).foregroundStyle(Theme.grey)
                    }
                    Text(about).font(.body)
                    if !tips.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(L("Trucos")).heavy(.title3)
                            ForEach(tips, id: \.self) { tip in
                                Label { Text(tip) } icon: { Image(systemName: "lightbulb.fill").foregroundStyle(Theme.goldEdge) }
                            }
                        }
                        .softCard()
                    }
                    if let item = song.item, let guide = PieceGuides.guide(for: item.id) {
                        NavigationLink(L("Clase guiada, compás a compás")) { PieceGuideView(item: item, guide: guide) }
                            .buttonStyle(KeyButtonStyle(tone: .purple, font: .headline))
                    }
                    if let item = song.item {
                        Text(L("Tempo para empezar: {0}. Tempo final: {1}. Partitura: {2}.", item.startBPM, item.targetBPM, item.license))
                            .font(.footnote)
                            .foregroundStyle(Theme.grey)
                    }
                }
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .themedBackground()
            .navigationTitle(L("Trucos y datos"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(L("Cerrar")) { dismiss() } } }
        }
    }
}
