import Foundation

/// This device's place in a club. The token is the only proof of it, so it's kept in the keychain.
public struct ClubSeat: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public var name: String
    public let member: UUID
    public let token: String

    private enum CodingKeys: String, CodingKey { case id = "club", name, member, token }

    public init(id: String, name: String, member: UUID, token: String) {
        self.id = id; self.name = name; self.member = member; self.token = token
    }
}

public struct ClubMember: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let name: String
    public let avatar: String
    public let admin: Bool
    /// False for someone another member added, who hasn't turned up with a phone.
    public let joined: Bool

    public var player: Player { Player(id: id, name: name, avatar: avatar) }
}

public enum Answer: String, Codable, CaseIterable, Identifiable, Sendable {
    case yes, maybe, no
    public var id: String { rawValue }
}

public struct ClubEvent: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let title: String
    public let place: String
    public let note: String
    /// Milliseconds since 1970, as the server counts.
    let at: Int
    public let host: UUID
    let answers: [String: String]

    public var date: Date { Date(clubTime: at) }
    public func answer(of member: UUID) -> Answer? { answers[member.uuidString].flatMap(Answer.init) }
}

/// Everything on a club's front page.
public struct ClubOverview: Codable, Equatable, Sendable {
    public let name: String
    /// What goes into an invite link.
    public let code: String
    public let me: UUID
    public let members: [ClubMember]
    public let events: [ClubEvent]
    public var live: [Match] { games.compactMap(\.value) }
    private var games: [Lenient<Match>]

    private enum CodingKeys: String, CodingKey { case name, code, me, members, events, games = "live" }

    public var mine: ClubMember? { members.first { $0.id == me } }
    public func member(_ id: UUID) -> ClubMember? { members.first { $0.id == id } }

    /// A dart landed somewhere.
    public mutating func update(_ m: Match) {
        let here = games.firstIndex { $0.value?.id == m.id }
        if let here { games.remove(at: here) }
        if !m.state.isOver { games.insert(Lenient(value: m), at: min(here ?? 0, games.count)) }
    }

    public mutating func drop(_ id: UUID) { games.removeAll { $0.value?.id == id } }
}

/// Nil if it can't be read, such as a game from a newer version of the app, rather than spoiling everything around it.
struct Lenient<T: Codable & Equatable & Sendable>: Codable, Equatable, Sendable {
    let value: T?
    init(value: T?) { self.value = value }
    init(from decoder: Decoder) throws { value = try? T(from: decoder) }
    func encode(to encoder: Encoder) throws { try value.encode(to: encoder) }
}

/// What the club's server says as it happens.
public struct ClubNews: Decodable, Sendable {
    public let live: Match?
    /// A game that was called off.
    public let over: UUID?
    /// club, games or events: time to ask again.
    public let changed: String?
}

/// Who an invite link lets in, before joining.
public struct InviteInfo: Decodable, Equatable, Sendable {
    public struct Person: Decodable, Equatable, Identifiable, Sendable {
        public let id: UUID
        public let name: String
        public let avatar: String
    }
    public let name: String
    public let members: Int
    /// Set when the link adds a device for someone who's already a member.
    public let device: Person?
    /// Members someone else added, who may be the one joining.
    public let unclaimed: [Person]
}

public struct ClubStanding: Decodable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let name: String
    public let avatar: String
    public let played: Int
    public let won: Int
    public let points: Int
}

public struct ClubGame: Decodable, Equatable, Identifiable, Sendable {
    public struct Seat: Decodable, Equatable, Identifiable, Sendable {
        public let id: UUID
        public let name: String
        public let avatar: String
        public let place: Int
        public let score: Int
        public let darts: Int
    }
    public let id: UUID
    /// Milliseconds since 1970. Goes back to the server to ask for older games.
    public let at: Int
    public let kind: String
    public let variant: String
    public let seats: [Seat]

    private enum CodingKeys: String, CodingKey { case id, at = "date", kind, variant, seats }
    public var date: Date { Date(clubTime: at) }
    public var title: String { (GameKind(rawValue: kind)?.title ?? kind) + ", " + variant }
}

public struct ClubGames: Decodable, Sendable {
    public let games: [ClubGame]
    public let more: Bool
}

public struct ClubRecords: Decodable, Sendable {
    struct Row: Decodable, Sendable {
        let game: UUID, id: UUID
        let name: String, avatar: String, kind: String, variant: String
        let date: Int, value: Int
    }
    let rows: [Row]

    /// The same tables as this device's own hall of fame.
    public var tables: [RecordTable] {
        var out: [RecordTable] = []
        for r in rows {
            guard let kind = GameKind(rawValue: r.kind) else { continue }
            let record = Record(match: r.game, player: Player(id: r.id, name: r.name, avatar: r.avatar), value: r.value, date: Date(clubTime: r.date))
            if let last = out.last, last.kind == kind, last.variant == r.variant {
                out[out.count - 1] = RecordTable(kind: kind, variant: r.variant, records: last.records + [record])
            } else {
                out.append(RecordTable(kind: kind, variant: r.variant, records: [record]))
            }
        }
        return out
    }
}

extension Date {
    /// From the server's milliseconds since 1970.
    public init(clubTime: Int) { self.init(timeIntervalSince1970: Double(clubTime) / 1000) }
    public var clubTime: Int { Int((timeIntervalSince1970 * 1000).rounded()) }
}

/// A game on its way to the club's server: the whole thing, after every dart.
public struct ClubReport: Encodable, Sendable {
    struct Seat: Encodable, Sendable {
        let id: UUID
        let name: String, avatar: String
        let place: Int, score: Int, darts: Int
    }
    let rev: Int
    let done: Bool
    let kind: String, variant: String
    let race: Bool
    let date: Int
    let seats: [Seat]
    let match: Match

    /// `rev` has to go up with every report about the same game.
    public init(_ m: Match, rev: Int) {
        let places = m.places
        self.rev = rev
        done = m.state.isOver
        kind = m.config.kind.rawValue
        variant = m.config.variant
        race = m.config.kind.isRace
        date = m.date.clubTime
        seats = m.players.indices.map {
            Seat(id: m.players[$0].id, name: m.players[$0].name, avatar: m.players[$0].avatar, place: places[$0],
                 score: m.state.players[$0].score, darts: m.state.dartsUsed($0))
        }
        match = m
    }
}

extension Match {
    /// Everyone's finishing place, in seat order: 1 for the winners, and level players share.
    public var places: [Int] {
        let last = players.indices.map(fall)
        return players.indices.map { i in
            if state.winners.contains(i) { return 1 }
            let better = players.indices.filter {
                state.winners.contains($0) || (state.standing($0), last[$0]) > (state.standing(i), last[i])
            }
            return better.count + 1
        }
    }

    /// Which entry knocked a player out of Killer; whoever lasted longer did better.
    private func fall(_ seat: Int) -> Int {
        guard state.players[seat].isOut else { return .max }
        var s = GameState(config: config, playerCount: players.count)
        for (i, e) in entries.enumerated() {
            s.apply(e)
            if s.players[seat].isOut { return i }
        }
        return .max
    }
}

/// An invite: a club, a code that opens it, and perhaps the event it was sent for.
public struct ClubLink: Equatable, Identifiable, Sendable {
    public let club: String
    public let code: String
    public let event: String?
    public var id: String { "\(club).\(code)" }

    public init(club: String, code: String, event: String? = nil) {
        self.club = club; self.code = code; self.event = event
    }

    /// Reads `flightrisk://join/club.code?event=id`, or the same thing as a web link to `server`. Any other site is refused.
    public init?(_ url: URL, server: URL) {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let path = url.path.split(separator: "/").map(String.init)
        let ticket: String
        if url.scheme == "flightrisk", url.host == "join", path.count == 1 {
            ticket = path[0]
        } else if url.scheme == "https", url.host == server.host, path.count == 2, path[0] == "j" {
            ticket = path[1]
        } else {
            return nil
        }
        let halves = ticket.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard halves.count == 2, halves[0].count == 64, halves[0].allSatisfy({ "0123456789abcdef".contains($0) }), Self.isCode(halves[1]) else { return nil }
        club = halves[0]
        code = halves[1]
        event = parts.queryItems?.first { $0.name == "event" }?.value.flatMap { Self.isCode($0) ? $0 : nil }
    }

    public func url(server: URL) -> URL {
        var parts = URLComponents(url: server.appendingPathComponent("j/\(club).\(code)"), resolvingAgainstBaseURL: false)!
        if let event { parts.queryItems = [URLQueryItem(name: "event", value: event)] }
        return parts.url!
    }

    private static func isCode(_ s: String) -> Bool {
        s.count == 22 && s.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }
}
