import FlightRiskCore
import SwiftUI

struct SetupView: View {
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel
    @State private var config = GameConfig(kind: .x01)
    /// Selected players in throwing order.
    @State private var picked: [UUID] = []
    @State private var adding = false
    @State private var confirmDiscard = false

    private var players: [Player] { picked.compactMap { id in model.save.roster.first { $0.id == id } } }
    private var ready: Bool { players.count >= config.kind.minPlayers }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                    .buttonStyle(GhostButtonStyle(width: 50, height: 44))
                    .accessibilityLabel("Back")
                Spacer()
                Text("New game").font(theme.title(30)).foregroundStyle(theme.sun).shadow(color: .black.opacity(0.6), radius: 3)
                Spacer()
                Color.clear.frame(width: 50, height: 44)
            }

            Adaptive {
                HStack(spacing: 18) {
                    VStack(spacing: 12) {
                        ScrollView {
                            VStack(spacing: 14) {
                                GameTiles(kind: $config.kind)
                                GameDetail(config: $config)
                            }
                            .padding(5)
                        }
                        Banter(mood: .happy)
                    }
                    .frame(maxWidth: .infinity)
                    VStack(spacing: 14) {
                        ScrollView { crew }
                        startButton
                    }
                    .padding(18)
                    .panel()
                    .frame(maxWidth: 460)
                }
            } tall: {
                VStack(spacing: 12) {
                    ScrollView {
                        VStack(spacing: 14) {
                            GameTiles(kind: $config.kind)
                            GameDetail(config: $config)
                            crew.padding(14).panel()
                        }
                        .padding(5)
                    }
                    startButton
                }
                .frame(maxWidth: 680)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
        .onAppear {
            // Start from the last crew and game.
            if let m = model.match {
                config = m.config
                picked = m.players.map(\.id).filter { id in model.save.roster.contains { $0.id == id } }
            }
        }
        .sheet(isPresented: $adding) {
            AddPlayerView { name, avatar in
                let p = model.addPlayer(name: name, avatar: avatar)
                if picked.count < GameKind.maxPlayers { picked.append(p.id) }
            }
        }
        .alert("Bin the unfinished game?", isPresented: $confirmDiscard) {
            Button("Bin it and start", role: .destructive) { begin() }
            Button("Keep it", role: .cancel) {}
        }
    }

    private func begin() { model.start(config, players: players) }

    private var startButton: some View {
        let need = config.kind.minPlayers
        return Button(ready ? "GAME ON!" : "Pick at least \(need) player\(need > 1 ? "s" : "")") {
            if model.unfinished != nil { confirmDiscard = true } else { begin() }
        }
        .buttonStyle(BigButtonStyle(tone: ready ? .go : .muted, height: ready ? 78 : 60))
        .disabled(!ready)
        .accessibilityIdentifier("start")
    }

    private var crew: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Who's throwing?").font(theme.title(27))
                Text(model.save.roster.isEmpty ? "Nobody yet. Add your first victim." : "Tap in throwing order. Hold one to remove them.")
                    .font(.footnote.weight(.semibold))
                    .opacity(0.8)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 14) {
                ForEach(model.save.roster) { p in
                    let seat = picked.firstIndex(of: p.id)
                    Button { toggle(p) } label: { Token(player: p, seat: seat) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(seat.map { "\(p.name), throws number \($0 + 1)" } ?? "\(p.name), sitting out")
                        .contextMenu {
                            Button("Remove player", role: .destructive) {
                                picked.removeAll { $0 == p.id }
                                model.deletePlayer(p)
                            }
                        }
                }
                Button { adding = true } label: { AddToken() }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Add player")
                    .accessibilityIdentifier("add-player")
            }
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func toggle(_ p: Player) {
        if let seat = picked.firstIndex(of: p.id) {
            picked.remove(at: seat)
        } else if picked.count < GameKind.maxPlayers {
            picked.append(p.id)
        }
    }
}

/// A player as a round counter, numbered by throwing order.
private struct Token: View {
    let player: Player
    let seat: Int?
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 6) {
            Text(player.avatar)
                .font(.system(size: 46))
                .frame(width: 80, height: 80)
                .background(Circle().fill(theme.panelText.opacity(0.14)))
                .overlay(Circle().stroke(seat == nil ? theme.panelText.opacity(0.4) : theme.accent, lineWidth: 4))
                .overlay(alignment: .topTrailing) {
                    if let seat {
                        Text(String(seat + 1))
                            .font(theme.title(19))
                            .foregroundStyle(theme.ink)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(theme.sun))
                            .overlay(Circle().stroke(theme.ink, lineWidth: 2))
                            .offset(x: 8, y: -6)
                    }
                }
            Text(player.name).font(.subheadline.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .opacity(seat == nil ? 0.55 : 1)
        .contentShape(Rectangle())
    }
}

private struct AddToken: View {
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "plus")
                .font(.system(size: 34, weight: .black))
                .frame(width: 80, height: 80)
                .overlay(Circle().stroke(theme.panelText.opacity(0.7), style: StrokeStyle(lineWidth: 3, dash: [8, 6])))
            Text("Add").font(.subheadline.weight(.heavy))
        }
        .contentShape(Rectangle())
    }
}

private struct GameTiles: View {
    @Binding var kind: GameKind

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
            ForEach(GameKind.allCases) { k in
                Button { kind = k } label: { GameTile(kind: k, chosen: k == kind) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(k.title)
                    .accessibilityIdentifier("game-\(k.rawValue)")
            }
        }
    }
}

private struct GameTile: View {
    let kind: GameKind
    let chosen: Bool
    @Environment(\.theme) private var theme

    var body: some View {
        if chosen { content.slab(.primary) } else { content.panel() }
    }

    private var content: some View {
        VStack(spacing: 2) {
            icon.frame(height: 66)
            Text(kind == .clock ? "The Clock" : kind.title).font(theme.title(18)).lineLimit(1).minimumScaleFactor(0.5)
        }
        .padding(6)
        .frame(maxWidth: .infinity)
        .frame(height: 104)
        .contentShape(Rectangle())
    }

    @ViewBuilder private var icon: some View {
        if let art = Files.image("game_\(kind.rawValue)", "png") {
            Image(uiImage: art).resizable().scaledToFit()
        } else {
            Text(kind.emoji).font(.largeTitle)
        }
    }
}

/// What the chosen game is about, and its settings.
private struct GameDetail: View {
    @Binding var config: GameConfig
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(config.kind.title).font(theme.title(28)).foregroundStyle(theme.accent)
            Text(config.kind.tagline).font(.headline)
            Text(config.kind.rules)
                .font(.subheadline)
                .opacity(0.85)
                .fixedSize(horizontal: false, vertical: true)
            options.padding(.top, 4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }

    @ViewBuilder private var options: some View {
        switch config.kind {
        case .x01:
            HStack(spacing: 10) {
                ForEach([301, 501, 701], id: \.self) { n in
                    Chip(label: String(n), on: config.x01Start == n) { config.x01Start = n }
                }
            }
            HStack(spacing: 10) {
                flag("Double in", $config.doubleIn)
                flag("Double out", $config.doubleOut)
            }
        case .cricket: flag("Cut-throat", $config.cutThroat)
        case .clock: flag("Turbo: doubles and trebles skip ahead", $config.turbo)
        case .killer:
            flag("Casual: any part of a number counts", $config.casualKiller)
            Counter(label: "Lives", value: $config.killerLives, range: 1...9)
        case .shanghai: Counter(label: "Rounds", value: $config.shanghaiRounds, range: 1...20)
        case .countUp: Counter(label: "Rounds", value: $config.countUpRounds, range: 1...20)
        case .halveIt: EmptyView()
        }
    }

    private func flag(_ label: String, _ on: Binding<Bool>) -> some View {
        Chip(label: "\(label): \(on.wrappedValue ? "on" : "off")", on: on.wrappedValue) { on.wrappedValue.toggle() }
    }
}

struct AddPlayerView: View {
    @Environment(\.theme) private var theme
    let add: (String, String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var avatar = AddPlayerView.avatars.randomElement()!
    @FocusState private var typing: Bool

    static let avatars = ["🐸", "🦆", "🦄", "🐙", "🦖", "🐝", "🦊", "🐼", "🦩", "🐌", "👽", "🤠", "🧙", "🥷", "🤖", "👻", "🌵", "🍕"]

    private var trimmed: String { name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    TextField("Name (or dreadful nickname)", text: $name)
                        .textFieldStyle(.plain)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(theme.panelText)
                        .padding(14)
                        .panel()
                        .focused($typing)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .onSubmit(save)
                        .accessibilityIdentifier("name")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6)) {
                        ForEach(Self.avatars, id: \.self) { a in
                            Button(a) { avatar = a }
                                .font(.system(size: 42))
                                .padding(8)
                                .background(Circle().fill(a == avatar ? theme.sun : .clear))
                        }
                    }
                    Button("Add them", action: save)
                        .buttonStyle(BigButtonStyle(height: 64))
                        .disabled(trimmed.isEmpty)
                        .accessibilityIdentifier("save-player")
                }
                .padding(20)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("Fresh meat")
            .toolbar { Button("Cancel") { dismiss() } }
            .onAppear { typing = true }
        }
        .presentationDetents([.large])
    }

    private func save() {
        guard !trimmed.isEmpty else { return }
        add(String(trimmed.prefix(14)), avatar)
        dismiss()
    }
}
