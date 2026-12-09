import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var store: SleepStore
    @State private var confirmErase = false

    private var notifKey: [Int] {
        let p = store.profile
        return [p.bedMinutes, p.wakeMinutes, Int(p.goalHours * 10),
                p.bedtimeReminder ? 1 : 0, p.windDownReminder ? 1 : 0,
                p.morningReport ? 1 : 0, p.weeklySummary ? 1 : 0]
    }

    private var hasDemo: Bool { store.sessions.contains { $0.isDemo } }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                ScreenHeader(kicker: "Profile", title: "You", subtitle: "Goals, reminders and data")

                card("Personal") {
                    TextField("Name", text: $store.data.profile.name)
                        .textFieldStyle(.plain)
                        .submitLabel(.done)
                    Divider().opacity(0.3)
                    Stepper("Age: \(store.profile.age)", value: $store.data.profile.age, in: 10...100)
                    Stepper(value: $store.data.profile.goalHours, in: 5...11, step: 0.5) {
                        Text("Sleep goal: \(Coach.goalText(store.profile)) h")
                    }
                }

                card("Schedule") {
                    DatePicker("Preferred bedtime",
                               selection: timeBinding($store.data.profile.bedMinutes),
                               displayedComponents: .hourAndMinute)
                    DatePicker("Preferred wake-up",
                               selection: timeBinding($store.data.profile.wakeMinutes),
                               displayedComponents: .hourAndMinute)
                    Picker("Daily schedule", selection: $store.data.profile.schedule) {
                        ForEach(Profile.schedules, id: \.self) { Text($0).tag($0) }
                    }
                }

                card("Notifications") {
                    Toggle("Bedtime reminder", isOn: $store.data.profile.bedtimeReminder)
                    Toggle("Wind-down reminder", isOn: $store.data.profile.windDownReminder)
                    Toggle("Morning sleep report", isOn: $store.data.profile.morningReport)
                    Toggle("Weekly sleep summary", isOn: $store.data.profile.weeklySummary)
                }

                card("Data") {
                    ShareLink(item: store.exportCSV(), subject: Text("SleepWise export")) {
                        Label("Export my data (CSV)", systemImage: "square.and.arrow.up")
                    }
                    Divider().opacity(0.3)
                    Button {
                        if hasDemo { store.removeDemoData() } else { store.addDemoData() }
                    } label: {
                        Label(hasDemo ? "Remove demo data" : "Load 40 days of demo data",
                              systemImage: "wand.and.stars")
                    }
                    Divider().opacity(0.3)
                    Button {
                        store.data.profile.onboarded = false
                    } label: {
                        Label("Redo setup", systemImage: "arrow.counterclockwise")
                    }
                    Divider().opacity(0.3)
                    Button(role: .destructive) {
                        confirmErase = true
                    } label: {
                        Label("Erase all data", systemImage: "trash")
                    }
                }

                card("About") {
                    Text("Apple Health import is not available yet. Your data is stored only on this device, and no account is needed.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text("SleepWise 1.0")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .scrollDismissesKeyboard(.interactively)
        .aurora()
        .onChange(of: notifKey) { _, _ in
            store.refreshNotifications()
        }
        .confirmationDialog("Erase all data?", isPresented: $confirmErase, titleVisibility: .visible) {
            Button("Erase everything", role: .destructive) { store.eraseAll() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes your profile and every saved night. It cannot be undone.")
        }
    }

    private func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionLabel(title)
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}
