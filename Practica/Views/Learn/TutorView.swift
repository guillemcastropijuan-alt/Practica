import SwiftUI

/// Chat con el profe: dudas de técnica, teoría y práctica
struct TutorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var engine: TutorEngine
    @State private var input = ""
    @FocusState private var focused: Bool

    private let demoQuestion: String?

    init(context: String? = nil, demoQuestion: String? = nil) {
        _engine = State(initialValue: TutorEngine(context: context))
        self.demoQuestion = demoQuestion
    }

    @State private var lesson: FoundationLesson?

    private let suggestions = [
        "¿Cómo paso el pulgar?",
        "¿Qué es un compás?",
        "¿Qué es el pedal?",
        "¿Cómo junto las manos?",
        "Me duele la muñeca al tocar",
        "¿Qué es un acorde?",
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                RoundIconButton(symbol: "xmark", label: "Cerrar") { dismiss() }
                Text("Pregúntale al profe").heavy(.title3).frame(maxWidth: .infinity).accessibilityAddTraits(.isHeader)
                Color.clear.frame(width: 44, height: 44)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        if engine.messages.isEmpty { welcome }
                        ForEach(engine.messages) { message in
                            bubble(message).id(message.id)
                        }
                        if engine.thinking {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("Pensando…").strong(.headline).foregroundStyle(Theme.grey)
                            }
                        }
                    }
                    .padding(20)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: engine.messages.count) {
                    if let last = engine.messages.last?.id {
                        withAnimation { proxy.scrollTo(last, anchor: .top) }
                    }
                }
            }
            bottomBar
        }
        .fontDesign(.rounded)
        .foregroundStyle(Theme.ink)
        .background(Theme.background.ignoresSafeArea())
        .task {
            if let demoQuestion, engine.messages.isEmpty { await engine.ask(demoQuestion) }
        }
        .fullScreenCover(item: $lesson) { FoundationLessonView(lesson: $0).fontDesign(.rounded) }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("¿Qué duda tienes?").heavy(.title2)
            Text(engine.status.available
                 ? "Respondo dentro de tu iPhone, sin internet y solo de música. Me puedo equivocar: si algo no te cuadra, mira la lección."
                 : "Respondo solo de música, con lo que hay en las lecciones. \(engine.status.reason)")
                .strong(.callout)
                .foregroundStyle(Theme.grey)
        }
    }

    @ViewBuilder
    private func bubble(_ message: TutorEngine.Message) -> some View {
        if message.fromUser {
            Text(message.text)
                .strong(.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 13)
                .background(Theme.violet, in: UnevenRoundedRectangle(topLeadingRadius: 22, bottomLeadingRadius: 22, bottomTrailingRadius: 6, topTrailingRadius: 22, style: .continuous))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.leading, 50)
        } else {
            let related = Self.lesson(for: message)
            VStack(alignment: .leading, spacing: 14) {
                if let clip = related.flatMap(Self.clip) {
                    HandStage(clip: clip, beat: min(clip.length * 0.4, 2.7), height: 190, showFalling: false)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                Text(message.text)
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .lineSpacing(3)
                    .textSelection(.enabled)
                if let related {
                    Button("Practicarlo ahora") { lesson = related }
                        .buttonStyle(KeyButtonStyle(tone: .red, height: 52, font: .headline))
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .keyShape(.white, radius: 22, edge: 6)
        }
    }

    /// La lección de la que sale la respuesta
    private static func lesson(for message: TutorEngine.Message) -> FoundationLesson? {
        message.sources.lazy.compactMap { source in Store.allLessons.first { $0.title == source } }.first
    }

    private static func clip(_ lesson: FoundationLesson) -> HandClip? {
        for page in lesson.pages {
            if case .hands(let clip) = page.visual { return clip }
        }
        return nil
    }

    private var bottomBar: some View {
        VStack(spacing: 14) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(suggestions, id: \.self) { s in
                        Button(s) { send(s) }
                            .buttonStyle(KeyButtonStyle(tone: .white, height: 46, radius: 16, font: .subheadline, fill: false))
                            .disabled(engine.thinking)
                    }
                }
                .padding(.horizontal, 20)
            }
            HStack(spacing: 10) {
                TextField("Escribe tu duda de música", text: $input, axis: .vertical)
                    .lineLimit(1...4)
                    .strong(.callout)
                    .focused($focused)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.cardEdge, lineWidth: 2))
                    .submitLabel(.send)
                    .onSubmit { send(input) }
                Button { send(input) } label: { Image(systemName: "arrow.up") }
                    .buttonStyle(KeyButtonStyle(tone: .red, height: 48, radius: 16, font: .headline))
                    .frame(width: 54)
                    .disabled(input.isEmpty || engine.thinking)
                    .accessibilityLabel("Enviar")
            }
            .padding(.horizontal, 20)
        }
        .padding(.vertical, 12)
    }

    private func send(_ text: String) {
        let q = text
        input = ""
        Task { await engine.ask(q) }
    }
}

/// Botón para abrir el profe desde cualquier pantalla
struct AskTutorButton: View {
    var context: String? = nil
    @State private var show = false

    var body: some View {
        Button { show = true } label: {
            Label("Pregúntale al profe", systemImage: "bubble.left.and.text.bubble.right.fill")
        }
        .sheet(isPresented: $show) { TutorView(context: context) }
    }
}
