import Foundation

public struct MatchResult: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let date: Date
    public let kind: GameKind
    public let players: [Player]
    public let winners: [UUID]
    /// Three-dart average per player, same order as `players`; only meaningful for X01 and Count-Up.
    public let averages: [Double]
}

public struct PlayerStats: Equatable, Sendable {
    public var played = 0
    public var won = 0
    public var bestAverage = 0.0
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
                              averages: m.state.players.map(\.average)), at: 0)
        if history.count > 200 { history.removeLast(history.count - 200) }
    }

    public func stats(for player: UUID) -> PlayerStats {
        var s = PlayerStats()
        for r in history {
            guard let i = r.players.firstIndex(where: { $0.id == player }) else { continue }
            s.played += 1
            if r.winners == [player] { s.won += 1 }
            if r.kind == .x01 || r.kind == .countUp { s.bestAverage = max(s.bestAverage, r.averages[i]) }
        }
        return s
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
