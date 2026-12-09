import SwiftUI

/// Bedtime / wake-up calculator based on 90-minute sleep cycles. Shown as a sheet.
struct CalculatorView: View {
    @EnvironmentObject var store: SleepStore
    @Environment(\.dismiss) private var dismiss

    private enum Mode: String, CaseIterable, Identifiable {
        case wake = "Wake at"
        case bed = "Sleep at"
        var id: String { rawValue }
    }

    private let cycle: TimeInterval = 90 * 60        // one sleep cycle
    private let fallAsleep: TimeInterval = 14 * 60   // average time to fall asleep

    @State private var mode: Mode = .wake
    @State private var time = Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date()

    private struct Suggestion: Identifiable {
        let id = UUID()
        let time: Date
        let cycles: Int
        var hours: Double { Double(cycles) * 1.5 }
        var isBest: Bool { cycles >= 5 }
    }

    private var suggestions: [Suggestion] {
        switch mode {
        case .wake:
            return [6, 5, 4, 3].map { n in
                Suggestion(time: time.addingTimeInterval(-(Double(n) * cycle + fallAsleep)), cycles: n)
            }
        case .bed:
            return [3, 4, 5, 6].map { n in
                Suggestion(time: time.addingTimeInterval(fallAsleep + Double(n) * cycle), cycles: n)
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    SectionLabel("Sleep calculator")
                    Button("Done") { dismiss() }
                        .font(.subheadline.weight(.medium))
                }

                Picker("Mode", selection: $mode) {
                    ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                    .frame(height: 150)
                    .padding(.vertical, 8)
                    .glassCard()

                SectionLabel(mode == .wake ? "Go to bed at" : "Wake up at")
                    .padding(.top, 6)

                ForEach(suggestions) { s in
                    HStack(alignment: .center) {
                        Text(s.time.shortTime)
                            .font(.system(size: 34, weight: .light, design: .rounded))
                            .monospacedDigit()
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            HStack(spacing: 6) {
                                if s.isBest {
                                    Image(systemName: "sparkle").foregroundStyle(Color.swGreen)
                                }
                                Text("\(s.cycles) cycles")
                            }
                            .font(.subheadline)
                            Text(String(format: "%.1f h", s.hours))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 16)
                    .glassCard(cornerRadius: 24, tint: s.isBest ? Color.swGreen.opacity(0.14) : nil)
                }

                Text("Sleep runs in ~90 minute cycles. Waking at the end of one feels easier than waking in the middle. Times include about 14 minutes to fall asleep. 5 to 6 cycles is the sweet spot.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
        }
        .aurora()
        .presentationBackground(.clear)
        .onAppear {
            let w = store.profile.wakeMinutes
            time = Calendar.current.date(bySettingHour: w / 60, minute: w % 60, second: 0, of: Date()) ?? time
        }
    }
}
