import SwiftUI

enum Theme {
    static let ink = Color(red: 0.09, green: 0.04, blue: 0.17)
    static let plum = Color(red: 0.17, green: 0.06, blue: 0.33)
    static let cream = Color(red: 1.0, green: 0.96, blue: 0.86)
    static let tomato = Color(red: 1.0, green: 0.35, blue: 0.37)
    static let mint = Color(red: 0.18, green: 0.90, blue: 0.66)
    static let sun = Color(red: 1.0, green: 0.82, blue: 0.25)
    static let sky = Color(red: 0.30, green: 0.79, blue: 0.94)
    static let background = LinearGradient(colors: [plum, ink], startPoint: .top, endPoint: .bottom)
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

/// A chunky sticker with a hard drop shadow.
struct Sticker: ViewModifier {
    var fill: Color

    func body(content: Content) -> some View {
        content
            .foregroundStyle(Theme.ink)
            .background(RoundedRectangle(cornerRadius: 16).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.ink, lineWidth: 3))
            .background(RoundedRectangle(cornerRadius: 16).fill(.black.opacity(0.55)).offset(x: 4, y: 5))
    }
}

extension View {
    func sticker(_ fill: Color = Theme.cream) -> some View { modifier(Sticker(fill: fill)) }
}

struct BigButtonStyle: ButtonStyle {
    var fill = Theme.sun

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.heavy))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .sticker(fill)
            .offset(y: configuration.isPressed ? 4 : 0)
    }
}
