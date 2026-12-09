import SwiftUI
import Charts

struct InsightsView: View {
    @EnvironmentObject var store: SleepStore

    private enum Span: Int, CaseIterable, Identifiable {
        case week = 7
        case month = 30
        var id: Int { rawValue }
        var title: String { self == .week ? "Week" : "Month" }
    }

    @State private var span: Span = .week
    @State private var monthAnchor = Date()
    @State private var selected: Date? = nil

    private let threeColumns = [GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)]

    private var interval: DateInterval {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let start = cal.date(byAdding: .day, value: -(span.rawValue - 1), to: today) ?? today
        let end = cal.date(byAdding: .day, value: 1, to: today) ?? Date()
        return DateInterval(start: start, end: end)
    }

    private var axisFormat: Date.FormatStyle {
        span == .week ? Date.FormatStyle().weekday(.narrow) : Date.FormatStyle().day()
    }

    private var scoresByDay: [Date: Int] {
        let groups = Dictionary(grouping: store.sessions) { $0.day }
        return groups.mapValues { list in
            let total = list.map { $0.score }.reduce(0, +)
            return Int((Double(total) / Double(list.count)).rounded())
        }
    }

    var body: some View {
        let list = store.sessions(in: interval)
        let st = store.stats(for: list)
        let points = store.dayPoints(for: list)

        ScrollView {
            VStack(spacing: 18) {
                ScreenHeader(kicker: "Insights", title: "Your sleep",
                             subtitle: "Trends from the last \(span.rawValue) days")

                Picker("Period", selection: $span) {
                    ForEach(Span.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)

                if list.isEmpty {
                    Text("No nights in this period yet. Add a night from Home.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .glassCard()
                } else {
                    statsCard(st)
                    hoursChart(points)
                    scoreChart(points)
                    consistencyCard(st)
                }

                stagesCard
                calendarCard
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .aurora()
    }

    // MARK: Stats

    private func statsCard(_ st: PeriodStats) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionLabel(span == .week ? "Weekly statistics" : "Monthly statistics")
            LazyVGrid(columns: threeColumns, spacing: 12) {
                MetricTile(label: "Avg score", value: "\(st.avgScore)",
                           valueColor: SleepScorer.color(for: st.avgScore))
                MetricTile(label: "Avg sleep", value: st.avgAsleep.hoursMinutes)
                MetricTile(label: "Nights", value: "\(st.count)")
                MetricTile(label: "Avg bedtime", value: st.avgBed.map { clockString($0) } ?? "-")
                MetricTile(label: "Avg wake-up", value: st.avgWake.map { clockString($0) } ?? "-")
                MetricTile(label: "Consistency", value: "\(st.avgConsistency)")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private func hoursChart(_ points: [DayPoint]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel("Hours asleep")
            Chart {
                ForEach(points) { p in
                    BarMark(x: .value("Day", p.date, unit: .day),
                            y: .value("Hours", p.hours))
                        .foregroundStyle(Color.swBlue)
                        .cornerRadius(3)
                }
                RuleMark(y: .value("Goal", store.profile.goalHours))
                    .foregroundStyle(Color.swGreen.opacity(0.7))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
            .chartXScale(domain: interval.start...interval.end)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: span == .week ? 1 : 7)) { _ in
                    AxisValueLabel(format: axisFormat)
                }
            }
            .frame(height: 160)
            Text("Dashed line is your sleep goal.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private func scoreChart(_ points: [DayPoint]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel("Sleep score")
            Chart {
                ForEach(points) { p in
                    LineMark(x: .value("Day", p.date, unit: .day),
                             y: .value("Score", p.score))
                        .foregroundStyle(Color.swGreen)
                        .interpolationMethod(.catmullRom)
                    PointMark(x: .value("Day", p.date, unit: .day),
                              y: .value("Score", p.score))
                        .foregroundStyle(Color.swGreen)
                }
            }
            .chartXScale(domain: interval.start...interval.end)
            .chartYScale(domain: 0...100)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: span == .week ? 1 : 7)) { _ in
                    AxisValueLabel(format: axisFormat)
                }
            }
            .frame(height: 160)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private func consistencyCard(_ st: PeriodStats) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Consistency")
            if let best = st.mostConsistent {
                row("Most consistent night", best)
            }
            if let worst = st.leastConsistent {
                row("Least consistent night", worst)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private func row(_ label: String, _ s: SleepSession) -> some View {
        HStack {
            Text(label).font(.subheadline)
            Spacer()
            Text(s.wake.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var stagesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("Sleep stages")
            Text("Deep, REM and core sleep need an Apple Watch or another tracker that measures them. This version estimates duration, efficiency and consistency from the times you log.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    // MARK: Calendar history

    private var calendarCard: some View {
        VStack(spacing: 14) {
            SectionLabel("History")
            HStack {
                Button { shiftMonth(-1) } label: {
                    Image(systemName: "chevron.left").frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                Spacer()
                Text(monthAnchor.formatted(.dateTime.month(.wide).year()))
                    .font(.title3.weight(.light))
                Spacer()
                Button { shiftMonth(1) } label: {
                    Image(systemName: "chevron.right").frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
            }
            MonthGrid(month: monthAnchor, scores: scoresByDay, compact: false, selected: $selected)
            LegendBar()
            dayDetail
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 30)
    }

    @ViewBuilder
    private var dayDetail: some View {
        if let day = selected {
            let items = store.sessions(on: day).sorted { $0.wake > $1.wake }
            if items.isEmpty {
                Text("No sleep saved for \(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 10)
            } else {
                ForEach(items) { s in
                    SessionDetailCard(session: s, profile: store.profile) {
                        withAnimation { store.delete(s.id) }
                    }
                }
            }
        } else {
            Text("Tap a day to see its score")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func shiftMonth(_ value: Int) {
        selected = nil
        withAnimation(.snappy) {
            monthAnchor = Calendar.current.date(byAdding: .month, value: value, to: monthAnchor) ?? monthAnchor
        }
    }
}
