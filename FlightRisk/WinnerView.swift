import FlightRiskCore
import SwiftUI

struct WinnerView: View {
    @Environment(\.theme) private var theme
    let match: Match

    var body: some View {
        ZStack {
            theme.ink.opacity(0.72).ignoresSafeArea()
            Confetti().ignoresSafeArea().allowsHitTesting(false)
            Adaptive {
                HStack(spacing: 34) {
                    VStack(spacing: 18) {
                        Champion(match: match, size: 84)
                        Farewell(faceSize: 190)
                    }
                    .frame(maxWidth: .infinity)
                    VStack(spacing: 16) {
                        Standings(match: match)
                        WinnerButtons()
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(26)
            } tall: {
                VStack(spacing: 14) {
                    Champion(match: match, size: 58)
                    Farewell(faceSize: 110)
                    Standings(match: match)
                    WinnerButtons()
                }
                .frame(maxWidth: 560)
                .padding(20)
            }
        }
    }
}

private struct Champion: View {
    let match: Match
    let size: CGFloat
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landed = false

    var body: some View {
        let winners = match.state.winners
        VStack(spacing: 4) {
            Text(winners.map { match.players[$0].avatar }.joined())
                .font(.system(size: size * 1.5))
                .lineLimit(1)
                .minimumScaleFactor(0.3)
            Text(winners.map { match.players[$0].name }.joined(separator: " & "))
                .font(theme.title(size))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.4)
                .foregroundStyle(theme.sun)
                .shadow(color: theme.tomato, radius: 0, x: 0, y: 4)
            Text(winners.count > 1 ? "IT'S A DRAW" : "WINS IT")
                .font(theme.title(size * 0.45))
                .accessibilityIdentifier("winner")
        }
        .scaleEffect(landed || reduceMotion ? 1 : 0.3)
        .onAppear { withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { landed = true } }
    }
}

private struct Farewell: View {
    let faceSize: CGFloat
    @EnvironmentObject var model: AppModel

    var body: some View {
        HStack(spacing: 16) {
            Host(mood: .happy, beat: model.quipCount).frame(width: faceSize, height: faceSize)
            SpeechBubble(text: model.quip, size: 19)
        }
    }
}

private struct Standings: View {
    let match: Match
    @Environment(\.theme) private var theme

    var body: some View {
        let order = match.state.ranking
        ScrollView {
            VStack(spacing: 4) {
                ForEach(Array(order.enumerated()), id: \.element) { place, seat in
                    row(place: match.state.winners.contains(seat) ? 1 : place + 1, seat: seat)
                }
            }
        }
        .frame(maxHeight: CGFloat(order.count) * 60)
        .padding(12)
        .panel()
    }

    private func row(place: Int, seat: Int) -> some View {
        let won = place == 1
        return HStack(spacing: 12) {
            Text(String(place)).font(theme.title(28)).frame(width: 32)
            Text(match.players[seat].avatar).font(.system(size: 30))
            Text(match.players[seat].name).font(.title3.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6)
            Spacer()
            Text(match.detail(seat)).font(.footnote.weight(.bold)).lineLimit(1).opacity(0.8)
            Text(match.headline(seat))
                .font(.system(size: 32, weight: .black, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.horizontal, 12)
        .frame(height: 56)
        .foregroundStyle(won ? theme.ink : theme.panelText)
        .background(RoundedRectangle(cornerRadius: 10).fill(won ? theme.sun : theme.panelText.opacity(0.07)))
    }
}

private struct WinnerButtons: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 14) {
            Button("REMATCH") { model.rematch() }
                .buttonStyle(BigButtonStyle(height: 76))
                .accessibilityLabel("Rematch")
            HStack(spacing: 12) {
                Button("Undo last dart") { model.undo() }.buttonStyle(GhostButtonStyle())
                Button("Main menu") { model.screen = .home }.buttonStyle(GhostButtonStyle())
            }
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
