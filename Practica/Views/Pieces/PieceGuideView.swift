import SwiftUI

/// Clase guiada de una pieza: paso a paso, con las manos animadas, trucos y errores típicos
struct PieceGuideView: View {
    let item: LibraryPiece
    let guide: PieceGuide
    var onStart: () -> Void = {}
    @Environment(\.dismiss) private var dismiss
    @State private var page: Int
    @State private var showTutor = false

    init(item: LibraryPiece, guide: PieceGuide, startPage: Int = 0, onStart: @escaping () -> Void = {}) {
        self.item = item
        self.guide = guide
        self.onStart = onStart
        _page = State(initialValue: startPage)
    }

    private enum Page: Hashable {
        case intro, step(Int), tricks, finish
    }

    private var pages: [Page] {
        [.intro] + guide.steps.indices.map { .step($0) } + [.tricks, .finish]
    }

    var body: some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(page + 1), total: Double(pages.count))
                .tint(Theme.purple)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)

            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, p in
                    ScrollView {
                        content(p)
                            .padding(.horizontal, 20)
                            .padding(.bottom, 30)
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            HStack(spacing: 12) {
                if page > 0 {
                    Button { withAnimation { page -= 1 } } label: {
                        Image(systemName: "chevron.left")
                            .font(.headline)
                            .frame(width: 50, height: 50)
                            .background(Theme.card, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.purple)
                }
                Button {
                    if page < pages.count - 1 {
                        withAnimation { page += 1 }
                    } else {
                        onStart()
                    }
                } label: {
                    Text(page < pages.count - 1 ? "Siguiente" : "Empezar a practicar")
                }
                .buttonStyle(PillButtonStyle(color: page < pages.count - 1 ? Theme.purple : Theme.green))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 10)
        }
        .themedBackground()
        .navigationTitle("Clase guiada")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showTutor = true } label: {
                    Image(systemName: "bubble.left.and.text.bubble.right.fill")
                }
                .accessibilityLabel("Pregúntale al profe")
            }
        }
        .sheet(isPresented: $showTutor) {
            TutorView(context: "El alumno está aprendiendo «\(item.title)» de \(item.composer) (\(guide.key), \(guide.meter)).")
        }
    }

    /// La clase guiada empieza donde empieza la pieza
    private func followed(_ clip: HandClip) -> HandClip {
        var copy = clip
        copy.score = ClipScore(id: item.id, start: 0)
        return copy
    }

    @ViewBuilder
    private func content(_ p: Page) -> some View {
        switch p {
        case .intro:
            VStack(alignment: .leading, spacing: 16) {
                Text(item.title).font(.title.weight(.bold)).foregroundStyle(Theme.purpleDark)
                Text(item.composer).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    infoChip("Tonalidad", guide.key, "key.fill")
                    infoChip("Compás", guide.meter, "metronome")
                }
                Text(guide.character).font(.body)
                if item.hasAudio {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Escúchala antes de tocar", systemImage: "headphones")
                            .font(.headline)
                            .foregroundStyle(Theme.purpleDark)
                        ListenControls(item: item)
                    }
                    .softCard()
                }
                Label("En esta clase: cómo colocar las manos, cada mano con su digitación animada, manos juntas, trucos y errores típicos.",
                      systemImage: "list.bullet.rectangle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 8)
        case .step(let i):
            let step = guide.steps[i]
            VStack(alignment: .leading, spacing: 14) {
                Text("Paso \(i + 1) de \(guide.steps.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.purple)
                Text(step.title).font(.title2.weight(.bold)).foregroundStyle(Theme.purpleDark)
                Text(step.text).font(.body)
                if let clip = step.clip {
                    HandGuideView(clip: followed(clip))
                }
                if i == 0 {
                    Text("De perfil, la mano tiene que verse así").font(.headline).foregroundStyle(Theme.purpleDark)
                    PostureCard()
                }
                ForEach(step.tips, id: \.self) { tip in
                    Label(tip, systemImage: "lightbulb.fill").font(.subheadline)
                }
            }
            .padding(.top, 8)
        case .tricks:
            VStack(alignment: .leading, spacing: 16) {
                Text("Trucos del profe").font(.title2.weight(.bold)).foregroundStyle(Theme.purpleDark)
                ForEach(guide.tricks, id: \.self) { trick in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "lightbulb.fill").foregroundStyle(Theme.amberText)
                        Text(trick)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .softCard()
                }
                Text("Errores típicos").font(.title3.weight(.bold)).foregroundStyle(Theme.purpleDark).padding(.top, 6)
                ForEach(guide.mistakes, id: \.self) { mistake in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        Text(mistake)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.top, 8)
        case .finish:
            VStack(alignment: .leading, spacing: 16) {
                Text("Tu plan").font(.title2.weight(.bold)).foregroundStyle(Theme.purpleDark)
                ForEach(Array(plan.enumerated()), id: \.offset) { index, line in
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(index + 1)")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(Theme.purple, in: Circle())
                        Text(line)
                    }
                }
                if item.hasAudio {
                    NavigationLink {
                        PlayAlongView(item: item)
                    } label: {
                        Label("Seguir con toda la pieza, viendo las manos", systemImage: "hand.raised.fingers.spread.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .softCard()
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.purple)
                }
                Text("Pulsa «Empezar a practicar»: la pieza se guarda en Mis piezas con su partitura y el metrónomo a \(item.startBPM).")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 6)
            }
            .padding(.top, 8)
        }
    }

    private var plan: [String] {
        [
            "Mano derecha sola, fragmento a fragmento, con la animación delante.",
            "Mano izquierda sola, igual de lento.",
            "Manos juntas en trozos de 2 compases, a \(item.startBPM) BPM.",
            "Cuando salga tres veces seguidas sin fallo, sube 4 BPM. Objetivo: \(item.targetBPM).",
            "Unos \(item.minutesPerDay) minutos al día. Mejor cada día que mucho un solo día.",
        ]
    }

    private func infoChip(_ title: String, _ value: String, _ symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: symbol).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline).foregroundStyle(Theme.purpleDark)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
