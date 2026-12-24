import Foundation

public enum GameKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case x01, cricket, clock, killer, shanghai, halveIt, countUp
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .x01: return "X01"
        case .cricket: return "Cricket"
        case .clock: return "Around the Clock"
        case .killer: return "Killer"
        case .shanghai: return "Shanghai"
        case .halveIt: return "Halve-It"
        case .countUp: return "Count-Up"
        }
    }

    public var emoji: String {
        switch self {
        case .x01: return "🎯"
        case .cricket: return "🦗"
        case .clock: return "⏰"
        case .killer: return "🔪"
        case .shanghai: return "🐉"
        case .halveIt: return "✂️"
        case .countUp: return "📈"
        }
    }

    public var tagline: String {
        switch self {
        case .x01: return "Subtract your way to glory. Maths is mandatory."
        case .cricket: return "No bats. No tea break. Still confusing."
        case .clock: return "1 to 20, in order. Counting has never been so hard."
        case .killer: return "Friendships end here."
        case .shanghai: return "Single, double, treble. Instant bragging rights."
        case .halveIt: return "Miss the target and watch your savings halve."
        case .countUp: return "Big number good. That's the whole game."
        }
    }

    public var rules: String {
        switch self {
        case .x01:
            return "Start at 301, 501 or 701 and count down to exactly zero. Going below zero is a bust and the turn doesn't count. With double out, the last dart must be a double (or the bull), and being left on 1 is also a bust."
        case .cricket:
            return "Hit 15 to 20 and the bull three times each to close them (doubles count twice, trebles three times). Extra hits on your closed number score points while an opponent still has it open. Close everything with the most points to win. Cut-throat: the points go to your opponents and the lowest score wins."
        case .clock:
            return "Hit 1, 2, 3 and so on up to 20, then the bull. First one there wins. Turbo: a double jumps two numbers, a treble three."
        case .killer:
            return "Everyone gets a secret-free number. Hit the double of yours to become a KILLER. Killers hit other players' numbers to take lives. Hit your own as a killer and you lose one. Last player standing wins. Casual mode: any part of a number counts, and doubles and trebles count 2 and 3."
        case .shanghai:
            return "Round 1 aims at 1, round 2 at 2, and so on. Only hits on the round's number score. Hit its single, double and treble in one turn for a Shanghai and win on the spot. Otherwise the highest score wins."
        case .halveIt:
            return "Everyone starts with 40. Each round has a target: 15, 16, any double, 17, 18, any treble, 19, 20, bull. Hits add their score. Miss the target with all three darts and your score is halved."
        case .countUp:
            return "Every dart counts. Highest total after the last round wins."
        }
    }

    public var minPlayers: Int { self == .killer ? 2 : 1 }
    public static let maxPlayers = 8
}

public struct GameConfig: Codable, Equatable, Sendable {
    public var kind: GameKind
    public var x01Start = 501
    public var doubleIn = false
    public var doubleOut = true
    public var cutThroat = false
    public var turbo = false
    public var casualKiller = true
    public var killerLives = 3
    /// One number per player, filled in when a killer match starts.
    public var killerNumbers: [Int] = []
    public var shanghaiRounds = 7
    public var countUpRounds = 8

    public init(kind: GameKind) { self.kind = kind }
}

public struct Player: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var avatar: String
    public init(id: UUID = UUID(), name: String, avatar: String) {
        self.id = id; self.name = name; self.avatar = avatar
    }
}

public enum Entry: Codable, Equatable, Sendable {
    case dart(Dart)
    /// The player gave up the rest of the turn.
    case pass
}

public enum HalveTarget: Equatable, Sendable {
    case number(Int), anyDouble, anyTreble

    public static let rounds: [HalveTarget] = [
        .number(15), .number(16), .anyDouble, .number(17), .number(18), .anyTreble, .number(19), .number(20), .number(25),
    ]

    public func matches(_ d: Dart) -> Bool {
        switch self {
        case .number(let n): return d.number == n
        case .anyDouble: return d.multiplier == 2
        case .anyTreble: return d.multiplier == 3
        }
    }

    public var label: String {
        switch self {
        case .number(let n): return n == 25 ? "BULL" : String(n)
        case .anyDouble: return "ANY DOUBLE"
        case .anyTreble: return "ANY TREBLE"
        }
    }
}
