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
            .shadow(color: .black.opacity(0.45), radius: 8, y: 6)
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

/// A rounded box with a tail pointing down or left at whoever is talking.
struct BubbleShape: Shape {
    enum Tail { case down, left }
    let tail: Tail

    func path(in r: CGRect) -> Path {
        var p = Path(roundedRect: r, cornerRadius: 16)
        switch tail {
        case .down:
            p.move(to: CGPoint(x: r.minX + 34, y: r.maxY - 1))
            p.addLine(to: CGPoint(x: r.minX + 40, y: r.maxY + 15))
            p.addLine(to: CGPoint(x: r.minX + 60, y: r.maxY - 1))
        case .left:
            p.move(to: CGPoint(x: r.minX + 1, y: r.midY - 10))
            p.addLine(to: CGPoint(x: r.minX - 12, y: r.midY + 6))
            p.addLine(to: CGPoint(x: r.minX + 1, y: r.midY + 10))
        }
        p.closeSubpath()
        return p
    }
}

struct SpeechBubble: View {
    let text: String
    var tail = BubbleShape.Tail.left
    var size: CGFloat = 17
    @Environment(\.theme) private var theme

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .bold))
            .lineLimit(5)
            .minimumScaleFactor(0.6)
            .foregroundStyle(theme.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(BubbleShape(tail: tail).fill(theme.cream).shadow(color: .black.opacity(0.45), radius: 6, y: 4))
            .accessibilityIdentifier("quip")
    }
}

/// The narrator with the latest remark: under the bubble, or side by side when space is short.
struct Banter: View {
    var mood: Mood? = nil
    /// The size of the face under the bubble; nil puts a small one beside it.
    var faceAbove: CGFloat? = nil
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let size = faceAbove {
            VStack(alignment: .leading, spacing: 14) {
                SpeechBubble(text: model.quip, tail: .down, size: 18)
                host.frame(width: size, height: size)
            }
            // Long remarks shrink to fit; they mustn't squeeze the scores or resize the board between throws.
            .frame(height: size + 95, alignment: .bottomLeading)
        } else {
            HStack(spacing: 14) {
                host.frame(width: 84, height: 84)
                SpeechBubble(text: model.quip)
            }
            .frame(height: 92)
        }
    }

    private var host: some View { Host(mood: mood ?? model.mood, beat: model.quipCount) }
}
