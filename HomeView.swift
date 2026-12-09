import SwiftUI

private struct EditorTarget: Identifiable {
    let id = UUID()
    let start: Date?
}

struct HomeView: View {
    @EnvironmentObject var store: SleepStore
    @State private var editor: EditorTarget? = nil
    @State private var showCalc = false

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        if h < 12 { return "Good morning" }
        if h < 18 { return "Good afternoon" }
        return "Good evening"
    }

    private var title: String {
        let n = store.profile.name.trimmingCharacters(in: .whitespaces)
        return n.isEmpty ? greeting : "\(greeting), \(n)"
    }

    private var kicker: String {
        Date().formatted(.dateTime.weekday(.wide)) + " · your sleep"
    }

    private var subtitle: String {
        guard let s = store.latest else { return "Log your first night to get started" }
        if Calendar.current.isDateInToday(s.day) { return "Here's how you slept last night" }
        return "Your last recorded night · " + s.wake.formatted(.dateTime.day().month(.abbreviated))
    }

    private let twoColumns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                ScreenHeader(kicker: kicker, title: title, subtitle: subtitle)

                if let start = store.activeStart {
                    SleepingCard(start: start) { editor = EditorTarget(start: start) }
                } else {
                    startCard
                }

                if let s = store.latest {
                    lastNight(s)
                } else {
                    emptyCard
                }

                planCard

                HStack(spacing: 12) {
                    smallButton("Add a night", icon: "plus") { editor = EditorTarget(start: nil) }
                    smallButton("Calculator", icon: "moon.zzz") { showCalc = true }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .aurora()
        .sheet(item: $editor) { target in
            SessionEditorSheet(activeStart: target.start)
        }
        .sheet(isPresented: $showCalc) { CalculatorView() }
    }

    // MARK: Pieces

    private var startCard: some View {
        VStack(spacing: 16) {
            Text("Ready for bed?")
                .font(.system(size: 22, weight: .semibold, design: .rounded))
            Text("Tap start when you lie down. You can close the app.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                withAnimation(.spring) { store.activeStart = Date() }
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: "moon.stars")
                        .font(.system(size: 36, weight: .light))
                    Text("START")
                        .font(.callout.weight(.medium))
                        .tracking(4)
                }
                .frame(width: 150, height: 150)
            }
            .buttonStyle(.plain)
            .glass(Circle(), tint: Color.swBlue.opacity(0.35), interactive: true)
            .shadow(color: Color.swBlue.opacity(0.35), radius: 30)
            .padding(.vertical, 8)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 32)
    }

    private var emptyCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.bar.xaxis")
                .font(.title)
                .foregroundStyle(.secondary)
            Text("No nights yet")
                .font(.headline)
            Text("Press Start tonight, or tap Add a night to log a past one. Your score appears here.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .glassCard()
    }

    @ViewBuilder
    private func lastNight(_ s: SleepSession) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 8) {
                SectionLabel("Your sleep score")
                ScoreRing(score: s.score, lineWidth: 14, numberSize: 64)
                    .frame(width: 190, height: 190)
                    .padding(.vertical, 6)
                Text(SleepScorer.summary(for: s.score))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            LazyVGrid(columns: twoColumns, spacing: 12) {
                MetricTile(label: "Sleep duration", value: s.asleep.hoursMinutes)
                MetricTile(label: "Efficiency", value: "\(s.efficiency)%")
                MetricTile(label: "Bedtime", value: s.bedtime.shortTime)
                MetricTile(label: "Wake-up", value: s.wake.shortTime)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 32)

        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("Your sleep insight")
            Text(Coach.insight(latest: s, all: store.sessions))
                .font(.subheadline)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()

        SessionDetailCard(session: s, profile: store.profile)
    }

    private var planCard: some View {
        let p = store.profile
        let tips = Coach.tips(profile: p, all: store.sessions)
        return VStack(alignment: .leading, spacing: 14) {
            SectionLabel("Tonight's recommendation")
            LazyVGrid(columns: twoColumns, spacing: 12) {
                MetricTile(label: "Suggested bedtime", value: clockString(Coach.bedMinutes(for: p)),
                           valueColor: Color.swGreen)
                MetricTile(label: "Target wake-up", value: clockString(p.wakeMinutes))
                MetricTile(label: "Evening wind-down", value: clockString(Coach.windDownMinutes(for: p)))
                MetricTile(label: "Sleep target", value: "\(Coach.goalText(p)) h")
            }
            ForEach(tips) { t in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: t.icon)
                        .foregroundStyle(Color.swBlue)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t.title).font(.subheadline.weight(.medium))
                        Text(t.text).font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private func smallButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
        .glass(Capsule(), interactive: true)
    }
}
