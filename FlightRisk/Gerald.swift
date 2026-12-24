import SwiftUI

/// The mascot: a dartboard with googly eyes.
struct Gerald: View {
    var mood: Mood
    /// Changes make him wobble.
    var beat = 0
    @State private var tilt = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            func circle(_ x: Double, _ y: Double, _ r: Double) -> Path {
                Path(ellipseIn: CGRect(x: (x - r) * s, y: (y - r) * s, width: 2 * r * s, height: 2 * r * s))
            }
            ctx.fill(circle(0.5, 0.5, 0.5), with: .color(Theme.ink))
            for (radius, a, b) in [(0.47, Theme.tomato, Theme.mint), (0.39, Theme.ink, Theme.cream)] {
                for i in 0..<20 {
                    var p = Path()
                    p.move(to: CGPoint(x: s / 2, y: s / 2))
                    p.addArc(center: CGPoint(x: s / 2, y: s / 2), radius: radius * s,
                             startAngle: .degrees(Double(i) * 18 - 99), endAngle: .degrees(Double(i) * 18 - 81), clockwise: false)
                    ctx.fill(p, with: .color(i % 2 == 0 ? a : b))
                }
            }
            let eye = mood == .shocked ? 0.17 : 0.15
            let look: (Double, Double) = mood == .sad ? (0, 0.06) : mood == .shocked ? (0, -0.01) : (0.025, 0.025)
            for (x, dx) in [(0.34, look.0), (0.66, -look.0 * 0.6)] {
                ctx.fill(circle(x, 0.37, eye), with: .color(.white))
                ctx.stroke(circle(x, 0.37, eye), with: .color(Theme.ink), lineWidth: s * 0.025)
                ctx.fill(circle(x + dx, 0.37 + look.1, mood == .shocked ? 0.04 : 0.068), with: .color(Theme.ink))
                ctx.fill(circle(x + dx - 0.022, 0.37 + look.1 - 0.025, 0.02), with: .color(.white))
            }
            var mouth = Path()
            switch mood {
            case .happy:
                mouth.move(to: CGPoint(x: 0.3 * s, y: 0.64 * s))
                mouth.addQuadCurve(to: CGPoint(x: 0.7 * s, y: 0.64 * s), control: CGPoint(x: 0.5 * s, y: 1.0 * s))
                mouth.closeSubpath()
                ctx.fill(mouth, with: .color(Theme.ink))
            case .shocked:
                ctx.fill(circle(0.5, 0.71, 0.11), with: .color(Theme.ink))
            case .sad, .idle:
                let bend = mood == .sad ? 0.60 : 0.82
                mouth.move(to: CGPoint(x: 0.34 * s, y: 0.71 * s))
                mouth.addQuadCurve(to: CGPoint(x: 0.66 * s, y: 0.71 * s), control: CGPoint(x: 0.5 * s, y: bend * s))
                ctx.stroke(mouth, with: .color(Theme.ink), style: StrokeStyle(lineWidth: s * 0.06, lineCap: .round))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .rotationEffect(.degrees(tilt))
        .onChange(of: beat) { _ in
            guard !reduceMotion else { return }
            tilt = beat % 2 == 0 ? 14 : -14
            withAnimation(.interpolatingSpring(stiffness: 220, damping: 6)) { tilt = 0 }
        }
        .accessibilityHidden(true)
    }
}

struct SpeechBubble: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.bold))
            .lineLimit(3)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .sticker()
            .accessibilityIdentifier("quip")
    }
}
