import FlightRiskCore
import SwiftUI

struct SetupView: View {
    @ObservedObject var clubs: ClubHouse
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel
    @State private var config = GameConfig(kind: .x01)
    /// Selected players in throwing order.
    @State private var picked: [UUID] = []
    /// The open player form, if any.
    @State private var form: PlayerForm?
    /// While on, tapping a player opens them instead of seating them.
    @State private var editing = false
    @State private var goner: Player?
    @State private var confirmDiscard = false
    /// The club it's for, or nil to keep it on this device.
    @State private var club: String?

    private var seat: ClubSeat? { clubs.seats.first { $0.id == club } }
    /// Who there is to pick from.
    private var roster: [Player] {
        guard let club else { return model.save.roster }
        return clubs.overviews[club]?.members.map(\.player) ?? []
    }
    private var players: [Player] { picked.compactMap { id in roster.first { $0.id == id } } }
    private var ready: Bool { players.count >= config.kind.minPlayers }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                    .buttonStyle(GhostButtonStyle(width: 50, height: 44))
                    .accessibilityLabel("Back")
                Spacer()
                Text("New game").titleFont(30, theme).foregroundStyle(theme.sun).shadow(color: .black.opacity(0.6), radius: 3)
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
                club = m.club.flatMap { id in clubs.seats.contains { $0.id == id } ? id : nil }
                picked = m.players.map(\.id).filter { id in roster.contains { $0.id == id } }
            }
            if let next = model.nextClub, next != club { club = next; picked = [] }
            model.nextClub = nil
        }
        // Somebody may have joined since.
        .task(id: club) { if let seat { await clubs.refresh(seat) } }
        .sheet(item: $form) { form in
            EditPlayerView(player: form.player) { name, avatar in
                if let seat {
                    addMember(name, avatar, to: seat)
                } else if var p = form.player {
                    p.name = name; p.avatar = avatar
                    model.updatePlayer(p)
                } else {
                    let p = model.addPlayer(name: name, avatar: avatar)
                    if picked.count < GameKind.maxPlayers { picked.append(p.id) }
                }
            } delete: {
                if let p = form.player { remove(p) }
            }
        }
        .alert("Bin the unfinished game?", isPresented: $confirmDiscard) {
            Button("Bin it and start", role: .destructive) { begin() }
            Button("Keep it", role: .cancel) {}
        }
        .alert("Delete \(goner?.name ?? "them")?", isPresented: Binding(get: { goner != nil }, set: { if !$0 { goner = nil } })) {
            Button("Delete", role: .destructive) { if let goner { remove(goner) } }
            Button("Keep them", role: .cancel) {}
        } message: { Text(EditPlayerView.warning) }
    }

    private func remove(_ p: Player) {
        picked.removeAll { $0 == p.id }
        model.deletePlayer(p)
        if model.save.roster.isEmpty { editing = false }
    }

    private func begin() { model.start(config, players: players, club: seat?.id) }

    /// Somebody who turned up at the club without a phone.
    private func addMember(_ name: String, _ avatar: String, to seat: ClubSeat) {
        Task {
            await clubs.attempt {
                let id = try await $0.add(seat, name: name, avatar: avatar)
                await clubs.refresh(seat)
                if club == seat.id && picked.count < GameKind.maxPlayers { picked.append(id) }
            }
        }
    }

    private func play(for id: String?) {
        guard id != club else { return }
        club = id
        picked = []
        editing = false
    }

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
            if !clubs.seats.isEmpty {
                HStack(spacing: 8) {
                    Chip(label: "Just us", on: club == nil) { play(for: nil) }
                    ForEach(clubs.seats) { s in Chip(label: s.name, on: club == s.id) { play(for: s.id) } }
                }
            }
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Who's throwing?").titleFont(27, theme)
                    Text(seat != nil ? "Counts for the league, and members can watch live." : roster.isEmpty ? "Nobody yet. Add your first victim."
                         : editing ? "Tap someone to rename or delete them." : "Tap in throwing order.")
                        .font(.footnote.weight(.semibold))
                        .opacity(0.8)
                }
                Spacer()
                if club == nil && !roster.isEmpty {
                    Chip(label: editing ? "Done" : "Edit", on: editing) { editing.toggle() }
                        .frame(width: 84)
                        .accessibilityIdentifier("edit-players")
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 14) {
                ForEach(roster) { p in
                    let seat = picked.firstIndex(of: p.id)
                    Button { if editing { form = PlayerForm(player: p) } else { toggle(p) } } label: {
                        Token(player: p, seat: seat, editing: editing)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(editing ? "Edit \(p.name)" : seat.map { "\(p.name), throws number \($0 + 1)" } ?? "\(p.name), sitting out")
                    .contextMenu {
                        if club == nil {
                            Button("Edit") { form = PlayerForm(player: p) }
                            Button("Delete", role: .destructive) { goner = p }
                        }
                    }
                }
                Button { form = PlayerForm(player: nil) } label: { AddToken() }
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
    let editing: Bool
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 6) {
            Text(player.avatar)
                .font(.system(size: 46))
                .frame(width: 80, height: 80)
                .background(Circle().fill(theme.panelText.opacity(0.14)))
                .overlay(Circle().stroke(seat == nil ? theme.panelText.opacity(0.4) : theme.accent, lineWidth: 4))
                .overlay(alignment: .topTrailing) {
                    if editing || seat != nil {
                        badge
                            .titleFont(19, theme)
                            .foregroundStyle(theme.ink)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(theme.sun))
                            .overlay(Circle().stroke(theme.ink, lineWidth: 2))
                            .offset(x: 8, y: -6)
                    }
                }
            Text(player.name).font(.subheadline.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .opacity(seat == nil && !editing ? 0.55 : 1)
        .contentShape(Rectangle())
    }

    @ViewBuilder private var badge: some View {
        if editing { Image(systemName: "pencil") } else if let seat { Text(String(seat + 1)) }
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
            Text(kind == .clock ? "The Clock" : kind.title).titleFont(18, theme).lineLimit(1).minimumScaleFactor(0.5)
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
            Text(config.kind.title).titleFont(28, theme).foregroundStyle(theme.accent)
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

/// Which player the form is for; nil makes a new one.
struct PlayerForm: Identifiable {
    let player: Player?
    var id: String { player?.id.uuidString ?? "new" }
}

struct EditPlayerView: View {
    static let warning = "Their records stay in the hall of fame."
    let player: Player?
    let done: (String, String) -> Void
    /// Nil if they can't be deleted from here.
    let delete: (() -> Void)?
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var avatar: String
    @State private var confirming = false
    @FocusState private var typing: Bool

    init(player: Player?, done: @escaping (String, String) -> Void, delete: (() -> Void)?) {
        self.player = player
        self.done = done
        self.delete = delete
        _name = State(initialValue: player?.name ?? "")
        _avatar = State(initialValue: player?.avatar ?? Self.avatars.randomElement()!)
    }

    static let avatars = ["🐸", "🦆", "🦄", "🐙", "🦖", "🐝", "🦊", "🐼", "🦩", "🐌", "👽", "🤠", "🧙", "🥷", "🤖", "👻", "🌵", "🍕", "🐔", "🦈", "🐷", "🦉", "🎃", "🤡"]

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
                    Button(player == nil ? "Add them" : "Save", action: save)
                        .buttonStyle(BigButtonStyle(height: 64))
                        .disabled(trimmed.isEmpty)
                        .accessibilityIdentifier("save-player")
                    if player != nil && delete != nil {
                        Button("Delete player") { typing = false; confirming = true }
                            .buttonStyle(BigButtonStyle(tone: .danger, height: 52))
                            .accessibilityIdentifier("delete-player")
                    }
                }
                .padding(20)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle(player == nil ? "Fresh meat" : "Identity crisis")
            .toolbar { Button("Cancel") { dismiss() } }
            .onAppear { typing = player == nil }
            .alert("Delete \(player?.name ?? "them")?", isPresented: $confirming) {
                Button("Delete", role: .destructive) { delete?(); dismiss() }
                Button("Keep them", role: .cancel) {}
            } message: { Text(Self.warning) }
        }
        .presentationDetents([.large])
    }

    private func save() {
        guard !trimmed.isEmpty else { return }
        done(String(trimmed.prefix(14)), avatar)
        dismiss()
    }
}
