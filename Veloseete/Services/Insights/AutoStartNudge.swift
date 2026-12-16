import Foundation
@preconcurrency import UserNotifications

/// A gentle local reminder for people who haven't turned on Auto-start.
/// It never fires once Auto-start is on, and stops after a few tries.
@MainActor
enum AutoStartNudge {
    static let identifier = "veloseete.autostart.nudge"
    private static let sentKey = "autoStartNudge.scheduledCount.v1"
    private static let maxNudges = 3
    private static let spacing: TimeInterval = 2 * 24 * 60 * 60

    /// Call whenever Auto-start changes or notifications are refreshed.
    static func sync(autoOn: Bool, center: UNUserNotificationCenter = .current()) async {
        if autoOn {
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            return
        }
        let pending = await center.pendingNotificationRequests()
        guard !pending.contains(where: { $0.identifier == identifier }) else { return }

        let defaults = UserDefaults.standard
        let count = defaults.integer(forKey: sentKey)
        guard count < maxNudges else { return }

        let content = UNMutableNotificationContent()
        content.title = "Let Veloseete log your drives"
        content.body = "Auto-start is off, so drives only record when you tap Let’s roll. Open Drives and switch Auto-start on."
        content.sound = .default
        content.categoryIdentifier = "AUTO_START_NUDGE"

        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: spacing, repeats: false)
        )
        guard (try? await center.add(request)) != nil else { return }
        defaults.set(count + 1, forKey: sentKey)
    }
}
