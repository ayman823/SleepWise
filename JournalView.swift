import SwiftUI

// MARK: - One month of colored days

struct MonthGrid: View {
    let month: Date
    let scores: [Date: Int]        // start of day -> average score
    let compact: Bool
    @Binding var selected: Date?

    private var cal: Calendar { .current }

    private var days: [Date?] {
        guard let interval = cal.dateInterval(of: .month, for: month) else { return [] }
        let first = interval.start
        let weekday = cal.component(.weekday, from: first)
        let lead = (weekday - cal.firstWeekday + 7) % 7
        let count = cal.range(of: .day, in: .month, for: first)?.count ?? 30
        var result: [Date?] = Array(repeating: nil, count: lead)
        for i in 0..<count {
            result.append(cal.date(byAdding: .day, value: i, to: first))
        }
        return result
    }

    private var weekdaySymbols: [String] {
        let s = cal.veryShortStandaloneWeekdaySymbols
        let f = cal.firstWeekday - 1
        return Array(s[f...]) + Array(s[..<f])
    }

    var body: some View {
        let spacing: CGFloat = compact ? 3 : 8
        let columns = Array(repeating: GridItem(.flexible(), spacing: spacing), count: 7)

        VStack(spacing: spacing) {
            if !compact {
                HStack(spacing: spacing) {
                    ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, sym in
                        Text(sym)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            LazyVGrid(columns: columns, spacing: spacing) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    if let day {
                        cell(for: day)
                    } else {
                        Color.clear.aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func cell(for day: Date) -> some View {
        let key = cal.startOfDay(for: day)
        let score = scores[key]
        let fill: Color = score.map { SleepScorer.color(for: $0) } ?? Color.white.opacity(0.07)
        let isSelected = selected.map { cal.isDate($0, inSameDayAs: day) } ?? false
        let isToday = cal.isDateInToday(day)
        let ringOpacity: Double = isSelected ? 0.95 : (isToday ? 0.4 : 0.0)

        ZStack {
            Circle()
                .fill(fill)
                .shadow(color: score == nil || compact ? Color.clear : fill.opacity(0.45), radius: 6)
            if !compact {
                Text("\(cal.component(.day, from: day))")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(score == nil ? Color.secondary : Color.black.opacity(0.7))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .overlay(
            Circle().strokeBorder(Color.white.opacity(ringOpacity), lineWidth: isSelected ? 2.5 : 1)
        )
        .contentShape(Circle())
        .onTapGesture {
            withAnimation(.snappy) { selected = key }
        }
    }
}

// MARK: - Full detail for one night

struct SessionDetailCard: View {
    let session: SleepSession
    let profile: Profile
    var onDelete: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 18) {
                ScoreRing(score: session.score, lineWidth: 9, numberSize: 36)
                    .frame(width: 112, height: 112)
                VStack(alignment: .leading, spacing: 5) {
                    Text(session.wake.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                        .font(.headline)
                    Text("\(session.bedtime.shortTime) → \(session.wake.shortTime)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("\(session.asleep.hoursMinutes) asleep · \(session.efficiency)% efficiency")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 3) {
                        ForEach(1...5, id: \.self) { i in
                            Image(systemName: i <= session.rested ? "star.fill" : "star")
                                .font(.caption2)
                                .foregroundStyle(i <= session.rested ? Color.yellow : Color.white.opacity(0.3))
                        }
                    }
                }
                Spacer(minLength: 0)
                if let onDelete {
                    Button(role: .destructive, action: onDelete) {
                        Image(systemName: "trash").font(.footnote)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
            }

            Divider().opacity(0.2)

            VStack(spacing: 12) {
                ComponentBar(title: "Duration", weight: "40%", value: session.breakdown.duration)
                ComponentBar(title: "Consistency", weight: "25%", value: session.breakdown.consistency)
                ComponentBar(title: "Timing", weight: "20%", value: session.breakdown.timing)
                ComponentBar(title: "Habits", weight: "15%", value: session.breakdown.habits)
            }

            Divider().opacity(0.2)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(SleepScorer.factors(for: session, profile: profile)) { f in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: f.icon)
                            .foregroundStyle(f.good ? Color.swGreen : Color.orange)
                            .frame(width: 22)
                        Text(f.text)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .padding(18)
        .glassCard(tint: SleepScorer.color(for: session.score).opacity(0.08))
    }
}
