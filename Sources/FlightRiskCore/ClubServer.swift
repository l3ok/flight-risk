import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// A refusal in the server's own words.
public struct ClubRefusal: LocalizedError, Equatable, Sendable {
    public let status: Int
    public let message: String
    public var errorDescription: String? { message }
}

/// The clubs' server. See server/worker.js for the other side.
public struct ClubServer: Sendable {
    public let url: URL
    private let session: URLSession

    public init(url: URL, session: URLSession = .shared) { self.url = url; self.session = session }

    // MARK: Getting in

    private struct Ticket: Decodable { let club: String, member: UUID, token: String, name: String? }
    private struct Profile: Encodable { let name: String, avatar: String }

    public func create(_ name: String, me: Player) async throws -> ClubSeat {
        struct New: Encodable { let name: String, me: Profile }
        let t: Ticket = try await ask("POST", "", body: New(name: name, me: Profile(name: me.name, avatar: me.avatar)))
        return ClubSeat(id: t.club, name: name, member: t.member, token: t.token)
    }

    public func info(_ link: ClubLink) async throws -> InviteInfo {
        try await ask("GET", "/\(link.club)/invite-info/\(link.code)")
    }

    /// As a new member, as someone who was already added (`claim`), or with neither for another device of a member's own.
    public func join(_ link: ClubLink, as me: Player? = nil, claim: UUID? = nil) async throws -> ClubSeat {
        struct Join: Encodable { let code: String, name: String?, avatar: String?, claim: UUID? }
        let t: Ticket = try await ask("POST", "/\(link.club)/join", body: Join(code: link.code, name: me?.name, avatar: me?.avatar, claim: claim))
        return ClubSeat(id: t.club, name: t.name ?? "", member: t.member, token: t.token)
    }

    // MARK: Looking around

    public func overview(_ s: ClubSeat) async throws -> ClubOverview { try await ask("GET", "/\(s.id)/", s) }

    public func table(_ s: ClubSeat, since: Date? = nil) async throws -> [ClubStanding] {
        struct Table: Decodable { let rows: [ClubStanding] }
        let t: Table = try await ask("GET", "/\(s.id)/table" + (since.map { "?since=\($0.clubTime)" } ?? ""), s)
        return t.rows
    }

    public func records(_ s: ClubSeat) async throws -> [RecordTable] {
        let r: ClubRecords = try await ask("GET", "/\(s.id)/records", s)
        return r.tables
    }

    public func games(_ s: ClubSeat, before: ClubGame? = nil) async throws -> ClubGames {
        try await ask("GET", "/\(s.id)/games" + (before.map { "?before=\($0.at)&id=\($0.id.uuidString)" } ?? ""), s)
    }

    public func game(_ s: ClubSeat, _ id: UUID) async throws -> Match {
        struct One: Decodable { let match: Match }
        let o: One = try await ask("GET", "/\(s.id)/games/\(id.uuidString)", s)
        return o.match
    }

    // MARK: Changing things

    private struct Nothing: Codable {}
    private func tell(_ method: String, _ path: String, _ s: ClubSeat, body: (any Encodable)? = nil) async throws {
        let _: Nothing = try await ask(method, "/\(s.id)/" + path, s, body: body)
    }

    public func strike(_ s: ClubSeat, game: UUID) async throws { try await tell("DELETE", "games/\(game.uuidString)", s) }
    public func rename(_ s: ClubSeat, to name: String) async throws { try await tell("PATCH", "", s, body: ["name": name]) }
    public func renewInvite(_ s: ClubSeat) async throws { try await tell("POST", "invite", s) }
    public func close(_ s: ClubSeat) async throws { try await tell("DELETE", "", s) }
    /// Also how to leave: remove yourself.
    public func remove(_ s: ClubSeat, _ member: UUID) async throws { try await tell("DELETE", "members/\(member.uuidString)", s) }
    public func setAdmin(_ s: ClubSeat, _ member: UUID, _ on: Bool) async throws { try await tell("PATCH", "members/\(member.uuidString)", s, body: ["admin": on]) }
    public func update(_ s: ClubSeat, _ p: Player) async throws { try await tell("PATCH", "members/\(p.id.uuidString)", s, body: ["name": p.name, "avatar": p.avatar]) }

    /// Adds someone who has no phone with them. They can claim their place later.
    public func add(_ s: ClubSeat, name: String, avatar: String) async throws -> UUID {
        struct Made: Decodable { let id: UUID }
        let m: Made = try await ask("POST", "/\(s.id)/members", s, body: ["name": name, "avatar": avatar])
        return m.id
    }

    /// A link that adds one more device for this member. It works once, for 15 minutes.
    public func deviceLink(_ s: ClubSeat) async throws -> ClubLink {
        struct Made: Decodable { let code: String }
        let m: Made = try await ask("POST", "/\(s.id)/devices", s)
        return ClubLink(club: s.id, code: m.code)
    }

    private struct Plan: Encodable { let title: String, place: String, note: String, at: Int }

    /// A new event, or a change to one.
    public func plan(_ s: ClubSeat, event: String? = nil, title: String, place: String, note: String, date: Date) async throws {
        try await tell(event == nil ? "POST" : "PATCH", "events" + (event.map { "/" + $0 } ?? ""), s,
                       body: Plan(title: title, place: place, note: note, at: date.clubTime))
    }
    public func cancel(_ s: ClubSeat, event: String) async throws { try await tell("DELETE", "events/\(event)", s) }
    public func answer(_ s: ClubSeat, event: String, _ a: Answer) async throws { try await tell("PUT", "events/\(event)/rsvp", s, body: ["answer": a.rawValue]) }

    public func send(_ p: ClubParcel, _ s: ClubSeat) async throws {
        if let report = p.report {
            let _: Nothing = try await ask("PUT", "/\(s.id)/games/\(p.game.uuidString)", s, raw: report)
        } else {
            try await tell("DELETE", "games/\(p.game.uuidString)?rev=\(p.rev)", s)
        }
    }

    // MARK: Asking

    /// For the live feed.
    public func watchRequest(_ s: ClubSeat) -> URLRequest {
        var parts = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        parts.scheme = url.scheme == "http" ? "ws" : "wss"
        var r = request("GET", "/\(s.id)/watch", s, base: parts.url!)
        r.timeoutInterval = 60      // of silence; the app says "ping" more often than that
        return r
    }

    private func request(_ method: String, _ path: String, _ s: ClubSeat?, base: URL? = nil) -> URLRequest {
        let root = (base ?? url).absoluteString
        var r = URLRequest(url: URL(string: (root.hasSuffix("/") ? String(root.dropLast()) : root) + "/v1/clubs" + path)!)
        r.httpMethod = method
        r.timeoutInterval = 15
        r.cachePolicy = .reloadIgnoringLocalCacheData
        if let s { r.setValue("Bearer \(s.token)", forHTTPHeaderField: "Authorization") }
        return r
    }

    private struct Why: Decodable { let error: String }

    private func ask<T: Decodable>(_ method: String, _ path: String, _ s: ClubSeat? = nil, body: (any Encodable)? = nil, raw: Data? = nil) async throws -> T {
        var r = request(method, path, s)
        if let data = try raw ?? body.map({ try JSONEncoder().encode($0) }) {
            r.httpBody = data
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await session.data(for: r)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            throw ClubRefusal(status: status, message: (try? JSONDecoder().decode(Why.self, from: data))?.error ?? "The club's server isn't well (\(status))")
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

/// The latest about one game, waiting to be sent.
public struct ClubParcel: Codable, Equatable, Sendable {
    public let club: String
    public let game: UUID
    public let rev: Int
    /// Nil calls the game off.
    public let report: Data?
}

/// Games that still have to reach their club. It's saved, so scoring works without a signal and catches up later.
public struct ClubOutbox: Codable, Equatable, Sendable {
    public private(set) var parcels: [ClubParcel] = []
    private var lastRev = 0

    public init() {}

    /// Only the newest state of a game matters, so it replaces what was waiting.
    public mutating func post(_ m: Match, calledOff off: Bool = false, now: Date = Date()) {
        guard let club = m.club else { return }
        lastRev = max(lastRev + 1, now.clubTime)     // up, even if the clock is put back
        let report = off ? nil : try? JSONEncoder().encode(ClubReport(m, rev: lastRev))
        guard off || report != nil else { return }
        let parcel = ClubParcel(club: club, game: m.id, rev: lastRev, report: report)
        if let i = parcels.firstIndex(where: { $0.game == m.id }) { parcels[i] = parcel } else { parcels.append(parcel) }
    }

    /// Unless something newer took its place while it was on its way.
    public mutating func sent(_ p: ClubParcel) { parcels.removeAll { $0 == p } }

    public mutating func forget(club: String) { parcels.removeAll { $0.club == club } }

    /// Whether trying again could help. A refusal won't change, but no signal or a busy server will.
    public static func worthRetrying(_ e: Error) -> Bool {
        guard let r = e as? ClubRefusal else { return !(e is DecodingError) }
        return r.status == 429 || r.status >= 500
    }
}
