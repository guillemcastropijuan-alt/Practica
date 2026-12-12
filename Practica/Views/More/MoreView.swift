import SwiftUI

struct MoreView: View {
    @Environment(Store.self) private var store
    @Environment(ProStore.self) private var pro
    @State private var showPaywall = false
    @State private var notificationsDenied = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        HistoryView()
                    } label: {
                        Label("Historial de sesiones", systemImage: "clock.arrow.circlepath")
                    }
                    NavigationLink {
                        RecordingsView()
                    } label: {
                        Label("Grabaciones", systemImage: "waveform")
                    }
                    NavigationLink {
                        RoutinesView()
                    } label: {
                        Label("Rutinas", systemImage: "list.bullet.rectangle")
                    }
                }

                Section {
                    Stepper(value: goalBinding, in: 5...480, step: 5) {
                        LabeledContent("Objetivo diario", value: "\(store.settings.dailyGoalMinutes) min")
                    }
                    Toggle("Recordatorio", isOn: reminderBinding)
                    if store.settings.reminderEnabled {
                        DatePicker("Hora", selection: reminderTimeBinding, displayedComponents: .hourAndMinute)
                    }
                    Picker("Avisar para descansar", selection: store.settingBinding(\.breakReminderMinutes)) {
                        Text("No").tag(0)
                        Text("Cada 30 min").tag(30)
                        Text("Cada 45 min").tag(45)
                        Text("Cada 60 min").tag(60)
                    }
                } header: {
                    Text("Objetivo")
                } footer: {
                    Text("El recordatorio solo te avisa si ese día aún no has practicado. El aviso de descanso salta durante la sesión tras ese tiempo seguido sin pausa.")
                }

                Section("Personalizar") {
                    LabeledContent("Tu nombre") {
                        TextField("Opcional", text: store.settingBinding(\.userName))
                            .multilineTextAlignment(.trailing)
                    }
                    Picker("Nivel del camino", selection: store.settingBinding(\.learningLevel)) {
                        ForEach(LibraryLevel.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    Toggle("Empezar por leer notas", isOn: store.settingBinding(\.needsFoundations))
                    LabeledContent("Instrumento") {
                        TextField("Instrumento", text: store.settingBinding(\.instrument))
                            .multilineTextAlignment(.trailing)
                    }
                    NavigationLink {
                        FocusTagsEditor()
                    } label: {
                        LabeledContent("Qué trabajas", value: "\(store.settings.focusTags.count) etiquetas")
                    }
                }

                Section("Tus datos") {
                    NavigationLink {
                        BackupView()
                    } label: {
                        Label("Copias de seguridad", systemImage: "externaldrive.badge.checkmark")
                    }
                }

                Section {
                    Button {
                        showPaywall = true
                    } label: {
                        HStack {
                            Label("Práctica Pro", systemImage: "crown.fill")
                            Spacer()
                            Text(pro.isPro ? "Activado" : "Ver")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section {
                    LabeledContent("Versión", value: appVersion)
                    NavigationLink("Créditos de las partituras") { LibraryCreditsView() }
                } footer: {
                    Text("Todo funciona sin conexión. Tus datos solo están en tu iPhone.")
                }
            }
            .themedBackground()
            .navigationTitle("Ajustes")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .alert("Notificaciones desactivadas", isPresented: $notificationsDenied) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Actívalas en Ajustes › Notificaciones › Práctica para recibir el recordatorio.")
            }
        }
    }

    private var appVersion: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(v) (\(b))"
    }

    private var goalBinding: Binding<Int> {
        Binding(get: { store.settings.dailyGoalMinutes },
                set: { value in
                    store.updateSettings { $0.dailyGoalMinutes = value }
                    store.rescheduleReminders()
                })
    }

    private var reminderBinding: Binding<Bool> {
        Binding(get: { store.settings.reminderEnabled },
                set: { on in
                    if on {
                        Task {
                            let ok = await ReminderScheduler.requestAuthorization()
                            store.updateSettings { $0.reminderEnabled = ok }
                            if !ok { notificationsDenied = true }
                            store.rescheduleReminders()
                        }
                    } else {
                        store.updateSettings { $0.reminderEnabled = false }
                        store.rescheduleReminders()
                    }
                })
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(get: {
            Calendar.practice.date(bySettingHour: store.settings.reminderHour,
                                   minute: store.settings.reminderMinute, second: 0, of: Date()) ?? Date()
        }, set: { date in
            let c = Calendar.practice.dateComponents([.hour, .minute], from: date)
            store.updateSettings {
                $0.reminderHour = c.hour ?? 19
                $0.reminderMinute = c.minute ?? 0
            }
            store.rescheduleReminders()
        })
    }
}

/// Etiquetas de "qué has trabajado"
struct FocusTagsEditor: View {
    @Environment(Store.self) private var store
    @State private var newTag = ""

    var body: some View {
        List {
            Section {
                ForEach(store.settings.focusTags, id: \.self) { Text($0) }
                    .onDelete { offsets in store.updateSettings { $0.focusTags.remove(atOffsets: offsets) } }
                    .onMove { from, to in store.updateSettings { $0.focusTags.move(fromOffsets: from, toOffset: to) } }
            } footer: {
                Text("Son las etiquetas que marcas al terminar una sesión.")
            }
            Section {
                HStack {
                    TextField("Nueva etiqueta", text: $newTag)
                        .onSubmit(add)
                    Button("Añadir", action: add)
                        .disabled(newTag.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            Section {
                Button("Volver a las de por defecto") {
                    store.updateSettings { $0.focusTags = AppSettings.defaultFocusTags }
                }
            }
        }
        .navigationTitle("Qué trabajas")
        .toolbar { EditButton() }
    }

    private func add() {
        let tag = newTag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !tag.isEmpty, !store.settings.focusTags.contains(tag) else { return }
        store.updateSettings { $0.focusTags.append(tag) }
        newTag = ""
    }
}
