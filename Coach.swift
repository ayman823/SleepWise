import Foundation

struct Tip: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let text: String
}

/// Simple rule-based recommendations (bedtime, caffeine, screens, recovery, consistency).
enum Coach {
    private static func wrap(_ minutes: Int) -> Int {
        ((minutes % 1440) + 1440) % 1440
    }

    /// Bedtime that fits your wake-up time and sleep goal (plus ~15 min to fall asleep).
    static func bedMinutes(for p: Profile) -> Int {
        wrap(p.wakeMinutes - Int(p.goalHours * 60) - 15)
    }

    static func windDownMinutes(for p: Profile) -> Int {
        wrap(bedMinutes(for: p) - 45)
    }

    static func goalText(_ p: Profile) -> String {
        String(format: "%g", p.goalHours)
    }

    static func insight(latest s: SleepSession, all: [SleepSession]) -> String {
        let others = all.filter { $0.id != s.id }.prefix(7)
        var parts: [String] = []
        if others.count >= 2 {
            let avg = others.map { $0.asleep }.reduce(0, +) / Double(others.count)
            let diff = Int((s.asleep - avg) / 60)
            if diff > 15 {
                parts.append("You slept \(diff) min longer than your recent average.")
            } else if diff < -15 {
                parts.append("You slept \(-diff) min less than your recent average.")
            } else {
                parts.append("Your sleep time is right around your recent average.")
            }
        } else {
            parts.append("Keep logging nights and your trends will appear here.")
        }
        if s.breakdown.consistency < 70 {
            parts.append("Your schedule varied from usual. A steadier bedtime could lift your score.")
        } else {
            parts.append("Keeping a consistent bedtime is helping your routine.")
        }
        return parts.joined(separator: " ")
    }

    static func tips(profile p: Profile, all: [SleepSession]) -> [Tip] {
        var out: [Tip] = []
        let recent = Array(all.prefix(7))
        let lateCaffeine = recent.filter { $0.habits.caffeineLate }.count
        let screens = recent.filter { $0.habits.screenBeforeBed }.count

        out.append(Tip(icon: "bed.double", title: "Bedtime",
                       text: "Be in bed by \(clockString(bedMinutes(for: p))) to wake at \(clockString(p.wakeMinutes)) with your \(goalText(p)) h goal."))

        if p.caffeine || lateCaffeine >= 2 {
            out.append(Tip(icon: "cup.and.saucer", title: "Caffeine",
                           text: "Try to have your last coffee at least 8 hours before bed."))
        }
        if p.phoneBeforeBed || screens >= 2 {
            out.append(Tip(icon: "iphone", title: "Screens",
                           text: "Put your phone away 30 to 60 minutes before bed."))
        }
        let latestConsistency = recent.first?.breakdown.consistency ?? 100
        if p.consistency == 0 || latestConsistency < 70 {
            out.append(Tip(icon: "clock", title: "Consistency",
                           text: "Keep bedtime and wake-up within 30 minutes of your usual, even on weekends."))
        }
        if let l = recent.first, l.asleep / 3600.0 < p.goalHours - 0.5 {
            out.append(Tip(icon: "heart", title: "Recovery",
                           text: "You were short on sleep. Go easy today and aim for an earlier night."))
        } else if p.exercise == false {
            out.append(Tip(icon: "figure.walk", title: "Recovery",
                           text: "Daytime movement, even a walk, helps you sleep more deeply."))
        }
        return Array(out.prefix(4))
    }
}
