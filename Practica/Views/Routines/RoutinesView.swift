import SwiftUI

struct RoutinesView: View {
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    @Environment(UIState.self) private var ui
    @State private var editing: Routine?
    @State private var creating = false
    @State private var paywall: ProFeature?
    @State private var toDelete: Routine?

    var body: some View {
        List {
            Section {
                ForEach(store.data.routines) { routine in
                    HStack(spacing: 12) {
                        Button {
                            editing = routine
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(routine.name).foregroundStyle(.primary)
                                Text(routine.blocks.map(\.title).joined(separator: " · "))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                                Text("\(routine.blocks.count) bloques · \(routine.totalMinutes) min")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            start(routine)
                        } label: {
                            Image(systemName: "play.circle.fill").font(.system(size: 32))
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.accentColor)
                        .disabled(routine.blocks.isEmpty || store.activeSession != nil)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            toDelete = routine
                        } label: {
                            Label("Borrar", systemImage: "trash")
                        }
                    }
                }
            } footer: {
                Text("Una rutina divide la práctica en bloques con su tiempo (calentamiento, escalas, repertorio…). Al acabar cada bloque suena un aviso.")
            }
        }
        .overlay {
            if store.data.routines.isEmpty {
                ContentUnavailableView("Sin rutinas", systemImage: "list.bullet.rectangle",
                                       description: Text("Crea una rutina con el botón +."))
            }
        }
        .navigationTitle("Rutinas")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if !pro.canUse(.unlimitedRoutines) && store.data.routines.count >= FreeLimits.routines {
                        paywall = .unlimitedRoutines
                    } else {
                        creating = true
                    }
                } label: {
                    Label("Nueva rutina", systemImage: "plus")
                }
            }
        }
        .sheet(item: $editing) { RoutineEditorView(routine: $0, isNew: false) }
        .sheet(isPresented: $creating) {
            RoutineEditorView(routine: Routine(name: "", blocks: [RoutineBlock(title: "Calentamiento", minutes: 5)]), isNew: true)
        }
        .sheet(item: $paywall) { PaywallView(highlight: $0) }
        .confirmationDialog("¿Borrar esta rutina?", isPresented: deleteBinding, titleVisibility: .visible,
                            presenting: toDelete) { r in
            Button("Borrar \(r.name)", role: .destructive) { store.deleteRoutine(r.id) }
        }
    }

    private func start(_ routine: Routine) {
        store.startSession(routine: routine)
        ui.showLiveSession = true
    }

    private var deleteBinding: Binding<Bool> {
        Binding(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } })
    }
}

struct RoutineEditorView: View {
    @State var routine: Routine
    let isNew: Bool
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nombre de la rutina", text: $routine.name)
                }
                Section {
                    ForEach($routine.blocks) { $block in
                        RoutineBlockRow(block: $block)
                    }
                    .onDelete { routine.blocks.remove(atOffsets: $0) }
                    .onMove { routine.blocks.move(fromOffsets: $0, toOffset: $1) }
                    Button {
                        routine.blocks.append(RoutineBlock(title: "", minutes: 10))
                    } label: {
                        Label("Añadir bloque", systemImage: "plus.circle")
                    }
                } header: {
                    HStack {
                        Text("Bloques")
                        Spacer()
                        EditButton().font(.caption)
                    }
                } footer: {
                    Text("Total: \(routine.totalMinutes) min. Pulsa Editar para cambiar el orden.")
                }
            }
            .navigationTitle(isNew ? "Nueva rutina" : "Editar rutina")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { save() }
                        .bold()
                        .disabled(routine.name.trimmingCharacters(in: .whitespaces).isEmpty || routine.blocks.isEmpty)
                }
            }
        }
    }

    private func save() {
        var r = routine
        r.name = r.name.trimmingCharacters(in: .whitespacesAndNewlines)
        for i in r.blocks.indices where r.blocks[i].title.trimmingCharacters(in: .whitespaces).isEmpty {
            r.blocks[i].title = store.piece(r.blocks[i].pieceID)?.title ?? "Bloque \(i + 1)"
        }
        if isNew { store.addRoutine(r) } else { store.updateRoutine(r) }
        dismiss()
    }
}

struct RoutineBlockRow: View {
    @Environment(Store.self) private var store
    @Binding var block: RoutineBlock

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField("Nombre del bloque (p. ej. Escalas)", text: $block.title)
                .font(.headline)
            Stepper(value: $block.minutes, in: 1...180) {
                LabeledContent("Duración", value: "\(block.minutes) min")
            }
            Picker("Pieza", selection: $block.pieceID) {
                Text("Ninguna").tag(UUID?.none)
                ForEach(store.visiblePieces) { Text($0.title).tag(Optional($0.id)) }
            }
        }
        .padding(.vertical, 2)
    }
}
