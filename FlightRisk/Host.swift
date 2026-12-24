import SwiftUI

/// The theme's narrator, who pulls faces.
struct Host: View {
    var mood: Mood
    /// Changes make them wobble.
    var beat = 0
    @State private var tilt = 0.0
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        face
            .aspectRatio(1, contentMode: .fit)
            .rotationEffect(.degrees(tilt))
            .onChange(of: beat) { _ in
                guard !reduceMotion else { return }
                tilt = beat % 2 == 0 ? 14 : -14
                withAnimation(.interpolatingSpring(stiffness: 220, damping: 6)) { tilt = 0 }
            }
            .accessibilityHidden(true)
    }

    @ViewBuilder private var face: some View {
        if let art = Files.image("\(theme.id)_\(mood)", "png") {
            Image(uiImage: art).resizable()
        } else {
            Text("🎯").font(.system(size: 48))
        }
    }
}

struct SpeechBubble: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.callout.weight(.bold))
            .lineLimit(4)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .sticker()
            .accessibilityIdentifier("quip")
    }
}
