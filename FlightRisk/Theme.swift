import FlightRiskCore
import SwiftUI

enum CardStyle { case sticker, neon, parchment, tombstone }

/// What a card or button is for; each theme picks the colour.
enum Tone { case plain, primary, go, danger, info, muted }

/// One complete look, sound and personality.
struct Theme: Identifiable {
    let id: String              // also the prefix of its artwork and sounds
    let name: String
    let host: String
    let narrator: Narrator
    let style: CardStyle
    let ink: Color              // darkest colour: board, text on light cards
    let cream: Color            // lightest: text on the backdrop, plain cards
    let plum: Color             // backdrop behind the artwork
    let tomato: Color           // danger
    let mint: Color             // go
    let sun: Color              // primary
    let sky: Color              // info
    let boardDark: Color
    let boardLight: Color
    let titleFont: String?
    let design: Font.Design
    let pitch: Float
    let rate: Float
    let pin: String
    let confetti: [String]
    let stamps: [EventKind: String]

    var background: LinearGradient { LinearGradient(colors: [plum, ink], startPoint: .top, endPoint: .bottom) }

    func color(_ tone: Tone) -> Color {
        switch tone {
        case .plain: return cream
        case .primary: return sun
        case .go: return mint
        case .danger: return tomato
        case .info: return sky
        case .muted: return .gray
        }
    }

    func title(_ size: CGFloat) -> Font {
        if let titleFont { return .custom(titleFont, fixedSize: size) }
        return .system(size: size, weight: .black, design: .rounded)
    }

    static func named(_ id: String) -> Theme { all.first { $0.id == id } ?? pub }

    static let all = [pub, neon, pirate, haunted]

    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }

    static let pub = Theme(
        id: "pub", name: "Gerald's Pub", host: "Gerald", narrator: .gerald, style: .sticker,
        ink: rgb(0.09, 0.04, 0.17), cream: rgb(1.0, 0.96, 0.86), plum: rgb(0.17, 0.06, 0.33),
        tomato: rgb(1.0, 0.35, 0.37), mint: rgb(0.18, 0.90, 0.66), sun: rgb(1.0, 0.82, 0.25), sky: rgb(0.30, 0.79, 0.94),
        boardDark: rgb(0.09, 0.04, 0.17), boardLight: rgb(1.0, 0.96, 0.86),
        titleFont: nil, design: .rounded, pitch: 1.1, rate: 0.5, pin: "📌", confetti: ["🍺", "🎯", "🥜", "⭐️"],
        stamps: [.bust: "BUST!", .maximum: "ONE-EIGHTY!", .bullseye: "BULLSEYE!", .shanghai: "SHANGHAI!",
                 .eliminated: "BARRED!", .halved: "HALVED!", .threeMisses: "SHOCKING!", .missedCheckout: "CHOKED!"])

    static let neon = Theme(
        id: "neon", name: "Neon Nebula", host: "Zorb-9", narrator: .robot, style: .neon,
        ink: rgb(0.03, 0.02, 0.12), cream: rgb(0.82, 0.96, 1.0), plum: rgb(0.11, 0.04, 0.27),
        tomato: rgb(1.0, 0.30, 0.93), mint: rgb(0.13, 0.90, 1.0), sun: rgb(1.0, 0.91, 0.37), sky: rgb(0.62, 0.66, 1.0),
        boardDark: rgb(0.06, 0.03, 0.18), boardLight: rgb(0.25, 0.19, 0.48),
        titleFont: "Menlo-Bold", design: .monospaced, pitch: 0.6, rate: 0.52, pin: "💥", confetti: ["✨", "👾", "🛸", "⚡️"],
        stamps: [.bust: "SYSTEM CRASH", .maximum: "WARP 180", .bullseye: "CORE BREACH", .shanghai: "SHANGHAI.EXE",
                 .eliminated: "DISINTEGRATED", .halved: "DATA LOSS", .threeMisses: "TOTAL FAILURE", .missedCheckout: "DOCKING FAILED"])

    static let pirate = Theme(
        id: "pirate", name: "Scurvy Cove", host: "Cap'n Splinterbeard", narrator: .pirate, style: .parchment,
        ink: rgb(0.17, 0.09, 0.05), cream: rgb(0.97, 0.90, 0.72), plum: rgb(0.22, 0.14, 0.30),
        tomato: rgb(0.91, 0.42, 0.29), mint: rgb(0.40, 0.76, 0.68), sun: rgb(0.97, 0.74, 0.30), sky: rgb(0.52, 0.75, 0.88),
        boardDark: rgb(0.20, 0.11, 0.06), boardLight: rgb(0.93, 0.82, 0.58),
        titleFont: "Copperplate-Bold", design: .serif, pitch: 0.75, rate: 0.46, pin: "🗡️", confetti: ["🪙", "💎", "🦜", "⚓️"],
        stamps: [.bust: "SCUTTLED!", .maximum: "180 PIECES O' EIGHT!", .bullseye: "X MARKS THE SPOT!", .shanghai: "SHANGHAI'D!",
                 .eliminated: "DAVY JONES!", .halved: "PLUNDERED!", .threeMisses: "WALK THE PLANK!", .missedCheckout: "TREASURE LOST!"])

    static let haunted = Theme(
        id: "haunted", name: "Gravely Manor", host: "Morbid Mildred", narrator: .ghost, style: .tombstone,
        ink: rgb(0.04, 0.09, 0.08), cream: rgb(0.86, 0.95, 0.90), plum: rgb(0.06, 0.20, 0.17),
        tomato: rgb(0.79, 0.55, 0.95), mint: rgb(0.66, 0.95, 0.50), sun: rgb(0.98, 0.80, 0.44), sky: rgb(0.55, 0.86, 0.80),
        boardDark: rgb(0.07, 0.13, 0.11), boardLight: rgb(0.70, 0.80, 0.72),
        titleFont: "Palatino-Bold", design: .serif, pitch: 1.35, rate: 0.40, pin: "🦴", confetti: ["🦇", "🕯️", "💀", "🕸️"],
        stamps: [.bust: "DEAD BUST!", .maximum: "UNHOLY 180!", .bullseye: "THROUGH THE HEART!", .shanghai: "THE FULL CURSE!",
                 .eliminated: "BURIED!", .halved: "SLICED!", .threeMisses: "R.I.P.", .missedCheckout: "DEAD CLOSE!"])
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = Theme.pub
}

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

/// The outline of a card: a chunky sticker, a clipped neon panel, torn parchment or a headstone.
struct CardShape: Shape {
    let style: CardStyle

    func path(in r: CGRect) -> Path {
        switch style {
        case .sticker:
            return Path(roundedRect: r, cornerRadius: 16)
        case .neon:
            let c: CGFloat = min(14, r.height / 3)
            var p = Path()
            p.move(to: CGPoint(x: r.minX + c, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
            p.addLine(to: CGPoint(x: r.maxX - c, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
            p.closeSubpath()
            return p
        case .parchment:
            var p = Path()
            let step: CGFloat = 14
            var x: CGFloat = r.minX
            var y: CGFloat = r.minY
            var odd = false
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            while x < r.maxX {
                x = min(x + step, r.maxX); odd.toggle()
                p.addLine(to: CGPoint(x: x, y: r.minY + (odd && x < r.maxX ? 2.5 : 0)))
            }
            while y < r.maxY {
                y = min(y + step, r.maxY); odd.toggle()
                p.addLine(to: CGPoint(x: r.maxX - (odd && y < r.maxY ? 3 : 0), y: y))
            }
            while x > r.minX {
                x = max(x - step, r.minX); odd.toggle()
                p.addLine(to: CGPoint(x: x, y: r.maxY - (odd && x > r.minX ? 2.5 : 0)))
            }
            while y > r.minY {
                y = max(y - step, r.minY); odd.toggle()
                p.addLine(to: CGPoint(x: r.minX + (odd && y > r.minY ? 3 : 0), y: y))
            }
            p.closeSubpath()
            return p
        case .tombstone:
            let top: CGFloat = min(26, r.height / 2, r.width / 2)
            let low: CGFloat = 5
            var p = Path()
            p.move(to: CGPoint(x: r.minX, y: r.minY + top))
            p.addQuadCurve(to: CGPoint(x: r.minX + top, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - top, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + top), control: CGPoint(x: r.maxX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - low))
            p.addQuadCurve(to: CGPoint(x: r.maxX - low, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX + low, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - low), control: CGPoint(x: r.minX, y: r.maxY))
            p.closeSubpath()
            return p
        }
    }
}

/// A themed card. `lit` marks the one that matters right now.
struct Sticker: ViewModifier {
    var tone: Tone
    var lit: Bool
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        let fill = theme.color(tone)
        let shape = CardShape(style: theme.style)
        if theme.style == .neon {
            content
                .foregroundStyle(lit ? Color.white : fill)
                .background(shape.fill(fill.opacity(lit ? 0.38 : 0.08)))
                .background(shape.fill(theme.ink.opacity(0.88)))
                .overlay(shape.stroke(fill, lineWidth: lit ? 3 : 1.5))
                .shadow(color: fill.opacity(lit ? 0.9 : 0.35), radius: lit ? 10 : 4)
        } else {
            content
                .foregroundStyle(theme.ink)
                .background(shape.fill(fill))
                .overlay(shape.stroke(theme.ink, lineWidth: 3))
                .background(shape.fill(.black.opacity(0.55)).offset(x: 4, y: 5))
        }
    }
}

extension View {
    func sticker(_ tone: Tone = .plain, lit: Bool = false) -> some View { modifier(Sticker(tone: tone, lit: lit)) }
}

struct BigButtonStyle: ButtonStyle {
    var tone = Tone.primary

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.heavy))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .sticker(tone)
            .offset(y: configuration.isPressed ? 4 : 0)
    }
}

/// Runs side by side when there's a wide screen to use (iPad in landscape), stacked otherwise.
struct Adaptive<Wide: View, Tall: View>: View {
    @ViewBuilder var wide: () -> Wide
    @ViewBuilder var tall: () -> Tall

    var body: some View {
        GeometryReader { geo in
            Group {
                if geo.size.width > geo.size.height && geo.size.width >= 700 { wide() } else { tall() }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        // Otherwise the keyboard shrinks the height and a portrait iPad looks "wide" mid-typing.
        .ignoresSafeArea(.keyboard)
    }
}
