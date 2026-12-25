import SwiftUI
import VisionKit

/// Una partitura propia: la lee la primera vez y luego se toca como cualquier otra
struct OwnSongView: View {
    let pieceID: UUID
    /// Abrir la ficha de la pieza (archivos, notas, grabaciones)
    let onDetail: () -> Void
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var own: OwnScore?
    @State private var fresh = false
    @State private var page = 0
    @State private var pages = 0
    @State private var problem: String?
    @State private var reader: Task<Void, Never>?

    private var piece: Piece? { store.piece(pieceID) }

    var body: some View {
        Group {
            if let own, let piece {
                if fresh {
                    ReadingReviewView(own: own, title: piece.title, isNew: true) { reload() }
                } else {
                    SongScreen(song: Playable(piece, own)).id(own.reading.revision)
                }
            } else {
                waiting
            }
        }
        .onAppear(perform: start)
        .onDisappear { reader?.cancel() }
        .onReceive(NotificationCenter.default.publisher(for: .scoreCorrected)) { note in
            if note.object as? UUID == pieceID { own = OwnScore.load(pieceID) }
        }
    }

    private var waiting: some View {
        VStack(spacing: 22) {
            HStack {
                RoundIconButton(symbol: "xmark", label: L("Cerrar"), onDark: true) { dismiss() }
                Spacer()
            }
            Spacer()
            if let problem {
                Image(systemName: "eye.slash.fill").font(.system(size: 60, weight: .black)).foregroundStyle(Theme.gold)
                Text(L("No la he podido leer")).heavy(.largeTitle).multilineTextAlignment(.center)
                Text(problem).strong(.headline).foregroundStyle(Theme.onEbony).multilineTextAlignment(.center)
            } else {
                ReadingKeys(value: pages == 0 ? 0 : Double(page) / Double(pages + 1))
                Text(L("Leyendo tu partitura")).heavy(.largeTitle).multilineTextAlignment(.center)
                Text(pages < 2 ? L("Busco las notas, el ritmo y qué dedo va en cada una. Es solo la primera vez.")
                               : L("Página {0} de {1}. Es solo la primera vez.", max(1, page), pages))
                    .strong(.headline)
                    .foregroundStyle(Theme.onEbony)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            Button(problem == nil ? L("Ver la partitura mientras") : L("Abrir la partitura sin manos")) {
                dismiss()
                onDetail()
            }
            .buttonStyle(KeyButtonStyle(tone: problem == nil ? .dark : .red, font: .headline))
        }
        .padding(20)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.ebony.ignoresSafeArea())
    }

    private func reload() {
        own = OwnScore.load(pieceID)
        fresh = false
    }

    private func start() {
        guard own == nil, reader == nil else { return }
        if let saved = OwnScore.load(pieceID) {
            own = saved
            return
        }
        guard let files = piece?.scores, !files.isEmpty else {
            problem = L("Esta pieza todavía no tiene partitura. Añade un PDF o una foto en su ficha.")
            return
        }
        let id = pieceID
        reader = Task {
            let result = await Task.detached(priority: .userInitiated) { () -> Result<OwnScore, Error> in
                Result {
                    try ScoreReader.read(files, pieceID: id) { now, all in
                        DispatchQueue.main.async { MainActor.assumeIsolated { page = now; pages = all } }
                    }
                }
            }.value
            switch result {
            case .success(let score):
                fresh = true
                own = score
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            case .failure(let error):
                if !(error is CancellationError) { problem = error.localizedDescription }
            }
        }
    }
}

extension Notification.Name {
    static let scoreCorrected = Notification.Name("scoreCorrected")
}

/// Teclas que se van llenando mientras se lee
private struct ReadingKeys: View {
    let value: Double
    @State private var lit = 0

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            ForEach(0..<6, id: \.self) { i in
                Color.clear
                    .frame(width: 34, height: 110)
                    .keyShape(i == lit ? (i % 2 == 0 ? .purple : .green) : .ivory, radius: 10, flatTop: true)
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(260))
                withAnimation(.easeOut(duration: 0.15)) { lit = (lit + 1) % 6 }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Lo que ha leído la app: tempo, compases dudosos y notas que se pueden corregir
struct ReadingReviewView: View {
    let title: String
    let isNew: Bool
    let onDone: () -> Void
    @State private var own: OwnScore
    @State private var score: ScoreFollow?
    @State private var selected: ScoreFollow.Note?
    @State private var original: ScoreReading

    init(own: OwnScore, title: String, isNew: Bool = false, onDone: @escaping () -> Void) {
        self.title = title
        self.isNew = isNew
        self.onDone = onDone
        _own = State(initialValue: own)
        _original = State(initialValue: own.reading)
    }

    var body: some View {
        let reading = own.reading
        VStack(spacing: 14) {
            VStack(spacing: 4) {
                Text(isNew ? L("¡Leída!") : L("Corregir")).heavy(.largeTitle).accessibilityAddTraits(.isHeader)
                Text(summary(reading)).strong(.callout).foregroundStyle(Theme.grey).multilineTextAlignment(.center)
            }
            .padding(.top, 18)
            HStack(spacing: 10) {
                tempoKey("minus", -4)
                VStack(spacing: 0) {
                    Text("\(Int(reading.bpm))").heavy(.title).monospacedDigit()
                    Text(reading.bpmFound ? L("tempo escrito") : L("tempo aproximado")).strong(.caption).foregroundStyle(Theme.grey)
                }
                .frame(minWidth: 130)
                tempoKey("plus", 4)
            }
            .accessibilityElement(children: .contain)
            if let score {
                ScoreLinesView(score: score, beat: 0, range: 0...(reading.bars.last.map { $0.beat + $0.length } ?? 1),
                               doubts: reading.doubtful.map { reading.bars[$0].beat...(reading.bars[$0].beat + reading.bars[$0].length) },
                               selected: selected, onNote: pick)
                    .padding(6)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .keyShape(.white, radius: 22)
            } else {
                Spacer()
            }
            if selected != nil { editor } else {
                Text(score == nil ? L("Este archivo trae las notas, pero no el dibujo: las verás caer sobre el teclado.")
                                  : L("¿Ves algo mal? Toca esa nota y corrígela."))
                    .strong(.callout)
                    .foregroundStyle(Theme.grey)
                    .multilineTextAlignment(.center)
            }
            Button(isNew ? L("A tocar") : L("Listo"), action: finish).buttonStyle(KeyButtonStyle(tone: .red))
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
        .foregroundStyle(Theme.ink)
        .background(Theme.background.ignoresSafeArea())
        .onAppear(perform: draw)
    }

    private func summary(_ r: ScoreReading) -> String {
        let bars = L("{0} notas en {1} compases de {2}/{3}.", r.notes.count, r.bars.count, r.beats, r.unit)
        let doubtful = r.doubtful.count
        if doubtful == 0 { return bars + L(" Todo cuadra.") }
        return bars + (doubtful == 1 ? L(" Dudo en 1, está en amarillo.") : L(" Dudo en {0}, están en amarillo.", doubtful))
    }

    private func tempoKey(_ symbol: String, _ step: Double) -> some View {
        Button { own.reading.bpm = min(300, max(24, own.reading.bpm + step)) } label: { Image(systemName: symbol) }
            .buttonStyle(KeyButtonStyle(tone: .white, height: 48, radius: 14, font: .headline, fill: false))
            .buttonRepeatBehavior(.enabled)
            .accessibilityLabel(step < 0 ? L("Más lento") : L("Más rápido"))
    }

    private var editor: some View {
        HStack(spacing: 10) {
            Text(selected.map { NoteNames.name($0.midi) } ?? "").heavy(.title2).frame(width: 64)
            Button { change(1) } label: { Image(systemName: "arrow.up") }.accessibilityLabel(L("Medio tono arriba"))
            Button { change(-1) } label: { Image(systemName: "arrow.down") }.accessibilityLabel(L("Medio tono abajo"))
            Button { otherHand() } label: { Text(L("Mano")) }.accessibilityLabel(L("Pasar a la otra mano"))
            Button { remove() } label: { Image(systemName: "trash.fill") }.accessibilityLabel(L("Quitar esta nota"))
        }
        .buttonStyle(KeyButtonStyle(tone: .white, height: 48, radius: 14, font: .callout))
    }

    // MARK: Acciones

    private func draw() { score = ScoreFollow(reading: own.reading, id: "\(own.id)-revisar", pdf: own.pdf) }

    private func pick(_ note: ScoreFollow.Note) {
        selected = note
        NotePlayer.shared.play(note.midi, duration: 0.6)
    }

    private func index(of note: ScoreFollow.Note?) -> Int? {
        guard let note else { return nil }
        return own.reading.notes.firstIndex { abs($0.beat - note.beat) < 0.001 && $0.midi == note.midi && abs($0.x - note.head.minX) < 0.01 && abs($0.y - note.head.minY) < 0.01 }
    }

    private func edit(_ change: (inout ScoreReading.Note) -> Void) {
        guard let i = index(of: selected) else { return }
        change(&own.reading.notes[i])
        let n = own.reading.notes[i]
        draw()
        selected = score?.visits.flatMap(\.notes).first { $0.midi == n.midi && abs($0.beat - n.beat) < 0.001 && abs($0.head.minY - n.y) < 0.01 }
    }

    private func change(_ step: Int) {
        edit { $0.midi = min(108, max(21, $0.midi + step)) }
        if let selected { NotePlayer.shared.play(selected.midi, duration: 0.6) }
    }

    private func otherHand() { edit { $0.left.toggle() } }

    private func remove() {
        guard let i = index(of: selected) else { return }
        own.reading.notes.remove(at: i)
        selected = nil
        draw()
    }

    private func finish() {
        if own.reading != original {
            own.reading.revision += 1
            try? own.save()
        }
        NotificationCenter.default.post(name: .scoreCorrected, object: own.pieceID)
        onDone()
    }
}

/// Escáner de documentos del iPhone: endereza la hoja y le quita las sombras
struct DocumentScanner: UIViewControllerRepresentable {
    let onFinish: ([UIImage]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let onFinish: ([UIImage]) -> Void
        init(onFinish: @escaping ([UIImage]) -> Void) { self.onFinish = onFinish }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            onFinish((0..<scan.pageCount).map { scan.imageOfPage(at: $0) })
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) { onFinish([]) }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) { onFinish([]) }
    }
}
