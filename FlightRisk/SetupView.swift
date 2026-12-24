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
        VStack(spacing: 0) {
            HStack {
                Button("‹ Back") { model.screen = .home }.font(.headline)
                Spacer()
                Text("New game").font(.title2.weight(.heavy))
                Spacer()
                Button("‹ Back") {}.font(.headline).hidden()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)

            Adaptive {
                HStack(alignment: .top, spacing: 8) {
                    column { gameChoice }
                    VStack(spacing: 0) {
                        column { crew }
                        startButton
                    }
                }
                .frame(maxWidth: 1100)
            } tall: {
                VStack(spacing: 0) {
                    column {
                        gameChoice
                        crew
                    }
                    startButton
                }
                .frame(maxWidth: 640)
            }
        }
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

    private func column(@ViewBuilder _ content: () -> some View) -> some View {
        let inner = content()
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) { inner }
                .padding(20)
        }
    }

    @ViewBuilder private var gameChoice: some View {
        heading("Pick your poison")
        games
        Text(config.kind.rules)
            .font(.footnote)
            .fixedSize(horizontal: false, vertical: true)
        options
    }

    @ViewBuilder private var crew: some View {
        heading("Who's throwing? (tap in order)")
        roster
    }

    private var startButton: some View {
        Button(ready ? "Game on!" : "Pick at least \(config.kind.minPlayers) player\(config.kind.minPlayers > 1 ? "s" : "")") {
            if model.unfinished != nil { confirmDiscard = true } else { begin() }
        }
        .buttonStyle(BigButtonStyle(tone: ready ? .go : .muted))
        .disabled(!ready)
        .accessibilityIdentifier("start")
        .padding(20)
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(theme.title(19)).foregroundStyle(theme.sun)
    }

    private var games: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
            ForEach(GameKind.allCases) { kind in
                Button {
                    config.kind = kind
                } label: {
                    VStack(spacing: 4) {
                        Text(kind.emoji).font(.largeTitle)
                        Text(kind.title).font(.headline.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6)
                        Text(kind.tagline).font(.caption2).multilineTextAlignment(.center).lineLimit(3, reservesSpace: true)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity)
                    .sticker(config.kind == kind ? .primary : .plain, lit: config.kind == kind)
                    .rotationEffect(.degrees(config.kind == kind ? -2 : 0))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("game-\(kind.rawValue)")
            }
        }
    }

    @ViewBuilder private var options: some View {
        switch config.kind {
        case .x01:
            Picker("Start score", selection: $config.x01Start) {
                ForEach([301, 501, 701], id: \.self) { Text(String($0)).tag($0) }
            }
            .pickerStyle(.segmented)
            Toggle("Double in", isOn: $config.doubleIn)
            Toggle("Double out", isOn: $config.doubleOut)
        case .cricket:
            Toggle("Cut-throat", isOn: $config.cutThroat)
        case .clock:
            Toggle("Turbo (doubles and trebles skip ahead)", isOn: $config.turbo)
        case .killer:
            Toggle("Casual (any part of a number counts)", isOn: $config.casualKiller)
            Stepper("Lives: \(config.killerLives)", value: $config.killerLives, in: 1...9)
        case .shanghai:
            Stepper("Rounds: \(config.shanghaiRounds)", value: $config.shanghaiRounds, in: 1...20)
        case .countUp:
            Stepper("Rounds: \(config.countUpRounds)", value: $config.countUpRounds, in: 1...20)
        case .halveIt:
            EmptyView()
        }
    }

    private var roster: some View {
        VStack(spacing: 10) {
            ForEach(model.save.roster) { p in
                let seat = picked.firstIndex(of: p.id)
                Button {
                    if let seat { picked.remove(at: seat) }
                    else if picked.count < GameKind.maxPlayers { picked.append(p.id) }
                } label: {
                    HStack {
                        Text(p.avatar).font(.title)
                        Text(p.name).font(.headline)
                        Spacer()
                        Text(seat.map { "#\($0 + 1)" } ?? "sitting out")
                            .font(seat == nil ? .caption : .title3.weight(.black))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .sticker(seat == nil ? .plain : .go, lit: seat != nil)
                    .opacity(seat == nil ? 0.7 : 1)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button("Remove player", role: .destructive) {
                        picked.removeAll { $0 == p.id }
                        model.deletePlayer(p)
                    }
                }
            }
            Button("+ Add player") { adding = true }
                .buttonStyle(BigButtonStyle(tone: .info))
                .accessibilityIdentifier("add-player")
            if !model.save.roster.isEmpty {
                Text("Press and hold a player to remove them.").font(.caption2).opacity(0.7)
            }
        }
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
                        .textFieldStyle(.roundedBorder)
                        .font(.title3)
                        .focused($typing)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .onSubmit(save)
                        .accessibilityIdentifier("name")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6)) {
                        ForEach(Self.avatars, id: \.self) { a in
                            Button(a) { avatar = a }
                                .font(.largeTitle)
                                .padding(4)
                                .background(Circle().fill(a == avatar ? theme.sun : .clear))
                        }
                    }
                    Button("Add them", action: save)
                        .buttonStyle(BigButtonStyle())
                        .disabled(trimmed.isEmpty)
                        .accessibilityIdentifier("save-player")
                }
                .padding(20)
            }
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
