import Foundation
import SwiftUI

struct PeriodStats {
    var count = 0
    var avgScore = 0
    var avgAsleep: TimeInterval = 0
    var avgBed: Int? = nil
    var avgWake: Int? = nil
    var avgConsistency = 0
    var mostConsistent: SleepSession? = nil
    var leastConsistent: SleepSession? = nil
}

struct DayPoint: Identifiable {
    let date: Date
    let score: Double
    let hours: Double
    var id: Date { date }
}

@MainActor
final class SleepStore: ObservableObject {
    private enum Keys {
        static let active = "activeStart"
    }

    @Published var data = AppData() {
        didSet { save() }
    }

    /// Set while you are sleeping (between Start and Wake up). Saved, so you can close the app overnight.
    @Published var activeStart: Date? {
        didSet {
            UserDefaults.standard.set(activeStart?.timeIntervalSince1970 ?? 0, forKey: Keys.active)
        }
    }

    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("sleepwise_data_v2.json")
    }

    init() {
        let t = UserDefaults.standard.double(forKey: Keys.active)
        activeStart = t > 0 ? Date(timeIntervalSince1970: t) : nil
        if let raw = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode(AppData.self, from: raw) {
            data = decoded
        }
    }

    // MARK: Convenience

    var profile: Profile { data.profile }
    var sessions: [SleepSession] { data.sessions }
    var latest: SleepSession? { data.sessions.first }

    // MARK: Sessions

    func makeBreakdown(bedtime: Date, fellAsleep: Date, wake: Date, awakenings: Int,
                       rested: Int, habits: Habits) -> ScoreBreakdown {
        SleepScorer.breakdown(bedtime: bedtime, fellAsleep: fellAsleep, wake: wake,
                              awakenings: awakenings, rested: rested, habits: habits,
                              profile: data.profile, history: data.sessions)
    }

    func addSession(bedtime: Date, fellAsleep: Date, wake: Date, awakenings: Int,
                    rested: Int, habits: Habits, tracked: Bool) {
        let b = makeBreakdown(bedtime: bedtime, fellAsleep: fellAsleep, wake: wake,
                              awakenings: awakenings, rested: rested, habits: habits)
        var list = data.sessions
        list.append(SleepSession(bedtime: bedtime, fellAsleep: fellAsleep, wake: wake,
                                 awakenings: awakenings, rested: rested, habits: habits,
                                 breakdown: b, tracked: tracked))
        list.sort { $0.wake > $1.wake }
        data.sessions = list
    }

    func delete(_ id: UUID) {
        data.sessions.removeAll { $0.id == id }
    }

    func sessions(in interval: DateInterval) -> [SleepSession] {
        data.sessions.filter { interval.contains($0.wake) }
    }

    func sessions(on day: Date) -> [SleepSession] {
        let cal = Calendar.current
        return data.sessions.filter { cal.isDate($0.wake, inSameDayAs: day) }
    }

    // MARK: Statistics

    func stats(for list: [SleepSession]) -> PeriodStats {
        var st = PeriodStats()
        guard !list.isEmpty else { return st }
        let n = Double(list.count)
        st.count = list.count
        st.avgScore = Int((Double(list.map { $0.score }.reduce(0, +)) / n).rounded())
        st.avgAsleep = list.map { $0.asleep }.reduce(0, +) / n
        st.avgBed = SleepScorer.circularMean(list.map { $0.bedtime.minutesOfDay })
        st.avgWake = SleepScorer.circularMean(list.map { $0.wake.minutesOfDay })
        st.avgConsistency = Int((Double(list.map { $0.breakdown.consistency }.reduce(0, +)) / n).rounded())
        st.mostConsistent = list.max { $0.breakdown.consistency < $1.breakdown.consistency }
        st.leastConsistent = list.min { $0.breakdown.consistency < $1.breakdown.consistency }
        return st
    }

    /// One point per calendar day (average if there is more than one session).
    func dayPoints(for list: [SleepSession]) -> [DayPoint] {
        let groups = Dictionary(grouping: list) { $0.day }
        var points: [DayPoint] = []
        for (day, items) in groups {
            let count = Double(items.count)
            let score = Double(items.map { $0.score }.reduce(0, +)) / count
            let hours = items.map { $0.asleep }.reduce(0, +) / 3600.0
            points.append(DayPoint(date: day, score: score, hours: hours))
        }
        return points.sorted { $0.date < $1.date }
    }

    // MARK: Notifications

    func refreshNotifications() {
        guard data.profile.onboarded else { return }
        let p = data.profile
        let a = data.alarm
        Task {
            _ = await NotificationManager.requestAuthorization()
            NotificationManager.reschedule(profile: p, alarm: a)
        }
    }

    // MARK: Data management

    func eraseAll() {
        data = AppData()
        activeStart = nil
        NotificationManager.clearAll()
    }

    func removeDemoData() {
        data.sessions.removeAll { $0.isDemo }
    }

    func addDemoData() {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var built = data.sessions.filter { !$0.isDemo }
        for i in stride(from: 40, through: 1, by: -1) {
            guard let wakeDay = cal.date(byAdding: .day, value: -i, to: today),
                  let prevDay = cal.date(byAdding: .day, value: -1, to: wakeDay),
                  let base = cal.date(bySettingHour: 22, minute: 0, second: 0, of: prevDay) else { continue }
            let a = Double((i * 37) % 23) / 22.0
            let b = Double((i * 53) % 19) / 18.0
            let c = Double((i * 29) % 11) / 10.0
            let bedOffset = 15 + Int(a * 120.0)
            let latency = 8 + Int(b * 25.0)
            let sleepHours = 5.6 + c * 3.0
            let awak = Int(b * 3.4)
            let bed = base.addingTimeInterval(Double(bedOffset) * 60.0)
            let fell = bed.addingTimeInterval(Double(latency) * 60.0)
            let extra = Double(awak) * SleepScorer.minutesPerAwakening * 60.0
            let wake = fell.addingTimeInterval(sleepHours * 3600.0 + extra)
            let habits = Habits(caffeineLate: a > 0.7, screenBeforeBed: b > 0.55, exercised: c > 0.4)
            let rested = max(1, min(5, Int((sleepHours - 4.5).rounded())))
            let bd = SleepScorer.breakdown(bedtime: bed, fellAsleep: fell, wake: wake,
                                           awakenings: awak, rested: rested, habits: habits,
                                           profile: data.profile, history: built)
            built.append(SleepSession(bedtime: bed, fellAsleep: fell, wake: wake,
                                      awakenings: awak, rested: rested, habits: habits,
                                      breakdown: bd, tracked: false, isDemo: true))
        }
        built.sort { $0.wake > $1.wake }
        data.sessions = built
    }

    func exportCSV() -> String {
        let f = ISO8601DateFormatter()
        var rows = ["bedtime,fell_asleep,wake,asleep_minutes,time_in_bed_minutes,efficiency_pct,awakenings,rested,score,duration_score,consistency_score,timing_score,habit_score"]
        let real = data.sessions.filter { !$0.isDemo }.sorted { $0.wake < $1.wake }
        for s in real {
            let cols: [String] = [
                f.string(from: s.bedtime),
                f.string(from: s.fellAsleep),
                f.string(from: s.wake),
                String(Int(s.asleep / 60)),
                String(Int(s.timeInBed / 60)),
                String(s.efficiency),
                String(s.awakenings),
                String(s.rested),
                String(s.score),
                String(s.breakdown.duration),
                String(s.breakdown.consistency),
                String(s.breakdown.timing),
                String(s.breakdown.habits)
            ]
            rows.append(cols.joined(separator: ","))
        }
        return rows.joined(separator: "\n")
    }

    // MARK: Persistence

    private func save() {
        if let raw = try? JSONEncoder().encode(data) {
            try? raw.write(to: fileURL, options: .atomic)
        }
    }
}
