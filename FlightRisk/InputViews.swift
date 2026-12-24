import FlightRiskCore
import SwiftUI

/// The tappable board. Geometry comes from `Board`, so what you see is what gets scored.
struct BoardView: View {
    @Environment(\.theme) private var theme
    let throwDart: (Dart) -> Void
    @State private var lastTap: CGPoint?

    /// Space outside the double ring for the numbers, as a multiple of the board radius.
    private static let margin = 1.14

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let radius = side / 2 / Self.margin
            Canvas { ctx, size in
                draw(ctx, centre: CGPoint(x: size.width / 2, y: size.height / 2), radius: radius)
            }
            .overlay {
                if let lastTap {
                    Text(theme.pin).font(.title2).position(lastTap).offset(x: 6, y: -10).allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())     // the corners count too: they're misses
            .gesture(DragGesture(minimumDistance: 0).onEnded { g in
                lastTap = g.location
                throwDart(Board.dart(x: (g.location.x - geo.size.width / 2) / radius,
                                     y: (g.location.y - geo.size.height / 2) / radius))
            })
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Dartboard. Tap where the dart landed, or switch to the keypad.")
        .accessibilityIdentifier("board")
    }

    private func draw(_ ctx: GraphicsContext, centre c: CGPoint, radius r: Double) {
        func disc(_ f: Double) -> Path {
            Path(ellipseIn: CGRect(x: c.x - r * f, y: c.y - r * f, width: 2 * r * f, height: 2 * r * f))
        }
        ctx.fill(disc(Self.margin), with: .color(theme.boardDark))
        // The rim: neon glow, ship's rope, or a plain trim.
        let rim = disc(Self.margin - 0.008)
        switch theme.style {
        case .neon:
            ctx.stroke(rim, with: .color(theme.mint.opacity(0.35)), lineWidth: r * 0.06)
            ctx.stroke(rim, with: .color(theme.mint), lineWidth: r * 0.012)
        case .parchment:
            ctx.stroke(rim, with: .color(theme.sun), style: StrokeStyle(lineWidth: r * 0.028, dash: [r * 0.04, r * 0.022]))
        case .tombstone:
            ctx.stroke(rim, with: .color(theme.mint.opacity(0.7)), style: StrokeStyle(lineWidth: r * 0.014, dash: [r * 0.012, r * 0.02]))
        case .sticker:
            ctx.stroke(rim, with: .color(theme.sun), lineWidth: r * 0.016)
        }
        let rings: [(outer: Double, even: Color, odd: Color)] = [
            (Board.doubleOuter, theme.tomato, theme.mint), (Board.doubleInner, theme.boardDark, theme.boardLight),
            (Board.trebleOuter, theme.tomato, theme.mint), (Board.trebleInner, theme.boardDark, theme.boardLight),
        ]
        for ring in rings {
            for (i, n) in Board.order.enumerated() {
                var p = Path()
                p.move(to: c)
                p.addArc(center: c, radius: r * ring.outer, startAngle: .degrees(Double(i) * 18 - 99),
                         endAngle: .degrees(Double(i) * 18 - 81), clockwise: false)
                ctx.fill(p, with: .color(i % 2 == 0 ? ring.even : ring.odd))
                ctx.stroke(p, with: .color(.gray.opacity(0.6)), lineWidth: 0.6)
                if ring.outer == Board.doubleOuter {
                    let a = Double(i) * .pi / 10
                    ctx.draw(Text(String(n)).font(.system(size: r * 0.1, weight: .heavy, design: .rounded)).foregroundColor(theme.cream),
                             at: CGPoint(x: c.x + sin(a) * r * 1.07, y: c.y - cos(a) * r * 1.07))
                }
            }
        }
        ctx.fill(disc(Board.outerBullRadius), with: .color(theme.mint))
        ctx.fill(disc(Board.bullRadius), with: .color(theme.tomato))
    }
}

/// Big buttons for people who'd rather not aim twice.
struct KeypadView: View {
    let throwDart: (Dart) -> Void
    @State private var multiplier = 1

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(1...3, id: \.self) { m in
                    key(["Single", "Double", "Treble"][m - 1], id: "mult-\(m)", tone: multiplier == m ? .primary : .plain, lit: multiplier == m) {
                        multiplier = m
                    }
                }
            }
            ForEach(0..<4, id: \.self) { row in
                HStack(spacing: 8) {
                    ForEach(1...5, id: \.self) { col in
                        let n = row * 5 + col
                        key(String(n), id: "key-\(n)") { send(Dart(n, multiplier)) }
                    }
                }
            }
            HStack(spacing: 8) {
                key("25", id: "key-25", tone: .go) { send(.outerBull) }
                key("BULL", id: "key-bull", tone: .danger) { send(.bull) }
                key("MISS", id: "key-miss", tone: .info) { send(.miss) }
            }
        }
    }

    private func send(_ d: Dart) {
        throwDart(d)
        multiplier = 1
    }

    private func key(_ label: String, id: String, tone: Tone = .plain, lit: Bool = false,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.headline.weight(.heavy))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .sticker(tone, lit: lit)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}
