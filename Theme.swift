import SwiftUI

// MARK: - Colors (from the design spec)

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255.0,
                  green: Double((hex >> 8) & 0xFF) / 255.0,
                  blue: Double(hex & 0xFF) / 255.0,
                  opacity: opacity)
    }
    static let swGreen = Color(hex: 0x7DDBA8)
    static let swBlue = Color(hex: 0x8FA8FF)
    static let swBorder = Color(hex: 0x383A40)
}

// MARK: - Liquid Glass helper
// On iOS 26+ (built with Xcode 26) this uses Apple's real Liquid Glass.
// On older iOS or older Xcode it falls back to a frosted material, so it always builds.

extension View {
    @ViewBuilder
    func glass<S: InsettableShape>(_ shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.tint(tint).interactive(interactive), in: shape)
        } else {
            self.fallbackGlass(shape, tint: tint)
        }
        #else
        self.fallbackGlass(shape, tint: tint)
        #endif
    }

    func glassCard(cornerRadius: CGFloat = 26, tint: Color? = nil) -> some View {
        self.glass(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), tint: tint)
    }

    fileprivate func fallbackGlass<S: InsettableShape>(_ shape: S, tint: Color?) -> some View {
        self
            .background(.ultraThinMaterial, in: shape)
            .background((tint ?? Color.clear).opacity(0.5), in: shape)
            .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 0.8))
    }

    func aurora() -> some View {
        self.background { AuroraBackground() }
    }
}

// MARK: - Background

struct AuroraBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x101114), Color(hex: 0x14161B)],
                startPoint: .top, endPoint: .bottom)
            Circle().fill(Color.swBlue.opacity(0.22))
                .frame(width: 320, height: 320).blur(radius: 100).offset(x: -130, y: -280)
            Circle().fill(Color.swGreen.opacity(0.14))
                .frame(width: 300, height: 300).blur(radius: 100).offset(x: 150, y: 120)
            Circle().fill(Color.swBlue.opacity(0.12))
                .frame(width: 300, height: 300).blur(radius: 110).offset(x: -90, y: 340)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Components

struct SectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.medium))
            .tracking(3)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ScreenHeader: View {
    let kicker: String
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(kicker.uppercased())
                .font(.caption.weight(.medium))
                .tracking(3)
                .foregroundStyle(.secondary)
            Text(title)
                .font(.system(size: 36, weight: .semibold, design: .rounded))
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ScoreRing: View {
    let score: Int
    var lineWidth: CGFloat = 12
    var numberSize: CGFloat = 54
    var showLabel = true

    var body: some View {
        let color = SleepScorer.color(for: score)
        ZStack {
            Circle().stroke(Color.white.opacity(0.10), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(max(0, min(100, score))) / 100)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(0.6), radius: 8)
            VStack(spacing: 2) {
                Text("\(score)")
                    .font(.system(size: numberSize, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                if showLabel {
                    Text(SleepScorer.label(for: score).uppercased())
                        .font(.system(size: 9, weight: .medium))
                        .tracking(1.5)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            .padding(.horizontal, lineWidth + 4)
        }
    }
}

struct StarRating: View {
    @Binding var value: Int

    var body: some View {
        HStack(spacing: 10) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= value ? "star.fill" : "star")
                    .font(.title2)
                    .foregroundStyle(i <= value ? Color.yellow : Color.white.opacity(0.35))
                    .onTapGesture { value = i }
            }
        }
    }
}

struct PillButton: View {
    let title: String
    var tint: Color = .indigo
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(.callout.weight(.medium))
                .tracking(3)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
        }
        .buttonStyle(.plain)
        .glass(Capsule(), tint: tint.opacity(0.45), interactive: true)
    }
}

struct MetricTile: View {
    let label: String
    let value: String
    var valueColor: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(.system(size: 10, weight: .medium))
                .tracking(1.5)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct ComponentBar: View {
    let title: String
    let weight: String
    let value: Int

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(title).font(.subheadline)
                Text(weight).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text("\(value)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SleepScorer.color(for: value))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(SleepScorer.color(for: value))
                        .frame(width: geo.size.width * CGFloat(max(0, min(100, value))) / 100)
                }
            }
            .frame(height: 6)
        }
    }
}

struct LegendBar: View {
    var body: some View {
        HStack(spacing: 10) {
            Text("POOR").font(.caption2).tracking(2).foregroundStyle(.secondary)
            LinearGradient(
                colors: [0.0, 0.2, 0.4, 0.6, 0.8, 1.0].map { Color(hue: $0 * 0.36, saturation: 0.75, brightness: 0.95) },
                startPoint: .leading, endPoint: .trailing)
                .frame(height: 6)
                .clipShape(Capsule())
            Text("GREAT").font(.caption2).tracking(2).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
    }
}
