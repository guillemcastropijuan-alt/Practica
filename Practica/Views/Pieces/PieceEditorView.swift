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
                    TextField(L("Título"), text: $piece.title)
                    TextField(L("Compositor"), text: $piece.composer)
                }
                Section(L("Estado")) {
                    Picker(L("Estado"), selection: $piece.status) {
                        ForEach(PieceStatus.allCases) { s in
                            Label(s.title, systemImage: s.symbol).tag(s)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section(L("Notas")) {
                    TextField(L("Digitación, dudas, objetivos…"), text: $piece.notes, axis: .vertical)
                        .lineLimit(3...10)
                }
            }
            .navigationTitle(original == nil ? L("Nueva pieza") : L("Editar pieza"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Cancelar")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Guardar")) { save() }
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
