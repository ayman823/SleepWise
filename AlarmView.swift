import SwiftUI

struct AlarmView: View {
    @EnvironmentObject var store: SleepStore
    @State private var showCalc = false

    private let dayOrder: [(Int, String)] = [(2, "M"), (3, "T"), (4, "W"), (5, "T"), (6, "F"), (7, "S"), (1, "S")]

    private var windowText: String {
        let a = store.data.alarm
        if a.windowMinutes == 0 { return clockString(a.wakeMinutes) }
        return clockString(a.wakeMinutes - a.windowMinutes) + " - " + clockString(a.wakeMinutes)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                ScreenHeader(kicker: "Alarm", title: "Wake up well",
                             subtitle: store.data.alarm.enabled ? "Alarm on for \(windowText)" : "Alarm is off")

                VStack(spacing: 14) {
                    Toggle("Alarm", isOn: $store.data.alarm.enabled)
                        .font(.headline)
                    DatePicker("", selection: timeBinding($store.data.alarm.wakeMinutes),
                               displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .frame(height: 150)
                }
                .padding(18)
                .glassCard()

                VStack(alignment: .leading, spacing: 12) {
                    SectionLabel("Wake-up window")
                    Picker("Wake-up window", selection: $store.data.alarm.windowMinutes) {
                        Text("Off").tag(0)
                        Text("15 min").tag(15)
                        Text("30 min").tag(30)
                        Text("45 min").tag(45)
                    }
                    .pickerStyle(.segmented)
                    Text("Window: \(windowText)")
                        .font(.subheadline)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()

                VStack(alignment: .leading, spacing: 12) {
                    SectionLabel("Repeat")
                    HStack(spacing: 8) {
                        ForEach(dayOrder, id: \.0) { d in
                            dayButton(d.0, d.1)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    Toggle("Alarm sound", isOn: $store.data.alarm.sound)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()

                VStack(alignment: .leading, spacing: 8) {
                    SectionLabel("Good to know")
                    Text("The alarm is a notification, so keep notifications allowed for SleepWise and turn your volume up. Smart wake-up inside the window needs live sleep-stage tracking, which this version does not have. Instead you get a gentle nudge when the window opens and the alarm at your target time.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()

                Button { showCalc = true } label: {
                    Label("Sleep calculator", systemImage: "moon.zzz")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
                .glass(Capsule(), interactive: true)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .aurora()
        .sheet(isPresented: $showCalc) { CalculatorView() }
        .onChange(of: store.data.alarm) { _, _ in
            store.refreshNotifications()
        }
    }

    private func dayButton(_ day: Int, _ label: String) -> some View {
        let on = store.data.alarm.repeatDays.contains(day)
        return Button {
            var days = store.data.alarm.repeatDays
            if on {
                days.removeAll { $0 == day }
            } else {
                days.append(day)
            }
            store.data.alarm.repeatDays = days.sorted()
        } label: {
            Text(label)
                .font(.subheadline.weight(.semibold))
                .frame(width: 38, height: 38)
                .background(on ? Color.swGreen : Color.white.opacity(0.08), in: Circle())
                .foregroundStyle(on ? Color.black.opacity(0.8) : Color.secondary)
        }
        .buttonStyle(.plain)
    }
}
