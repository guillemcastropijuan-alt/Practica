import SwiftUI

/// El camino: un pentagrama que baja por la pantalla con las lecciones y las canciones en orden
struct PathView: View {
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    @Environment(UIState.self) private var ui
    @State private var open: Opened?
    @State private var locked: JourneyStep?
    @State private var paywall: ProFeature?
    @State private var reviewing = false

    private struct Opened: Identifiable {
        let step: JourneyStep
        var id: String { step.id }
    }

    var body: some View {
        let current = store.currentStep(pro: pro.canUse(.library))
        let part = current.flatMap { store.part(of: $0.id) } ?? Journey.parts[Journey.parts.count - 1]
        VStack(spacing: 0) {
            header(part)
            GeometryReader { geo in
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(Journey.parts) { p in
                                if p.number != part.number { PartHeader(part: p) }
                                PartPath(part: p, current: current, width: geo.size.width) { tap($0, current) }
                            }
                            if current == nil {
                                Text(L("Has llegado al final del camino. Enhorabuena, pianista."))
                                    .heavy(.title2)
                                    .multilineTextAlignment(.center)
                                    .padding(30)
                            }
                        }
                    }
                    .onAppear { if let current { proxy.scrollTo(current.id, anchor: .center) } }
                    .onChange(of: current?.id) { _, id in
                        if let id { withAnimation(.easeInOut(duration: 0.6)) { proxy.scrollTo(id, anchor: .center) } }
                    }
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.background.ignoresSafeArea())
        .fullScreenCover(item: $open, onDismiss: follow) { opened in
            screen(opened.step)
                .fontDesign(.rounded)
                .tint(Theme.red)
        }
        .background {
            Color.clear.fullScreenCover(isPresented: $reviewing) { ReviewView().fontDesign(.rounded).tint(Theme.red) }
        }
        .confirmationDialog(locked.map { L("«{0}» viene más adelante", $0.title) } ?? "", isPresented: lockedBinding,
                            titleVisibility: .visible, presenting: locked) { step in
            if let part = store.part(of: step.id) {
                Button(L("Ya me lo sé: ir a la parte {0}", part.number)) { store.jump(toPart: part.number) }
            }
            Button(L("Seguir en orden"), role: .cancel) {}
        } message: { _ in
            Text(L("El camino va en orden para que nada te pille de sorpresa. Si ya tocas, puedes saltar."))
        }
        .sheet(item: $paywall) { PaywallView(highlight: $0) }
    }

    @ViewBuilder
    private func screen(_ step: JourneyStep) -> some View {
        switch step {
        case .lesson(let lesson), .challenge(let lesson):
            FoundationLessonView(lesson: lesson) { go(to: $0) }
        case .song, .piece:
            if let song = Playable(step) {
                SongScreen(song: song, mode: store.isDone(step) ? .watch : .learn) { go(to: $0) }
            }
        }
    }

    private var lockedBinding: Binding<Bool> {
        Binding(get: { locked != nil }, set: { if !$0 { locked = nil } })
    }

    /// Cierra lo que hay abierto y, al cerrarse, abre lo siguiente
    private func go(to step: JourneyStep) {
        ui.nextStepID = step.id
        open = nil
    }

    private func follow() {
        guard let id = ui.nextStepID, let step = Journey.steps.first(where: { $0.id == id }) else { return }
        ui.nextStepID = nil
        tap(step, step)
    }

    private func tap(_ step: JourneyStep, _ current: JourneyStep?) {
        guard store.isOpen(step, current: current) else {
            locked = step
            return
        }
        if case .piece(let piece) = step, piece.level != .beginner, !pro.canUse(.library) {
            paywall = .library
            return
        }
        open = Opened(step: step)
    }

    private func header(_ part: JourneyPart) -> some View {
        let streak = store.activityStreak
        let done = part.steps.filter { store.isDone($0) }.count
        let review = store.reviewToday(library: pro.canUse(.library))
        return EbonyHeader {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(streak == 0 ? L("Empieza hoy") : streak == 1 ? L("1 día seguido") : L("{0} días seguidos", streak), systemImage: "flame.fill")
                        .labelStyle(GoldIcon())
                    Spacer()
                    Label("\(store.totalStars)", systemImage: "star.fill")
                        .labelStyle(GoldIcon())
                        .accessibilityLabel(L("{0} estrellas", store.totalStars))
                }
                .strong(.callout)
                Text(part.title).heavy(.title).accessibilityAddTraits(.isHeader)
                HStack(spacing: 10) {
                    KeyProgress(value: Double(done) / Double(max(1, part.steps.count)), color: Theme.gold, track: Theme.ebonyKey, height: 10)
                    Text(L("Parte {0} de {1}", part.number, Journey.parts.count)).strong(.footnote).foregroundStyle(Theme.onEbony)
                }
                if !store.reviewDoneToday, !review.isEmpty {
                    Button { reviewing = true } label: {
                        Label(L("Repaso de hoy: {0} {1}", review.count, review.count == 1 ? L("trozo") : L("trozos")), systemImage: "target")
                    }
                    .buttonStyle(KeyButtonStyle(tone: .yellow, height: 44, radius: 14, font: .callout))
                }
                if store.activeSession != nil {
                    Button(L("Volver a la sesión en marcha")) { ui.showLiveSession = true }
                        .buttonStyle(KeyButtonStyle(tone: .yellow, height: 44, radius: 14, font: .callout))
                }
            }
        }
    }
}

/// Icono dorado y texto blanco
struct GoldIcon: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon.foregroundStyle(Theme.gold)
            configuration.title
        }
    }
}

/// Título de una parte dentro del camino
private struct PartHeader: View {
    let part: JourneyPart

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(L("Parte {0}", part.number)).strong(.subheadline).foregroundStyle(Theme.gold)
            Text(part.title).heavy(.title2).foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.top, 18)
        .padding(.bottom, 22)
        .background(Theme.ebony)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.felt).frame(height: 5) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Los pasos de una parte sobre el pentagrama en curva
private struct PartPath: View {
    @Environment(Store.self) private var store
    let part: JourneyPart
    let current: JourneyStep?
    let width: CGFloat
    let onTap: (JourneyStep) -> Void

    private let row: CGFloat = 104
    private let currentRow: CGFloat = 236

    private func isCurrent(_ step: JourneyStep) -> Bool { step.id == current?.id }
    private func height(_ step: JourneyStep) -> CGFloat { isCurrent(step) ? currentRow : row }
    /// A un lado y al otro, como una curva
    private func x(_ index: Int) -> CGFloat { width * (index % 2 == 0 ? 0.33 : 0.67) }

    private var centers: [CGPoint] {
        var y: CGFloat = 0
        return part.steps.enumerated().map { i, step in
            let h = height(step)
            defer { y += h }
            return CGPoint(x: x(i), y: y + h / 2)
        }
    }

    var body: some View {
        let points = centers
        let total = part.steps.reduce(0) { $0 + height($1) }
        ZStack(alignment: .top) {
            Canvas { context, size in
                guard let first = points.first, let last = points.last else { return }
                for line in -2...2 {
                    let dx = CGFloat(line) * 10
                    var path = Path()
                    path.move(to: CGPoint(x: x(0) + dx, y: 0))
                    path.addLine(to: CGPoint(x: first.x + dx, y: first.y))
                    for i in points.indices.dropFirst() {
                        let a = points[i - 1], b = points[i]
                        let mid = (a.y + b.y) / 2
                        path.addCurve(to: CGPoint(x: b.x + dx, y: b.y),
                                      control1: CGPoint(x: a.x + dx, y: mid), control2: CGPoint(x: b.x + dx, y: mid))
                    }
                    let end = CGPoint(x: x(0) + dx, y: size.height)
                    path.addCurve(to: end, control1: CGPoint(x: last.x + dx, y: (last.y + size.height) / 2),
                                  control2: CGPoint(x: end.x, y: (last.y + size.height) / 2))
                    context.stroke(path, with: .color(Theme.staffLine), lineWidth: 2)
                }
            }
            .frame(height: total)
            .accessibilityHidden(true)

            VStack(spacing: 0) {
                ForEach(Array(part.steps.enumerated()), id: \.element.id) { i, step in
                    Group {
                        if isCurrent(step) {
                            CurrentStepCard(step: step) { onTap(step) }.padding(.horizontal, 20)
                        } else {
                            node(step, index: i)
                        }
                    }
                    .frame(width: width, height: height(step))
                    .id(step.id)
                }
            }
        }
        .frame(width: width, height: total)
    }

    private func node(_ step: JourneyStep, index: Int) -> some View {
        let left = index % 2 == 0
        let done = store.isDone(step)
        let isOpen = store.isOpen(step, current: current)
        let label = VStack(alignment: left ? .leading : .trailing, spacing: 1) {
            Text(step.title)
                .strong(.callout)
                .foregroundStyle(isOpen ? Theme.ink : Theme.grey)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
            if done, store.stars(step.id) > 0 {
                StarRow(stars: store.stars(step.id), size: 12)
            } else if let kind = step.kind {
                Text(kind).strong(.footnote).foregroundStyle(Theme.grey).lineLimit(1)
            }
        }
        .multilineTextAlignment(left ? .leading : .trailing)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(Theme.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

        return Button { onTap(step) } label: {
            ZStack {
                NodeKey(step: step, done: done, open: isOpen).position(x: x(index), y: row / 2)
                label
                    .frame(width: width * 0.5 - 12, alignment: left ? .leading : .trailing)
                    .position(x: left ? width * 0.33 + 46 + (width * 0.5 - 12) / 2 : width * 0.67 - 46 - (width * 0.5 - 12) / 2, y: row / 2)
            }
            .frame(width: width, height: row)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(step.title)\(step.kind.map { ", \($0)" } ?? "")")
        .accessibilityValue(done ? L("Hecho") : isOpen ? L("Abierto") : L("Bloqueado"))
    }
}

/// La tecla de cada paso
private struct NodeKey: View {
    let step: JourneyStep
    let done: Bool
    let open: Bool

    private var isChallenge: Bool {
        if case .challenge = step { return true }
        return false
    }

    var body: some View {
        Image(systemName: done ? "checkmark" : !open ? (isChallenge ? "star.fill" : "lock.fill") : isChallenge ? "star.fill" : "music.note")
            .font(.system(size: 24, weight: .black))
            .foregroundStyle(done ? Color.white : isChallenge ? Theme.ebony : open ? Color.white : Theme.lock)
            .frame(width: 62, height: 56)
            .keyShape(done ? .green : isChallenge ? .yellow : open ? .purple : .white, radius: 20, edge: 7)
    }
}

/// El paso de ahora: lo único con botón rojo en toda la pantalla
private struct CurrentStepCard: View {
    @Environment(Store.self) private var store
    let step: JourneyStep
    let onStart: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 30, weight: .black))
                    .foregroundStyle(isChallenge ? Theme.ebony : .white)
                    .frame(width: 68, height: 66)
                    .keyShape(isChallenge ? .yellow : .purple, radius: 22, edge: 6)
                VStack(alignment: .leading, spacing: 3) {
                    Text(step.title).heavy(.title2).lineLimit(2).minimumScaleFactor(0.7)
                    Text(step.detail).strong(.callout).foregroundStyle(Theme.grey).lineLimit(2).minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 12) {
                Button(L("Empezar"), action: onStart).buttonStyle(KeyButtonStyle(tone: .red))
                if step.isMusic {
                    Button(L("Luego")) { store.postpone(step.id) }
                        .buttonStyle(KeyButtonStyle(tone: .white, font: .headline))
                        .frame(width: 92)
                        .accessibilityHint(L("La deja abierta y pasa a lo siguiente"))
                }
            }
        }
        .padding(18)
        .keyShape(.white, radius: 26, edge: 6)
    }

    private var isChallenge: Bool {
        if case .challenge = step { return true }
        return false
    }

    private var icon: String {
        switch step {
        case .lesson: return "music.note"
        case .song, .piece: return "pianokeys"
        case .challenge: return "star.fill"
        }
    }
}
