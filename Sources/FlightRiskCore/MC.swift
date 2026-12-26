import Foundation

/// A theme's own host, reading a fixed script in a recorded voice.
public struct MC: Sendable {
    /// What he says about each event or moment, by its name.
    private let lines: [String: [(text: String, rude: Bool)]]

    private static let cast: [Narrator: MC] = MCLines.scripts.mapValues(MC.init)

    /// The host for this narrator, if one has been recorded.
    public static func of(_ narrator: Narrator) -> MC? { cast[narrator] }

    private init(script: String) {
        var lines: [String: [(text: String, rude: Bool)]] = [:]
        var about = ""
        for row in script.split(separator: "\n") {
            if row.hasPrefix("# ") {
                about = String(row.dropFirst(2))
            } else if let note = row.firstIndex(of: "]") {
                let text = row[row.index(after: note)...].trimmingCharacters(in: .whitespaces)
                lines[about, default: []].append((text, row.hasPrefix("*")))
            }
        }
        self.lines = lines
    }

    public var topics: [String] { Array(lines.keys) }
    public var everything: [String] { lines.values.flatMap { $0 }.map(\.text) }

    func pool(_ topic: String, gentle: Bool) -> [String] {
        (lines[topic] ?? []).filter { !gentle || !$0.rude }.map(\.text)
    }

    /// What a line's recording is called, without the extension.
    public static func clip(_ line: String, _ narrator: Narrator) -> String { "mc_\(narrator.rawValue)_\(ClipStore.hash(line))" }
}

/// The names and numbers, called before the host has his say.
public enum Announcer {
    /// What to call after an entry, or nil if there's nothing worth saying.
    public static func call(_ events: [GameEvent], names: [String], turn: TurnSummary?) -> String? {
        if let e = events.first {
            let name = names[e.player], victim = e.victim.map { names[$0] }
            switch e.kind {
            case .win: return "Game over. \(name) wins!"
            case .draw: return "Game over. It's a draw."
            case .shanghai: return "\(name) wins!"
            case .maximum: return "\(name)!"     // the host shouts the score
            case .bust: return "\(name), bust."
            case .halved: return "\(name), halved to \(e.value ?? 0)."
            case .becameKiller: return "\(name) is a killer."
            case .eliminated: return "\(victim ?? name) is out."
            case .lifeTaken: return "\(name) hits \(victim ?? "someone")."
            case .selfHit: return "\(name) hits \(name)."
            case .closed: return "\(name) closes \(e.value == 25 ? "the bull" : String(e.value ?? 0))."
            case .leadChange:
                guard let turn else { return "\(name) takes the lead." }
                return turn.player == e.player ? "\(name), \(turn.points), and takes the lead."
                    : "\(names[turn.player]), \(turn.points). \(name) takes the lead."
            case .bigTurn, .missedCheckout, .awfulTurn, .threeMisses, .dud, .treble, .bullseye, .miss, .opened: break
            }
        }
        return turn.map { "\(names[$0.player]), \($0.points)." }
    }
}
