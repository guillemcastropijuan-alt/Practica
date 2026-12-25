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
                        Label(L("Historial de sesiones"), systemImage: "clock.arrow.circlepath")
                    }
                    NavigationLink {
                        RecordingsView()
                    } label: {
                        Label(L("Grabaciones"), systemImage: "waveform")
                    }
                    NavigationLink {
                        RoutinesView()
                    } label: {
                        Label(L("Rutinas"), systemImage: "list.bullet.rectangle")
                    }
                }

                Section {
                    Stepper(value: goalBinding, in: 5...480, step: 5) {
                        LabeledContent(L("Objetivo diario"), value: L("{0} min", store.settings.dailyGoalMinutes))
                    }
                    Toggle(L("Recordatorio"), isOn: reminderBinding)
                    if store.settings.reminderEnabled {
                        DatePicker(L("Hora"), selection: reminderTimeBinding, displayedComponents: .hourAndMinute)
                    }
                    Picker(L("Avisar para descansar"), selection: store.settingBinding(\.breakReminderMinutes)) {
                        Text(L("No")).tag(0)
                        Text(L("Cada 30 min")).tag(30)
                        Text(L("Cada 45 min")).tag(45)
                        Text(L("Cada 60 min")).tag(60)
                    }
                } header: {
                    Text(L("Objetivo"))
                } footer: {
                    Text(L("El recordatorio solo te avisa si ese día aún no has practicado. El aviso de descanso salta durante la sesión tras ese tiempo seguido sin pausa."))
                }

                Section(L("Personalizar")) {
                    LabeledContent(L("Tu nombre")) {
                        TextField(L("Opcional"), text: store.settingBinding(\.userName))
                            .multilineTextAlignment(.trailing)
                    }
                    Picker(L("Empezar el camino por"), selection: Binding(get: { store.startPart }, set: { store.jump(toPart: $0) })) {
                        ForEach(Journey.parts) { Text("\($0.number). \($0.title)").tag($0.number) }
                    }
                    LabeledContent(L("Instrumento")) {
                        TextField(L("Instrumento"), text: store.settingBinding(\.instrument))
                            .multilineTextAlignment(.trailing)
                    }
                    NavigationLink {
                        FocusTagsEditor()
                    } label: {
                        LabeledContent(L("Qué trabajas"), value: L("{0} etiquetas", store.settings.focusTags.count))
                    }
                }

                Section(L("Tus datos")) {
                    NavigationLink {
                        BackupView()
                    } label: {
                        Label(L("Copias de seguridad"), systemImage: "externaldrive.badge.checkmark")
                    }
                }

                Section {
                    Button {
                        showPaywall = true
                    } label: {
                        HStack {
                            Label(L("Práctica Pro"), systemImage: "crown.fill")
                            Spacer()
                            Text(pro.isPro ? L("Activado") : L("Ver"))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section {
                    LabeledContent(L("Versión"), value: appVersion)
                    NavigationLink(L("Créditos de las partituras")) { LibraryCreditsView() }
                } footer: {
                    Text(L("Todo funciona sin conexión. Tus datos solo están en tu iPhone."))
                }
            }
            .themedBackground()
            .navigationTitle(L("Ajustes"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Listo")) { dismiss() }
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .alert(L("Notificaciones desactivadas"), isPresented: $notificationsDenied) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(L("Actívalas en Ajustes › Notificaciones › Práctica para recibir el recordatorio."))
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
                Text(L("Son las etiquetas que marcas al terminar una sesión."))
            }
            Section {
                HStack {
                    TextField(L("Nueva etiqueta"), text: $newTag)
                        .onSubmit(add)
                    Button(L("Añadir"), action: add)
                        .disabled(newTag.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            Section {
                Button(L("Volver a las de por defecto")) {
                    store.updateSettings { $0.focusTags = AppSettings.defaultFocusTags }
                }
            }
        }
        .navigationTitle(L("Qué trabajas"))
        .toolbar { EditButton() }
    }

    private func add() {
        let tag = newTag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !tag.isEmpty, !store.settings.focusTags.contains(tag) else { return }
        store.updateSettings { $0.focusTags.append(tag) }
        newTag = ""
    }
}
