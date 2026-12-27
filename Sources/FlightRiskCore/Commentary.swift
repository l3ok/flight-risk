/// Small seedable generator so tests can replay the banter.
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(seed: UInt64) { state = seed }
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Who is doing the heckling. Each theme brings its own.
public enum Narrator: String, CaseIterable, Sendable {
    case gerald, robot, pirate, ghost, spy, brit, braai, bimmer
}

/// Things worth saying that aren't caused by a dart.
public enum Moment: String, CaseIterable, Sendable {
    case greeting, start, undo, idle
}

public struct Commentator: Sendable {
    private var rng: SeededGenerator
    private var decks: [String: [String]] = [:]
    private var last = ""

    public init(seed: UInt64) { rng = SeededGenerator(seed: seed) }

    /// One remark about the most interesting thing that just happened, or nil to stay quiet.
    public mutating func remark(_ events: [GameEvent], narrator: Narrator, gentle: Bool = false) -> String? {
        guard let kind = events.first?.kind else { return nil }
        // Nobody wants a comment on every single stray or treble.
        if (kind == .miss || kind == .treble) && Bool.random(using: &rng) { return nil }
        return draw("\(kind) \(narrator) \(gentle)") { Self.pool(kind, narrator, gentle: gentle) }
    }

    public mutating func line(_ moment: Moment, name: String = "", narrator: Narrator, gentle: Bool = false) -> String {
        draw("\(moment) \(narrator) \(gentle)") { Self.pool(moment, narrator, gentle: gentle) }
            .replacing("{player}", with: name)
    }

    /// Deals from a shuffled deck, so nothing repeats until the whole pool has been used.
    private mutating func draw(_ key: String, _ pool: () -> [String]) -> String {
        var deck = decks[key] ?? []
        if deck.isEmpty {
            deck = pool().shuffled(using: &rng)
            // A reshuffle mustn't put the line just said straight back on top.
            if deck.count > 1 && deck.last == last { deck.swapAt(0, deck.count - 1) }
        }
        last = deck.removeLast()
        decks[key] = deck
        return last
    }

    public static func pool(_ kind: EventKind, _ narrator: Narrator, gentle: Bool) -> [String] {
        MC.of(narrator).pool(kind.rawValue, gentle: gentle)
    }

    public static func pool(_ moment: Moment, _ narrator: Narrator, gentle: Bool) -> [String] {
        guard moment == .idle else { return MC.of(narrator).pool(moment.rawValue, gentle: gentle) }
        return (gentle ? Lines.gentleIdle : Lines.idle[narrator]!).split(separator: "\n").map(String.init)
    }
}
