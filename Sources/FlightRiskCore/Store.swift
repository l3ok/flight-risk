import Foundation

public struct MatchResult: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let date: Date
    public let kind: GameKind
    public internal(set) var players: [Player]
    public let winners: [UUID]
    /// Three-dart average per player, same order as `players`; only meaningful for X01 and Count-Up.
    public let averages: [Double]
    // Missing from games played before there were records.
    public var config: GameConfig?
    /// Final scores and darts used, same order as `players`.
    public var scores: [Int]?
    public var darts: [Int]?
}

/// One line in the hall of fame.
public struct Record: Equatable, Identifiable, Sendable {
    public var id: String { "\(match.uuidString) \(player.id.uuidString)" }
    public let match: UUID
    public let player: Player
    /// Darts taken to win, or points scored, depending on the game.
    public let value: Int
    public let date: Date
}

/// The best performances at one version of a game, such as 301 with a double in.
public struct RecordTable: Equatable, Identifiable, Sendable {
    public var id: String { "\(kind.rawValue) \(variant)" }
    public let kind: GameKind
    public let variant: String
    public let records: [Record]
}

extension GameKind {
    /// Races are about winning in the fewest darts, the rest about the highest score.
    public var isRace: Bool { [.x01, .cricket, .clock, .killer].contains(self) }
}

extension GameConfig {
    /// The settings that make records comparable, in words.
    public var variant: String {
        switch kind {
        case .x01: return "\(x01Start), " + (doubleIn ? "double in, " : "") + (doubleOut ? "double out" : "straight out")
        case .cricket: return cutThroat ? "Cut-throat" : "Standard"
        case .clock: return turbo ? "Turbo" : "Standard"
        case .killer: return "\(killerLives) \(killerLives == 1 ? "life" : "lives"), " + (casualKiller ? "casual" : "doubles only")
        case .shanghai: return "\(shanghaiRounds) round\(shanghaiRounds == 1 ? "" : "s")"
        case .countUp: return "\(countUpRounds) round\(countUpRounds == 1 ? "" : "s")"
        case .halveIt: return "Standard"
        }
    }
}

/// Everything that survives a restart.
public struct SaveData: Codable, Equatable, Sendable {
    public var roster: [Player] = []
    public var match: Match?
    public var history: [MatchResult] = []

    public init() {}

    /// Keeps history in step with the current match, so undoing a winning dart also removes its result.
    public mutating func sync(_ m: Match) {
        match = m
        history.removeAll { $0.id == m.id }
        guard m.state.isOver else { return }
        history.insert(MatchResult(id: m.id, date: m.date, kind: m.config.kind, players: m.players,
                              winners: m.state.winners.map { m.players[$0].id },
                              averages: m.state.players.map(\.average), config: m.config,
                              scores: m.state.players.map(\.score),
                              darts: m.players.indices.map(m.state.dartsUsed)), at: 0)
        if history.count > 200 {
            // Old games go, unless they hold a record.
            let famous = Set(hallOfFame().flatMap(\.records).map(\.match))
            history = history.enumerated().filter { $0.offset < 200 || famous.contains($0.element.id) }.map(\.element)
        }
    }

    /// The top performances for every version of every game that has been finished, in menu order.
    public func hallOfFame(top: Int = 3) -> [RecordTable] {
        var tables: [String: (config: GameConfig, records: [Record])] = [:]
        for r in history {
            guard let config = r.config, let scores = r.scores, let darts = r.darts,
                  scores.count == r.players.count, darts.count == r.players.count else { continue }
            for (i, p) in r.players.enumerated() {
                let value = config.kind.isRace ? darts[i] : scores[i]
                guard value > 0, !config.kind.isRace || r.winners == [p.id] else { continue }
                tables["\(config.kind.rawValue) \(config.variant)", default: (config, [])].records
                    .append(Record(match: r.id, player: p, value: value, date: r.date))
            }
        }
        let order = GameKind.allCases
        return tables.values.map { config, records in
            let best = records.sorted {
                // Whoever got there first keeps the place.
                if $0.value != $1.value { return config.kind.isRace ? $0.value < $1.value : $0.value > $1.value }
                return $0.date != $1.date ? $0.date < $1.date : $0.id < $1.id
            }
            return RecordTable(kind: config.kind, variant: config.variant, records: Array(best.prefix(top)))
        }.sorted {
            $0.kind != $1.kind ? order.firstIndex(of: $0.kind)! < order.firstIndex(of: $1.kind)! : $0.variant < $1.variant
        }
    }

    /// A new name or face shows up everywhere, including a game in progress and the records.
    public mutating func update(_ p: Player) {
        func swap(_ list: inout [Player]) { for i in list.indices where list[i].id == p.id { list[i] = p } }
        swap(&roster)
        if match != nil { swap(&match!.players) }
        for i in history.indices { swap(&history[i].players) }
    }

    public static func load(from url: URL) -> SaveData {
        guard let data = try? Data(contentsOf: url) else { return SaveData() }
        if let save = try? JSONDecoder().decode(SaveData.self, from: data) { return save }
        // Keep the unreadable file for rescue instead of overwriting it on the next save.
        let aside = url.appendingPathExtension("bad")
        try? FileManager.default.removeItem(at: aside)
        try? FileManager.default.moveItem(at: url, to: aside)
        return SaveData()
    }

    public func write(to url: URL) throws {
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
}
