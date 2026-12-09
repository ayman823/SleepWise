import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: SleepStore
    @State private var step = 0
    @State private var draft = Profile()

    private let lastStep = 3

    private var buttonTitle: String {
        if step == 0 { return "Get started" }
        if step == lastStep { return "Start sleeping better" }
        return "Continue"
    }

    var body: some View {
        VStack(spacing: 0) {
            if step > 0 {
                HStack {
                    Button {
                        withAnimation { step -= 1 }
                    } label: {
                        Image(systemName: "chevron.left").frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    HStack(spacing: 6) {
                        ForEach(1...lastStep, id: \.self) { i in
                            Capsule()
                                .fill(i <= step ? Color.swGreen : Color.white.opacity(0.15))
                                .frame(width: i == step ? 22 : 8, height: 6)
                        }
                    }
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }
                .padding(.horizontal, 12)
            }

            ScrollView {
                Group {
                    switch step {
                    case 0: welcome
                    case 1: personal
                    case 2: questionnaire
                    default: result
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
            .scrollDismissesKeyboard(.interactively)

            PillButton(title: buttonTitle, tint: Color.swGreen) { advance() }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
        }
        .aurora()
        .onAppear { draft = store.data.profile }
    }

    private func advance() {
        if step < lastStep {
            withAnimation { step += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        var p = draft
        p.name = p.name.trimmingCharacters(in: .whitespaces)
        p.onboarded = true
        store.data.alarm.wakeMinutes = p.wakeMinutes
        store.data.profile = p
        store.refreshNotifications()
    }

    // MARK: Steps

    private var welcome: some View {
        VStack(spacing: 26) {
            Spacer().frame(height: 30)
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 54))
                .foregroundStyle(Color.swGreen)
                .frame(width: 130, height: 130)
                .glass(Circle(), tint: Color.swBlue.opacity(0.25))
            Text("SleepWise")
                .font(.system(size: 38, weight: .semibold, design: .rounded))
            Text("Your sleep determines how you feel tomorrow. Let's understand it.")
                .font(.title3.weight(.light))
                .multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 14) {
                benefit("chart.xyaxis.line", "A daily sleep score with clear reasons")
                benefit("bed.double", "A bedtime that fits your goals")
                benefit("alarm", "Reminders and a wake-up alarm")
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard()
            Text("Everything stays on your device. No account needed.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func benefit(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .foregroundStyle(Color.swGreen)
                .frame(width: 26)
            Text(text).font(.subheadline)
        }
    }

    private var personal: some View {
        VStack(alignment: .leading, spacing: 18) {
            ScreenHeader(kicker: "Step 1 of 3", title: "About you")

            VStack(spacing: 14) {
                TextField("Your name (optional)", text: $draft.name)
                    .textFieldStyle(.plain)
                    .submitLabel(.done)
                Divider().opacity(0.3)
                Stepper("Age: \(draft.age)", value: $draft.age, in: 10...100)
                DatePicker("Preferred bedtime", selection: timeBinding($draft.bedMinutes),
                           displayedComponents: .hourAndMinute)
                DatePicker("Preferred wake-up", selection: timeBinding($draft.wakeMinutes),
                           displayedComponents: .hourAndMinute)
                Stepper(value: $draft.goalHours, in: 5...11, step: 0.5) {
                    Text("Sleep goal: \(String(format: "%g", draft.goalHours)) h")
                }
                Picker("Daily schedule", selection: $draft.schedule) {
                    ForEach(Profile.schedules, id: \.self) { Text($0).tag($0) }
                }
            }
            .padding(18)
            .glassCard()

            SectionLabel("Your sleep objectives")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                      spacing: 10) {
                ForEach(Profile.allObjectives, id: \.self) { o in
                    objectiveChip(o)
                }
            }
        }
    }

    private func objectiveChip(_ o: String) -> some View {
        let on = draft.objectives.contains(o)
        return Button {
            if on {
                draft.objectives.removeAll { $0 == o }
            } else {
                draft.objectives.append(o)
            }
        } label: {
            Text(o)
                .font(.footnote.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(on ? Color.swGreen.opacity(0.25) : Color.white.opacity(0.06), in: Capsule())
                .overlay(Capsule().strokeBorder(on ? Color.swGreen : Color.clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var questionnaire: some View {
        VStack(alignment: .leading, spacing: 18) {
            ScreenHeader(kicker: "Step 2 of 3", title: "Your sleep habits")

            VStack(spacing: 14) {
                Stepper(value: $draft.usualHours, in: 3...12, step: 0.5) {
                    Text("Usual sleep: \(String(format: "%g", draft.usualHours)) h")
                }
                Divider().opacity(0.3)
                Toggle("Do you wake up during the night?", isOn: $draft.wakesAtNight)
                Toggle("Do you feel tired when waking up?", isOn: $draft.tiredOnWaking)
                Toggle("Do you consume caffeine?", isOn: $draft.caffeine)
                Toggle("Do you use your phone before sleeping?", isOn: $draft.phoneBeforeBed)
                Toggle("Do you exercise regularly?", isOn: $draft.exercise)
            }
            .padding(18)
            .glassCard()

            VStack(alignment: .leading, spacing: 12) {
                Text("How consistent is your sleep schedule?")
                    .font(.subheadline)
                Picker("Consistency", selection: $draft.consistency) {
                    Text("Irregular").tag(0)
                    Text("So-so").tag(1)
                    Text("Consistent").tag(2)
                }
                .pickerStyle(.segmented)
            }
            .padding(18)
            .glassCard()
        }
    }

    private var focusAreas: [String] {
        var out: [String] = []
        if draft.usualHours < draft.goalHours - 0.5 { out.append("Sleep a little longer") }
        if draft.consistency == 0 { out.append("A steadier schedule") }
        if draft.caffeine { out.append("Caffeine earlier in the day") }
        if draft.phoneBeforeBed { out.append("A screen-free wind-down") }
        if draft.wakesAtNight || draft.tiredOnWaking { out.append("Fewer wake-ups and groggy mornings") }
        if out.isEmpty { out.append("Keep up your good habits") }
        return out
    }

    private var result: some View {
        VStack(alignment: .leading, spacing: 18) {
            ScreenHeader(kicker: "Step 3 of 3", title: "Your starting point",
                         subtitle: "Here is the sleep profile we'll build on")

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    MetricTile(label: "Usual sleep", value: "\(String(format: "%g", draft.usualHours)) h")
                    MetricTile(label: "Goal", value: "\(String(format: "%g", draft.goalHours)) h",
                               valueColor: Color.swGreen)
                }
                HStack(spacing: 12) {
                    MetricTile(label: "Suggested bedtime", value: clockString(Coach.bedMinutes(for: draft)))
                    MetricTile(label: "Wake-up", value: clockString(draft.wakeMinutes))
                }
            }
            .padding(18)
            .glassCard()

            VStack(alignment: .leading, spacing: 10) {
                SectionLabel("What we'll focus on")
                ForEach(focusAreas, id: \.self) { f in
                    HStack(spacing: 10) {
                        Image(systemName: "sparkle").foregroundStyle(Color.swGreen)
                        Text(f).font(.subheadline)
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard()

            Text("We'll ask to send notifications for bedtime reminders and your alarm. You can change this any time in Profile.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}
