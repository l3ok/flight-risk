import FlightRiskCore
import SwiftUI

struct PlayView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let match = model.match {
            ZStack {
                Adaptive {
                    // The board gets everything beside a narrow column, including the full height.
                    GeometryReader { geo in
                        HStack(spacing: 12) {
                            VStack(spacing: 10) {
                                header(match)
                                // Scrolls if there are more players than will fit.
                                ScrollView { Scoreboard(match: match, wide: true).padding(.trailing, 6) }
                                banter
                                turnStrip(match)
                                controls(match)
                            }
                            .frame(width: min(max(geo.size.width * 0.33, 320), 420))
                            input(match)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                } tall: {
                    VStack(spacing: 8) {
                        header(match)
                        Scoreboard(match: match)
                        banter
                        turnStrip(match)
                        input(match)
                        controls(match)
                    }
                    .frame(maxWidth: 700)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 8)
                }

                if match.state.isOver { WinnerView(match: match) }
            }
        }
    }

    private var banter: some View {
        HStack(alignment: .center, spacing: 10) {
            Gerald(mood: model.mood, beat: model.quipCount).frame(width: 62, height: 62)
            SpeechBubble(text: model.quip)
        }
    }

    private func input(_ match: Match) -> some View {
        Group {
            if model.keypad {
                KeypadView { model.record(.dart($0)) }
                    .frame(maxWidth: 700, maxHeight: 560)   // giant keys help nobody
            } else {
                VStack(spacing: 2) {
                    BoardView { model.record(.dart($0)) }
                        // A new turn or an undo takes the pin out.
                        .id("\(match.state.current)-\(match.state.round)-\(model.undos)")
                    Text("Missed? Tap outside the board.").font(.caption2).opacity(0.7)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func header(_ match: Match) -> some View {
        HStack {
            Button("‹ Menu") { model.screen = .home }.font(.headline)
            Spacer()
            Text("\(match.config.kind.emoji) \(match.config.kind.title)").font(.headline.weight(.heavy))
            Spacer()
            Text(roundText(match.state)).font(.subheadline.weight(.bold)).frame(minWidth: 62, alignment: .trailing)
        }
    }

    private func roundText(_ s: GameState) -> String {
        s.roundLimit.map { "R \(min(s.round, $0))/\($0)" } ?? "R \(s.round)"
    }

    /// The darts of this turn; just after a turn ends it shows what the last player threw.
    private func turnStrip(_ match: Match) -> some View {
        let s = match.state
        let fresh = s.turnDarts.isEmpty
        let darts = fresh ? (s.lastTurn?.darts ?? []) : s.turnDarts
        return VStack(spacing: 2) {
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { i in
                    Text(i < darts.count ? darts[i].label : "➶")
                        .font(.headline.weight(.black))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .sticker(i < darts.count ? Theme.sun : Theme.cream.opacity(0.5))
                        .opacity(fresh && i < darts.count ? 0.55 : 1)
                }
            }
            Text(hint(match))
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.mint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.top, 4)
                .accessibilityIdentifier("hint")
        }
    }

    private func hint(_ match: Match) -> String {
        let s = match.state
        let name = match.players[s.current].name
        let me = s.players[s.current]
        switch match.config.kind {
        case .x01:
            if !me.opened { return "\(name): hit any double to get in" }
            if let route = s.checkoutHint { return "\(name), finish with \(route.map(\.label).joined(separator: " · "))" }
        case .clock: return "\(name), aim for \(me.progress < 20 ? String(me.progress + 1) : "the BULL")"
        case .shanghai: return "\(name), aim for \(s.shanghaiTarget)s"
        case .halveIt: return "\(name), hit \(s.halveTarget.label) or lose half"
        case .killer:
            return me.isKiller ? "\(name), go hunting" : "\(name), hit \(match.config.casualKiller ? "" : "double ")\(s.killerNumber(s.current)) to arm yourself"
        case .cricket, .countUp: break
        }
        return "\(name) to throw"
    }

    private func controls(_ match: Match) -> some View {
        HStack(spacing: 12) {
            Button("↩︎ Undo") { model.undo() }
                .buttonStyle(BigButtonStyle(fill: Theme.tomato))
                .disabled(!match.canUndo)
                .accessibilityIdentifier("undo")
            Button(model.keypad ? "🎯 Board" : "🔢 Keypad") { model.keypad.toggle() }
                .buttonStyle(BigButtonStyle(fill: Theme.cream))
                .accessibilityIdentifier("toggle-input")
            Button("Next ›") { model.record(.pass) }
                .buttonStyle(BigButtonStyle(fill: Theme.sky))
                .accessibilityIdentifier("next")
        }
    }
}

struct Scoreboard: View {
    let match: Match
    /// In the landscape column the cards form a grid instead of a sideways strip.
    var wide = false

    var body: some View {
        if match.config.kind == .cricket {
            cricket
        } else if wide {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                ForEach(match.players.indices, id: \.self) { card($0) }
            }
            .padding(.vertical, 4)
        } else {
            ScrollViewReader { scroll in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(match.players.indices, id: \.self) { card($0).id($0) }
                    }
                    .padding(.vertical, 4)
                    .padding(.trailing, 6)
                }
                .onChange(of: match.state.current) { i in withAnimation { scroll.scrollTo(i) } }
            }
        }
    }

    private func card(_ i: Int) -> some View {
        let s = match.state.players[i]
        let active = i == match.state.current && !match.state.isOver
        return VStack(spacing: 0) {
            Text("\(match.players[i].avatar) \(match.players[i].name)").font(.subheadline.weight(.heavy)).lineLimit(1)
            Text(big(i))
                // Bigger on iPad, which gets read from the throwing line.
                .font(.system(size: active ? (wide ? 90 : 54) : (wide ? 52 : 34), weight: .black, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityIdentifier("score-\(i)")
            Text(small(i)).font(.caption2.weight(.bold)).lineLimit(1)
        }
        .padding(8)
        .frame(width: wide ? nil : match.players.count <= 2 ? (active ? 190 : 140) : (active ? 150 : 110), height: wide ? 160 : 108)
        .frame(maxWidth: wide ? .infinity : nil)
        .sticker(s.isOut ? .gray : active ? Theme.sun : Theme.cream)
        .opacity(s.isOut ? 0.6 : 1)
    }

    private func big(_ i: Int) -> String {
        let s = match.state.players[i]
        switch match.config.kind {
        case .killer: return s.isOut ? "💀" : String(match.state.killerNumber(i))
        case .clock: return s.progress < 20 ? String(s.progress + 1) : s.progress == 20 ? "BULL" : "✓"
        default: return String(s.score)
        }
    }

    private func small(_ i: Int) -> String {
        let s = match.state.players[i]
        switch match.config.kind {
        case .x01, .countUp: return String(format: "avg %.1f", s.average)
        case .killer:
            if s.isOut { return "eliminated" }
            return (s.isKiller ? "🔪 " : "") + (s.lives <= 5 ? String(repeating: "❤️", count: s.lives) : "❤️×\(s.lives)")
        case .clock: return "\(min(s.progress, 20)) of 20 down"
        default: return "points"
        }
    }

    /// Cricket needs the marks side by side, so it gets a table.
    private var cricket: some View {
        let symbols = ["·", "╱", "✕", "Ⓧ"]
        return Grid(horizontalSpacing: 4, verticalSpacing: 2) {
            GridRow {
                Text("")
                ForEach(GameState.cricketNumbers, id: \.self) { n in
                    Text(n == 25 ? "B" : String(n)).font(.caption.weight(.black))
                }
                Text("PTS").font(.caption.weight(.black))
            }
            ForEach(match.players.indices, id: \.self) { i in
                let active = i == match.state.current && !match.state.isOver
                GridRow {
                    Text("\(match.players[i].avatar) \(match.players[i].name)")
                        .font(.caption.weight(.heavy))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(GameState.cricketNumbers, id: \.self) { n in
                        Text(symbols[match.state.players[i].marks[n, default: 0]])
                            .font(.system(size: 17, weight: .black))
                            .frame(width: 24)
                    }
                    Text(String(match.state.players[i].score))
                        .font(.title3.weight(.black))
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize()
                        .frame(minWidth: 36)
                        .accessibilityIdentifier("score-\(i)")
                }
                .padding(.vertical, 1)
                .background(active ? Theme.sun : .clear)
            }
        }
        .padding(8)
        .sticker()
    }
}
