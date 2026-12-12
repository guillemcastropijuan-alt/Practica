import SwiftUI

enum AppTab: Hashable {
    case today, learn, pieces, metronome, stats, more
}

/// Estado de la interfaz compartido entre pantallas
@MainActor
@Observable
final class UIState {
    var tab: AppTab = .today
    var showLiveSession = false
}

@main
struct PracticaApp: App {
    @State private var store = Store.forLaunch()
    @State private var metronome = MetronomeEngine()
    @State private var recorder = RecorderService()
    @State private var player = RecordingPlayer()
    @State private var pro = ProStore()
    @State private var scorePlayer = ScorePlayer()
    @State private var ui = UIState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(metronome)
                .environment(recorder)
                .environment(player)
                .environment(pro)
                .environment(scorePlayer)
                .environment(ui)
                .environment(\.locale, Locale(identifier: "es_ES"))
                .onAppear(perform: setUp)
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .active:
                        BackupManager.makeDailyBackupIfNeeded()
                        store.rescheduleReminders()
                    case .background, .inactive:
                        store.flush()
                    @unknown default:
                        store.flush()
                    }
                }
        }
    }

    private func setUp() {
        recorder.store = store
        metronome.load(store.settings.metronome)
        let store = self.store
        metronome.onSettingsChanged = { settings in
            store.updateSettings { $0.metronome = settings }
        }
        if store.activeSession != nil { ui.showLiveSession = true }
        store.rescheduleReminders()
        #if DEBUG
        switch DemoData.requestedScreen {
        case "pieces": ui.tab = .pieces
        case "metronome": ui.tab = .metronome
        case "stats": ui.tab = .stats
        case "learn": ui.tab = .learn
        default: break
        }
        #endif
    }
}

struct RootView: View {
    @Environment(UIState.self) private var ui
    @Environment(Store.self) private var store

    var body: some View {
        @Bindable var ui = ui
        TabView(selection: $ui.tab) {
            HomeView()
                .tabItem { Label("Inicio", systemImage: "house.fill") }
                .tag(AppTab.today)
            NavigationStack { LibraryView() }
                .tabItem { Label("Aprender", systemImage: "graduationcap.fill") }
                .tag(AppTab.learn)
            PiecesView()
                .tabItem { Label("Mis piezas", systemImage: "music.note.list") }
                .tag(AppTab.pieces)
            ToolsView()
                .tabItem { Label("Herramientas", systemImage: "metronome.fill") }
                .tag(AppTab.metronome)
            StatsView()
                .tabItem { Label("Progreso", systemImage: "chart.bar.fill") }
                .tag(AppTab.stats)
        }
        .tint(Theme.purple)
        .fontDesign(.rounded)
        .fullScreenCover(isPresented: $ui.showLiveSession) {
            LiveSessionView().fontDesign(.rounded).tint(Theme.purple)
        }
        .fullScreenCover(isPresented: onboardingBinding) {
            OnboardingView()
        }
        .task { store.refreshLessonSheets() }
        .alert("Tus datos", isPresented: startupAlert) {
            Button("Entendido") { store.startupMessage = nil }
        } message: {
            Text(store.startupMessage ?? "")
        }
    }

    private var onboardingBinding: Binding<Bool> {
        Binding(get: { !store.settings.onboardingDone && store.startupMessage == nil },
                set: { _ in })
    }

    private var startupAlert: Binding<Bool> {
        Binding(get: { store.startupMessage != nil },
                set: { if !$0 { store.startupMessage = nil } })
    }
}
