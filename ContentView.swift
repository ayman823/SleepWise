import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: SleepStore

    var body: some View {
        Group {
            if store.data.profile.onboarded {
                MainTabs()
            } else {
                OnboardingView()
            }
        }
        .tint(Color.swGreen)
        .preferredColorScheme(.dark)
    }
}

struct MainTabs: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "moon.stars") }
            InsightsView()
                .tabItem { Label("Insights", systemImage: "chart.xyaxis.line") }
            AlarmView()
                .tabItem { Label("Alarm", systemImage: "alarm") }
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
        }
    }
}
