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
                                Text(L("{0} bloques · {1} min", routine.blocks.count, routine.totalMinutes))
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
                            Label(L("Borrar"), systemImage: "trash")
                        }
                    }
                }
            } footer: {
                Text(L("Una rutina divide la práctica en bloques con su tiempo (calentamiento, escalas, repertorio…). Al acabar cada bloque suena un aviso."))
            }
        }
        .overlay {
            if store.data.routines.isEmpty {
                ContentUnavailableView(L("Sin rutinas"), systemImage: "list.bullet.rectangle",
                                       description: Text(L("Crea una rutina con el botón +.")))
            }
        }
        .navigationTitle(L("Rutinas"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if !pro.canUse(.unlimitedRoutines) && store.data.routines.count >= FreeLimits.routines {
                        paywall = .unlimitedRoutines
                    } else {
                        creating = true
                    }
                } label: {
                    Label(L("Nueva rutina"), systemImage: "plus")
                }
            }
        }
        .sheet(item: $editing) { RoutineEditorView(routine: $0, isNew: false) }
        .sheet(isPresented: $creating) {
            RoutineEditorView(routine: Routine(name: "", blocks: [RoutineBlock(title: L("Calentamiento"), minutes: 5)]), isNew: true)
        }
        .sheet(item: $paywall) { PaywallView(highlight: $0) }
        .confirmationDialog(L("¿Borrar esta rutina?"), isPresented: deleteBinding, titleVisibility: .visible,
                            presenting: toDelete) { r in
            Button(L("Borrar {0}", r.name), role: .destructive) { store.deleteRoutine(r.id) }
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
                    TextField(L("Nombre de la rutina"), text: $routine.name)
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
                        Label(L("Añadir bloque"), systemImage: "plus.circle")
                    }
                } header: {
                    HStack {
                        Text(L("Bloques"))
                        Spacer()
                        EditButton().font(.caption)
                    }
                } footer: {
                    Text(L("Total: {0} min. Pulsa Editar para cambiar el orden.", routine.totalMinutes))
                }
            }
            .navigationTitle(isNew ? L("Nueva rutina") : L("Editar rutina"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Cancelar")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Guardar")) { save() }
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
            r.blocks[i].title = store.piece(r.blocks[i].pieceID)?.title ?? L("Bloque {0}", i + 1)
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
            TextField(L("Nombre del bloque (p. ej. Escalas)"), text: $block.title)
                .font(.headline)
            Stepper(value: $block.minutes, in: 1...180) {
                LabeledContent(L("Duración"), value: L("{0} min", block.minutes))
            }
            Picker(L("Pieza"), selection: $block.pieceID) {
                Text(L("Ninguna")).tag(UUID?.none)
                ForEach(store.visiblePieces) { Text($0.title).tag(Optional($0.id)) }
            }
        }
        .padding(.vertical, 2)
    }
}
