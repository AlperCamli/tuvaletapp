import Foundation
import UserNotifications

enum NotificationManager {
    /// Bildirim iznini ister. İzin verildiyse `true`.
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }
}
