import Foundation
import UserNotifications

/// Shows notifications even while the app is open.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }
}

enum NotificationManager {
    static func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    static func clearAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    private static func wrap(_ minutes: Int) -> Int {
        ((minutes % 1440) + 1440) % 1440
    }

    private static func add(id: String, title: String, body: String,
                            minutes: Int, weekday: Int? = nil, sound: Bool = false) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        if sound { content.sound = UNNotificationSound.default }

        var comps = DateComponents()
        let m = wrap(minutes)
        comps.hour = m / 60
        comps.minute = m % 60
        if let weekday { comps.weekday = weekday }

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    static func reschedule(profile: Profile, alarm: AlarmSettings) {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()

        let bed = Coach.bedMinutes(for: profile)

        if profile.bedtimeReminder {
            add(id: "bedtime", title: "Time for bed",
                body: "Your recommended bedtime is \(clockString(bed)).", minutes: bed)
        }
        if profile.windDownReminder {
            add(id: "winddown", title: "Wind down",
                body: "Start winding down: dim the lights and put screens away.", minutes: bed - 45)
        }
        if profile.morningReport {
            add(id: "report", title: "Your sleep report is ready",
                body: "Open SleepWise to see how you slept.", minutes: profile.wakeMinutes + 30)
        }
        if profile.weeklySummary {
            add(id: "weekly", title: "Your weekly sleep summary",
                body: "See how your week of sleep went.", minutes: 18 * 60, weekday: 1)
        }

        if alarm.enabled {
            for day in alarm.repeatDays {
                add(id: "alarm-\(day)", title: "Wake up",
                    body: "Good morning! Time to start your day.",
                    minutes: alarm.wakeMinutes, weekday: day, sound: alarm.sound)
                if alarm.windowMinutes > 0 {
                    add(id: "window-\(day)", title: "Wake-up window open",
                        body: "You can wake up gently now.",
                        minutes: alarm.wakeMinutes - alarm.windowMinutes, weekday: day, sound: false)
                }
            }
        }
    }
}
