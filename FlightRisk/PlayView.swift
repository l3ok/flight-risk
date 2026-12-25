import FlightRiskCore
import SwiftUI

struct PlayView: View {
    @EnvironmentObject var model: AppModel
    @State private var showSettings = false

    var body: some View {
        if let match = model.match {
            ZStack {
                Adaptive {
                    PlayWide(match: match, showSettings: $showSettings)
                } tall: {
                    PlayTall(match: match, showSettings: $showSettings)
                }

                if match.state.isOver { WinnerView(match: match) }

                if let splash = model.splash {
                    Stamp(text: splash.text)
                        .id(splash.id)
                        .allowsHitTesting(false)
                        .task(id: splash.id) {
                            try? await Task.sleep(nanoseconds: 1_300_000_000)
                            model.clearSplash(splash.id)
                        }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            // Nobody has thrown for a while: heckle.
            .task(id: match.entries.count) {
                try? await Task.sleep(nanoseconds: 45_000_000_000)
                if !Task.isCancelled { model.dawdle() }
            }
        }
    }
}

/// Landscape iPad: the board gets everything beside a narrow column, including the full height.
private struct PlayWide: View {
    let match: Match
    @Binding var showSettings: Bool

    var body: some View {
        GeometryReader { geo in
            let scoreSize = min(132, geo.size.height * 0.165)
            let spare = spareHeight(geo.size.height, scoreSize: scoreSize)
            HStack(spacing: 14) {
                VStack(spacing: 10) {
                    TopBar(match: match, showSettings: $showSettings)
                    if match.config.kind == .cricket {
                        CricketTable(match: match)
                        TurnPanel(match: match).padding(10).panel()
                    } else {
                        ZStack {
                            HeroCard(match: match, scoreSize: scoreSize)
                                .fixedSize(horizontal: false, vertical: true)   // or the list below squashes the score
                                .id(match.state.current)
                                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                        }
                        WaitingList(match: match)
                    }
                    Banter(faceAbove: spare >= 175 ? min(150, spare - 95) : nil)
                    Controls(match: match)
                }
                .frame(width: min(max(geo.size.width * 0.33, 320), 420))
                InputArea(match: match)
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
        .modifier(TurnAnimation(current: match.state.current))
    }

    /// Roughly what's left for the narrator once the scores, bar and buttons are in.
    private func spareHeight(_ height: CGFloat, scoreSize: CGFloat) -> CGFloat {
        let players = CGFloat(match.players.count)
        let scores: CGFloat = match.config.kind == .cricket ? 142 + players * 86 : 146 + scoreSize * 1.2 + (players - 1) * 58
        return height - 146 - scores
    }
}

/// Portrait: scores across the top, then the narrator, then the board.
private struct PlayTall: View {
    let match: Match
    @Binding var showSettings: Bool

    var body: some View {
        VStack(spacing: 8) {
            TopBar(match: match, showSettings: $showSettings)
            if match.config.kind == .cricket {
                CricketGrid(match: match)
            } else {
                CardStrip(match: match)
            }
            Banter()
            TurnPanel(match: match).padding(8).panel()
            InputArea(match: match)
            Controls(match: match)
        }
        .frame(maxWidth: 720)
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
        .modifier(TurnAnimation(current: match.state.current))
    }
}

private struct TurnAnimation: ViewModifier {
    let current: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.82), value: current)
    }
}

// MARK: - Pieces

private struct TopBar: View {
    let match: Match
    @Binding var showSettings: Bool
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel

    private var round: String {
        let s = match.state
        if let limit = s.roundLimit { return "Round \(min(s.round, limit)) of \(limit)" }
        return "Round \(s.round)"
    }

    var body: some View {
        HStack {
            Button { model.screen = .home } label: { Image(systemName: "house.fill") }
                .buttonStyle(GhostButtonStyle(width: 50, height: 44))
                .accessibilityLabel("Menu")
                .accessibilityIdentifier("menu")
            Spacer()
            VStack(spacing: 0) {
                Text(match.config.kind.title).titleFont(25, theme).lineLimit(1).minimumScaleFactor(0.5)
                Text(round).font(.footnote.weight(.bold)).opacity(0.85)
            }
            .shadow(color: .black.opacity(0.6), radius: 3)
            Spacer()
            Button { showSettings = true } label: { Image(systemName: "gearshape.fill") }
                .buttonStyle(GhostButtonStyle(width: 50, height: 44))
                .accessibilityLabel("Settings")
                .accessibilityIdentifier("game-settings")
        }
    }
}

private struct InputArea: View {
    let match: Match
    @EnvironmentObject var model: AppModel

    var body: some View {
        Group {
            if model.keypad {
                KeypadView { model.record(.dart($0)) }
                    .frame(maxWidth: 700, maxHeight: 600)   // giant keys help nobody
            } else {
                BoardView(match: match, taps: model.taps) { dart, tap in model.record(.dart(dart), at: tap) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) {
            if match.players.count > 1 && !match.state.isOver && match.state.turnDarts.isEmpty && model.splash == nil {
                TurnBanner(player: match.players[match.state.current], current: match.state.current)
            }
        }
    }
}

/// Says whose turn it is for a moment, without getting in the way of the next tap.
private struct TurnBanner: View {
    let player: Player
    let current: Int
    @Environment(\.theme) private var theme
    @State private var visible = false

    var body: some View {
        Text("\(player.avatar) \(player.name), you're up")
            .titleFont(30, theme)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .foregroundStyle(theme.ink)
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .background(Capsule().fill(theme.sun))
            .overlay(Capsule().stroke(theme.ink, lineWidth: 3))
            .shadow(color: .black.opacity(0.5), radius: 8, y: 4)
            .padding(.top, 10)
            .opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : -30)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task(id: current) {
                withAnimation(.easeOut(duration: 0.2)) { visible = true }
                try? await Task.sleep(nanoseconds: 1_100_000_000)
                guard !Task.isCancelled else { return }     // someone else's turn already
                withAnimation(.easeIn(duration: 0.25)) { visible = false }
            }
    }
}

private struct Controls: View {
    let match: Match
    @EnvironmentObject var model: AppModel

    var body: some View {
        // The turn moves on by itself after three darts, so an untouched turn mustn't look like it needs a push.
        let fresh = match.state.turnDarts.isEmpty
        HStack(spacing: 10) {
            Button { model.undo() } label: { Image(systemName: "arrow.uturn.backward") }
                .buttonStyle(GhostButtonStyle(width: 64, height: 56))
                .disabled(!match.canUndo)
                .accessibilityLabel("Undo")
                .accessibilityIdentifier("undo")
            Button { model.keypad.toggle() } label: { Image(systemName: model.keypad ? "target" : "square.grid.3x3.fill") }
                .buttonStyle(GhostButtonStyle(width: 64, height: 56))
                .accessibilityLabel(model.keypad ? "Board" : "Keypad")
                .accessibilityIdentifier("toggle-input")
            Button(fresh ? "Skip turn" : "End turn") { model.record(.pass) }
                .buttonStyle(BigButtonStyle(tone: fresh ? .muted : .primary))
                .accessibilityIdentifier("next")
        }
    }
}

/// This turn's three darts and what to do next.
private struct TurnPanel: View {
    let match: Match
    /// Keeps the last turn on show, faded, until the next dart. Not on a hero card, where they'd look like the new player's.
    var showsLast = true
    @Environment(\.theme) private var theme

    var body: some View {
        let fresh = match.state.turnDarts.isEmpty
        let darts = fresh && showsLast ? match.state.lastTurn?.darts ?? [] : match.state.turnDarts
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { i in
                    DartSlot(label: i < darts.count ? darts[i].label : nil).opacity(fresh && i < darts.count ? 0.5 : 1)
                }
            }
            Text(match.hint)
                .font(.callout.weight(.heavy))
                .foregroundStyle(theme.accent)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityIdentifier("hint")
        }
    }
}

private struct DartSlot: View {
    let label: String?
    @Environment(\.theme) private var theme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 9)
        ZStack {
            if let label {
                shape.fill(theme.sun)
                Text(label).titleFont(22, theme).foregroundStyle(theme.ink).lineLimit(1).minimumScaleFactor(0.5)
            } else {
                shape.stroke(theme.panelText.opacity(0.4), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 40)
    }
}

/// Whoever is throwing, big enough to read from the line.
private struct HeroCard: View {
    let match: Match
    let scoreSize: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        let i = match.state.current
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                Text(match.players[i].avatar).font(.system(size: 32))
                Text(match.players[i].name).titleFont(28, theme).lineLimit(1).minimumScaleFactor(0.5)
                Spacer()
                Text(match.detail(i)).font(.subheadline.weight(.bold)).lineLimit(1).opacity(0.85)
            }
            ScoreText(value: match.headline(i), size: scoreSize)
                .accessibilityIdentifier("score-\(i)")
            TurnPanel(match: match, showsLast: match.players.count == 1)
        }
        .padding(14)
        .panel(lit: true)
    }
}

private struct ScoreText: View {
    let value: String
    let size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(value)
            .font(.system(size: size, weight: .black, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .contentTransition(.numericText())
            .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8), value: value)
    }
}

/// Everyone else, next up first.
private struct WaitingList: View {
    let match: Match

    private var order: [Int] {
        let n = match.players.count
        return (1..<max(n, 1)).map { (match.state.current + $0) % n }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(order, id: \.self) { WaitingRow(match: match, seat: $0) }
            }
            .padding(3)
        }
    }
}

private struct WaitingRow: View {
    let match: Match
    let seat: Int

    private var detail: String {
        if match.state.turnDarts.isEmpty, let t = match.state.lastTurn, t.player == seat {
            return t.bust ? "bust!" : t.darts.isEmpty ? "skipped" : t.darts.map(\.label).joined(separator: " · ")
        }
        return match.detail(seat)
    }

    var body: some View {
        let out = match.state.players[seat].isOut
        HStack(spacing: 10) {
            Text(match.players[seat].avatar).font(.system(size: 24))
            Text(match.players[seat].name).font(.headline.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6)
            Spacer()
            Text(detail).font(.footnote.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7).opacity(0.8)
            ScoreText(value: match.headline(seat), size: 32)
                .layoutPriority(1)
                .accessibilityIdentifier("score-\(seat)")
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .panel()
        .opacity(out ? 0.5 : 1)
    }
}

/// Portrait has no room for a hero, so everyone gets a card and the current one is bigger.
private struct CardStrip: View {
    let match: Match

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(match.players.indices, id: \.self) { card($0).id($0) }
                }
                .padding(4)
            }
            .onChange(of: match.state.current) { i in withAnimation { scroll.scrollTo(i, anchor: .center) } }
        }
    }

    private func card(_ i: Int) -> some View {
        let active = i == match.state.current && !match.state.isOver
        let few = match.players.count <= 2
        let width: CGFloat = few ? (active ? 200 : 136) : (active ? 160 : 112)
        return VStack(spacing: 0) {
            Text("\(match.players[i].avatar) \(match.players[i].name)").font(.subheadline.weight(.heavy)).lineLimit(1)
            ScoreText(value: match.headline(i), size: active ? 54 : 34)
                .accessibilityIdentifier("score-\(i)")
            Text(match.detail(i)).font(.caption2.weight(.bold)).lineLimit(1)
        }
        .padding(8)
        .frame(width: width, height: 108)
        .panel(lit: active)
        .opacity(match.state.players[i].isOut ? 0.5 : 1)
    }
}

// MARK: - Cricket

/// One, two or three marks, drawn the way they'd be chalked.
private struct CricketMark: View {
    let count: Int
    let size: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        Canvas { ctx, s in
            let k = Double(s.width) / 24
            func line(_ a: CGPoint, _ b: CGPoint) -> Path {
                var p = Path()
                p.move(to: CGPoint(x: Double(a.x) * k, y: Double(a.y) * k))
                p.addLine(to: CGPoint(x: Double(b.x) * k, y: Double(b.y) * k))
                return p
            }
            func square(_ from: Double, _ side: Double) -> CGRect { CGRect(x: from * k, y: from * k, width: side * k, height: side * k) }
            let style = StrokeStyle(lineWidth: 3 * k, lineCap: .round)
            let ink: Color = count >= 3 ? theme.accent : theme.panelText
            switch count {
            case 0:
                ctx.fill(Path(ellipseIn: square(10.5, 3)), with: .color(ink.opacity(0.35)))
            case 1:
                ctx.stroke(line(CGPoint(x: 5, y: 19), CGPoint(x: 19, y: 5)), with: .color(ink), style: style)
            case 2:
                ctx.stroke(line(CGPoint(x: 5, y: 19), CGPoint(x: 19, y: 5)), with: .color(ink), style: style)
                ctx.stroke(line(CGPoint(x: 5, y: 5), CGPoint(x: 19, y: 19)), with: .color(ink), style: style)
            default:
                ctx.stroke(line(CGPoint(x: 7, y: 17), CGPoint(x: 17, y: 7)), with: .color(ink), style: style)
                ctx.stroke(line(CGPoint(x: 7, y: 7), CGPoint(x: 17, y: 17)), with: .color(ink), style: style)
                ctx.stroke(Path(ellipseIn: square(2, 20)), with: .color(ink), style: style)
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel("\(count) marks")
    }
}

private struct CricketHeading: View {
    let match: Match
    let number: Int
    let size: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        let dead = match.state.players.allSatisfy { $0.marks[number, default: 0] >= 3 }
        Text(number == 25 ? "B" : String(number))
            .titleFont(size, theme)
            .lineLimit(1)
            .fixedSize()
            .strikethrough(dead, color: theme.accent)
            .opacity(dead ? 0.4 : 1)
    }
}

/// The landscape column is narrow, so each player gets two lines: name and points, then the marks.
private struct CricketTable: View {
    let match: Match

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 0) {
                ForEach(GameState.cricketNumbers, id: \.self) { n in
                    CricketHeading(match: match, number: n, size: 20).frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 10)
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(match.players.indices, id: \.self) { CricketRow(match: match, seat: $0).id($0) }
                    }
                }
                .onChange(of: match.state.current) { i in withAnimation { scroll.scrollTo(i) } }
            }
            // Only as tall as it needs to be, but free to shrink and scroll.
            .frame(maxHeight: CGFloat(match.players.count) * 90)
        }
        .padding(8)
        .panel()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

private struct CricketRow: View {
    let match: Match
    let seat: Int
    @Environment(\.theme) private var theme

    var body: some View {
        let me = match.state.players[seat]
        let active = seat == match.state.current && !match.state.isOver
        VStack(spacing: 2) {
            HStack(spacing: 8) {
                Text(match.players[seat].avatar).font(.system(size: 24))
                Text(match.players[seat].name).titleFont(24, theme).lineLimit(1).minimumScaleFactor(0.5)
                Spacer()
                ScoreText(value: String(me.score), size: 40)
                    .layoutPriority(1)      // "152" once wrapped onto two lines here
                    .accessibilityIdentifier("score-\(seat)")
            }
            .frame(height: 46)
            HStack(spacing: 0) {
                ForEach(GameState.cricketNumbers, id: \.self) { n in
                    CricketMark(count: me.marks[n, default: 0], size: 28).frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
        .background(RoundedRectangle(cornerRadius: 9).fill(active ? theme.sun.opacity(0.25) : Color.clear))
        .overlay(alignment: .leading) {
            if active { Capsule().fill(theme.accent).frame(width: 5).padding(.vertical, 6) }
        }
    }
}

/// Portrait is wide enough for one line each.
private struct CricketGrid: View {
    let match: Match
    @Environment(\.theme) private var theme

    var body: some View {
        Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            GridRow {
                Text("")
                ForEach(GameState.cricketNumbers, id: \.self) { n in
                    CricketHeading(match: match, number: n, size: 15)
                }
                Text("PTS").font(.caption.weight(.black))
            }
            ForEach(match.players.indices, id: \.self) { row($0) }
        }
        .padding(8)
        .panel()
    }

    private func row(_ i: Int) -> some View {
        let me = match.state.players[i]
        let active = i == match.state.current && !match.state.isOver
        return GridRow {
            Text(match.players[i].avatar + " " + match.players[i].name)
                .font(.footnote.weight(.heavy))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(GameState.cricketNumbers, id: \.self) { n in
                CricketMark(count: me.marks[n, default: 0], size: 22)
            }
            Text(String(me.score))
                .font(.title3.weight(.black))
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: 40)
                .accessibilityIdentifier("score-\(i)")
        }
        .padding(.vertical, 1)
        .background(active ? theme.sun.opacity(0.3) : Color.clear)
    }
}

// MARK: - Wording

extension Match {
    /// The number that matters for a player.
    func headline(_ i: Int) -> String {
        let s = state.players[i]
        switch config.kind {
        case .killer: return s.isOut ? "💀" : String(state.killerNumber(i))
        case .clock: return s.progress < 20 ? String(s.progress + 1) : s.progress == 20 ? "BULL" : "✓"
        default: return String(s.score)
        }
    }

    func detail(_ i: Int) -> String {
        let s = state.players[i]
        switch config.kind {
        case .x01, .countUp: return String(format: "avg %.1f", s.average)
        case .killer:
            if s.isOut { return "eliminated" }
            return (s.isKiller ? "🔪 " : "") + (s.lives <= 5 ? String(repeating: "❤️", count: s.lives) : "❤️×\(s.lives)")
        case .clock: return "\(min(s.progress, 20)) of 20 down"
        default: return "points"
        }
    }

    var hint: String {
        let me = state.players[state.current]
        switch config.kind {
        case .x01:
            if !me.opened { return "Hit any double to get in" }
            if let route = state.checkoutHint { return "Finish: \(route.map(\.label).joined(separator: " · "))" }
        case .clock: return "Aim for \(me.progress < 20 ? String(me.progress + 1) : "the BULL")"
        case .shanghai: return "Aim for \(state.shanghaiTarget)s"
        case .halveIt: return "Hit \(state.halveTarget.label) or lose half"
        case .killer:
            return me.isKiller ? "Go hunting" : "Hit \(config.casualKiller ? "" : "double ")\(state.killerNumber(state.current)) to arm yourself"
        case .cricket, .countUp: break
        }
        return "\(players[state.current].name) to throw"
    }
}
