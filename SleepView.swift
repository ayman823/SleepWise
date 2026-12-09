import SwiftUI

// MARK: - "Sleeping now" card

struct SleepingCard: View {
    let start: Date
    let onWake: () -> Void
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .stroke(Color.swGreen.opacity(0.5), lineWidth: 1)
                    .frame(width: 190, height: 190)
                    .scaleEffect(pulse ? 1.4 : 1)
                    .opacity(pulse ? 0 : 0.7)
                    .animation(.easeOut(duration: 2.6).repeatForever(autoreverses: false), value: pulse)

                VStack(spacing: 8) {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text(max(0, context.date.timeIntervalSince(start)).hoursMinutes)
                            .font(.system(size: 40, weight: .light, design: .rounded))
                            .monospacedDigit()
                    }
                    Text("SINCE \(start.shortTime)")
                        .font(.caption2)
                        .tracking(2)
                        .foregroundStyle(.secondary)
                }
                .frame(width: 190, height: 190)
                .glass(Circle(), tint: Color.swGreen.opacity(0.12))
            }
            .frame(height: 260)
            .onAppear { pulse = true }

            Text("Sleeping. You can close the app.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            PillButton(title: "Wake up", tint: .orange, action: onWake)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 32)
    }
}

// MARK: - Wake up / add a night

/// Used for both "Wake up" (activeStart set) and "Add a night" (manual entry).
struct SessionEditorSheet: View {
    @EnvironmentObject var store: SleepStore
    @Environment(\.dismiss) private var dismiss

    let activeStart: Date?
    @State private var bedtime: Date
    @State private var latency = 15
    @State private var wake: Date
    @State private var awakenings = 0
    @State private var rested = 3
    @State private var habits = Habits()

    init(activeStart: Date?) {
        self.activeStart = activeStart
        if let s = activeStart {
            _bedtime = State(initialValue: s)
            _wake = State(initialValue: Date())
        } else {
            let cal = Calendar.current
            let yesterday = cal.date(byAdding: .day, value: -1, to: Date()) ?? Date()
            _bedtime = State(initialValue: cal.date(bySettingHour: 23, minute: 0, second: 0, of: yesterday) ?? yesterday)
            _wake = State(initialValue: cal.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date())
        }
    }

    private var fellAsleep: Date { bedtime.addingTimeInterval(Double(latency) * 60) }

    private var valid: Bool {
        wake > fellAsleep.addingTimeInterval(30 * 60) && wake.timeIntervalSince(bedtime) < 24 * 3600
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                SectionLabel(activeStart == nil ? "Add a night" : "Good morning")

                if valid {
                    let b = store.makeBreakdown(bedtime: bedtime, fellAsleep: fellAsleep, wake: wake,
                                                awakenings: awakenings, rested: rested, habits: habits)
                    let asleep = max(0, wake.timeIntervalSince(fellAsleep) - Double(awakenings) * SleepScorer.minutesPerAwakening * 60)
                    ScoreRing(score: b.total, lineWidth: 12, numberSize: 54)
                        .frame(width: 170, height: 170)
                        .animation(.easeOut, value: b.total)
                    Text("\(asleep.hoursMinutes) asleep")
                        .font(.title3.weight(.light))
                } else {
                    Text("Wake-up must be well after bedtime, and less than 24 hours later.")
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .frame(height: 170)
                }

                VStack(spacing: 14) {
                    if activeStart == nil {
                        DatePicker("Went to bed", selection: $bedtime)
                    } else {
                        LabeledContent("Went to bed", value: bedtime.formatted(date: .abbreviated, time: .shortened))
                    }
                    DatePicker("Woke up", selection: $wake)
                    Divider().opacity(0.3)
                    Stepper("Fell asleep after \(latency) min", value: $latency, in: 0...120, step: 5)
                    Stepper("Woke up in the night: \(awakenings)x", value: $awakenings, in: 0...10)
                }
                .padding(18)
                .glassCard()

                VStack(spacing: 12) {
                    Text("How rested do you feel?")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    StarRating(value: $rested)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .glassCard()

                VStack(spacing: 12) {
                    Toggle("Caffeine after 2 pm", isOn: $habits.caffeineLate)
                    Toggle("Screens within an hour of bed", isOn: $habits.screenBeforeBed)
                    Toggle("Exercised today", isOn: $habits.exercised)
                }
                .padding(18)
                .glassCard()

                PillButton(title: "Save night", tint: Color.swGreen) {
                    store.addSession(bedtime: bedtime, fellAsleep: fellAsleep, wake: wake,
                                     awakenings: awakenings, rested: rested, habits: habits,
                                     tracked: activeStart != nil)
                    if activeStart != nil { store.activeStart = nil }
                    dismiss()
                }
                .opacity(valid ? 1 : 0.4)
                .disabled(!valid)

                if activeStart != nil {
                    Button("Discard this night", role: .destructive) {
                        store.activeStart = nil
                        dismiss()
                    }
                    .font(.footnote)
                } else {
                    Button("Cancel") { dismiss() }
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(24)
        }
        .aurora()
        .presentationBackground(.clear)
    }
}
