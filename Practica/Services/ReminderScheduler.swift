import Foundation
import UserNotifications

/// Avisos locales (no necesitan internet).
/// - Recordatorio diario: se programan los próximos 14 días a la hora elegida y se quita el de hoy
///   en cuanto practicas, así solo te avisa si aún no has practicado.
/// - Fin de bloque de rutina: aviso cuando se acaba el tiempo de un bloque con la app en segundo plano.
enum ReminderScheduler {
    static let reminderPrefix = "practica.recordatorio."
    static let blockID = "practica.bloque"

    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    /// Pide permiso solo si aún no se ha preguntado nunca
    static func requestIfUndetermined() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            _ = await requestAuthorization()
        }
    }

    static func isAuthorized() async -> Bool {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
    }

    static func reschedule(enabled: Bool, hour: Int, minute: Int, goalMinutes: Int, practicedToday: Bool) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let old = pending.map(\.identifier).filter { $0.hasPrefix(reminderPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard enabled, await isAuthorized() else { return }

        let cal = Calendar.practice
        let now = Date()
        let today = cal.startOfDay(for: now)
        for offset in 0..<14 {
            guard let day = cal.date(byAdding: .day, value: offset, to: today),
                  let fire = cal.date(bySettingHour: hour, minute: minute, second: 0, of: day) else { continue }
            if fire <= now { continue }
            if offset == 0 && practicedToday { continue }

            let content = UNMutableNotificationContent()
            content.title = L("Hora de practicar")
            content.body = L("Aún no has practicado hoy. Tu objetivo: {0} min.", goalMinutes)
            content.sound = .default
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let id = reminderPrefix + String(Int(day.timeIntervalSince1970))
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }

    static func scheduleBlockEnd(title: String, nextTitle: String?, in seconds: TimeInterval) async {
        cancelBlockEnd()
        guard seconds > 1, await isAuthorized() else { return }
        let content = UNMutableNotificationContent()
        content.title = L("Fin de {0}", title)
        content.body = nextTitle.map { L("Siguiente: {0}", $0) } ?? L("Has terminado la rutina.")
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: blockID, content: content, trigger: trigger))
    }

    static func cancelBlockEnd() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [blockID])
    }
}
