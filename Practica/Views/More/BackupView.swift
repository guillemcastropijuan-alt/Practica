import SwiftUI
import UniformTypeIdentifiers

struct ExportItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct BackupView: View {
    @Environment(Store.self) private var store
    @State private var backups: [BackupFile] = []
    @State private var exportItem: ExportItem?
    @State private var showImporter = false
    @State private var candidate: ImportCandidate?
    @State private var info: String?
    @State private var working = false
    @State private var recordingsSize: Int64 = 0
    @State private var scoresSize: Int64 = 0

    var body: some View {
        List {
            if let error = store.lastSaveError {
                Section {
                    Label("Error al guardar: \(error)", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    if BackupManager.makeBackupNow(label: "manual") != nil {
                        info = "Copia hecha."
                    } else {
                        info = "Aún no hay datos que copiar."
                    }
                    reload()
                } label: {
                    Label("Hacer una copia ahora", systemImage: "doc.on.doc")
                }
                Button {
                    exportAll()
                } label: {
                    HStack {
                        Label("Exportar copia completa…", systemImage: "square.and.arrow.up")
                        if working { Spacer(); ProgressView() }
                    }
                }
                .disabled(working)
                Button {
                    exportCSV()
                } label: {
                    Label("Exportar sesiones a Excel (CSV)…", systemImage: "tablecells")
                }
                .disabled(store.data.sessions.isEmpty)
                Button {
                    showImporter = true
                } label: {
                    Label("Restaurar desde Archivos…", systemImage: "arrow.counterclockwise")
                }
            } footer: {
                Text("Cada día se guarda una copia automática en Archivos › En mi iPhone › Práctica › Copias de seguridad (las últimas 30). La copia completa incluye también las grabaciones y las partituras: guárdala en iCloud Drive o en tu ordenador. Si borras la app, se borra todo lo que hay dentro, así que exporta antes una copia completa.")
            }

            Section("Copias automáticas") {
                if backups.isEmpty {
                    Text("Aún no hay copias.").foregroundStyle(.secondary)
                }
                ForEach(backups) { b in
                    Button {
                        prepare(b.url)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(b.url.deletingPathExtension().lastPathComponent).foregroundStyle(.primary)
                                Text("\(Fmt.dayTitle(b.date)), \(Fmt.time(b.date))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(Fmt.bytes(b.size)).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("Espacio") {
                LabeledContent("Sesiones", value: "\(store.data.sessions.count)")
                LabeledContent("Piezas", value: "\(store.data.pieces.count)")
                LabeledContent("Grabaciones", value: "\(store.data.recordings.count) · \(Fmt.bytes(recordingsSize))")
                LabeledContent("Partituras", value: Fmt.bytes(scoresSize))
            }
        }
        .navigationTitle("Copias de seguridad")
        .onAppear(perform: reload)
        .sheet(item: $exportItem) { item in
            DocumentExporter(url: item.url) { saved in
                exportItem = nil
                if saved { info = "Copia completa guardada." }
            }
            .ignoresSafeArea()
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.folder, .json]) { result in
            switch result {
            case .success(let url): prepare(url)
            case .failure(let error): info = error.localizedDescription
            }
        }
        .confirmationDialog("¿Restaurar esta copia?", isPresented: candidateBinding, titleVisibility: .visible,
                            presenting: candidate) { c in
            Button("Restaurar", role: .destructive) {
                store.restore(c)
                info = "Datos restaurados."
                reload()
            }
        } message: { c in
            Text("La copia tiene \(c.data.pieces.count) piezas, \(c.data.sessions.count) sesiones y \(c.data.recordings.count) grabaciones. Sustituirá tus datos actuales; antes se guarda una copia de lo que tienes ahora.")
        }
        .alert("Copias de seguridad", isPresented: infoBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(info ?? "")
        }
    }

    private func reload() {
        backups = BackupManager.list()
        recordingsSize = Paths.folderSize(Paths.recordings)
        scoresSize = Paths.folderSize(Paths.scores)
    }

    private func exportAll() {
        store.saveNow()
        let data = store.data
        working = true
        Task {
            let result = await Task.detached(priority: .userInitiated) { () -> Result<URL, Error> in
                Result { try BackupManager.makeFullExport(of: data) }
            }.value
            working = false
            switch result {
            case .success(let url): exportItem = ExportItem(url: url)
            case .failure(let error): info = "No se ha podido preparar la copia: \(error.localizedDescription)"
            }
        }
    }

    private func exportCSV() {
        do {
            let url = try BackupManager.makeCSV(of: store.data) { store.title(for: $0) }
            exportItem = ExportItem(url: url)
        } catch {
            info = "No se ha podido crear el CSV: \(error.localizedDescription)"
        }
    }

    private func prepare(_ url: URL) {
        working = true
        Task {
            let result = await Task.detached(priority: .userInitiated) { () -> Result<ImportCandidate, Error> in
                Result { try BackupManager.prepareImport(from: url) }
            }.value
            working = false
            switch result {
            case .success(let c): candidate = c
            case .failure(let error): info = error.localizedDescription
            }
        }
    }

    private var candidateBinding: Binding<Bool> {
        Binding(get: { candidate != nil }, set: { if !$0 { candidate = nil } })
    }

    private var infoBinding: Binding<Bool> {
        Binding(get: { info != nil }, set: { if !$0 { info = nil } })
    }
}

/// Guardar una carpeta o archivo donde elijas (Archivos, iCloud Drive…)
struct DocumentExporter: UIViewControllerRepresentable {
    let url: URL
    let onFinish: (Bool) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onFinish: (Bool) -> Void

        init(onFinish: @escaping (Bool) -> Void) {
            self.onFinish = onFinish
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            onFinish(true)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            onFinish(false)
        }
    }
}
