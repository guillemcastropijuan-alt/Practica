import PDFKit
import SwiftUI

struct BundledScoreViewer: View {
    let url: URL?
    let title: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if let url {
                    PDFKitView(url: url, kind: .pdf).ignoresSafeArea(edges: .bottom)
                } else {
                    ContentUnavailableView(L("Partitura no disponible"), systemImage: "doc")
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Cerrar")) { dismiss() }
                }
            }
        }
    }
}

struct LibraryCreditsView: View {
    var body: some View {
        List {
            Section {
                Text(L("Las partituras de la biblioteca vienen de dos sitios. Unas, de Mutopia Project (mutopiaproject.org), una biblioteca de partituras libres hecha por voluntarios. Otras, de obras sin derechos de autor que voluntarios transcribieron en MuseScore y dejaron en dominio público, reunidas en la colección PDMX (Long, Novack, Berg-Kirkpatrick y McAuley, 2024; CC BY 4.0); las hemos grabado de nuevo con Verovio y su fuente Leipzig (SIL OFL 1.1). Cada partitura es de dominio público o tiene una licencia Creative Commons Reconocimiento (CC BY) o Reconocimiento-CompartirIgual (CC BY-SA), que permiten copiarlas y distribuirlas citando la fuente. Hemos vuelto a maquetar algunas y les hemos añadido la digitación y el pedal que se ven en la app; esos cambios se comparten con la misma licencia. Las canciones populares son de dominio público y los arreglos son nuestros. El audio se genera en la app a partir de las propias partituras (misma licencia que cada una) y el sonido de piano «Upright Piano KW» de FreePats (dominio público, CC0). El bajo, las cuerdas y la batería de la banda son de Fluid (R3) GM, de Frank Wen (© 2000-2002, 2008), con licencia MIT. Las clases y los tempos son de Práctica."))
                    .font(.subheadline)
            }
            ForEach(LibraryLevel.allCases) { level in
                Section(level.title) {
                    ForEach(LibraryCatalog.all.filter { $0.level == level && $0.family == nil }) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title).font(.subheadline)
                            Text([item.composer, item.editor.map { L("edición de {0}", $0) } ?? "", item.license, item.mutopiaID].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Section {
                Link(L("Licencia CC BY-SA 4.0"), destination: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/deed.\(Language.code == "pt" ? "pt-br" : Language.code)")!)
                Link(L("Licencia CC BY 4.0"), destination: URL(string: "https://creativecommons.org/licenses/by/4.0/deed.\(Language.code == "pt" ? "pt-br" : Language.code)")!)
                Link(L("Mutopia Project"), destination: URL(string: "https://www.mutopiaproject.org")!)
                Link(L("Colección PDMX"), destination: URL(string: "https://zenodo.org/records/15571083")!)
                Link(L("Verovio y fuente Leipzig"), destination: URL(string: "https://www.verovio.org")!)
                Link(L("FreePats"), destination: URL(string: "https://freepats.zenvoid.org")!)
                Link(L("Licencia MIT (Fluid R3)"), destination: URL(string: "https://opensource.org/license/mit")!)
                Link(L("Fuente musical Bravura (SIL OFL 1.1)"), destination: URL(string: "https://github.com/steinbergmedia/bravura")!)
            }
        }
        .navigationTitle(L("Créditos"))
    }
}

/// Reproductor de la obra: play, posición, velocidad y manos
struct ListenControls: View {
    @Environment(ScorePlayer.self) private var player
    let item: LibraryPiece

    var body: some View {
        let current = player.isCurrent(item.id)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                Button {
                    player.toggle(item.id)
                } label: {
                    Image(systemName: current && player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                VStack(alignment: .leading, spacing: 2) {
                    Text(current && player.isPlaying ? L("Sonando") : L("Escuchar")).font(.headline)
                    Text(current ? "\(Fmt.clock(player.position)) / \(Fmt.clock(player.duration))" : L("Piano · {0} % de velocidad", Int(player.rate * 100)))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if current {
                    Button {
                        player.stop()
                    } label: {
                        Image(systemName: "stop.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            if current && player.duration > 0 {
                Slider(value: Binding(get: { player.position }, set: { player.seek(to: $0) }),
                       in: 0...max(1, player.duration))
            }
            Picker(L("Velocidad"), selection: Binding(get: { player.rate }, set: { player.setRate($0) })) {
                Text("50 %").tag(Float(0.5))
                Text("75 %").tag(Float(0.75))
                Text("100 %").tag(Float(1))
                Text("125 %").tag(Float(1.25))
            }
            .pickerStyle(.segmented)
            if current && player.hasSeparateHands {
                HStack {
                    Toggle(L("Derecha"), isOn: Binding(get: { player.rightHandOn },
                                                     set: { player.setHands(right: $0, left: player.leftHandOn) }))
                    Toggle(L("Izquierda"), isOn: Binding(get: { player.leftHandOn },
                                                       set: { player.setHands(right: player.rightHandOn, left: $0) }))
                }
                .toggleStyle(.button)
                .buttonStyle(.borderless)
                .font(.subheadline)
            }
            if let error = player.errorText, player.currentID == nil || current {
                Text(error).font(.caption).foregroundStyle(.red)
            }
        }
        .padding(.vertical, 4)
    }
}
