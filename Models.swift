import SwiftUI

// MARK: - Stored data

struct Habits: Codable, Equatable {
    var caffeineLate = false
    var screenBeforeBed = false
    var exercised = false
}

struct ScoreBreakdown: Codable, Equatable {
    var duration: Int
    var consistency: Int
    var timing: Int
    var habits: Int
    var total: Int
}

struct SleepSession: Identifiable, Codable, Equatable {
    var id = UUID()
    var bedtime: Date          // got into bed
    var fellAsleep: Date       // estimated time you fell asleep
    var wake: Date
    var awakenings: Int
    var rested: Int            // 1...5, how rested you felt
    var habits: Habits
    var breakdown: ScoreBreakdown
    var tracked: Bool          // true = recorded live with Start / Wake up
    var isDemo = false

    var score: Int { breakdown.total }
    var timeInBed: TimeInterval { max(0, wake.timeIntervalSince(bedtime)) }
    var asleep: TimeInterval {
        max(0, wake.timeIntervalSince(fellAsleep) - Double(awakenings) * SleepScorer.minutesPerAwakening * 60)
    }
    var efficiency: Int {
        timeInBed > 0 ? min(100, Int((asleep / timeInBed * 100).rounded())) : 0
    }
    var day: Date { Calendar.current.startOfDay(for: wake) }
}

struct Profile: Codable, Equatable {
    var onboarded = false
    var name = ""
    var age = 25
    var schedule = "Standard"
    var bedMinutes = 22 * 60 + 30
    var wakeMinutes = 7 * 60
    var goalHours = 8.0
    var objectives: [String] = []

    // Questionnaire
    var usualHours = 7.0
    var wakesAtNight = false
    var tiredOnWaking = false
    var caffeine = false
    var phoneBeforeBed = false
    var exercise = false
    var consistency = 1        // 0 irregular, 1 so-so, 2 consistent

    // Notifications
    var bedtimeReminder = true
    var windDownReminder = true
    var morningReport = true
    var weeklySummary = true

    static let allObjectives = ["More energy", "Steady schedule", "Fall asleep faster",
                                "Better recovery", "Sharper focus", "Fewer wake-ups"]
    static let schedules = ["Early starts", "Standard", "Flexible", "Late or shifts"]
}

struct AlarmSettings: Codable, Equatable {
    var enabled = false
    var wakeMinutes = 7 * 60
    var windowMinutes = 0
    var repeatDays = [1, 2, 3, 4, 5, 6, 7]   // Calendar weekdays: 1 = Sunday
    var sound = true
}

struct AppData: Codable, Equatable {
    var profile = Profile()
    var alarm = AlarmSettings()
    var sessions: [SleepSession] = []
}

// MARK: - Scoring
//
// Score S = 0.40 D + 0.25 C + 0.20 T + 0.15 H
//   D = duration vs your goal, C = consistency vs your last 7 nights,
//   T = timing vs your preferred bedtime / wake-up, H = habits and how rested you feel.

struct Factor: Identifiable {
    let id = UUID()
    let icon: String
    let text: String
    let good: Bool
}

enum SleepScorer {
    /// Estimated time awake per night-time awakening (used for sleep duration and efficiency).
    static let minutesPerAwakening = 8.0

    static func circDiff(_ a: Int, _ b: Int) -> Int {
        let d = abs(a - b) % 1440
        return min(d, 1440 - d)
    }

    /// Average clock time (handles times around midnight).
    static func circularMean(_ values: [Int]) -> Int? {
        guard !values.isEmpty else { return nil }
        let angles = values.map { Double($0) / 1440.0 * 2.0 * Double.pi }
        let s = angles.map { sin($0) }.reduce(0, +)
        let c = angles.map { cos($0) }.reduce(0, +)
        var a = atan2(s, c)
        if a < 0 { a += 2.0 * Double.pi }
        return Int((a / (2.0 * Double.pi) * 1440.0).rounded()) % 1440
    }

    static func clamp(_ x: Double) -> Int {
        Int(max(0.0, min(100.0, x)).rounded())
    }

    static func breakdown(bedtime: Date, fellAsleep: Date, wake: Date, awakenings: Int,
                          rested: Int, habits: Habits, profile: Profile,
                          history: [SleepSession]) -> ScoreBreakdown {
        let asleepSeconds = wake.timeIntervalSince(fellAsleep) - Double(awakenings) * minutesPerAwakening * 60
        let asleepHours = max(0.0, asleepSeconds) / 3600.0

        // Duration
        let goal = profile.goalHours
        let deficit = goal - asleepHours
        var d = 100.0
        if deficit > 0.5 {
            d = 100.0 - (deficit - 0.5) * 28.0
        } else if asleepHours > goal + 1.5 {
            d = 100.0 - (asleepHours - goal - 1.5) * 20.0
        }

        let bed = bedtime.minutesOfDay
        let wk = wake.minutesOfDay

        // Consistency (vs the last 7 nights)
        var c = 80.0
        let recent = Array(history.sorted { $0.wake > $1.wake }.prefix(7))
        if recent.count >= 2,
           let bedAvg = circularMean(recent.map { $0.bedtime.minutesOfDay }),
           let wakeAvg = circularMean(recent.map { $0.wake.minutesOfDay }) {
            let dev = Double(circDiff(bed, bedAvg) + circDiff(wk, wakeAvg)) / 2.0
            c = 100.0 - dev / 1.2
        }

        // Timing (vs your preferred schedule)
        let tdev = Double(circDiff(bed, profile.bedMinutes) + circDiff(wk, profile.wakeMinutes)) / 2.0
        let t = 100.0 - tdev / 1.5

        // Habits
        var h = 85.0
        if habits.exercised { h += 10.0 }
        if habits.caffeineLate { h -= 20.0 }
        if habits.screenBeforeBed { h -= 15.0 }
        h -= Double(min(awakenings, 4)) * 6.0
        h += Double(rested - 3) * 5.0

        let dI = clamp(d)
        let cI = clamp(c)
        let tI = clamp(t)
        let hI = clamp(h)
        let total = clamp(0.4 * Double(dI) + 0.25 * Double(cI) + 0.2 * Double(tI) + 0.15 * Double(hI))
        return ScoreBreakdown(duration: dI, consistency: cI, timing: tI, habits: hI, total: total)
    }

    static func color(for score: Int) -> Color {
        // Smooth gradient: 40 or less = red, 100 = green
        let t = max(0.0, min(1.0, (Double(score) - 40.0) / 60.0))
        return Color(hue: t * 0.36, saturation: 0.75, brightness: 0.95)
    }

    static func label(for score: Int) -> String {
        switch score {
        case 90...: return "Excellent"
        case 80..<90: return "Good"
        case 70..<80: return "Moderate"
        case 60..<70: return "Below average"
        default: return "Needs improvement"
        }
    }

    static func summary(for score: Int) -> String {
        switch score {
        case 90...: return "An excellent night of recovery"
        case 80..<90: return "A good night of recovery"
        case 70..<80: return "A decent night with room to improve"
        case 60..<70: return "A below-average night"
        default: return "A tough night. Go easy on yourself today."
        }
    }

    /// Plain-language reasons behind a score.
    static func factors(for s: SleepSession, profile: Profile) -> [Factor] {
        var out: [Factor] = []
        let goalText = String(format: "%g", profile.goalHours)

        let diffHours = s.asleep / 3600.0 - profile.goalHours
        if diffHours >= -0.5 {
            out.append(Factor(icon: "checkmark.circle", text: "You slept \(s.asleep.hoursMinutes), in line with your \(goalText)h goal.", good: true))
        } else {
            let short = Int(-diffHours * 60.0)
            out.append(Factor(icon: "exclamationmark.circle", text: "You slept \(s.asleep.hoursMinutes), about \(short) min short of your \(goalText)h goal.", good: false))
        }

        var off = (s.bedtime.minutesOfDay - profile.bedMinutes + 1440) % 1440
        if off > 720 { off -= 1440 }
        if abs(off) <= 20 {
            out.append(Factor(icon: "clock", text: "Your bedtime was right on target.", good: true))
        } else if off > 0 {
            out.append(Factor(icon: "clock", text: "You went to bed \(off) min later than your target.", good: false))
        } else {
            out.append(Factor(icon: "clock", text: "You went to bed \(-off) min earlier than your target.", good: false))
        }

        if s.awakenings == 0 {
            out.append(Factor(icon: "moon.zzz", text: "No waking up during the night.", good: true))
        } else {
            out.append(Factor(icon: "moon.zzz", text: "You woke up \(s.awakenings)x during the night.", good: false))
        }

        if s.habits.caffeineLate {
            out.append(Factor(icon: "cup.and.saucer", text: "Late caffeine can delay and lighten sleep.", good: false))
        }
        if s.habits.screenBeforeBed {
            out.append(Factor(icon: "iphone", text: "Screens before bed make it harder to wind down.", good: false))
        }
        if s.habits.exercised {
            out.append(Factor(icon: "figure.run", text: "Exercise during the day supports deeper sleep.", good: true))
        }
        return Array(out.prefix(5))
    }
}

// MARK: - Helpers

func clockString(_ minutes: Int) -> String {
    let m = ((minutes % 1440) + 1440) % 1440
    return String(format: "%02d:%02d", m / 60, m % 60)
}

extension Date {
    var minutesOfDay: Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: self)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
    /// 24-hour clock, e.g. "22:45"
    var shortTime: String { clockString(minutesOfDay) }
}

extension TimeInterval {
    /// "7h 45m"
    var hoursMinutes: String {
        let total = Int(self / 60)
        return "\(total / 60)h \(total % 60)m"
    }
}

/// Lets a DatePicker edit a "minutes after midnight" Int.
func timeBinding(_ minutes: Binding<Int>) -> Binding<Date> {
    Binding<Date>(
        get: {
            Calendar.current.date(bySettingHour: minutes.wrappedValue / 60,
                                  minute: minutes.wrappedValue % 60,
                                  second: 0, of: Date()) ?? Date()
        },
        set: { newValue in
            let c = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            minutes.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        }
    )
}
