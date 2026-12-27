import FlightRiskCore
import CoreText
import SwiftUI
import UIKit

enum CardStyle { case sticker, neon, parchment, tombstone, groovy, ticket, plank, plate }

/// What a card or button is for; each theme picks the colour.
enum Tone { case plain, primary, go, danger, info, muted }

/// The bundled display fonts, read straight from their files.
enum Fonts {
    private static let made = NSCache<NSString, CTFont>()

    static func face(_ file: String, _ size: CGFloat) -> CTFont? {
        let key = "\(file) \(size)" as NSString
        if let hit = made.object(forKey: key) { return hit }
        guard let url = Files.url(file, "ttf"),
              let found = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
              var face = found.first else { return nil }
        if file == "orbitron" {     // a variable font: ask for its heaviest weight (the axis is called 'wght')
            face = CTFontDescriptorCreateCopyWithVariation(face, 0x7767_6874 as CFNumber, 900)
        }
        let font = CTFontCreateWithFontDescriptor(face, size, nil)
        made.setObject(font, forKey: key)
        return font
    }
}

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
    let panelTop: Color         // the surface behind scores, top and bottom of its gradient
    let panelBottom: Color
    let edge: Color             // its frame
    let panelText: Color
    let titleFont: String       // a file in Fonts
    let titleScale: CGFloat     // the display faces run big and small
    let design: Font.Design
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

    /// Text on a button of this tone.
    func text(on tone: Tone) -> Color {
        if style == .neon { return .white }
        return style == .parchment && (tone == .go || tone == .danger) ? cream : ink
    }

    /// The accent that stands out on a panel: gold vanishes on parchment.
    var accent: Color { style == .parchment ? tomato : sun }

    /// The theme's display face, for headings and buttons. Scores stay in the plain system font, which reads better.
    func title(_ size: CGFloat) -> Font {
        if let face = Fonts.face(titleFont, size * titleScale) { return Font(face) }
        return .system(size: size, weight: .black, design: .rounded)
    }

    static func named(_ id: String) -> Theme { all.first { $0.id == id } ?? pub }

    static let all = [pub, neon, pirate, haunted, spy, brit, braai, bimmer]

    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }

    static let pub = Theme(
        id: "pub", name: "Gerald's Pub", host: "Gerald", narrator: .gerald, style: .sticker,
        ink: rgb(0.09, 0.04, 0.17), cream: rgb(1.0, 0.96, 0.86), plum: rgb(0.17, 0.06, 0.33),
        tomato: rgb(1.0, 0.35, 0.37), mint: rgb(0.18, 0.90, 0.66), sun: rgb(1.0, 0.82, 0.25), sky: rgb(0.30, 0.79, 0.94),
        boardDark: rgb(0.11, 0.08, 0.14), boardLight: rgb(0.96, 0.91, 0.78),
        panelTop: rgb(0.18, 0.25, 0.22), panelBottom: rgb(0.11, 0.15, 0.13), edge: rgb(0.54, 0.35, 0.20), panelText: rgb(1.0, 0.96, 0.86),
        titleFont: "lilitaone", titleScale: 1, design: .rounded, confetti: ["🍺", "🎯", "🥜", "⭐️"],
        stamps: [.bust: "BUST!", .maximum: "ONE-EIGHTY!", .bullseye: "BULLSEYE!", .shanghai: "SHANGHAI!",
                 .eliminated: "BARRED!", .halved: "HALVED!", .threeMisses: "SHOCKING!", .missedCheckout: "CHOKED!"])

    static let neon = Theme(
        id: "neon", name: "Neon Nebula", host: "Zorb-9", narrator: .robot, style: .neon,
        ink: rgb(0.03, 0.02, 0.12), cream: rgb(0.82, 0.96, 1.0), plum: rgb(0.11, 0.04, 0.27),
        tomato: rgb(1.0, 0.30, 0.93), mint: rgb(0.13, 0.90, 1.0), sun: rgb(1.0, 0.91, 0.37), sky: rgb(0.62, 0.66, 1.0),
        boardDark: rgb(0.06, 0.03, 0.18), boardLight: rgb(0.25, 0.19, 0.48),
        panelTop: rgb(0.07, 0.04, 0.22), panelBottom: rgb(0.03, 0.02, 0.11), edge: rgb(0.13, 0.90, 1.0), panelText: rgb(0.82, 0.96, 1.0),
        titleFont: "orbitron", titleScale: 0.84, design: .default, confetti: ["✨", "👾", "🛸", "⚡️"],
        stamps: [.bust: "SYSTEM CRASH", .maximum: "WARP 180", .bullseye: "CORE BREACH", .shanghai: "SHANGHAI.EXE",
                 .eliminated: "DISINTEGRATED", .halved: "DATA LOSS", .threeMisses: "TOTAL FAILURE", .missedCheckout: "DOCKING FAILED"])

    static let pirate = Theme(
        id: "pirate", name: "Scurvy Cove", host: "Cap'n Splinterbeard", narrator: .pirate, style: .parchment,
        ink: rgb(0.17, 0.09, 0.05), cream: rgb(0.97, 0.90, 0.72), plum: rgb(0.22, 0.14, 0.30),
        tomato: rgb(0.78, 0.29, 0.16), mint: rgb(0.20, 0.52, 0.46), sun: rgb(0.97, 0.74, 0.30), sky: rgb(0.52, 0.75, 0.88),
        boardDark: rgb(0.20, 0.11, 0.06), boardLight: rgb(0.93, 0.82, 0.58),
        panelTop: rgb(0.98, 0.91, 0.75), panelBottom: rgb(0.87, 0.76, 0.53), edge: rgb(0.42, 0.25, 0.11), panelText: rgb(0.17, 0.09, 0.05),
        titleFont: "pirataone", titleScale: 1.12, design: .serif, confetti: ["🪙", "💎", "🦜", "⚓️"],
        stamps: [.bust: "SCUTTLED!", .maximum: "180 PIECES O' EIGHT!", .bullseye: "X MARKS THE SPOT!", .shanghai: "SHANGHAI'D!",
                 .eliminated: "DAVY JONES!", .halved: "PLUNDERED!", .threeMisses: "WALK THE PLANK!", .missedCheckout: "TREASURE LOST!"])

    static let haunted = Theme(
        id: "haunted", name: "Gravely Manor", host: "Morbid Mildred", narrator: .ghost, style: .tombstone,
        ink: rgb(0.04, 0.09, 0.08), cream: rgb(0.86, 0.95, 0.90), plum: rgb(0.06, 0.20, 0.17),
        tomato: rgb(0.79, 0.55, 0.95), mint: rgb(0.66, 0.95, 0.50), sun: rgb(0.98, 0.80, 0.44), sky: rgb(0.55, 0.86, 0.80),
        boardDark: rgb(0.07, 0.13, 0.11), boardLight: rgb(0.70, 0.80, 0.72),
        panelTop: rgb(0.17, 0.26, 0.22), panelBottom: rgb(0.08, 0.14, 0.11), edge: rgb(0.44, 0.61, 0.51), panelText: rgb(0.86, 0.95, 0.90),
        titleFont: "creepster", titleScale: 1.05, design: .serif, confetti: ["🦇", "🕯️", "💀", "🕸️"],
        stamps: [.bust: "DEAD BUST!", .maximum: "UNHOLY 180!", .bullseye: "THROUGH THE HEART!", .shanghai: "THE FULL CURSE!",
                 .eliminated: "BURIED!", .halved: "SLICED!", .threeMisses: "R.I.P.", .missedCheckout: "DEAD CLOSE!"])

    static let spy = Theme(
        id: "spy", name: "Velvet Underlair", host: "Agent Dash Velour", narrator: .spy, style: .groovy,
        ink: rgb(0.16, 0.04, 0.22), cream: rgb(1.0, 0.95, 0.85), plum: rgb(0.40, 0.09, 0.42),
        tomato: rgb(1.0, 0.42, 0.64), mint: rgb(0.72, 0.88, 0.25), sun: rgb(1.0, 0.70, 0.18), sky: rgb(0.28, 0.84, 0.82),
        boardDark: rgb(0.24, 0.07, 0.32), boardLight: rgb(1.0, 0.90, 0.70),
        panelTop: rgb(0.40, 0.11, 0.43), panelBottom: rgb(0.25, 0.06, 0.30), edge: rgb(1.0, 0.55, 0.30), panelText: rgb(1.0, 0.95, 0.85),
        titleFont: "shrikhand", titleScale: 0.95, design: .rounded, confetti: ["🌼", "🪩", "💋", "🍸"],
        stamps: [.bust: "COVER BLOWN!", .maximum: "OUTTA SIGHT 180!", .bullseye: "GROOVY BULL!", .shanghai: "SHANGHAI, DARLING!",
                 .eliminated: "TRAPDOOR!", .halved: "DOUBLE-CROSSED!", .threeMisses: "BUMMER!", .missedCheckout: "WRONG WIRE!"])

    static let brit = Theme(
        id: "brit", name: "Drizzle Court", host: "Clive", narrator: .brit, style: .ticket,
        ink: rgb(0.06, 0.09, 0.18), cream: rgb(0.96, 0.95, 0.89), plum: rgb(0.20, 0.25, 0.36),
        tomato: rgb(0.94, 0.42, 0.40), mint: rgb(0.55, 0.80, 0.69), sun: rgb(0.98, 0.81, 0.44), sky: rgb(0.62, 0.78, 0.92),
        boardDark: rgb(0.12, 0.15, 0.25), boardLight: rgb(0.93, 0.90, 0.79),
        panelTop: rgb(0.21, 0.27, 0.40), panelBottom: rgb(0.12, 0.16, 0.26), edge: rgb(0.80, 0.18, 0.21), panelText: rgb(0.96, 0.95, 0.89),
        titleFont: "alfaslabone", titleScale: 0.82, design: .default, confetti: ["☕️", "👔", "☔️", "🍪"],
        stamps: [.bust: "OH GOD. BUST.", .maximum: "180! STEADY ON!", .bullseye: "BULL! SORRY!", .shanghai: "SHANGHAI! BLIMEY!",
                 .eliminated: "BYE. BYE. BYE.", .halved: "SERVICE CHARGE!", .threeMisses: "MORTIFYING!", .missedCheckout: "TYPICAL."])

    static let braai = Theme(
        id: "braai", name: "Bok Braai", host: "Stompie van der Skrum", narrator: .braai, style: .plank,
        ink: rgb(0.06, 0.09, 0.05), cream: rgb(1.0, 0.95, 0.83), plum: rgb(0.03, 0.25, 0.17),
        tomato: rgb(0.97, 0.47, 0.30), mint: rgb(0.45, 0.79, 0.42), sun: rgb(1.0, 0.77, 0.18), sky: rgb(0.52, 0.80, 0.92),
        boardDark: rgb(0.04, 0.20, 0.13), boardLight: rgb(0.96, 0.87, 0.64),
        panelTop: rgb(0.03, 0.33, 0.22), panelBottom: rgb(0.02, 0.19, 0.13), edge: rgb(0.90, 0.68, 0.16), panelText: rgb(1.0, 0.95, 0.83),
        titleFont: "boogaloo", titleScale: 1.1, design: .rounded, confetti: ["🏉", "🔥", "🥩", "🇿🇦"],
        stamps: [.bust: "BURNT!", .maximum: "180! LEKKER!", .bullseye: "OVER THE POSTS!", .shanghai: "SHANGHAI, BRU!",
                 .eliminated: "RED CARD!", .halved: "TAXED!", .threeMisses: "SIN BIN!", .missedCheckout: "DROPPED IT!"])

    static let bimmer = Theme(
        id: "bimmer", name: "Chatsworth Drift", host: "Jensen Naidoo", narrator: .bimmer, style: .plate,
        ink: rgb(0.04, 0.05, 0.12), cream: rgb(0.95, 0.97, 1.0), plum: rgb(0.10, 0.10, 0.27),
        tomato: rgb(0.98, 0.33, 0.33), mint: rgb(0.35, 0.86, 0.60), sun: rgb(1.0, 0.76, 0.22), sky: rgb(0.40, 0.76, 1.0),
        boardDark: rgb(0.08, 0.09, 0.17), boardLight: rgb(0.86, 0.90, 0.96),
        panelTop: rgb(0.14, 0.17, 0.32), panelBottom: rgb(0.06, 0.07, 0.16), edge: rgb(0.40, 0.76, 1.0), panelText: rgb(0.95, 0.97, 1.0),
        titleFont: "racingsansone", titleScale: 1.02, design: .default, confetti: ["🏁", "🛞", "🔧", "💨"],
        stamps: [.bust: "ENGINE BLOWN!", .maximum: "180 KM/H!", .bullseye: "PARKED IT!", .shanghai: "FULL SEND!",
                 .eliminated: "WRITTEN OFF!", .halved: "ON BRICKS!", .threeMisses: "BREAKDOWN!", .missedCheckout: "STALLED!"])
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

extension View {
    /// The theme's display lettering. The app-wide `fontDesign` would swap it for a system font, so that's lifted here.
    func titleFont(_ size: CGFloat, _ theme: Theme) -> some View {
        font(theme.title(size)).fontDesign(nil)
    }
}

/// The outline of a card: a chunky sticker, a clipped neon panel, torn parchment, a headstone, a pebble of groovy
/// plastic, a bus ticket, a sawn plank or a number plate.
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
        case .groovy:
            return Path(roundedRect: r, cornerRadius: min(28, r.height / 2, r.width / 2))
        case .ticket:       // a bite out of each corner
            let c: CGFloat = min(11, r.height / 4)
            var p = Path()
            p.move(to: CGPoint(x: r.minX + c, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - c, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + c), control: CGPoint(x: r.maxX - c, y: r.minY + c))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
            p.addQuadCurve(to: CGPoint(x: r.maxX - c, y: r.maxY), control: CGPoint(x: r.maxX - c, y: r.maxY - c))
            p.addLine(to: CGPoint(x: r.minX + c, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - c), control: CGPoint(x: r.minX + c, y: r.maxY - c))
            p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
            p.addQuadCurve(to: CGPoint(x: r.minX + c, y: r.minY), control: CGPoint(x: r.minX + c, y: r.minY + c))
            p.closeSubpath()
            return p
        case .plate:
            return Path(roundedRect: r, cornerRadius: 8)
        case .plank:        // nobody's saw is that straight
            var p = Path()
            p.move(to: CGPoint(x: r.minX + 5, y: r.minY + 3))
            p.addLine(to: CGPoint(x: r.midX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - 3, y: r.minY + 2))
            p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
            p.addLine(to: CGPoint(x: r.maxX - 6, y: r.maxY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY - 2))
            p.addLine(to: CGPoint(x: r.minX + 2, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.midY))
            p.closeSubpath()
            return p
        }
    }
}

/// The surface scores and rules sit on: a chalkboard, neon glass, parchment or dark stone.
struct Panel: ViewModifier {
    var lit: Bool
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        let shape = CardShape(style: theme.style)
        let neon = theme.style == .neon
        let edge: Color = lit ? theme.sun : theme.edge
        let fill = LinearGradient(colors: [theme.panelTop, theme.panelBottom], startPoint: .top, endPoint: .bottom)
        content
            .foregroundStyle(theme.panelText)
            .background(shape.fill(fill).opacity(neon ? 0.9 : 1))
            .overlay(shape.stroke(edge, lineWidth: neon ? 1.5 : 3.5).allowsHitTesting(false))
            .background(shape.fill(Color.black.opacity(0.4)).offset(y: 5).blur(radius: 6))
            .shadow(color: neon ? edge.opacity(0.4) : .clear, radius: neon ? 7 : 0)
    }
}

/// A raised key with a lip that sinks when pressed. Neon ones glow instead.
struct Slab: ViewModifier {
    var tone: Tone
    var pressed = false
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        let shape = CardShape(style: theme.style)
        let fill = theme.color(tone)
        if theme.style == .neon {
            content
                .foregroundStyle(Color.white)
                .background(shape.fill(fill.opacity(pressed ? 0.6 : 0.28)))
                .background(shape.fill(theme.ink.opacity(0.85)))
                .overlay(shape.stroke(fill, lineWidth: 2))
                .shadow(color: fill.opacity(0.6), radius: pressed ? 12 : 6)
        } else {
            let lip: CGFloat = pressed ? 1 : 6
            content
                .foregroundStyle(theme.text(on: tone))
                .padding(.bottom, 4)
                .offset(y: pressed ? 3 : 0)
                .background {
                    ZStack {
                        shape.fill(fill)
                        shape.fill(Color.black.opacity(0.32))
                        shape.fill(fill).padding(.bottom, lip)
                        shape.fill(LinearGradient(colors: [Color.white.opacity(0.35), Color.white.opacity(0)],
                                                  startPoint: .top, endPoint: .center))
                            .padding(.bottom, lip)
                    }
                    .offset(y: pressed ? 2 : 0)
                }
                .overlay(shape.stroke(theme.ink, lineWidth: 2).offset(y: pressed ? 2 : 0))
                .shadow(color: .black.opacity(0.4), radius: 4, y: 3)
        }
    }
}

extension View {
    func panel(lit: Bool = false) -> some View { modifier(Panel(lit: lit)) }
    func slab(_ tone: Tone, pressed: Bool = false) -> some View { modifier(Slab(tone: tone, pressed: pressed)) }
}

struct BigButtonStyle: ButtonStyle {
    var tone = Tone.primary
    var height: CGFloat = 56
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .titleFont(height * 0.42, theme)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .frame(height: height - 4)
            .slab(tone, pressed: configuration.isPressed)
            .opacity(enabled ? 1 : 0.55)
            .contentShape(Rectangle())
    }
}

/// See-through, for things that matter less than the big button beside them.
struct GhostButtonStyle: ButtonStyle {
    /// Nil fills the space there is.
    var width: CGFloat? = nil
    var height: CGFloat = 46
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = CardShape(style: theme.style)
        configuration.label
            .font(.headline.weight(.bold))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(theme.cream)
            .padding(.horizontal, 6)
            .frame(width: width, height: height)
            .frame(maxWidth: width == nil ? .infinity : nil)
            .background(shape.fill(theme.ink.opacity(configuration.isPressed ? 0.9 : 0.6)))
            .overlay(shape.stroke(theme.cream.opacity(0.35), lineWidth: 1.5))
            .opacity(enabled ? 1 : 0.4)
            .contentShape(Rectangle())
    }
}

/// One of a few choices.
struct Chip: View {
    let label: String
    let on: Bool
    let action: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            Text(label)
                .titleFont(19, theme)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(on ? theme.ink : theme.panelText.opacity(0.75))
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(RoundedRectangle(cornerRadius: 11).fill(on ? theme.sun : Color.clear))
                .overlay(RoundedRectangle(cornerRadius: 11).stroke(on ? theme.ink : theme.panelText.opacity(0.45), lineWidth: 2))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

/// A number with a button either side.
struct Counter: View {
    let label: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 12) {
            Text(label).titleFont(20, theme)
            Spacer()
            step("minus", by: -1)
            Text(String(value))
                .font(.system(size: 30, weight: .black, design: .rounded))
                .monospacedDigit()
                .frame(minWidth: 44)
            step("plus", by: 1)
        }
    }

    private func step(_ icon: String, by amount: Int) -> some View {
        let next = value + amount
        return Button { value = next } label: {
            Image(systemName: icon)
                .font(.title3.weight(.black))
                .foregroundStyle(theme.ink)
                .frame(width: 46, height: 46)
                .background(Circle().fill(theme.sun))
                .overlay(Circle().stroke(theme.ink, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .disabled(!range.contains(next))
        .opacity(range.contains(next) ? 1 : 0.35)
        .accessibilityLabel(amount > 0 ? "More" : "Fewer")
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
