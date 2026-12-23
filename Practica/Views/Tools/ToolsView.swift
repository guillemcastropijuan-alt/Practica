import SwiftUI

/// Herramientas: metrónomo, grabadora, grabaciones y rutinas
struct ToolsView: View {
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    @State private var showRecorder = false
    @State private var paywall: ProFeature?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        NavigationLink {
                            MetronomeControls().background(Theme.background).navigationTitle("Metrónomo")
                        } label: {
                            ToolTile(title: "Metrónomo", subtitle: "\(store.settings.metronome.bpm) BPM",
                                     systemImage: "metronome.fill", color: Theme.purple)
                        }
                        Button {
                            if !pro.canUse(.unlimitedRecordings) && store.data.recordings.count >= FreeLimits.recordings {
                                paywall = .unlimitedRecordings
                            } else {
                                showRecorder = true
                            }
                        } label: {
                            ToolTile(title: "Grabar", subtitle: "Escúchate", systemImage: "record.circle",
                                     color: Theme.levelColor(.advanced))
                        }
                        NavigationLink {
                            RecordingsView().themedBackground()
                        } label: {
                            ToolTile(title: "Grabaciones", subtitle: "\(store.data.recordings.count) guardadas",
                                     systemImage: "waveform", color: Theme.levelColor(.elementary))
                        }
                        NavigationLink {
                            RoutinesView().themedBackground()
                        } label: {
                            ToolTile(title: "Rutinas", subtitle: "\(store.data.routines.count) creadas",
                                     systemImage: "list.bullet.rectangle", color: Theme.green)
                        }
                        NavigationLink {
                            TrainersView().themedBackground()
                        } label: {
                            ToolTile(title: "Entrenadores", subtitle: "Lectura y oído en 1 min",
                                     systemImage: "dumbbell.fill", color: Theme.levelColor(.intermediate))
                        }
                        NavigationLink {
                            NoteFinderView()
                        } label: {
                            ToolTile(title: "¿Qué nota es?", subtitle: "Toca y te la dibuja",
                                     systemImage: "waveform.badge.magnifyingglass", color: Theme.green)
                        }
                        NavigationLink {
                            WarmupView()
                        } label: {
                            ToolTile(title: "Calentamiento", subtitle: "3 minutos antes de tocar",
                                     systemImage: "flame.fill", color: Theme.levelColor(.elementary))
                        }
                        NavigationLink {
                            CompositionsView().themedBackground()
                        } label: {
                            ToolTile(title: "Componer", subtitle: "\(store.data.compositions.count) composiciones",
                                     systemImage: "pencil.and.scribble", color: Theme.levelColor(.advanced))
                        }
                        NavigationLink {
                            GlossaryView().themedBackground()
                        } label: {
                            ToolTile(title: "Diccionario", subtitle: "Qué significa cada palabra",
                                     systemImage: "character.book.closed.fill", color: Theme.levelColor(.beginner))
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(18)
            }
            .background(Theme.background)
            .navigationTitle("Herramientas")
            .sheet(isPresented: $showRecorder) { RecorderSheet(pieceID: nil) }
            .sheet(item: $paywall) { PaywallView(highlight: $0) }
        }
    }
}

struct ToolTile: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(color, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(.primary)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
        }
        .softCard()
    }
}
