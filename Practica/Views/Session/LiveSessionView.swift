import AudioToolbox
import SwiftUI

/// Pantalla de la sesión en curso
struct LiveSessionView: View {
    @Environment(Store.self) private var store
    @Environment(UIState.self) private var ui
    @Environment(RecorderService.self) private var recorder
    @Environment(MetronomeEngine.self) private var metronome
    @Environment(ProStore.self) private var pro

    @State private var draft: PracticeSession?
    @State private var wasPausedBeforeFinish = false
    @State private var showMetronome = false
    @State private var scoreToShow: Attachment?
    @State private var paywall: ProFeature?
    @State private var chimedBlock = -1
    @State private var micDenied = false
    @State private var showBreak = false
    @State private var breaksShown = 0
    @State private var breakRunStart: Date?

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            Group {
                if let session = store.activeSession {
                    content(session)
                } else {
                    ContentUnavailableView(L("No hay ninguna sesión en curso"), systemImage: "music.note")
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(store.activeSession?.routineName ?? L("Practicando"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        ui.showLiveSession = false
                    } label: {
                        Label(L("Minimizar"), systemImage: "chevron.down")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Terminar")) { finish() }
                        .bold()
                        .disabled(store.activeSession == nil)
                }
            }
            .sheet(item: $draft, onDismiss: afterFinishSheet) { session in
                SessionEditorView(mode: .finish, session: session)
            }
            .sheet(isPresented: $showMetronome) {
                NavigationStack {
                    MetronomeControls()
                        .navigationTitle(L("Metrónomo"))
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button(L("Listo")) { showMetronome = false }
                            }
                        }
                }
                .presentationDetents([.medium, .large])
            }
            .fullScreenCover(item: $scoreToShow) { att in
                ScoreViewer(attachment: att)
            }
            .sheet(item: $paywall) { feature in
                PaywallView(highlight: feature)
            }
            .alert(L("Micrófono desactivado"), isPresented: $micDenied) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(L("Para grabar, activa el micrófono en Ajustes › Privacidad y seguridad › Micrófono › Práctica."))
            }
        }
        .onReceive(ticker) { now in checkBlockEnd(now) }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .task(id: blockKey) { await scheduleBlockNotification() }
    }

    // MARK: Contenido

    @ViewBuilder
    private func content(_ session: ActiveSession) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                LiveTimerHeader(session: session)

                if let routine = store.routine(session.routineID) {
                    RoutineBlockCard(session: session, routine: routine) {
                        store.advanceRoutineBlock()
                    }
                }

                PieceSwitcher(session: session)

                if let pieceID = session.currentPieceID {
                    LastNoteCard(pieceID: pieceID)
                }

                if showBreak {
                    BreakBanner { showBreak = false }
                }

                controls(session)

                if recorder.isRecording {
                    RecordingIndicator()
                }

                SegmentsSoFar(session: session)

                let recs = store.recordings(forSession: session.id)
                if !recs.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L("Grabaciones de esta sesión")).font(.headline)
                        ForEach(recs) { rec in
                            RecordingRow(recording: rec)
                            if rec.id != recs.last?.id { Divider() }
                        }
                    }
                    .card()
                }
            }
            .padding()
        }
    }

    private func controls(_ session: ActiveSession) -> some View {
        let piece = store.piece(session.currentPieceID)
        let scores = piece?.scores ?? []
        return HStack(spacing: 0) {
            ControlButton(title: session.isPaused ? L("Seguir") : L("Pausa"),
                          systemImage: session.isPaused ? "play.fill" : "pause.fill",
                          tint: .accentColor, filled: true) {
                if session.isPaused { store.resumeSession() } else { store.pauseSession() }
            }
            ControlButton(title: recorder.isRecording ? Fmt.clock(recorder.elapsed) : L("Grabar"),
                          systemImage: recorder.isRecording ? "stop.fill" : "record.circle",
                          tint: .red, filled: recorder.isRecording) {
                toggleRecording(session)
            }
            ControlButton(title: metronome.isPlaying ? "\(metronome.settings.bpm) BPM" : L("Metrónomo"),
                          systemImage: "metronome.fill",
                          tint: .orange, filled: metronome.isPlaying) {
                showMetronome = true
            }
            if !scores.isEmpty {
                if scores.count == 1 {
                    ControlButton(title: L("Partitura"), systemImage: "doc.richtext", tint: .teal, filled: false) {
                        openScore(scores[0])
                    }
                } else {
                    Menu {
                        ForEach(scores) { att in
                            Button(att.displayName.isEmpty ? att.fileName : att.displayName) { openScore(att) }
                        }
                    } label: {
                        ControlButtonLabel(title: L("Partituras"), systemImage: "doc.richtext", tint: .teal, filled: false)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .card()
    }

    // MARK: Acciones

    private var blockKey: String {
        guard let s = store.activeSession else { return "none" }
        return "\(s.routineID?.uuidString ?? "")-\(s.blockIndex)-\(s.isPaused)"
    }

    private func openScore(_ att: Attachment) {
        if pro.canUse(.scores) { scoreToShow = att } else { paywall = .scores }
    }

    private func toggleRecording(_ session: ActiveSession) {
        if recorder.isRecording {
            recorder.stop()
            return
        }
        if !pro.canUse(.unlimitedRecordings) && store.data.recordings.count >= FreeLimits.recordings {
            paywall = .unlimitedRecordings
            return
        }
        let title = store.piece(session.currentPieceID)?.title ?? ""
        Task {
            let ok = await recorder.start(title: title, pieceID: session.currentPieceID, sessionID: session.id)
            if !ok && recorder.permissionDenied { micDenied = true }
        }
    }

    private func finish() {
        if recorder.isRecording { recorder.stop() }
        wasPausedBeforeFinish = store.activeSession?.isPaused ?? false
        store.pauseSession()
        ReminderScheduler.cancelBlockEnd()
        draft = store.draftFromActive()
    }

    private func afterFinishSheet() {
        if store.activeSession == nil {
            ui.showLiveSession = false
        } else if !wasPausedBeforeFinish {
            // Ha vuelto atrás: sigue contando
            store.resumeSession()
        }
    }

    /// Aviso (sonido y vibración) al acabar el tiempo de un bloque
    private func checkBlockEnd(_ now: Date) {
        checkBreak(now)
        guard let s = store.activeSession, !s.isPaused,
              let routine = store.routine(s.routineID), s.blockIndex < routine.blocks.count else { return }
        let block = routine.blocks[s.blockIndex]
        if s.blockSeconds(at: now) >= Double(block.minutes * 60), chimedBlock != s.blockIndex {
            chimedBlock = s.blockIndex
            AudioServicesPlaySystemSound(1013)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    /// Aviso de descanso cada X minutos seguidos sin pausa
    private func checkBreak(_ now: Date) {
        let every = store.settings.breakReminderMinutes
        guard every > 0, let s = store.activeSession, let since = s.runningSince else { return }
        if breakRunStart != since {
            breakRunStart = since
            breaksShown = 0
        }
        let due = Int(now.timeIntervalSince(since) / Double(every * 60))
        if due > breaksShown {
            breaksShown = due
            showBreak = true
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
    }

    /// Si la app está en segundo plano, avisa con una notificación al acabar el bloque
    private func scheduleBlockNotification() async {
        guard let s = store.activeSession, !s.isPaused,
              let routine = store.routine(s.routineID), s.blockIndex < routine.blocks.count else {
            ReminderScheduler.cancelBlockEnd()
            return
        }
        #if DEBUG
        if DemoData.requestedScreen != nil { return }
        #endif
        await ReminderScheduler.requestIfUndetermined()
        let block = routine.blocks[s.blockIndex]
        let remaining = Double(block.minutes * 60) - s.blockSeconds(at: Date())
        let next = s.blockIndex + 1 < routine.blocks.count ? routine.blocks[s.blockIndex + 1].title : nil
        await ReminderScheduler.scheduleBlockEnd(title: block.title, nextTitle: next, in: remaining)
    }
}

// MARK: - Piezas de la pantalla

struct LiveTimerHeader: View {
    let session: ActiveSession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(spacing: 4) {
                Text(Fmt.clock(session.totalSeconds(at: context.date)))
                    .font(.system(size: 68, weight: .thin, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(session.isPaused ? L("En pausa") : L("Practicando"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(session.isPaused ? Color.orange : Color.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }
}

struct RoutineBlockCard: View {
    let session: ActiveSession
    let routine: Routine
    let onNext: () -> Void

    var body: some View {
        let index = session.blockIndex
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(routine.name, systemImage: "list.bullet.rectangle")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                Spacer()
                Text(L("Bloque {0} de {1}", min(index + 1, routine.blocks.count), routine.blocks.count))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if index < routine.blocks.count {
                let block = routine.blocks[index]
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let elapsed = session.blockSeconds(at: context.date)
                    let target = Double(block.minutes * 60)
                    let remaining = target - elapsed
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(block.title).font(.title2.weight(.bold))
                            Spacer()
                            Text(remaining >= 0 ? Fmt.clock(remaining) : "+" + Fmt.clock(-remaining))
                                .font(.title2.monospacedDigit().weight(.semibold))
                                .foregroundStyle(remaining >= 0 ? Color.primary : Color.orange)
                        }
                        ProgressView(value: min(1, elapsed / max(1, target)))
                            .tint(remaining >= 0 ? Color.accentColor : Color.orange)
                    }
                }
                if index + 1 < routine.blocks.count {
                    let next = routine.blocks[index + 1]
                    Text(L("Siguiente: {0} · {1} min", next.title, next.minutes))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Button(action: onNext) {
                    Label(index + 1 < routine.blocks.count ? L("Siguiente bloque") : L("Terminar rutina"),
                          systemImage: "forward.end.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            } else {
                Label(L("Rutina completada. Lo que sigas tocando cuenta como práctica libre."),
                      systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.subheadline)
            }
        }
        .card()
    }
}

struct PieceSwitcher: View {
    @Environment(Store.self) private var store
    let session: ActiveSession

    var body: some View {
        Menu {
            Picker(L("Pieza"), selection: selection) {
                Text(L("Práctica libre")).tag(UUID?.none)
                ForEach(store.visiblePieces) { piece in
                    Text(piece.title).tag(Optional(piece.id))
                }
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.currentLabel.isEmpty ? L("Pieza") : session.currentLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(store.piece(session.currentPieceID)?.title ?? L("Práctica libre"))
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
                Spacer()
                Text(L("Cambiar"))
                    .font(.subheadline)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption)
            }
            .card()
        }
    }

    private var selection: Binding<UUID?> {
        Binding(get: { session.currentPieceID },
                set: { id in store.switchPiece(to: store.piece(id)) })
    }
}

struct ControlButtonLabel: View {
    let title: String
    let systemImage: String
    let tint: Color
    let filled: Bool

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.title2)
                .frame(width: 58, height: 58)
                .foregroundStyle(filled ? Color.white : tint)
                .background(filled ? tint : tint.opacity(0.14), in: Circle())
            Text(title)
                .font(.caption)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ControlButton: View {
    let title: String
    let systemImage: String
    let tint: Color
    let filled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ControlButtonLabel(title: title, systemImage: systemImage, tint: tint, filled: filled)
        }
        .buttonStyle(.plain)
    }
}

struct RecordingIndicator: View {
    @Environment(RecorderService.self) private var recorder

    var body: some View {
        HStack(spacing: 12) {
            Circle().fill(Color.red).frame(width: 10, height: 10)
            Text(L("Grabando")).font(.subheadline.weight(.semibold))
            GeometryReader { geo in
                Capsule().fill(Color.red.opacity(0.15))
                    .overlay(alignment: .leading) {
                        Capsule().fill(Color.red)
                            .frame(width: geo.size.width * CGFloat(recorder.level))
                            .animation(.linear(duration: 0.1), value: recorder.level)
                    }
            }
            .frame(height: 6)
            Text(Fmt.clock(recorder.elapsed)).font(.subheadline.monospacedDigit())
        }
        .card()
    }
}

/// Lo que llevas en la sesión, por pieza
struct SegmentsSoFar: View {
    @Environment(Store.self) private var store
    let session: ActiveSession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let rows = makeRows(at: context.date)
            if !rows.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L("En esta sesión")).font(.headline)
                    ForEach(rows) { seg in
                        HStack {
                            Text(store.title(for: seg)).lineLimit(1)
                            Spacer()
                            Text(Fmt.clock(Double(seg.seconds)))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        .font(.subheadline)
                    }
                }
                .card()
            }
        }
    }

    private func makeRows(at now: Date) -> [Segment] {
        var all = session.segments
        let current = Int(session.currentSegmentSeconds(at: now))
        if current > 0 {
            all.append(Segment(pieceID: session.currentPieceID, pieceTitle: session.currentPieceTitle,
                               label: session.currentLabel, seconds: current))
        }
        // Suma por pieza/bloque
        var order: [String] = []
        var totals: [String: Segment] = [:]
        for seg in all {
            let key = "\(seg.pieceID?.uuidString ?? "")|\(seg.label)"
            if var existing = totals[key] {
                existing.seconds += seg.seconds
                totals[key] = existing
            } else {
                order.append(key)
                totals[key] = seg
            }
        }
        return order.compactMap { totals[$0] }
    }
}

/// Lo que apuntaste la última vez que tocaste esta pieza
struct LastNoteCard: View {
    @Environment(Store.self) private var store
    let pieceID: UUID

    var body: some View {
        let piece = store.piece(pieceID)
        let last = store.lastNote(for: pieceID)
        if last != nil || !(piece?.notes.isEmpty ?? true) {
            VStack(alignment: .leading, spacing: 8) {
                if let last {
                    Label(L("La última vez ({0})", Fmt.dayTitle(last.date).inSentence), systemImage: "text.bubble")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                    Text(last.text).font(.subheadline)
                }
                if let notes = piece?.notes, !notes.isEmpty {
                    Label(L("Notas de la pieza"), systemImage: "note.text")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(notes).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .card()
        }
    }
}

struct BreakBanner: View {
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "figure.cooldown")
                .font(.title2)
                .foregroundStyle(.green)
            VStack(alignment: .leading, spacing: 2) {
                Text(L("Toca descansar")).font(.headline)
                Text(L("Pausa unos minutos: suelta las manos, estira la espalda y bebe agua."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .card()
    }
}
