import SwiftUI

/// Inicio: tu camino musical, lo que estás tocando y tus chips de progreso
struct HomeView: View {
    @Environment(Store.self) private var store
    @Environment(UIState.self) private var ui
    @State private var showStart = false
    @State private var showSettings = false
    @State private var scoreToShow: Attachment?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header

                    if let active = store.activeSession {
                        Button { ui.showLiveSession = true } label: {
                            ActiveSessionRow(session: active).softCard()
                        }
                        .buttonStyle(.plain)
                    }

                    if store.showsFoundationsPath {
                        FoundationPathCard()
                    } else {
                        PathCard()
                    }

                    HStack(spacing: 10) {
                        let streak = Stats.currentStreak(Stats.secondsByDay(store.data.sessions))
                        StatChip(systemImage: "flame.fill", text: streak == 1 ? "1 día" : "\(streak) días",
                                 background: Theme.amberSoft, foreground: Theme.amberText)
                        StatChip(systemImage: "music.note", text: "\(store.points) notas",
                                 background: Theme.greenSoft, foreground: Theme.greenText)
                        StatChip(systemImage: "clock.fill", text: "\(store.secondsToday / 60) min hoy",
                                 background: Theme.purpleSoft, foreground: Theme.purpleDark)
                    }

                    DailyPlanCard { showStart = true }

                    if Calendar.current.component(.month, from: Date()) == 12 {
                        NavigationLink {
                            SongsView()
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "snowflake")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 52, height: 52)
                                    .background(Color.red.opacity(0.8), in: Circle())
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Toca villancicos").font(.headline).foregroundStyle(Theme.purpleDark)
                                    Text("Jingle Bells y Noche de paz, con las dos manos")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                            }
                            .softCard()
                        }
                        .buttonStyle(.plain)
                    }

                    TutorCard()

                    NavigationLink {
                        CompositionsView()
                    } label: {
                        HStack {
                            ComposeBanner()
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                        }
                        .softCard()
                    }
                    .buttonStyle(.plain)

                    PlayingNowSection(scoreToShow: $scoreToShow)

                    if store.activeSession == nil {
                        Button {
                            showStart = true
                        } label: {
                            Label("Practicar a mi aire", systemImage: "music.note.list")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .foregroundStyle(Theme.purpleDark)
                                .background(Theme.card, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    ReviewCards()
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
            .background(Theme.background)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Label("Ajustes", systemImage: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showStart, onDismiss: {
                if store.activeSession != nil { ui.showLiveSession = true }
            }) { StartSessionSheet() }
            .sheet(isPresented: $showSettings) { MoreView() }
            .sheet(isPresented: Binding(get: { store.settings.onboardingDone && !store.settings.tourDone },
                                        set: { if !$0 { store.markTourDone() } })) {
                AppTourView { store.markTourDone() }
                    .interactiveDismissDisabled()
            }
            .fullScreenCover(item: $scoreToShow) { ScoreViewer(attachment: $0) }
            #if DEBUG
            .fullScreenCover(isPresented: .constant(DemoExercise.screen != nil)) {
                Group {
                    switch DemoExercise.screen {
                    case "guia", "guia-derecha", "postura":
                        if let item = LibraryCatalog.piece("bach-minueto-sol"), let guide = PieceGuides.guide(for: item.id) {
                            NavigationStack {
                                PieceGuideView(item: item, guide: guide, startPage: DemoExercise.screen == "guia" ? 4 : DemoExercise.screen == "postura" ? 1 : 2)
                            }
                        }
                    case "manos":
                        if let lesson = Courses.technique.first(where: { $0.id == "c-arpegio-mano" }) {
                            NavigationStack { FoundationLessonView(lesson: lesson) }
                        }
                    case "tutor":
                        TutorView(demoQuestion: "¿Cómo paso el pulgar en la escala?")
                    case "tutor-fuera":
                        TutorView(demoQuestion: "Hazme los deberes de matemáticas")
                    case "cancion":
                        NavigationStack { SongView(song: Songs.all[0]) }
                    case "tocar":
                        if let item = LibraryCatalog.piece("beethoven-para-elisa") {
                            NavigationStack { PlayAlongView(item: item) }
                        }
                    case "componer":
                        NavigationStack { ComposeStudioView(composition: DemoExercise.composition) }
                    case "concierto", "concierto-dos":
                        if let item = LibraryCatalog.piece(DemoExercise.screen == "concierto" ? "bach-minueto-sol" : "beethoven-para-elisa") {
                            NavigationStack { PerformanceView(item: item) }
                        }
                    case "galeria":
                        HandGallery()
                    case "entrenador":
                        NavigationStack { TrainerView(trainer: .notes) }
                    case "tour":
                        AppTourView {}
                    default:
                        EmptyView()
                    }
                }
                .fontDesign(.rounded)
            }
            .fullScreenCover(isPresented: .constant(DemoExercise.kind != nil)) {
                if let kind = DemoExercise.kind {
                    NavigationStack {
                        ExerciseView(kind: kind, total: 10) { _ in }
                            .background(Theme.background)
                            .navigationTitle("Ejercicio")
                            .navigationBarTitleDisplayMode(.inline)
                    }
                    .fontDesign(.rounded)
                }
            }
            #endif
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(greeting)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.purple)
            Text("Tu camino musical")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.purpleDark)
        }
        .padding(.top, 4)
    }

    private var greeting: String {
        let hour = Calendar.practice.component(.hour, from: Date())
        let base = hour < 14 ? "¡Buenos días" : (hour < 21 ? "¡Buenas tardes" : "¡Buenas noches")
        let name = store.settings.userName.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? base + "!" : "\(base), \(name)!"
    }
}

/// El camino: lecciones hechas, la de ahora y las bloqueadas
struct PathCard: View {
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    @State private var paywall: ProFeature?

    var body: some View {
        let next = store.nextLesson
        let level = next?.level ?? store.learningLevel
        let lessons = LibraryCatalog.pieces(in: level)
        let index = next.flatMap { lessons.firstIndex(of: $0) } ?? max(0, lessons.count - 1)
        let start = max(0, index - 2)
        let window = Array(lessons[start..<min(lessons.count, start + 5)])

        VStack(spacing: 0) {
            HStack {
                Label(level.title, systemImage: level.symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.levelColor(level))
                Spacer()
                Text("\(lessons.filter { store.isComplete($0) }.count) de \(lessons.count)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.bottom, 14)

            ForEach(Array(window.enumerated()), id: \.element.id) { offset, item in
                if offset > 0 {
                    Capsule().fill(Theme.line).frame(width: 3, height: 16)
                }
                PathNode(item: item, isCurrent: item.id == next?.id, offset: offset)
            }

            if let next {
                if isLocked(next) {
                    Button("Desbloquear con Práctica Pro") { paywall = .library }
                        .buttonStyle(PillButtonStyle())
                        .padding(.top, 16)
                } else {
                    NavigationLink {
                        LessonView(item: next)
                    } label: {
                        Text(store.piece(forLesson: next.id) == nil ? "Empezar lección" : "Seguir con la lección")
                    }
                    .buttonStyle(PillButtonStyle())
                    .padding(.top, 16)
                }
            } else {
                Label("¡Has terminado todas las lecciones!", systemImage: "trophy.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.green)
                    .padding(.top, 12)
            }

            NavigationLink {
                LibraryView()
            } label: {
                Text("Ver todas las lecciones")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.purple)
            }
            .padding(.top, 10)
        }
        .softCard()
        .sheet(item: $paywall) { PaywallView(highlight: $0) }
    }

    private func isLocked(_ item: LibraryPiece) -> Bool {
        item.level != .beginner && !pro.canUse(.library)
    }
}

struct PathNode: View {
    @Environment(Store.self) private var store
    let item: LibraryPiece
    let isCurrent: Bool
    let offset: Int

    var body: some View {
        let done = store.isComplete(item)
        let unlocked = store.isUnlocked(item)
        // Zigzag suave como un camino
        let shifts: [CGFloat] = [0, 36, 0, -36, 0]
        let shift = shifts[offset % 5]

        NavigationLink {
            LessonView(item: item)
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(done ? Theme.green : (isCurrent ? Theme.purple : Theme.purpleSoft))
                        .frame(width: isCurrent ? 68 : 52, height: isCurrent ? 68 : 52)
                    if isCurrent {
                        Circle()
                            .stroke(Theme.purple.opacity(0.3), lineWidth: 6)
                            .frame(width: 80, height: 80)
                    }
                    Image(systemName: done ? "checkmark" : (isCurrent ? "music.note" : (unlocked ? "music.note" : "lock.fill")))
                        .font(.system(size: isCurrent ? 26 : 20, weight: .bold))
                        .foregroundStyle(done || isCurrent ? Color.white : Theme.purple)
                }
                if isCurrent || done {
                    Text(item.title)
                        .font(.caption.weight(isCurrent ? .semibold : .regular))
                        .foregroundStyle(isCurrent ? Theme.purpleDark : .secondary)
                        .lineLimit(1)
                        .frame(maxWidth: 200)
                    if isCurrent {
                        let total = item.steps.count
                        Text("Paso \(min(total, store.stepsDone(item) + 1)) de \(total)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .offset(x: shift)
        }
        .buttonStyle(.plain)
        .disabled(!unlocked && !done)
    }
}

/// Lo que estás tocando: tarjetas con «Tocar» y «Partitura» a un toque
struct PlayingNowSection: View {
    @Environment(Store.self) private var store
    @Environment(UIState.self) private var ui
    @Binding var scoreToShow: Attachment?

    var body: some View {
        let pieces = store.visiblePieces
            .filter { $0.status != .mastered }
            .sorted { (store.lastPracticed($0.id) ?? $0.createdAt) > (store.lastPracticed($1.id) ?? $1.createdAt) }
            .prefix(4)
        if !pieces.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Estás tocando")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.purpleDark)
                ForEach(Array(pieces)) { piece in
                    PieceCard(piece: piece, scoreToShow: $scoreToShow)
                }
            }
        }
    }
}

struct PieceCard: View {
    @Environment(Store.self) private var store
    @Environment(UIState.self) private var ui
    let piece: Piece
    @Binding var scoreToShow: Attachment?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            NavigationLink {
                PieceDetailView(pieceID: piece.id)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "music.quarternote.3")
                        .font(.title3)
                        .foregroundStyle(piece.status.color)
                        .frame(width: 44, height: 44)
                        .background(piece.status.color.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(piece.title).font(.headline).foregroundStyle(.primary).lineLimit(1)
                        Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                }
            }
            .buttonStyle(.plain)

            HStack(spacing: 8) {
                Button {
                    practice()
                } label: {
                    Label("Tocar", systemImage: "play.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .foregroundStyle(.white)
                        .background(Theme.purple, in: Capsule())
                }
                .buttonStyle(.plain)
                if let score = piece.scores.first {
                    Button {
                        scoreToShow = score
                    } label: {
                        Label("Partitura", systemImage: "doc.richtext")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .foregroundStyle(Theme.purpleDark)
                            .background(Theme.purpleSoft, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .softCard()
    }

    private var subtitle: String {
        if let item = LibraryCatalog.piece(piece.lessonID) {
            let total = item.steps.count
            return "\(piece.composer) · paso \(min(total, store.stepsDone(item) + 1)) de \(total)"
        }
        return piece.composer.isEmpty ? piece.status.title : "\(piece.composer) · \(piece.status.title)"
    }

    private func practice() {
        if store.activeSession == nil {
            store.startSession(piece: piece)
        } else {
            store.switchPiece(to: piece)
            store.resumeSession()
        }
        ui.showLiveSession = true
    }
}

/// Piezas dominadas para repasar, en tarjeta
struct ReviewCards: View {
    @Environment(Store.self) private var store

    var body: some View {
        let items = Array(store.piecesToReview().prefix(3))
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Toca repasar")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.purpleDark)
                VStack(spacing: 0) {
                    ForEach(items, id: \.piece.id) { item in
                        NavigationLink {
                            PieceDetailView(pieceID: item.piece.id)
                        } label: {
                            HStack {
                                Image(systemName: "arrow.triangle.2.circlepath").foregroundStyle(Theme.green)
                                Text(item.piece.title).foregroundStyle(.primary).lineLimit(1)
                                Spacer()
                                Text(item.last.map { Fmt.shortDay($0) } ?? "Nunca")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)
                        if item.piece.id != items.last?.piece.id { Divider() }
                    }
                }
                .softCard()
            }
        }
    }
}

/// Camino de «Primeros pasos» (leer notas y ritmo) antes de la primera obra
/// Tu plan de hoy: 3-4 cosas cortas, como los entrenamientos diarios de otras apps
struct DailyPlanCard: View {
    @Environment(Store.self) private var store
    var onPractice: () -> Void

    var body: some View {
        let practicedToday = Stats.secondsToday(store.data.sessions) > 0
        let hasPieces = !store.data.pieces.isEmpty
        let lesson = store.nextLessonToDo
        let doneCount = [store.warmupDoneToday, store.lessonDoneToday || lesson == nil, store.challengeDoneToday, store.trainerDoneToday]
            .filter { $0 }.count + (hasPieces && practicedToday ? 1 : 0)
        let total = hasPieces ? 5 : 4

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Tu plan de hoy", systemImage: "checklist")
                    .font(.headline)
                    .foregroundStyle(Theme.purpleDark)
                Spacer()
                Text("\(doneCount) de \(total)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(doneCount == total ? Theme.green : .secondary)
            }
            ProgressView(value: Double(doneCount), total: Double(total)).tint(Theme.green)

            NavigationLink {
                WarmupView()
            } label: {
                row("Calentamiento", "3 min · dedos despiertos y sin tensión", "flame.fill", done: store.warmupDoneToday)
            }
            if let lesson {
                NavigationLink {
                    FoundationLessonView(lesson: lesson)
                } label: {
                    row("Lección: \(lesson.title)", "5 min · \(lesson.subtitle)", lesson.symbol, done: store.lessonDoneToday)
                }
            }
            NavigationLink {
                FoundationLessonView(lesson: store.dailyChallenge)
            } label: {
                row("Reto de lectura", store.challengeStreak > 0 ? "3 min · racha de \(store.challengeStreak) 🔥" : "3 min · 5 melodías nuevas",
                    "eye.fill", done: store.challengeDoneToday)
            }
            NavigationLink {
                TrainerView(trainer: .notes)
            } label: {
                row("Entrenador de notas", "1 min · bate tu récord (\(store.trainerBest("notas")))", "timer", done: store.trainerDoneToday)
            }
            if hasPieces {
                Button(action: onPractice) {
                    row("Practica tu pieza", "\(store.settings.dailyGoalMinutes) min con metrónomo", "music.note", done: practicedToday)
                }
            }
            if doneCount == total {
                Label("¡Plan de hoy completado! Mañana tendrás otro.", systemImage: "party.popper.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.green)
            }
        }
        .buttonStyle(.plain)
        .softCard()
    }

    private func row(_ title: String, _ subtitle: String, _ symbol: String, done: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: done ? "checkmark" : symbol)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(done ? Color.white : Theme.purple)
                .frame(width: 38, height: 38)
                .background(done ? Theme.green : Theme.purple.opacity(0.12), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary).strikethrough(done)
                Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }
}

/// Acceso al profe de dudas
struct TutorCard: View {
    @State private var show = false

    var body: some View {
        Button { show = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "bubble.left.and.text.bubble.right.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Theme.purple, in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text("Pregúntale al profe").font(.headline).foregroundStyle(Theme.purpleDark)
                    Text("Dudas de técnica, teoría o cómo practicar")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .softCard()
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $show) { TutorView() }
    }
}

/// Reto diario de lectura a primera vista
struct DailyChallengeCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        let done = store.challengeDoneToday
        let streak = store.challengeStreak
        NavigationLink {
            FoundationLessonView(lesson: store.dailyChallenge)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(done ? Theme.green : Theme.amberSoft).frame(width: 52, height: 52)
                    Image(systemName: done ? "checkmark" : "eye.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(done ? Color.white : Theme.amberText)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("Reto del día").font(.headline).foregroundStyle(Theme.purpleDark)
                    Text(done ? "Hecho. Vuelve mañana para 5 melodías nuevas" : "5 melodías a primera vista · 3 min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if streak > 0 {
                    Label("\(streak)", systemImage: "flame.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.amberText)
                }
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .softCard()
        }
        .buttonStyle(.plain)
    }
}

struct FoundationPathCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        let lessons = Foundations.all
        let next = store.nextFoundation
        let index = next.flatMap { lessons.firstIndex(of: $0) } ?? 0
        let start = max(0, index - 2)
        let window = Array(lessons[start..<min(lessons.count, start + 5)])
        let shifts: [CGFloat] = [0, 36, 0, -36, 0]

        VStack(spacing: 0) {
            HStack {
                Label("Primeros pasos", systemImage: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.green)
                Spacer()
                Text("\(lessons.filter { store.isFoundationDone($0.id) }.count) de \(lessons.count)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.bottom, 14)

            ForEach(Array(window.enumerated()), id: \.element.id) { offset, lesson in
                if offset > 0 {
                    Capsule().fill(Theme.line).frame(width: 3, height: 16)
                }
                let done = store.isFoundationDone(lesson.id)
                let current = lesson.id == next?.id
                let unlocked = store.isFoundationUnlocked(lesson)
                NavigationLink {
                    FoundationLessonView(lesson: lesson)
                } label: {
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(done ? Theme.green : (current ? Theme.purple : Theme.purpleSoft))
                                .frame(width: current ? 68 : 52, height: current ? 68 : 52)
                            if current {
                                Circle().stroke(Theme.purple.opacity(0.3), lineWidth: 6).frame(width: 80, height: 80)
                            }
                            Image(systemName: done ? "checkmark" : (unlocked ? lesson.symbol : "lock.fill"))
                                .font(.system(size: current ? 26 : 20, weight: .bold))
                                .foregroundStyle(done || current ? Color.white : Theme.purple)
                        }
                        if current || done {
                            Text(lesson.title)
                                .font(.caption.weight(current ? .semibold : .regular))
                                .foregroundStyle(current ? Theme.purpleDark : .secondary)
                            if current {
                                Text(lesson.subtitle).font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .offset(x: shifts[offset % 5])
                }
                .buttonStyle(.plain)
                .disabled(!unlocked && !done)
            }

            if let next {
                NavigationLink {
                    FoundationLessonView(lesson: next)
                } label: {
                    Text("Empezar lección")
                }
                .buttonStyle(PillButtonStyle())
                .padding(.top, 16)
            }

            Text("Antes de tu primera obra aprenderás a leer las notas y el ritmo.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 10)
        }
        .softCard()
    }
}

#if DEBUG
/// Para las capturas: abrir un ejercicio directamente
enum DemoExercise {
    static var screen: String? {
        ["guia", "guia-derecha", "manos", "tutor", "tutor-fuera", "entrenador", "tour", "componer", "cancion", "tocar", "postura", "galeria", "concierto", "concierto-dos"].contains(DemoData.requestedScreen ?? "") ? DemoData.requestedScreen : nil
    }

    static var composition: Composition {
        var c = Composition()
        c.title = "Aventura en el bosque"
        c.chords = [0, 4, 5, 3, 0, 3, 4, 0]
        let notes: [(Int?, Double)] = [(64, 1), (67, 1), (72, 2), (71, 1), (67, 0.5), (69, 0.5), (71, 2),
                                       (72, 1), (69, 1), (64, 2), (65, 1), (69, 1), (72, 2)]
        c.melody = notes.map { MelodyNote(midi: $0.0, beats: $0.1) }
        return c
    }

    static var kind: ExerciseKind? {
        switch DemoData.requestedScreen {
        case "exercise": return .readNote(.treble, [0, 1, 2])
        case "bass": return .readNote(.bass, [0, -1, -2])
        case "keyboard": return .findKey([0, 1, 2])
        case "rhythm": return Foundations.all.first { $0.id == "p-melodias-dremi" }?.exercise
        default: return nil
        }
    }
}
#endif
