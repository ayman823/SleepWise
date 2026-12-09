import SwiftUI
import UserNotifications

@main
struct SleepWiseApp: App {
    @StateObject private var store = SleepStore()

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .task { store.refreshNotifications() }
        }
    }
}
