import Foundation

public struct PlayerState: Equatable, Sendable {
    /// Remaining score in X01, points otherwise.
    public var score = 0
    /// Cricket marks by number (0...3).
    public var marks: [Int: Int] = [:]
    /// Around the Clock: 0...19 are the numbers 1...20, 20 is the bull, 21 is finished.
    public var progress = 0
    public var lives = 0
    public var isKiller = false
    /// X01 double in: has the opening double been hit?
    public var opened = true
    public var turns = 0
    public var dartsThrown = 0
    /// Points that counted, for the per-turn average.
    public var pointsScored = 0
    public var isOut = false

    public var average: Double { dartsThrown == 0 ? 0 : Double(pointsScored) * 3 / Double(dartsThrown) }
}

public enum EventKind: String, CaseIterable, Sendable {
    // Highest priority first: the commentator talks about the first one it finds.
    case shanghai, win, draw, eliminated, selfHit, bust, maximum, halved, becameKiller, lifeTaken, closed, bigTurn,
         bullseye, missedCheckout, awfulTurn, threeMisses, dud, leadChange, treble, miss, opened
}

public struct GameEvent: Equatable, Sendable {
    public let kind: EventKind
    public let player: Int
    public var victim: Int? = nil
    public var value: Int? = nil
    public init(_ kind: EventKind, _ player: Int, victim: Int? = nil, value: Int? = nil) {
        self.kind = kind; self.player = player; self.victim = victim; self.value = value
    }
}

public struct TurnSummary: Equatable, Sendable {
    public let player: Int
    public let darts: [Dart]
    public let points: Int
    public let bust: Bool
}

/// The whole position of a game. It is only ever built by replaying entries, so undo is just dropping the last one.
public struct GameState: Equatable, Sendable {
    public let config: GameConfig
    public private(set) var players: [PlayerState]
    public private(set) var current = 0
    public private(set) var turnDarts: [Dart] = []
    public private(set) var lastTurn: TurnSummary?
    /// Empty while the game is running; more than one entry is a draw.
    public private(set) var winners: [Int] = []

    private var turnStart: PlayerState
    private var turnPoints = 0
    /// Did this turn change anything? Games without running points use it to spot a wasted turn.
    private var achieved = false
    /// The score they threw at with a one-dart finish on, if any this turn.
    private var chance: Int?
    private var leader: Int?

    public var isOver: Bool { !winners.isEmpty }
    public var dartsLeft: Int { 3 - turnDarts.count }
    /// 1-based round of the player about to throw.
    public var round: Int { players[current].turns + 1 }

    public var roundLimit: Int? {
        switch config.kind {
        case .shanghai: return config.shanghaiRounds
        case .halveIt: return HalveTarget.rounds.count
        case .countUp: return config.countUpRounds
        default: return nil
        }
    }

    public var halveTarget: HalveTarget { HalveTarget.rounds[min(round, HalveTarget.rounds.count) - 1] }
    public var shanghaiTarget: Int { min(round, config.shanghaiRounds) }

    public init(config: GameConfig, playerCount: Int) {
        precondition(playerCount >= 1)
        self.config = config
        var p = PlayerState()
        switch config.kind {
        case .x01: p.score = config.x01Start; p.opened = !config.doubleIn
        case .halveIt: p.score = 40
        case .killer: p.lives = config.killerLives
        default: break
        }
        players = Array(repeating: p, count: playerCount)
        turnStart = p
    }

    public func killerNumber(_ player: Int) -> Int {
        player < config.killerNumbers.count ? config.killerNumbers[player] : player + 1
    }

    /// The beds worth hitting right now, for lighting up the board. Empty when anything goes.
    public var aims: Set<Dart> {
        guard !isOver else { return [] }
        func whole(_ n: Int) -> [Dart] { n == 25 ? [.outerBull, .bull] : [.single(n), .double(n), .treble(n)] }
        let doubles = (1...20).map(Dart.double) + [.bull]
        let me = players[current]
        switch config.kind {
        case .x01:
            if !me.opened { return Set(doubles) }
            return Set(checkoutHint?.prefix(1) ?? [])
        case .cricket:
            // Still to close, or closed and scoring because someone else hasn't.
            return Set(Self.cricketNumbers.filter { n in
                me.marks[n, default: 0] < 3 || players.indices.contains { $0 != current && players[$0].marks[n, default: 0] < 3 }
            }.flatMap(whole))
        case .clock:
            return Set(whole(me.progress < 20 ? me.progress + 1 : 25))
        case .shanghai:
            return Set(whole(shanghaiTarget))
        case .halveIt:
            switch halveTarget {
            case .number(let n): return Set(whole(n))
            case .anyDouble: return Set(doubles)
            case .anyTreble: return Set((1...20).map(Dart.treble))
            }
        case .killer:
            let seats = me.isKiller ? players.indices.filter { $0 != current && !players[$0].isOut } : [current]
            return Set(seats.map(killerNumber).flatMap { config.casualKiller ? whole($0) : [.double($0)] })
        case .countUp:
            return []
        }
    }

    /// True when any part of the numbers in `aims` will do, false when only those exact beds will.
    public var aimsAtWholeNumbers: Bool {
        aims.allSatisfy { aims.contains(.single($0.number)) && aims.contains(.double($0.number)) }
    }

    /// Darts a player has used up. Darts given away with "End turn" count too, so skipping misses can't buy a record.
    public func dartsUsed(_ player: Int) -> Int {
        let unfinished = player == current && isMidTurn ? turnDarts.count : 0
        return players[player].turns * 3 + unfinished
    }

    /// The dart that wins a race ends the game in the middle of a turn that `turns` hasn't counted.
    private var isMidTurn: Bool { roundLimit.map { players[current].turns < $0 } ?? true }

    /// Everyone from best to worst, winners first.
    public var ranking: [Int] {
        let rest = players.indices.filter { !winners.contains($0) }
        return winners + rest.sorted { standing($0) != standing($1) ? standing($0) > standing($1) : $0 < $1 }
    }

    /// Fewest darts that finish from the current X01 score, or nil.
    public var checkoutHint: [Dart]? {
        guard config.kind == .x01, !isOver, players[current].opened else { return nil }
        return Checkout.route(players[current].score, darts: dartsLeft, doubleOut: config.doubleOut)
    }

    @discardableResult
    public mutating func apply(_ entry: Entry) -> [GameEvent] {
        guard !isOver else { return [] }
        var events: [GameEvent] = []
        switch entry {
        case .pass:
            endTurn(bust: false, into: &events)
        case .dart(let dart):
            turnDarts.append(dart)
            players[current].dartsThrown += 1
            if dart.isMiss { events.append(GameEvent(.miss, current)) }
            if dart.number == 25 && dart.multiplier == 2 { events.append(GameEvent(.bullseye, current)) }
            if dart.multiplier == 3 { events.append(GameEvent(.treble, current, value: dart.number)) }
            var bust = false
            switch config.kind {
            case .x01: bust = x01(dart, &events)
            case .cricket: cricket(dart, &events)
            case .clock: clock(dart, &events)
            case .killer: killer(dart, &events)
            case .shanghai: shanghai(dart, &events)
            case .halveIt: if halveTarget.matches(dart) { add(dart.score) }
            case .countUp: add(dart.score)
            }
            if isOver {
                lastTurn = TurnSummary(player: current, darts: turnDarts, points: turnPoints, bust: false)
            } else if bust || turnDarts.count == 3 || players[current].isOut {
                endTurn(bust: bust, into: &events)
            }
        }
        return events.sorted { Self.priority($0.kind) < Self.priority($1.kind) }
    }

    private static func priority(_ k: EventKind) -> Int { EventKind.allCases.firstIndex(of: k)! }

    private mutating func add(_ points: Int) {
        players[current].score += points
        players[current].pointsScored += points
        turnPoints += points
    }

    private mutating func win(_ who: [Int], _ events: inout [GameEvent]) {
        winners = who
        // The winner's line can also have a go at whoever came last.
        let last = players.indices.filter { !who.contains($0) }.min { standing($0) < standing($1) }
        events.append(GameEvent(who.count == 1 ? .win : .draw, who[0], victim: who.count == 1 ? last : nil))
    }

    // MARK: - Games

    private mutating func x01(_ d: Dart, _ events: inout [GameEvent]) -> Bool {
        var p = players[current]
        if chance == nil && p.opened && Checkout.route(p.score, darts: 1, doubleOut: config.doubleOut) != nil { chance = p.score }
        if !p.opened {
            guard d.isDouble else { return false }
            p.opened = true
            events.append(GameEvent(.opened, current))
        }
        let left = p.score - d.score
        if left < 0 || (config.doubleOut && (left == 1 || (left == 0 && !d.isDouble))) {
            events.append(GameEvent(.bust, current))
            players[current].score = turnStart.score
            players[current].opened = turnStart.opened
            players[current].pointsScored = turnStart.pointsScored
            turnPoints = 0
            return true
        }
        p.score = left
        p.pointsScored += d.score
        turnPoints += d.score
        players[current] = p
        if left == 0 { win([current], &events) }
        return false
    }

    public static let cricketNumbers = [20, 19, 18, 17, 16, 15, 25]

    private mutating func cricket(_ d: Dart, _ events: inout [GameEvent]) {
        if Self.cricketNumbers.contains(d.number) {
            let before = players[current].marks[d.number, default: 0]
            let total = before + d.multiplier
            players[current].marks[d.number] = min(total, 3)
            if before < 3 { achieved = true }
            if before < 3 && total >= 3 { events.append(GameEvent(.closed, current, value: d.number)) }
            let surplus = total - max(before, 3)
            let open = players.indices.filter { $0 != current && players[$0].marks[d.number, default: 0] < 3 }
            if surplus > 0 && !open.isEmpty {
                let points = surplus * d.number
                achieved = true
                turnPoints += points
                players[current].pointsScored += points
                if config.cutThroat {
                    for i in open { players[i].score += points }
                } else {
                    players[current].score += points
                }
            }
        }
        // The thrower is checked first, but cut-throat points can also put someone else in front.
        let seats = [current] + players.indices.filter { $0 != current }
        for i in seats where Self.cricketNumbers.allSatisfy({ players[i].marks[$0, default: 0] == 3 }) {
            let mine = players[i].score
            if players.allSatisfy({ config.cutThroat ? mine <= $0.score : mine >= $0.score }) {
                win([i], &events)
                return
            }
        }
    }

    private mutating func clock(_ d: Dart, _ events: inout [GameEvent]) {
        let progress = players[current].progress
        let target = progress < 20 ? progress + 1 : 25
        guard d.number == target else { return }
        // Turbo skips numbers but never the bull.
        players[current].progress = progress < 20 ? min(progress + (config.turbo ? d.multiplier : 1), 20) : 21
        players[current].score = players[current].progress
        turnPoints += 1
        achieved = true
        if players[current].progress == 21 { win([current], &events) }
    }

    private mutating func killer(_ d: Dart, _ events: inout [GameEvent]) {
        guard !d.isMiss, let owner = players.indices.first(where: { killerNumber($0) == d.number }),
              !players[owner].isOut else { return }
        let strength = config.casualKiller ? d.multiplier : (d.isDouble ? 1 : 0)
        guard strength > 0 else { return }
        if !players[current].isKiller {
            if owner == current {
                players[current].isKiller = true
                achieved = true
                events.append(GameEvent(.becameKiller, current))
            }
            return
        }
        achieved = true
        players[owner].lives = max(players[owner].lives - strength, 0)
        events.append(GameEvent(owner == current ? .selfHit : .lifeTaken, current, victim: owner, value: strength))
        if players[owner].lives == 0 {
            players[owner].isOut = true
            events.append(GameEvent(.eliminated, current, victim: owner))
            let alive = players.indices.filter { !players[$0].isOut }
            if alive.count == 1 { win(alive, &events) }
        }
    }

    private mutating func shanghai(_ d: Dart, _ events: inout [GameEvent]) {
        let target = shanghaiTarget
        guard d.number == target else { return }
        add(d.score)
        achieved = true
        if Set(turnDarts.filter { $0.number == target }.map(\.multiplier)).count == 3 {
            events.append(GameEvent(.shanghai, current))
            win([current], &events)
        }
    }

    // MARK: - Turns

    private mutating func endTurn(bust: Bool, into events: inout [GameEvent]) {
        let seat = current
        if config.kind == .halveIt && !turnDarts.contains(where: halveTarget.matches) {
            players[seat].score /= 2
            events.append(GameEvent(.halved, seat, value: players[seat].score))
        }
        if config.kind == .x01 || config.kind == .countUp {
            if turnPoints == 180 { events.append(GameEvent(.maximum, seat, value: 180)) }
            else if turnPoints >= 100 { events.append(GameEvent(.bigTurn, seat, value: turnPoints)) }
            else if !bust && turnDarts.count == 3 && turnPoints > 0 && turnPoints <= 26 {
                events.append(GameEvent(.awfulTurn, seat, value: turnPoints))
            }
        }
        if turnDarts.count == 3 && turnDarts.allSatisfy(\.isMiss) {
            events.append(GameEvent(.threeMisses, seat))
        } else if turnDarts.count == 3 && !achieved && [.cricket, .clock, .killer, .shanghai].contains(config.kind) {
            events.append(GameEvent(.dud, seat))
        }
        if !bust, let chance { events.append(GameEvent(.missedCheckout, seat, value: chance)) }

        lastTurn = TurnSummary(player: seat, darts: turnDarts, points: turnPoints, bust: bust)
        players[seat].turns += 1

        if let now = soleLeader() {
            if let before = leader, before != now { events.append(GameEvent(.leadChange, now, victim: before)) }
            leader = now
        }

        if let limit = roundLimit, players.allSatisfy({ $0.turns >= limit }) {
            let best = players.map(\.score).max()!
            win(players.indices.filter { players[$0].score == best }, &events)
            return
        }
        repeat { current = (current + 1) % players.count } while players[current].isOut
        turnDarts = []
        turnPoints = 0
        achieved = false
        chance = nil
        turnStart = players[current]
    }

    /// Bigger is better, whatever the game counts.
    func standing(_ i: Int) -> Int {
        let p = players[i]
        switch config.kind {
        case .x01: return -p.score
        case .cricket: return config.cutThroat ? -p.score : p.score
        case .shanghai, .halveIt, .countUp: return p.score
        case .clock: return p.progress
        case .killer: return p.lives
        }
    }

    private func soleLeader() -> Int? {
        guard players.count > 1 else { return nil }
        let values = players.indices.map(standing)
        let best = values.max()!
        let top = values.indices.filter { values[$0] == best }
        return top.count == 1 ? top[0] : nil
    }
}

/// A game in progress: the setup plus every entry made so far.
public struct Match: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var date: Date
    public let config: GameConfig
    public internal(set) var players: [Player]
    public private(set) var entries: [Entry] = []
    public private(set) var state: GameState
    /// The club it's played for, if any. Its players are then club members.
    public let club: String?

    public init(config: GameConfig, players: [Player], club: String? = nil, id: UUID = UUID(), date: Date = Date()) {
        var config = config
        if config.kind == .killer && config.killerNumbers.count != players.count {
            config.killerNumbers = Array((1...20).shuffled().prefix(players.count))
        }
        self.id = id; self.date = date; self.config = config; self.players = players; self.club = club
        state = GameState(config: config, playerCount: players.count)
    }

    @discardableResult
    public mutating func record(_ entry: Entry) -> [GameEvent] {
        guard !state.isOver else { return [] }
        entries.append(entry)
        return state.apply(entry)
    }

    /// The darts still in the board: this turn's, or the last player's until somebody throws again.
    /// `entry` is the dart's place in `entries`.
    public var dartsInBoard: [(entry: Int, dart: Dart)] {
        let darts = state.turnDarts.isEmpty ? state.lastTurn?.darts ?? [] : state.turnDarts
        let end = entries.last == .pass ? entries.count - 1 : entries.count
        return darts.enumerated().map { (entry: end - darts.count + $0.offset, dart: $0.element) }
    }

    public var canUndo: Bool { !entries.isEmpty }

    public mutating func undo() {
        guard canUndo else { return }
        entries.removeLast()
        state = Self.replay(config, players.count, entries)
    }

    private static func replay(_ config: GameConfig, _ count: Int, _ entries: [Entry]) -> GameState {
        var s = GameState(config: config, playerCount: count)
        for e in entries { s.apply(e) }
        return s
    }

    private enum CodingKeys: String, CodingKey { case id, date, config, players, entries, club }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        date = try c.decode(Date.self, forKey: .date)
        config = try c.decode(GameConfig.self, forKey: .config)
        players = try c.decode([Player].self, forKey: .players)
        entries = try c.decode([Entry].self, forKey: .entries)
        club = try c.decodeIfPresent(String.self, forKey: .club)
        guard !players.isEmpty else {
            throw DecodingError.dataCorruptedError(forKey: .players, in: c, debugDescription: "no players")
        }
        state = Self.replay(config, players.count, entries)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(date, forKey: .date)
        try c.encode(config, forKey: .config)
        try c.encode(players, forKey: .players)
        try c.encode(entries, forKey: .entries)
        try c.encodeIfPresent(club, forKey: .club)
    }
}
