import SwiftUI

enum AppTab: Hashable {
    case path, songs, create, me
}

/// Estado de la interfaz compartido entre pantallas
@MainActor
@Observable
final class UIState {
    var tab: AppTab = .path
    /// Paso del camino que hay que abrir al cerrar el actual
    var nextStepID: String?
    var showLiveSession = false
}

@main
struct PracticaApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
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
                .environment(\.locale, Language.locale)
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
        LibraryFiles.cleanUp()
        MIDIKeyboard.shared.start()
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
        case "canciones": ui.tab = .songs
        case "crear": ui.tab = .create
        case "yo": ui.tab = .me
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
            PathView()
                .tabItem { Label(L("Camino"), systemImage: "point.topleft.down.curvedto.point.bottomright.up") }
                .tag(AppTab.path)
            SongListView()
                .tabItem { Label(L("Canciones"), systemImage: "music.note.list") }
                .tag(AppTab.songs)
            CreateView()
                .tabItem { Label(L("Crear"), systemImage: "pencil") }
                .tag(AppTab.create)
            MeView()
                .tabItem { Label(L("Yo"), systemImage: "person.fill") }
                .tag(AppTab.me)
        }
        .tint(Theme.red)
        .fontDesign(.rounded)
        .fullScreenCover(isPresented: $ui.showLiveSession) {
            LiveSessionView().fontDesign(.rounded).tint(Theme.red)
        }
        #if DEBUG
        .fullScreenCover(isPresented: .constant(DemoScreens.name != nil)) { DemoScreens().fontDesign(.rounded) }
        #endif
        .fullScreenCover(isPresented: onboardingBinding) {
            OnboardingView()
        }
        .task { store.refreshLessonSheets() }
        .alert(L("Tus datos"), isPresented: startupAlert) {
            Button(L("Entendido")) { store.startupMessage = nil }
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
