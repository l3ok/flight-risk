import FlightRiskCore
import SwiftUI

struct WinnerView: View {
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel
    let match: Match

    private var names: String { match.state.winners.map { match.players[$0].name }.joined(separator: " & ") }

    var body: some View {
        ZStack {
            theme.ink.opacity(0.9).ignoresSafeArea()
            Confetti().ignoresSafeArea().allowsHitTesting(false)
            VStack(spacing: 14) {
                Text(match.state.winners.map { match.players[$0].avatar }.joined()).font(.system(size: 72))
                Text(match.state.winners.count > 1 ? "IT'S A DRAW" : "WINNER!")
                    .font(theme.title(46))
                    .foregroundStyle(theme.sun)
                    .rotationEffect(.degrees(-4))
                    .accessibilityIdentifier("winner")
                Text(names).font(.title.weight(.heavy)).multilineTextAlignment(.center)
                Host(mood: .happy).frame(maxWidth: 140)
                SpeechBubble(text: model.quip)
                Button("Rematch") { model.rematch() }.buttonStyle(BigButtonStyle(tone: .go))
                Button("Main menu") { model.screen = .home }.buttonStyle(BigButtonStyle())
                Button("Oops, undo that last dart") { model.undo() }.font(.footnote.weight(.bold))
            }
            .frame(maxWidth: 480)
            .padding(30)
        }
    }
}

private struct Confetti: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if !reduceMotion {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                Canvas { ctx, size in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    for i in 0..<60 {
                        // Cheap deterministic scatter: each piece keeps its own lane, speed and spin.
                        let k = Double(i)
                        let speed = 0.12 + (k * 0.37).truncatingRemainder(dividingBy: 0.2)
                        let y = (t * speed + k * 0.618).truncatingRemainder(dividingBy: 1) * (size.height + 40) - 20
                        let x = (k * 0.754).truncatingRemainder(dividingBy: 1) * size.width + sin(t * 2 + k) * 14
                        var piece = ctx
                        piece.translateBy(x: x, y: y)
                        piece.rotate(by: .radians(t * 3 + k))
                        piece.draw(Text(theme.confetti[i % theme.confetti.count]).font(.system(size: 24)), at: .zero)
                    }
                }
            }
        }
    }
}
