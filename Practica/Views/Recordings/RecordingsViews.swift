import SwiftUI

struct RecordingRow: View {
    @Environment(Store.self) private var store
    @Environment(RecordingPlayer.self) private var player
    let recording: Recording

    var body: some View {
        let isCurrent = player.currentID == recording.id
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Button {
                    player.toggle(recording)
                } label: {
                    Image(systemName: isCurrent && player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 2) {
                    Text(displayTitle).lineLimit(1)
                    Text("\(Fmt.shortDay(recording.createdAt)), \(Fmt.time(recording.createdAt)) · \(Fmt.clock(recording.duration))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if recording.favorite {
                    Image(systemName: "star.fill").foregroundStyle(.yellow).font(.caption)
                }
            }
            if isCurrent {
                HStack(spacing: 8) {
                    Text(Fmt.clock(player.position)).font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                    Slider(value: positionBinding, in: 0...max(1, player.duration))
                    Text(Fmt.clock(player.duration)).font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var displayTitle: String {
        if !recording.title.isEmpty { return recording.title }
        return store.piece(recording.pieceID)?.title ?? L("Grabación")
    }

    private var positionBinding: Binding<Double> {
        Binding(get: { player.position }, set: { player.seek(to: $0) })
    }
}

struct RecordingsView: View {
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    @Environment(RecordingPlayer.self) private var player
    @State private var filterPiece: UUID?
    @State private var onlyFavorites = false
    @State private var editing: Recording?
    @State private var toDelete: Recording?
    @State private var showRecorder = false
    @State private var paywall: ProFeature?

    var body: some View {
        List {
            if !pro.isPro {
                Section {
                    Text(L("Versión gratis: {0} de {1} grabaciones.", store.data.recordings.count, FreeLimits.recordings))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            ForEach(filtered) { rec in
                RecordingRow(recording: rec)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            toDelete = rec
                        } label: {
                            Label(L("Borrar"), systemImage: "trash")
                        }
                        Button {
                            editing = rec
                        } label: {
                            Label(L("Editar"), systemImage: "pencil")
                        }
                        .tint(.blue)
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            var r = rec
                            r.favorite.toggle()
                            store.updateRecording(r)
                        } label: {
                            Label(rec.favorite ? L("Quitar") : L("Favorita"), systemImage: rec.favorite ? "star.slash" : "star")
                        }
                        .tint(.yellow)
                    }
                    .contextMenu {
                        Button {
                            editing = rec
                        } label: {
                            Label(L("Editar"), systemImage: "pencil")
                        }
                        ShareLink(item: rec.url) {
                            Label(L("Compartir"), systemImage: "square.and.arrow.up")
                        }
                        Button(role: .destructive) {
                            toDelete = rec
                        } label: {
                            Label(L("Borrar"), systemImage: "trash")
                        }
                    }
            }
        }
        .overlay {
            if filtered.isEmpty {
                ContentUnavailableView(L("Sin grabaciones"), systemImage: "waveform",
                                       description: Text(L("Graba durante una sesión o con el botón +. Se guardan en Archivos › Práctica › Grabaciones.")))
            }
        }
        .navigationTitle(L("Grabaciones"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Toggle(L("Solo favoritas"), isOn: $onlyFavorites)
                    Picker(L("Pieza"), selection: $filterPiece) {
                        Text(L("Todas las piezas")).tag(UUID?.none)
                        ForEach(store.visiblePieces) { Text($0.title).tag(Optional($0.id)) }
                    }
                } label: {
                    Label(L("Filtrar"), systemImage: "line.3.horizontal.decrease.circle")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if !pro.canUse(.unlimitedRecordings) && store.data.recordings.count >= FreeLimits.recordings {
                        paywall = .unlimitedRecordings
                    } else {
                        showRecorder = true
                    }
                } label: {
                    Label(L("Grabar"), systemImage: "plus")
                }
            }
        }
        .sheet(item: $editing) { RecordingEditSheet(recording: $0) }
        .sheet(isPresented: $showRecorder) { RecorderSheet(pieceID: filterPiece) }
        .sheet(item: $paywall) { PaywallView(highlight: $0) }
        .confirmationDialog(L("¿Borrar esta grabación?"), isPresented: deleteBinding, titleVisibility: .visible,
                            presenting: toDelete) { rec in
            Button(L("Borrar grabación"), role: .destructive) {
                if player.currentID == rec.id { player.stop() }
                store.deleteRecording(rec.id)
            }
        } message: { _ in
            Text(L("Se borra el archivo de audio. No se puede deshacer."))
        }
    }

    private var filtered: [Recording] {
        store.data.recordings.filter { rec in
            (filterPiece == nil || rec.pieceID == filterPiece) && (!onlyFavorites || rec.favorite)
        }
    }

    private var deleteBinding: Binding<Bool> {
        Binding(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } })
    }
}

struct RecordingEditSheet: View {
    @State var recording: Recording
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(L("Título"), text: $recording.title)
                    Picker(L("Pieza"), selection: $recording.pieceID) {
                        Text(L("Ninguna")).tag(UUID?.none)
                        ForEach(store.visiblePieces) { Text($0.title).tag(Optional($0.id)) }
                    }
                    Toggle(L("Favorita"), isOn: $recording.favorite)
                }
                Section(L("Notas")) {
                    TextField(L("Qué se oye bien, qué corregir…"), text: $recording.notes, axis: .vertical)
                        .lineLimit(3...10)
                }
                Section {
                    LabeledContent(L("Duración"), value: Fmt.clock(recording.duration))
                    LabeledContent(L("Fecha"), value: "\(Fmt.dayTitle(recording.createdAt)), \(Fmt.time(recording.createdAt))")
                    LabeledContent(L("Archivo"), value: recording.fileName)
                }
            }
            .navigationTitle(L("Grabación"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Cancelar")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Guardar")) {
                        store.updateRecording(recording)
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}

/// Grabar fuera de una sesión
struct RecorderSheet: View {
    let pieceID: UUID?
    @Environment(Store.self) private var store
    @Environment(RecorderService.self) private var recorder
    @Environment(\.dismiss) private var dismiss
    @State private var micDenied = false
    @State private var startedAt: Date?

    var body: some View {
        NavigationStack {
            VStack(spacing: 28) {
                Spacer()
                Text(store.piece(pieceID)?.title ?? L("Grabación"))
                    .font(.title2.weight(.semibold))
                Text(Fmt.clock(recorder.elapsed))
                    .font(.system(size: 56, weight: .thin, design: .rounded))
                    .monospacedDigit()
                GeometryReader { geo in
                    Capsule().fill(Color.red.opacity(0.15))
                        .overlay(alignment: .leading) {
                            Capsule().fill(Color.red)
                                .frame(width: geo.size.width * CGFloat(recorder.level))
                        }
                }
                .frame(height: 8)
                .padding(.horizontal, 40)
                .opacity(recorder.isRecording ? 1 : 0.3)

                Button {
                    toggle()
                } label: {
                    ZStack {
                        Circle().stroke(Color.secondary.opacity(0.4), lineWidth: 4).frame(width: 84, height: 84)
                        if recorder.isRecording {
                            RoundedRectangle(cornerRadius: 8).fill(Color.red).frame(width: 34, height: 34)
                        } else {
                            Circle().fill(Color.red).frame(width: 68, height: 68)
                        }
                    }
                }
                .buttonStyle(.plain)

                if let last = recorder.lastSaved, let startedAt, last.createdAt >= startedAt {
                    RecordingRow(recording: last)
                        .card()
                        .padding(.horizontal)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity)
            .background(Color(.systemGroupedBackground))
            .navigationTitle(L("Grabar"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Listo")) {
                        if recorder.isRecording { recorder.stop() }
                        dismiss()
                    }
                }
            }
            .alert(L("Micrófono desactivado"), isPresented: $micDenied) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(L("Para grabar, activa el micrófono en Ajustes › Privacidad y seguridad › Micrófono › Práctica."))
            }
        }
        .interactiveDismissDisabled(recorder.isRecording)
    }

    private func toggle() {
        if recorder.isRecording {
            recorder.stop()
            return
        }
        if startedAt == nil { startedAt = Date().addingTimeInterval(-1) }
        let title = store.piece(pieceID)?.title ?? ""
        let sessionID = store.activeSession?.id
        Task {
            let ok = await recorder.start(title: title, pieceID: pieceID, sessionID: sessionID)
            if !ok && recorder.permissionDenied { micDenied = true }
        }
    }
}
