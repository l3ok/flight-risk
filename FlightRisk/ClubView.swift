import FlightRiskCore
import SwiftUI

/// Everything about clubs, from any screen that an invite link happens to land on.
struct ClubDoor: ViewModifier {
    @ObservedObject var clubs: ClubHouse

    func body(content: Content) -> some View {
        content
            .onOpenURL { clubs.open($0) }
            .fullScreenCover(isPresented: $clubs.isOpen) { ClubsView(clubs: clubs) }
            .modifier(ClubTrouble(clubs: clubs, here: !clubs.isOpen))
    }
}

/// Says what went wrong, on whichever screen is in front.
private struct ClubTrouble: ViewModifier {
    @ObservedObject var clubs: ClubHouse
    var here = true

    func body(content: Content) -> some View {
        content.alert("Hang on", isPresented: Binding(get: { here && clubs.trouble != nil }, set: { if !$0 { clubs.trouble = nil } })) {
            Button("Fine", role: .cancel) {}
        } message: { Text(clubs.trouble ?? "") }
    }
}

struct ClubsView: View {
    @ObservedObject var clubs: ClubHouse
    @State private var starting = false

    var body: some View {
        NavigationStack {
            Group {
                if let link = clubs.invite {
                    JoinView(clubs: clubs, link: link)
                } else if let seat = clubs.current, !starting {
                    ClubPage(clubs: clubs, seat: seat) { starting = true }
                        .id(seat.id)
                } else {
                    StartClubView(clubs: clubs) { starting = false }
                }
            }
            .modifier(ThemedSheet())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { clubs.close() } }
            .modifier(ClubTrouble(clubs: clubs))
        }
    }
}

// MARK: - Getting in

/// A name and a face.
private struct ProfileFields: View {
    @Binding var name: String
    @Binding var avatar: String
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 16) {
            BigField(prompt: "Your name (or dreadful nickname)", text: $name, id: "member-name")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 54))]) {
                ForEach(EditPlayerView.avatars, id: \.self) { a in
                    Button(a) { avatar = a }
                        .font(.system(size: 36))
                        .padding(7)
                        .background(Circle().fill(a == avatar ? theme.sun : .clear))
                }
            }
        }
    }
}

private struct BigField: View {
    let prompt: String
    @Binding var text: String
    var id = ""
    @Environment(\.theme) private var theme

    var body: some View {
        TextField(prompt, text: $text)
            .textFieldStyle(.plain)
            .font(.title3.weight(.bold))
            .foregroundStyle(theme.panelText)
            .padding(14)
            .panel()
            .autocorrectionDisabled()
            .submitLabel(.done)
            .accessibilityIdentifier(id)
    }
}

private func trim(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }

private struct StartClubView: View {
    let clubs: ClubHouse
    let done: () -> Void
    @State private var club = ""
    @State private var name = ""
    @State private var avatar = EditPlayerView.avatars.randomElement()!
    @State private var busy = false
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Text("Start a club").titleFont(36, theme).foregroundStyle(theme.sun)
                Text("Invite people with a link, then share scores, a league table and bragging rights. Been sent an invite? Tap the link instead.")
                    .font(.headline)
                    .multilineTextAlignment(.center)
                BigField(prompt: "Club name", text: $club, id: "club-name")
                ProfileFields(name: $name, avatar: $avatar)
                Button(busy ? "Opening the doors…" : "Start it") {
                    busy = true
                    Task {
                        let started = await clubs.attempt {
                            let seat = try await $0.create(trim(club), me: Player(name: trim(name), avatar: avatar))
                            await clubs.moveIn(seat)
                        }
                        busy = false
                        if started { done() }
                    }
                }
                .buttonStyle(BigButtonStyle(tone: .go, height: 66))
                .disabled(busy || trim(club).isEmpty || trim(name).isEmpty)
                if !clubs.seats.isEmpty { Button("Never mind", action: done).buttonStyle(GhostButtonStyle()) }
            }
            .frame(maxWidth: 560)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
    }
}

private struct JoinView: View {
    let clubs: ClubHouse
    let link: ClubLink
    @State private var info: InviteInfo?
    @State private var problem: String?
    @State private var claim: UUID?
    @State private var name = ""
    @State private var avatar = EditPlayerView.avatars.randomElement()!
    @State private var busy = false
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                if let info {
                    Text(info.name).titleFont(40, theme).foregroundStyle(theme.sun).multilineTextAlignment(.center)
                    if let me = info.device {
                        Text("Use this device as \(me.avatar) \(me.name)?").font(.title3.weight(.bold)).multilineTextAlignment(.center)
                    } else {
                        Text("\(info.members) member\(info.members == 1 ? "" : "s"), and they want you.").font(.headline)
                        if !info.unclaimed.isEmpty { claims(info.unclaimed) }
                        if claim == nil { ProfileFields(name: $name, avatar: $avatar) }
                    }
                    Button(busy ? "Knocking…" : info.device == nil ? "Join the club" : "That's me") { join(info) }
                        .buttonStyle(BigButtonStyle(tone: .go, height: 66))
                        .disabled(busy || (info.device == nil && claim == nil && trim(name).isEmpty))
                        .accessibilityIdentifier("join")
                } else if let problem {
                    Text(problem).font(.title3.weight(.bold)).multilineTextAlignment(.center)
                    Button("Try again") { Task { await load() } }.buttonStyle(BigButtonStyle())
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: 560)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .task { await load() }
    }

    private func claims(_ people: [InviteInfo.Person]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Already on the list? Pick yourself to keep your points.").font(.subheadline.weight(.bold))
            ForEach(people) { p in
                Chip(label: "\(p.avatar) \(p.name)", on: claim == p.id) { claim = claim == p.id ? nil : p.id }
            }
        }
        .padding(14)
        .panel()
    }

    private func load() async {
        problem = nil
        guard let server = clubs.server else { return }
        do { info = try await server.info(link) } catch { problem = ClubHouse.words(error) }
    }

    private func join(_ info: InviteInfo) {
        busy = true
        Task {
            await clubs.attempt {
                let me = info.device == nil && claim == nil ? Player(name: trim(name), avatar: avatar) : nil
                let seat = try await $0.join(link, as: me, claim: claim)
                await clubs.moveIn(seat)
            }
            busy = false
        }
    }
}

// MARK: - A club

private struct ClubPage: View {
    enum Tab: String, CaseIterable, Identifiable {
        case now = "Now", table = "Table", fame = "Fame", games = "Games", people = "People"
        var id: String { rawValue }
    }

    @ObservedObject var clubs: ClubHouse
    let seat: ClubSeat
    let startAnother: () -> Void
    @State private var tab = Tab.now
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 12) {
            if clubs.seats.count > 1 {
                HStack(spacing: 8) {
                    ForEach(clubs.seats) { s in Chip(label: s.name, on: s.id == seat.id) { clubs.choose(s.id) } }
                }
            }
            HStack(spacing: 6) {
                ForEach(Tab.allCases) { t in
                    Chip(label: t.rawValue, on: t == tab) { tab = t }.accessibilityIdentifier("club-\(t.rawValue)")
                }
            }
            if let club = clubs.overviews[seat.id] {
                ScrollView {
                    Group {
                        switch tab {
                        case .now: NowTab(clubs: clubs, seat: seat, club: club)
                        case .table: TableTab(clubs: clubs, seat: seat)
                        case .fame: FameTab(clubs: clubs, seat: seat, club: club)
                        case .games: GamesTab(clubs: clubs, seat: seat, club: club)
                        case .people: PeopleTab(clubs: clubs, seat: seat, club: club, startAnother: startAnother)
                        }
                    }
                    .padding(.bottom, 30)
                    .frame(maxWidth: .infinity)
                }
            } else {
                Spacer()
                ProgressView()
                Text("Can't reach the club yet.").font(.headline)
                Spacer()
            }
        }
        .padding(.horizontal, 16)
        .navigationTitle(seat.name)
        .task { await clubs.follow(seat) }
        .fullScreenCover(isPresented: Binding(get: { clubs.watched != nil }, set: { if !$0 { clubs.watched = nil } })) { WatchView(clubs: clubs) }
    }
}

private struct Heading: View {
    let text: String
    @Environment(\.theme) private var theme

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text).titleFont(25, theme).foregroundStyle(theme.sun).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
    }
}

/// For lists with nothing in them.
private struct Tumbleweed: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View { Text(text).font(.subheadline.weight(.semibold)).opacity(0.8).frame(maxWidth: .infinity, alignment: .leading) }
}

/// Live games and what's coming up.
private struct NowTab: View {
    let clubs: ClubHouse
    let seat: ClubSeat
    let club: ClubOverview
    @EnvironmentObject var model: AppModel
    @State private var form: EventForm?

    var body: some View {
        VStack(spacing: 14) {
            Heading("On the board")
            if club.live.isEmpty { Tumbleweed("Nobody's throwing right now.") }
            ForEach(club.live) { m in
                Button { clubs.watched = m } label: { LiveCard(match: m) }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("live-game")
            }
            Button("Start a club game") {
                model.nextClub = seat.id
                clubs.close()
                model.screen = .setup
            }
            .buttonStyle(BigButtonStyle(height: 62))
            if !clubs.outbox.parcels.isEmpty { Tumbleweed("Scores are waiting for a signal. They'll send themselves.") }
            Heading("Coming up")
            if club.events.isEmpty { Tumbleweed("No plans. Tragic.") }
            ForEach(club.events) { e in EventCard(clubs: clubs, seat: seat, club: club, event: e) { form = EventForm(event: e) } }
            Button("Plan a darts night") { form = EventForm(event: nil) }.buttonStyle(GhostButtonStyle(height: 54))
        }
        .frame(maxWidth: 680)
        .sheet(item: $form) { EventFormView(clubs: clubs, seat: seat, event: $0.event) }
    }
}

private struct LiveCard: View {
    let match: Match
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("LIVE").font(.caption.weight(.black)).foregroundStyle(theme.ink).padding(.horizontal, 8).padding(.vertical, 3).background(Capsule().fill(theme.tomato))
                Text(match.config.kind.title).titleFont(22, theme)
                Spacer()
                Image(systemName: "chevron.right")
            }
            ForEach(match.players.indices, id: \.self) { i in
                HStack(spacing: 8) {
                    Text(match.players[i].avatar)
                    Text(match.players[i].name).font(.headline.weight(i == match.state.current ? .black : .semibold)).lineLimit(1)
                    if i == match.state.current { Text("🎯").font(.caption) }
                    Spacer()
                    Text(match.headline(i)).font(.title3.weight(.black)).monospacedDigit()
                }
            }
        }
        .padding(14)
        .panel(lit: true)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// A game somebody else is scoring, or one from the history.
private struct WatchView: View {
    @ObservedObject var clubs: ClubHouse
    @Environment(\.theme) private var theme

    var body: some View {
        if let m = clubs.watched {
            VStack(spacing: 10) {
                HStack {
                    Color.clear.frame(width: 50, height: 44)
                    Spacer()
                    VStack(spacing: 0) {
                        Text(m.config.kind.title).titleFont(26, theme)
                        Text(m.state.isOver ? m.config.variant : "Live, round \(m.state.round)").font(.footnote.weight(.bold)).opacity(0.85)
                    }
                    Spacer()
                    Button { clubs.watched = nil } label: { Image(systemName: "xmark") }
                        .buttonStyle(GhostButtonStyle(width: 50, height: 44))
                        .accessibilityLabel("Close")
                }
                Adaptive {
                    HStack(spacing: 18) {
                        VStack(spacing: 12) { scores(m) }.frame(maxWidth: .infinity)
                        board(m)
                    }
                } tall: {
                    VStack(spacing: 12) { scores(m); board(m) }.frame(maxWidth: 720)
                }
            }
            .padding(14)
            .foregroundStyle(theme.cream)
            .background(theme.background.ignoresSafeArea())
        }
    }

    @ViewBuilder private func scores(_ m: Match) -> some View {
        if m.config.kind == .cricket { CricketGrid(match: m) } else { CardStrip(match: m) }
        if m.state.isOver {
            Text(m.state.winners.map { m.players[$0].name }.joined(separator: " & ") + (m.state.winners.count > 1 ? " draw" : " wins"))
                .titleFont(36, theme)
                .foregroundStyle(theme.sun)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        } else {
            TurnPanel(match: m).padding(8).panel()
        }
    }

    private func board(_ m: Match) -> some View {
        BoardView(match: m, taps: [:], watching: true) { _, _ in }
            .allowsHitTesting(false)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Plans

private struct EventForm: Identifiable {
    let event: ClubEvent?
    var id: String { event?.id ?? "new" }
}

private struct EventCard: View {
    let clubs: ClubHouse
    let seat: ClubSeat
    let club: ClubOverview
    let event: ClubEvent
    let change: () -> Void
    @Environment(\.theme) private var theme

    private func people(_ a: Answer?) -> [ClubMember] { club.members.filter { event.answer(of: $0.id) == a } }

    var body: some View {
        let mine = event.answer(of: seat.member)
        let when = event.date.formatted(date: .complete, time: .shortened)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.title).titleFont(25, theme).foregroundStyle(theme.accent)
                    Text(when).font(.headline)
                    if !event.place.isEmpty { Text(event.place).font(.subheadline.weight(.semibold)) }
                }
                Spacer()
                if let server = clubs.server {
                    ShareLink(item: ClubLink(club: seat.id, code: club.code, event: event.id).url(server: server.url), subject: Text(event.title),
                              message: Text("\(event.title), \(when)\(event.place.isEmpty ? "" : ", \(event.place)"). Are you in?")) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .buttonStyle(GhostButtonStyle(width: 48, height: 44))
                    .accessibilityLabel("Share \(event.title)")
                }
                if event.host == seat.member || club.mine?.admin == true {
                    Button(action: change) { Image(systemName: "pencil") }
                        .buttonStyle(GhostButtonStyle(width: 48, height: 44))
                        .accessibilityLabel("Change \(event.title)")
                }
            }
            if !event.note.isEmpty { Text(event.note).font(.subheadline) }
            HStack(spacing: 8) {
                ForEach(Answer.allCases) { a in
                    Chip(label: ["I'm in", "Maybe", "Can't"][Answer.allCases.firstIndex(of: a)!], on: mine == a) {
                        Task { if await clubs.attempt({ try await $0.answer(seat, event: event.id, a) }) { await clubs.refresh(seat) } }
                    }
                    .accessibilityIdentifier("answer-\(a.rawValue)")
                }
            }
            line("In", .yes)
            line("Maybe", .maybe)
            line("Can't", .no)
            line("Waiting on", nil)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }

    @ViewBuilder private func line(_ label: String, _ a: Answer?) -> some View {
        let who = people(a)
        if !who.isEmpty {
            Text("\(label) (\(who.count)): " + who.map { "\($0.avatar) \($0.name)" }.joined(separator: ", ")).font(.footnote.weight(.semibold)).opacity(0.9)
        }
    }
}

private struct EventFormView: View {
    let clubs: ClubHouse
    let seat: ClubSeat
    let event: ClubEvent?
    @State private var title: String
    @State private var place: String
    @State private var note: String
    @State private var date: Date
    @State private var busy = false
    @State private var cancelling = false
    @State private var problem: String?
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    init(clubs: ClubHouse, seat: ClubSeat, event: ClubEvent?) {
        self.clubs = clubs
        self.seat = seat
        self.event = event
        _title = State(initialValue: event?.title ?? "")
        _place = State(initialValue: event?.place ?? "")
        _note = State(initialValue: event?.note ?? "")
        let tomorrow = Date().addingTimeInterval(86400)
        _date = State(initialValue: event?.date ?? Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: tomorrow) ?? tomorrow)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    BigField(prompt: "What's it called?", text: $title, id: "event-title")
                    DatePicker("When", selection: $date).font(.headline).padding(14).panel()
                    BigField(prompt: "Where?", text: $place)
                    BigField(prompt: "Anything else? (snacks, bail money)", text: $note)
                    if let problem { Text(problem).font(.headline).foregroundStyle(theme.tomato) }
                    Button(event == nil ? "Ask everyone" : "Save") {
                        run { try await $0.plan(seat, event: event?.id, title: trim(title), place: trim(place), note: trim(note), date: date) }
                    }
                    .buttonStyle(BigButtonStyle(tone: .go, height: 64))
                    .disabled(busy || trim(title).isEmpty)
                    if event == nil {
                        Text("It shows up here for every member. Use the share button on it to nudge them.").font(.footnote.weight(.semibold)).opacity(0.8)
                    } else {
                        Button("Call it off") { cancelling = true }.buttonStyle(BigButtonStyle(tone: .danger, height: 52)).disabled(busy)
                    }
                }
                .padding(20)
            }
            .modifier(ThemedSheet())
            .navigationTitle(event == nil ? "Darts night" : "Change of plan")
            .toolbar { Button("Close") { dismiss() } }
            .alert("Call it off?", isPresented: $cancelling) {
                Button("Call it off", role: .destructive) { if let event { run { try await $0.cancel(seat, event: event.id) } } }
                Button("It's still on", role: .cancel) {}
            }
        }
    }

    /// Problems show here, as this sheet covers the club's own alert.
    private func run(_ work: @escaping (ClubServer) async throws -> Void) {
        guard let server = clubs.server else { return }
        busy = true
        Task {
            do {
                try await work(server)
                await clubs.refresh(seat)
                dismiss()
            } catch { problem = ClubHouse.words(error) }
            busy = false
        }
    }
}

// MARK: - Results

/// The league: 3 points for a win, 2 for second in a crowd or a draw, 1 for playing.
private struct TableTab: View {
    @ObservedObject var clubs: ClubHouse
    let seat: ClubSeat
    @State private var month = true
    @State private var rows: [ClubStanding]?
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Chip(label: "This month", on: month) { month = true }
                Chip(label: "All time", on: !month) { month = false }
            }
            if let rows {
                if rows.isEmpty { Tumbleweed(month ? "No club games this month. Everyone's equally good." : "No club games yet. Everyone's equally good.") }
                ForEach(Array(rows.enumerated()), id: \.element.id) { i, r in row(i + 1, r) }
            } else { ProgressView().padding(30) }
            Text("A win is 3 points. Second of three or more, or a draw, is 2. Turning up is 1. Playing alone is 0.")
                .font(.footnote.weight(.semibold))
                .opacity(0.8)
                .padding(.top, 8)
        }
        .frame(maxWidth: 680)
        .task(id: "\(month) \(clubs.results)") {
            let start = month ? Calendar.current.dateInterval(of: .month, for: Date())?.start : nil
            if let fresh = try? await clubs.server?.table(seat, since: start), !Task.isCancelled { rows = fresh }
        }
    }

    private func row(_ place: Int, _ r: ClubStanding) -> some View {
        let me = r.id == seat.member
        return HStack(spacing: 12) {
            Text(String(place)).titleFont(26, theme).frame(width: 34)
            Text(r.avatar).font(.system(size: 30))
            VStack(alignment: .leading, spacing: 0) {
                Text(r.name).font(.title3.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6)
                Text("\(r.played) played, \(r.won) won").font(.caption.weight(.semibold)).opacity(0.8)
            }
            Spacer()
            Text(String(r.points)).font(.system(size: 32, weight: .black, design: .rounded)).monospacedDigit()
        }
        .padding(.horizontal, 14)
        .frame(height: 62)
        .panel(lit: me)
        .accessibilityElement(children: .combine)
    }
}

private struct FameTab: View {
    @ObservedObject var clubs: ClubHouse
    let seat: ClubSeat
    let club: ClubOverview
    @State private var tables: [RecordTable]?

    var body: some View {
        VStack(spacing: 12) {
            if let tables { shelves(tables) } else { ProgressView().padding(30) }
        }
        .task(id: clubs.results) {
            if let fresh = try? await clubs.server?.records(seat), !Task.isCancelled { tables = fresh }
        }
    }

    @ViewBuilder private func shelves(_ tables: [RecordTable]) -> some View {
        let kinds = GameKind.allCases.filter { k in tables.contains { $0.kind == k } }
        let admin = club.mine?.admin == true
        if kinds.isEmpty { Tumbleweed("No records yet. Shocking.") }
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 16, alignment: .top)], spacing: 16) {
            ForEach(kinds) { k in
                GameRecords(kind: k, tables: tables.filter { $0.kind == k }, strike: admin ? { remove($0) } : nil)
            }
        }
        if admin && !kinds.isEmpty { Tumbleweed("Hold a record to strike that game from the books.") }
    }

    private func remove(_ r: Record) { Task { await clubs.attempt { try await $0.strike(seat, game: r.match) } } }
}

private struct GamesTab: View {
    @ObservedObject var clubs: ClubHouse
    let seat: ClubSeat
    let club: ClubOverview
    @State private var games: [ClubGame]?
    @State private var more = false
    @State private var goner: ClubGame?

    var body: some View {
        VStack(spacing: 12) {
            if let games {
                if games.isEmpty { Tumbleweed("Nothing finished yet.") }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12, alignment: .top)], spacing: 12) {
                    ForEach(games) { g in
                        Button { Task { await clubs.show(g, seat) } } label: { GameCard(game: g) }
                            .buttonStyle(.plain)
                            .contextMenu { if club.mine?.admin == true { Button("Strike it off", role: .destructive) { goner = g } } }
                    }
                }
                if more { Button("Older games") { Task { await older() } }.buttonStyle(GhostButtonStyle()) }
            } else { ProgressView().padding(30) }
        }
        .task(id: clubs.results) {
            if let page = try? await clubs.server?.games(seat), !Task.isCancelled { games = page.games; more = page.more }
        }
        .alert("Strike this game off?", isPresented: Binding(get: { goner != nil }, set: { if !$0 { goner = nil } })) {
            Button("Strike it off", role: .destructive) { if let goner { Task { await clubs.attempt { try await $0.strike(seat, game: goner.id) } } } }
            Button("Keep it", role: .cancel) {}
        } message: { Text("Its points and records go too, for everyone.") }
    }

    private func older() async {
        guard let last = games?.last else { return }
        await clubs.attempt {
            let page = try await $0.games(seat, before: last)
            if games?.last == last { games?.append(contentsOf: page.games); more = page.more }
        }
    }
}

private struct GameCard: View {
    let game: ClubGame
    @Environment(\.theme) private var theme

    var body: some View {
        let race = GameKind(rawValue: game.kind)?.isRace == true
        VStack(alignment: .leading, spacing: 6) {
            Text(game.title).titleFont(20, theme).foregroundStyle(theme.accent).lineLimit(1).minimumScaleFactor(0.6)
            Text(game.date.formatted(date: .abbreviated, time: .shortened)).font(.caption.weight(.semibold)).opacity(0.8)
            ForEach(game.seats) { s in
                HStack(spacing: 8) {
                    Text(s.place == 1 ? "🏆" : String(s.place)).font(.headline).frame(width: 28)
                    Text("\(s.avatar) \(s.name)").font(.headline.weight(s.place == 1 ? .black : .medium)).lineLimit(1)
                    Spacer()
                    Text(race ? "\(s.darts) darts" : "\(s.score)").font(.subheadline.weight(.bold)).monospacedDigit()
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - People

private struct PeopleTab: View {
    let clubs: ClubHouse
    let seat: ClubSeat
    let club: ClubOverview
    let startAnother: () -> Void
    @State private var form: PlayerForm?
    @State private var goner: ClubMember?
    @State private var device: ClubLink?
    @State private var renaming = false
    @State private var newName = ""
    @State private var question: Question?
    @Environment(\.theme) private var theme

    private enum Question: String {
        case leave = "Leave the club?", close = "Close the club for good?", invite = "Make a new invite link?"

        var yes: String {
            switch self {
            case .leave: return "Leave"
            case .close: return "Close it"
            case .invite: return "Make a new one"
            }
        }

        var warning: String {
            switch self {
            case .leave: return "Your games stay in the history under your name."
            case .close: return "This deletes every game, record and plan, for everyone. There's no undo."
            case .invite: return "The old link stops working. Members stay in."
            }
        }
    }

    private var admin: Bool { club.mine?.admin == true }

    /// Does something, then shows what became of it.
    private func act(_ work: @escaping (ClubServer) async throws -> Void) {
        Task { if await clubs.attempt(work) { await clubs.refresh(seat) } }
    }

    var body: some View {
        VStack(spacing: 14) {
            invite
            Heading("\(club.members.count) member\(club.members.count == 1 ? "" : "s")")
            ForEach(club.members) { row($0) }
            Button("Add someone without a phone") { form = PlayerForm(player: nil) }.buttonStyle(GhostButtonStyle(height: 50))
            Heading("Housekeeping")
            otherDevice
            if admin {
                Button("Rename the club") { newName = club.name; renaming = true }.buttonStyle(GhostButtonStyle())
                Button("New invite link") { question = .invite }.buttonStyle(GhostButtonStyle())
            }
            Button("Start another club", action: startAnother).buttonStyle(GhostButtonStyle())
            Button("Leave the club") { question = .leave }.buttonStyle(GhostButtonStyle())
            if admin { Button("Close the club") { question = .close }.buttonStyle(BigButtonStyle(tone: .danger, height: 50)) }
        }
        .frame(maxWidth: 680)
        .sheet(item: $form) { f in
            EditPlayerView(player: f.player, done: { name, avatar in save(f.player, name, avatar) }, delete: nil)
        }
        .alert("Remove \(goner?.name ?? "them")?", isPresented: Binding(get: { goner != nil }, set: { if !$0 { goner = nil } })) {
            Button("Remove", role: .destructive) { if let goner { act { try await $0.remove(seat, goner.id) } } }
            Button("Keep them", role: .cancel) {}
        } message: { Text("Their games stay in the history.") }
        .alert("Rename the club", isPresented: $renaming) {
            TextField("Club name", text: $newName)
            Button("Save") { act { try await $0.rename(seat, to: trim(newName)) } }
            Button("Cancel", role: .cancel) {}
        }
        .alert(question?.rawValue ?? "", isPresented: Binding(get: { question != nil }, set: { if !$0 { question = nil } })) {
            Button(question?.yes ?? "Yes", role: .destructive) { answer(question) }
            Button("No", role: .cancel) {}
        } message: { Text(question?.warning ?? "") }
    }

    @ViewBuilder private var invite: some View {
        if let server = clubs.server {
            ShareLink(item: ClubLink(club: seat.id, code: club.code).url(server: server.url), subject: Text("Join \(club.name)"),
                      message: Text("Join \(club.name) on Flight Risk. Bring darts.")) {
                Label("Invite people", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(BigButtonStyle(tone: .go, height: 66))
            .accessibilityIdentifier("invite")
        }
    }

    @ViewBuilder private var otherDevice: some View {
        if let device, let server = clubs.server {
            ShareLink(item: device.url(server: server.url)) { Text("Send the link to your other device") }.buttonStyle(BigButtonStyle(height: 54))
            Tumbleweed("It works once, for 15 minutes. Whoever opens it becomes you.")
        } else {
            Button("Use this club on another device") {
                Task { await clubs.attempt { device = try await $0.deviceLink(seat) } }
            }
            .buttonStyle(GhostButtonStyle())
        }
    }

    private func save(_ old: Player?, _ name: String, _ avatar: String) {
        if let old {
            act { try await $0.update(seat, Player(id: old.id, name: name, avatar: avatar)) }
        } else {
            act { _ = try await $0.add(seat, name: name, avatar: avatar) }
        }
    }

    private func answer(_ q: Question?) {
        switch q {
        case .leave: depart { try await $0.remove(seat, seat.member) }
        case .close: depart { try await $0.close(seat) }
        case .invite: act { try await $0.renewInvite(seat) }
        case nil: break
        }
    }

    private func depart(_ work: @escaping (ClubServer) async throws -> Void) {
        Task { if await clubs.attempt(work) { clubs.moveOut(seat) } }
    }

    private func row(_ m: ClubMember) -> some View {
        let me = m.id == seat.member
        return HStack(spacing: 12) {
            Text(m.avatar).font(.system(size: 30))
            VStack(alignment: .leading, spacing: 0) {
                Text(m.name + (me ? " (you)" : "")).font(.title3.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6)
                if m.admin || !m.joined { Text(m.admin ? "Admin" : "Hasn't joined with a phone").font(.caption.weight(.semibold)).opacity(0.8) }
            }
            Spacer()
            if me || admin || !m.joined {
                Menu {
                    Button("Edit name and face") { form = PlayerForm(player: m.player) }
                    if admin && m.joined && !me { Button(m.admin ? "Stop being an admin" : "Make an admin") { act { try await $0.setAdmin(seat, m.id, !m.admin) } } }
                    if admin && !me { Button("Remove from the club", role: .destructive) { goner = m } }
                } label: { Image(systemName: "ellipsis").frame(width: 44, height: 44).contentShape(Rectangle()) }
                    .accessibilityLabel("Options for \(m.name)")
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 62)
        .panel(lit: me)
    }
}
