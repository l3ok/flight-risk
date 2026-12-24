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

/// Gerald, the dartboard with opinions.
public struct Commentator: Sendable {
    private var rng: SeededGenerator
    private var decks: [EventKind: [String]] = [:]

    public init(seed: UInt64) { rng = SeededGenerator(seed: seed) }

    /// One remark about the most interesting thing that just happened, or nil to stay quiet.
    public mutating func remark(_ events: [GameEvent], names: [String]) -> String? {
        guard let e = events.first else { return nil }
        // Gerald doesn't comment on every single stray or treble.
        if (e.kind == .miss || e.kind == .treble) && Bool.random(using: &rng) { return nil }
        var deck = decks[e.kind] ?? []
        if deck.isEmpty { deck = Self.lines[e.kind]!.shuffled(using: &rng) }
        let line = deck.removeLast()
        decks[e.kind] = deck
        return Self.fill(line, e, names)
    }

    static func fill(_ line: String, _ e: GameEvent, _ names: [String]) -> String {
        var s = line.replacing("{player}", with: names[e.player])
        if let v = e.victim { s = s.replacing("{victim}", with: names[v]) }
        if let v = e.value { s = s.replacing("{value}", with: v == 25 && e.kind == .closed ? "bull" : String(v)) }
        return s
    }

    public static let greetings = [
        "I'm Gerald. I'm the board. Please be gentle.",
        "Welcome back. The wall still hasn't forgiven you.",
        "Sharp end forwards. You'd be surprised.",
        "I've been stabbed 40,000 times. What's a few more?",
        "Hydrate. Stretch. Lower your expectations.",
    ]

    public static let lines: [EventKind: [String]] = [
        .win: [
            "{player} wins! Somebody alert the local newspaper.",
            "{player} takes it. Humility has left the building.",
            "Victory for {player}! Everyone else, form an orderly sulk.",
            "{player} wins. I'd clap, but I'm a dartboard.",
            "Champion: {player}. Prize: the right to be unbearable.",
        ],
        .draw: [
            "A draw! Nobody's happy. Perfect.",
            "Dead heat. Settle it with thumb wrestling.",
            "It's a tie. All that effort, for this.",
        ],
        .shanghai: [
            "SHANGHAI! {player} did the whole set menu!",
            "Single, double, treble. {player}, you absolute wizard.",
            "SHANGHAI! Game over. Go home. {player} lives here now.",
        ],
        .eliminated: [
            "{victim} has been deleted. Moment of silence. Done.",
            "{player} sends {victim} to the shadow realm.",
            "{victim} is out! Someone fetch them a biscuit.",
            "Farewell {victim}. You were mostly in the way.",
        ],
        .selfHit: [
            "{player} has attacked {player}. Bold strategy.",
            "Friendly fire! Very friendly. Very fire.",
            "{player}, the enemy is the OTHER people.",
            "Own goal! The call is coming from inside the house.",
        ],
        .bust: [
            "BUST! Maths has claimed another victim.",
            "{player} went bust. Like a 2008 bank.",
            "Too much, {player}. Far too much. Dial it back.",
            "Bust! Those points never happened. We don't speak of them.",
            "So close, {player}. And yet, so very over.",
        ],
        .maximum: [
            "ONE HUNDRED AND EIGHTYYYY! Is {player} allowed to do that?",
            "180! Check {player}'s darts for magnets.",
            "A maximum! {player}, who have you been practising with?",
        ],
        .halved: [
            "Snip snip! {player} is down to {value}.",
            "{player}'s score has been cut in half. Like a sad sandwich.",
            "Halved! {player} now owns {value} points and some regret.",
            "The taxman visits {player}. {value} left.",
        ],
        .becameKiller: [
            "{player} is now a KILLER. Hide your numbers.",
            "{player} has chosen violence.",
            "Licence to kill granted to {player}. No refunds.",
        ],
        .lifeTaken: [
            "{player} pinches {value} from {victim}. Rude.",
            "{victim}, {player} has a message. It is pointy.",
            "Ouch! {victim} is looking a bit less alive.",
            "{player} and {victim} are no longer on speaking terms.",
        ],
        .closed: [
            "{player} slams the door on {value}.",
            "{value} is closed. {player} has the only key.",
            "Shut! {player} has had quite enough of {value}.",
        ],
        .bigTurn: [
            "{value}! {player} woke up and chose competence.",
            "A tidy {value}. Suspiciously tidy.",
            "{value} from {player}. Show-off.",
            "{player} bags {value}. The board felt that one.",
        ],
        .bullseye: [
            "BULLSEYE! Right in my belly button!",
            "Bull! {player} can never do that again, so enjoy it.",
            "Dead centre. I'm ticklish there.",
            "Bullseye! Act like you meant it, {player}.",
        ],
        .awfulTurn: [
            "{value}. The pub average weeps.",
            "{value} points. {player} is pacing themselves. Very slowly.",
            "A majestic {value}. Frame it.",
            "{player} scores {value}. The darts were trying their best.",
        ],
        .threeMisses: [
            "Three misses! {player} is playing 'Around the Board'.",
            "The wall is on {player}'s hit list now.",
            "Nothing. Nada. A clean sheet of shame for {player}.",
            "{player}, I'm the round thing. Over here.",
        ],
        .leadChange: [
            "{player} overtakes {victim}! Drama!",
            "New leader: {player}. {victim} is taking it well. (No.)",
            "{victim} blinked and {player} nicked first place.",
        ],
        .treble: [
            "Treble {value}! Fancy.",
            "Three times the {value}, three times the smugness.",
            "Treble! {player} has been reading the manual.",
            "Skinny bit! Lovely.",
        ],
        .miss: [
            "The wall says hello.",
            "A bold exploration of the plaster.",
            "That one's going to need a search party.",
            "Missed me! Missed me!",
            "{player}, the board is the colourful one.",
        ],
        .opened: [
            "{player} is finally in! Took your time.",
            "Door's open, {player}. Wipe your feet.",
            "Double hit! {player} may now participate.",
        ],
    ]
}
