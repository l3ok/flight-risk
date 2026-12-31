import FlightRiskCore
import SwiftUI

/// Sizes and shapes shared by the layers of the board. One unit is a 150th of the radius.
private struct BoardGeometry {
    /// The number ring outside the doubles, as a multiple of the board radius.
    static let margin = 1.14

    let centre: CGPoint
    let radius: Double

    init(_ size: CGSize) {
        centre = CGPoint(x: size.width / 2, y: size.height / 2)
        radius = Double(min(size.width, size.height)) / 2 / Self.margin
    }

    var unit: Double { radius / 150 }

    func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: Double(centre.x) + x * radius, y: Double(centre.y) + y * radius)
    }

    /// Out from the bull, turned clockwise from the 20.
    func polar(_ distance: Double, _ degrees: Double) -> CGPoint {
        let a: Double = degrees * .pi / 180
        return point(distance * sin(a), -distance * cos(a))
    }

    func unitPoint(_ p: CGPoint) -> CGPoint {
        CGPoint(x: (Double(p.x) - Double(centre.x)) / radius, y: (Double(p.y) - Double(centre.y)) / radius)
    }

    func disc(_ f: Double) -> Path {
        let r: Double = radius * f
        return Path(ellipseIn: CGRect(x: Double(centre.x) - r, y: Double(centre.y) - r, width: 2 * r, height: 2 * r))
    }

    /// One slice of a ring; `slot` counts clockwise from the 20.
    func wedge(_ slot: Int, _ inner: Double, _ outer: Double) -> Path {
        let from = Angle.degrees(Double(slot) * 18 - 99)
        let to = Angle.degrees(Double(slot) * 18 - 81)
        var p = Path()
        p.addArc(center: centre, radius: radius * outer, startAngle: from, endAngle: to, clockwise: false)
        p.addArc(center: centre, radius: radius * inner, startAngle: to, endAngle: from, clockwise: true)
        p.closeSubpath()
        return p
    }

    /// Everything that scores as this dart.
    func bed(_ d: Dart) -> Path {
        if d.number == 25 { return disc(d.multiplier == 2 ? Board.bullRadius : Board.outerBullRadius) }
        guard let slot = Board.order.firstIndex(of: d.number) else { return Path() }
        switch d.multiplier {
        case 3: return wedge(slot, Board.trebleInner, Board.trebleOuter)
        case 2: return wedge(slot, Board.doubleInner, Board.doubleOuter)
        default:
            var p = wedge(slot, Board.outerBullRadius, Board.trebleInner)
            p.addPath(wedge(slot, Board.trebleOuter, Board.doubleInner))
            return p
        }
    }

    func number(_ slot: Int, _ theme: Theme, _ color: Color) -> Text {
        Text(String(Board.order[slot])).font(theme.title(unit * 16)).foregroundColor(color)
    }
}

/// The tappable board. Geometry comes from `Board`, so what you see is what gets scored.
struct BoardView: View {
    @Environment(\.theme) private var theme
    let match: Match
    let taps: [Int: CGPoint]
    /// Somebody else's game: nothing to press.
    var watching = false
    let throwDart: (Dart, CGPoint?) -> Void
    /// Where the finger is right now.
    @GestureState private var finger: CGPoint? = nil

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let g = BoardGeometry(CGSize(width: side, height: side))
            ZStack {
                ZStack {
                    BoardFace().fontDesign(nil)     // or the numbers lose the theme's lettering
                    AimLayer(aims: match.state.aims, whole: match.state.aimsAtWholeNumbers).fontDesign(nil)
                    ForEach(pins) { pin in
                        DartPin(unit: g.unit, slot: pin.slot).position(g.point(pin.x, pin.y))
                    }
                    if let finger { FingerLayer(finger: finger, side: side) }
                }
                .contentShape(Rectangle())     // the corners count too: they're misses
                .gesture(
                    // Slide to adjust; it only counts when the finger lifts.
                    DragGesture(minimumDistance: 0)
                        .updating($finger) { value, state, _ in state = value.location }
                        .onEnded { value in
                            let p = g.unitPoint(value.location)
                            throwDart(Board.dart(x: Double(p.x), y: Double(p.y)), p)
                        }
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(watching ? "Dartboard" : "Dartboard. Tap where the dart landed, or switch to the keypad.")
                .accessibilityIdentifier("board")

                if !watching { missButton(g) }
            }
            .frame(width: side, height: side)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }

    private struct Pin: Identifiable {
        let id: String
        let slot: Int
        let x: Double
        let y: Double
    }

    private var pins: [Pin] {
        match.dartsInBoard.enumerated().map { slot, thrown in
            let id = "\(match.id)-\(thrown.entry)"
            if let tap = taps[thrown.entry] {
                // Wild misses still show, just inside the edge.
                let x = min(max(Double(tap.x), -1.08), 1.08)
                let y = min(max(Double(tap.y), -1.08), 1.08)
                return Pin(id: id, slot: slot, x: x, y: y)
            }
            let middle = Board.point(for: thrown.dart)
            let nudge = Double(slot - 1) * 0.03     // so three in the same bed don't hide each other
            return Pin(id: id, slot: slot, x: middle.x + nudge, y: middle.y + nudge)
        }
    }

    private func missButton(_ g: BoardGeometry) -> some View {
        let width = CGFloat(max(g.radius * 0.27, 48))
        let height = CGFloat(max(g.radius * 0.15, 34))
        return Button { throwDart(.miss, nil) } label: {
            Text("MISS")
                .titleFont(height * 0.46, theme)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(width: width, height: height - 4)
                .slab(.info)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("board-miss")
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
    }
}

/// The board itself and its surround. Takes no inputs but the theme, so it isn't redrawn for every dart.
private struct BoardFace: View {
    @Environment(\.theme) private var theme

    var body: some View {
        Canvas { ctx, size in
            let g = BoardGeometry(size)
            surround(ctx, g)
            face(ctx, g)
            wire(ctx, g)
            for slot in 0..<20 {
                ctx.draw(g.number(slot, theme, theme.cream), at: g.polar(1.07, Double(slot) * 18))
            }
        }
    }

    /// What holds the board up: a cabinet, a HUD, a ship's wheel, something spiky, a daisy, a cork
    /// noticeboard, a ring of rugby balls or a fat tyre.
    private func surround(_ ctx: GraphicsContext, _ g: BoardGeometry) {
        let u = g.unit
        var raised = ctx
        raised.addFilter(.shadow(color: .black.opacity(0.7), radius: 4 * u, x: 2 * u, y: 4 * u))
        switch theme.style {
        case .sticker:
            let half: Double = 1.115 * g.radius
            let box = CGRect(x: Double(g.centre.x) - half, y: Double(g.centre.y) - half, width: half * 2, height: half * 2)
            let wood = Path(roundedRect: box, cornerRadius: 20 * u)
            let grain = Gradient(colors: [Color(red: 0.50, green: 0.30, blue: 0.15), Color(red: 0.33, green: 0.18, blue: 0.08)])
            ctx.fill(wood, with: .linearGradient(grain, startPoint: box.origin, endPoint: CGPoint(x: box.maxX, y: box.maxY)))
            ctx.stroke(wood, with: .color(Color(red: 0.16, green: 0.08, blue: 0.04)), lineWidth: 4 * u)
            ctx.stroke(Path(roundedRect: box.insetBy(dx: 7 * u, dy: 7 * u), cornerRadius: 14 * u),
                       with: .color(Color(red: 0.62, green: 0.40, blue: 0.21)), lineWidth: 2 * u)
            for corner in 0..<4 {
                let p = g.polar(1.31, Double(corner) * 90 + 45)
                let stud = Path(ellipseIn: CGRect(x: Double(p.x) - 8 * u, y: Double(p.y) - 8 * u, width: 16 * u, height: 16 * u))
                raised.fill(stud, with: .color(Color(red: 0.85, green: 0.64, blue: 0.25)))
                ctx.stroke(stud, with: .color(Color(red: 0.23, green: 0.13, blue: 0.06)), lineWidth: 2 * u)
            }
        case .neon:
            for (sx, sy) in [(1.0, 1.0), (1.0, -1.0), (-1.0, 1.0), (-1.0, -1.0)] {
                var p = Path()
                p.move(to: g.point(sx * 1.11, sy * 0.85))
                p.addLine(to: g.point(sx * 1.11, sy * 1.11))
                p.addLine(to: g.point(sx * 0.85, sy * 1.11))
                ctx.stroke(p, with: .color(theme.tomato.opacity(0.3)), lineWidth: 9 * u)
                ctx.stroke(p, with: .color(theme.tomato), lineWidth: 3 * u)
            }
        case .parchment:
            for corner in 0..<4 { handle(raised, g, Double(corner) * 90 + 45) }
        case .tombstone:
            for corner in 0..<4 {
                let a = Double(corner) * 90 + 45
                var p = Path()
                p.move(to: g.polar(1.05, a - 6))
                p.addLine(to: g.polar(1.46, a))
                p.addLine(to: g.polar(1.05, a + 6))
                p.closeSubpath()
                raised.fill(p, with: .color(theme.panelTop))
                ctx.stroke(p, with: .color(theme.edge), lineWidth: 2 * u)
            }
        case .groovy:
            for corner in 0..<4 {
                let a = Double(corner) * 90 + 45
                for (size, colour) in [(0.34, theme.tomato), (0.23, theme.sun), (0.12, theme.cream)] {
                    let petal = spot(g, 1.13, a, size, size)
                    if size > 0.3 { raised.fill(petal, with: .color(colour)) } else { ctx.fill(petal, with: .color(colour)) }
                }
            }
        case .ticket:
            let half: Double = 1.115 * g.radius
            let box = CGRect(x: Double(g.centre.x) - half, y: Double(g.centre.y) - half, width: half * 2, height: half * 2)
            ctx.fill(Path(box), with: .color(Color(red: 0.78, green: 0.60, blue: 0.40)))
            for i in 0..<150 {      // the flecks in the cork
                let k = Double(i)
                let x: Double = (k * 0.6180).truncatingRemainder(dividingBy: 1) * 2 - 1
                let y: Double = (k * 0.7549).truncatingRemainder(dividingBy: 1) * 2 - 1
                ctx.fill(Path(ellipseIn: CGRect(origin: g.point(x * 1.08, y * 1.08), size: CGSize(width: 5 * u, height: 3 * u))),
                         with: .color(Color(red: 0.52, green: 0.35, blue: 0.20).opacity(0.7)))
            }
            ctx.stroke(Path(box.insetBy(dx: 3 * u, dy: 3 * u)), with: .color(theme.cream), lineWidth: 7 * u)
            for corner in 0..<4 {
                let a = Double(corner) * 90 + 45
                raised.fill(spot(g, 1.34, a, 0.05, 0.05), with: .color(corner % 2 == 0 ? theme.edge : theme.sky))
                ctx.fill(spot(g, 1.355, a, 0.015, 0.015), with: .color(.white.opacity(0.8)))
            }
        case .plank:
            for corner in 0..<4 {
                let a = Double(corner) * 90 + 45
                raised.fill(spot(g, 1.3, a, 0.17, 0.12), with: .color(Color(red: 0.62, green: 0.31, blue: 0.14)))
                ctx.stroke(spot(g, 1.3, a, 0.17, 0.12), with: .color(theme.ink), lineWidth: 2 * u)
                var seam = Path()
                seam.move(to: g.polar(1.14, a))
                seam.addLine(to: g.polar(1.46, a))
                for side in [-1.0, 1.0] {
                    seam.move(to: g.polar(1.15, a))
                    seam.addQuadCurve(to: g.polar(1.45, a), control: g.polar(1.3, a + side * 6))
                }
                ctx.stroke(seam, with: .color(theme.cream), lineWidth: 2 * u)
            }
        case .plate:
            raised.fill(g.disc(1.115), with: .color(Color(red: 0.10, green: 0.10, blue: 0.13)))
            for step in 0..<60 {        // the tread
                let a = Double(step) * 6
                var groove = Path()
                groove.move(to: g.polar(1.075, a))
                groove.addLine(to: g.polar(1.115, a + 2.5))
                ctx.stroke(groove, with: .color(Color(red: 0.30, green: 0.31, blue: 0.37)), lineWidth: 2.5 * u)
            }
            for corner in 0..<4 {       // wheel nuts
                let a = Double(corner) * 90 + 45
                var nut = Path()
                for side in 0..<6 {
                    let t = Double(side) * .pi / 3
                    let centre: Double = 1.33 * sin(a * .pi / 180), middle: Double = -1.33 * cos(a * .pi / 180)
                    let dot = g.point(centre + 0.1 * cos(t), middle + 0.1 * sin(t))
                    if side == 0 { nut.move(to: dot) } else { nut.addLine(to: dot) }
                }
                nut.closeSubpath()
                raised.fill(nut, with: .color(Color(red: 0.76, green: 0.80, blue: 0.87)))
                ctx.stroke(nut, with: .color(theme.ink), lineWidth: 2 * u)
                ctx.fill(spot(g, 1.33, a, 0.05, 0.05), with: .color(Color(red: 0.35, green: 0.39, blue: 0.48)))
            }
        }

        let ring = g.disc(BoardGeometry.margin - 0.015)
        raised.fill(ring, with: .color(theme.boardDark))
        if theme.style == .neon { ctx.stroke(ring, with: .color(theme.edge.opacity(0.35)), lineWidth: 8 * u) }
        let rim = Gradient(colors: [theme.edge, theme.boardDark, theme.edge])
        ctx.stroke(ring, with: .linearGradient(rim, startPoint: g.point(-0.8, -0.8), endPoint: g.point(0.8, 0.8)), lineWidth: 4.5 * u)
    }

    /// An oval on the way out to a corner, `long` in that direction and `wide` across it.
    private func spot(_ g: BoardGeometry, _ out: Double, _ angle: Double, _ long: Double, _ wide: Double) -> Path {
        let a: Double = angle * .pi / 180
        var p = Path()
        for step in 0..<48 {
            let t = Double(step) * .pi / 24
            let along: Double = out + long * cos(t)
            let across: Double = wide * sin(t)
            let dot = g.point(along * sin(a) + across * cos(a), across * sin(a) - along * cos(a))
            if step == 0 { p.move(to: dot) } else { p.addLine(to: dot) }
        }
        p.closeSubpath()
        return p
    }

    /// A turned wooden spoke of the ship's wheel.
    private func handle(_ ctx: GraphicsContext, _ g: BoardGeometry, _ angle: Double) {
        var p = Path()
        p.move(to: g.polar(1.0, angle - 3.4))
        p.addLine(to: g.polar(1.22, angle - 2.2))
        p.addLine(to: g.polar(1.27, angle - 3.6))
        p.addQuadCurve(to: g.polar(1.44, angle), control: g.polar(1.42, angle - 3.6))
        p.addQuadCurve(to: g.polar(1.27, angle + 3.6), control: g.polar(1.42, angle + 3.6))
        p.addLine(to: g.polar(1.22, angle + 2.2))
        p.addLine(to: g.polar(1.0, angle + 3.4))
        p.closeSubpath()
        ctx.fill(p, with: .color(Color(red: 0.54, green: 0.33, blue: 0.15)))
        ctx.stroke(p, with: .color(theme.ink), lineWidth: 2.5 * g.unit)
    }

    private func face(_ ctx: GraphicsContext, _ g: BoardGeometry) {
        let rings: [(inner: Double, outer: Double, even: Color, odd: Color)] = [
            (Board.outerBullRadius, Board.trebleInner, theme.boardDark, theme.boardLight),
            (Board.trebleInner, Board.trebleOuter, theme.tomato, theme.mint),
            (Board.trebleOuter, Board.doubleInner, theme.boardDark, theme.boardLight),
            (Board.doubleInner, Board.doubleOuter, theme.tomato, theme.mint),
        ]
        for ring in rings {
            for slot in 0..<20 {
                ctx.fill(g.wedge(slot, ring.inner, ring.outer), with: .color(slot % 2 == 0 ? ring.even : ring.odd))
            }
        }
        ctx.fill(g.disc(Board.outerBullRadius), with: .color(theme.mint))
        ctx.fill(g.disc(Board.bullRadius), with: .color(theme.tomato))
        // Lit from the top left, falling into shadow at the far side.
        let light = Gradient(stops: [
            .init(color: .white.opacity(0.28), location: 0), .init(color: .white.opacity(0), location: 0.45),
            .init(color: .black.opacity(0), location: 0.46), .init(color: .black.opacity(0.42), location: 1),
        ])
        ctx.fill(g.disc(Board.doubleOuter),
                 with: .radialGradient(light, center: g.point(-0.28, -0.44), startRadius: 0, endRadius: g.radius * 1.6))
    }

    /// The metal spider, each wire with a shadow under it.
    private func wire(_ ctx: GraphicsContext, _ g: BoardGeometry) {
        let u = g.unit
        let metal: Color = theme.style == .neon ? theme.edge.opacity(0.8) : Color(red: 0.87, green: 0.90, blue: 0.93)
        var spokes = Path()
        for slot in 0..<20 {
            spokes.move(to: g.polar(Board.outerBullRadius, Double(slot) * 18 + 9))
            spokes.addLine(to: g.polar(1.02, Double(slot) * 18 + 9))
        }
        var web = spokes
        for r in [Board.bullRadius, Board.outerBullRadius, Board.trebleInner, Board.trebleOuter, Board.doubleInner, Board.doubleOuter] {
            web.addPath(g.disc(r))
        }
        ctx.stroke(web, with: .color(.black.opacity(0.5)), lineWidth: 1.8 * u)
        ctx.stroke(web, with: .color(metal), lineWidth: 0.9 * u)
    }
}

/// Lights up what the current player wants to hit.
private struct AimLayer: View {
    let aims: Set<Dart>
    /// Whole numbers count (cricket, the clock), so fade out the rest. Otherwise just mark the beds.
    let whole: Bool
    @Environment(\.theme) private var theme

    var body: some View {
        Canvas { ctx, size in
            guard !aims.isEmpty else { return }
            let g = BoardGeometry(size)
            let numbers = Set(aims.map(\.number))
            guard whole else {
                for d in aims {
                    let bed = g.bed(d)
                    ctx.fill(bed, with: .color(theme.sun.opacity(0.5)))
                    ctx.stroke(bed, with: .color(theme.sun), lineWidth: 2.4 * g.unit)
                }
                return
            }
            for (slot, n) in Board.order.enumerated() {
                if numbers.contains(n) {
                    ctx.stroke(g.wedge(slot, Board.outerBullRadius, Board.doubleOuter), with: .color(theme.sun), lineWidth: 2.4 * g.unit)
                    ctx.draw(g.number(slot, theme, theme.sun), at: g.polar(1.07, Double(slot) * 18))
                } else {
                    ctx.fill(g.wedge(slot, Board.outerBullRadius, 1.115), with: .color(theme.ink.opacity(0.6)))
                }
            }
            let bull = g.disc(Board.outerBullRadius)
            if numbers.contains(25) {
                ctx.stroke(bull, with: .color(theme.sun), lineWidth: 2.4 * g.unit)
            } else {
                ctx.fill(bull, with: .color(theme.ink.opacity(0.6)))
            }
        }
        .allowsHitTesting(false)
    }
}

/// While a finger is down: the bed under it, and its name well clear of the finger.
private struct FingerLayer: View {
    let finger: CGPoint
    let side: CGFloat
    @Environment(\.theme) private var theme

    private var dart: Dart {
        let p = BoardGeometry(CGSize(width: side, height: side)).unitPoint(finger)
        return Board.dart(x: Double(p.x), y: Double(p.y))
    }

    var body: some View {
        let d = dart
        ZStack {
            Canvas { ctx, size in
                let bed = BoardGeometry(size).bed(d)
                ctx.fill(bed, with: .color(.white.opacity(0.45)))
                ctx.stroke(bed, with: .color(.white), lineWidth: 3)
            }
            Text(d.isMiss ? "MISS" : d.label)
                .titleFont(40, theme)
                .foregroundStyle(theme.ink)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Capsule().fill(theme.sun))
                .overlay(Capsule().stroke(theme.ink, lineWidth: 3))
                .fixedSize()
                .position(x: min(max(finger.x, 60), max(side - 60, 60)), y: finger.y > 120 ? finger.y - 85 : finger.y + 85)
        }
        .allowsHitTesting(false)
    }
}

/// A dart stuck in the board, tip at the centre of its frame. It flies in, and the board feels it.
private struct DartPin: View {
    let unit: Double
    let slot: Int
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landed = false

    var body: some View {
        let down = landed || reduceMotion
        let box = CGFloat(130 * unit)
        ZStack {
            Circle()
                .stroke(theme.sun, lineWidth: CGFloat(3 * unit))
                .frame(width: CGFloat(44 * unit), height: CGFloat(44 * unit))
                .scaleEffect(landed ? 1.5 : 0.2)
                .opacity(landed || reduceMotion ? 0 : 0.9)
            Canvas { ctx, size in draw(ctx, size) }
                .rotationEffect(.degrees(24 + Double(slot) * 13))
                .scaleEffect(down ? 1 : 2.4)
                .opacity(down ? 1 : 0)
        }
        .frame(width: box, height: box)
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.spring(response: 0.28, dampingFraction: 0.6)) { landed = true }
        }
    }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        var c = ctx
        c.translateBy(x: size.width / 2, y: size.height / 2)
        c.scaleBy(x: CGFloat(unit), y: CGFloat(unit))
        func line(_ from: Double, _ to: Double) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: from))
            p.addLine(to: CGPoint(x: 0, y: to))
            return p
        }
        c.fill(Path(ellipseIn: CGRect(x: -3, y: 0, width: 18, height: 6)), with: .color(.black.opacity(0.35)))
        c.stroke(line(0, -13), with: .color(Color(white: 0.93)), lineWidth: 1.8)
        let barrel = Path(roundedRect: CGRect(x: -2.6, y: -33, width: 5.2, height: 20), cornerRadius: 2)
        let steel = Gradient(colors: [Color(white: 0.95), Color(white: 0.5)])
        c.fill(barrel, with: .linearGradient(steel, startPoint: CGPoint(x: -2.6, y: 0), endPoint: CGPoint(x: 2.6, y: 0)))
        c.stroke(barrel, with: .color(theme.ink), lineWidth: 1)
        c.stroke(line(-33, -41), with: .color(theme.ink), lineWidth: 2.4)
        var flight = Path()
        flight.move(to: CGPoint(x: 0, y: -38))
        for (x, y) in [(-9.0, -46.0), (-9.0, -60.0), (0.0, -53.0), (9.0, -60.0), (9.0, -46.0)] {
            flight.addLine(to: CGPoint(x: x, y: y))
        }
        flight.closeSubpath()
        let colors = [theme.tomato, theme.sun, theme.sky]
        c.fill(flight, with: .color(colors[slot % 3]))
        c.stroke(flight, with: .color(theme.ink), lineWidth: 1.4)
        c.stroke(line(-38, -53), with: .color(theme.ink), lineWidth: 1.2)
    }
}

/// Big buttons for people who'd rather not aim twice.
struct KeypadView: View {
    let throwDart: (Dart) -> Void
    @State private var multiplier = 1

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                ForEach(1...3, id: \.self) { m in
                    key(["Single", "Double", "Treble"][m - 1], id: "mult-\(m)", tone: multiplier == m ? .primary : .muted) {
                        multiplier = m
                    }
                }
            }
            ForEach(0..<4, id: \.self) { row in
                HStack(spacing: 10) {
                    ForEach(1...5, id: \.self) { col in
                        let n = row * 5 + col
                        key(String(n), id: "key-\(n)") { send(Dart(n, multiplier)) }
                    }
                }
            }
            HStack(spacing: 10) {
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

    private func key(_ label: String, id: String, tone: Tone = .plain, action: @escaping () -> Void) -> some View {
        Button(label, action: action)
            .buttonStyle(KeyStyle(tone: tone))
            .accessibilityIdentifier(id)
    }
}

private struct KeyStyle: ButtonStyle {
    let tone: Tone
    @Environment(\.theme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .titleFont(28, theme)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .slab(tone, pressed: configuration.isPressed)
            .contentShape(Rectangle())
    }
}
