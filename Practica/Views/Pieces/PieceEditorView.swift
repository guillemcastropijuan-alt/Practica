import SwiftUI

struct PieceEditorView: View {
    let original: Piece?
    @State private var piece: Piece
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    init(piece: Piece?) {
        original = piece
        _piece = State(initialValue: piece ?? Piece(title: ""))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Título", text: $piece.title)
                    TextField("Compositor", text: $piece.composer)
                }
                Section("Estado") {
                    Picker("Estado", selection: $piece.status) {
                        ForEach(PieceStatus.allCases) { s in
                            Label(s.title, systemImage: s.symbol).tag(s)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section("Notas") {
                    TextField("Digitación, dudas, objetivos…", text: $piece.notes, axis: .vertical)
                        .lineLimit(3...10)
                }
            }
            .navigationTitle(original == nil ? "Nueva pieza" : "Editar pieza")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { save() }
                        .bold()
                        .disabled(piece.title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        var p = piece
        p.title = p.title.trimmingCharacters(in: .whitespacesAndNewlines)
        p.composer = p.composer.trimmingCharacters(in: .whitespacesAndNewlines)
        if original == nil { store.addPiece(p) } else { store.updatePiece(p) }
        dismiss()
    }
}
