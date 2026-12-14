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

    private let suggestions = [
        "¿Cómo paso el pulgar en la escala?",
        "¿Cómo muevo la mano en un arpegio?",
        "¿Cómo practico con las manos juntas?",
        "¿Qué es un acorde y cómo se forma?",
        "Me duele la muñeca al tocar",
        "¿Cuánto tengo que practicar al día?",
    ]

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        header
                        if engine.messages.isEmpty {
                            Text("Prueba con:")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            FlowLayout(spacing: 8) {
                                ForEach(suggestions, id: \.self) { s in
                                    Button { send(s) } label: {
                                        Text(s)
                                            .font(.subheadline)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(Theme.card, in: Capsule())
                                            .overlay(Capsule().stroke(Theme.purple.opacity(0.3)))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        ForEach(engine.messages) { message in
                            bubble(message).id(message.id)
                        }
                        if engine.thinking {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("El profe está pensando…").font(.subheadline).foregroundStyle(.secondary)
                            }
                            .id("thinking")
                        }
                    }
                    .padding(16)
                }
                .onChange(of: engine.messages.count) {
                    if let last = engine.messages.last?.id {
                        withAnimation { proxy.scrollTo(last, anchor: .bottom) }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { inputBar }
            .task {
                if let demoQuestion, engine.messages.isEmpty { await engine.ask(demoQuestion) }
            }
            .themedBackground()
            .navigationTitle("Pregúntale al profe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: engine.status.available ? "sparkles" : "book.fill")
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Theme.purple, in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(engine.status.available ? "IA de Apple en tu iPhone" : "Modo sin IA")
                    .font(.headline)
                    .foregroundStyle(Theme.purpleDark)
                Text(engine.status.available
                     ? "Responde dentro del iPhone, sin internet. Puede equivocarse: si algo no cuadra, mira la lección."
                     : engine.status.reason)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .softCard()
    }

    private func bubble(_ message: TutorEngine.Message) -> some View {
        HStack {
            if message.fromUser { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 6) {
                Text(message.text)
                    .font(.body)
                    .foregroundStyle(message.fromUser ? Color.white : Color.primary)
                    .textSelection(.enabled)
                if !message.sources.isEmpty {
                    Text("De: " + message.sources.joined(separator: ", "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .background(message.fromUser ? Theme.purple : Theme.card,
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            if !message.fromUser { Spacer(minLength: 40) }
        }
    }

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("Escribe tu duda…", text: $input, axis: .vertical)
                .lineLimit(1...4)
                .focused($focused)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .submitLabel(.send)
                .onSubmit { send(input) }
            Button { send(input) } label: {
                Image(systemName: "arrow.up")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(input.isEmpty || engine.thinking ? Color.gray : Theme.purple, in: Circle())
            }
            .disabled(input.isEmpty || engine.thinking)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.bar)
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
