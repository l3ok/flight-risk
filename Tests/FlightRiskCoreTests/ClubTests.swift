import XCTest
@testable import FlightRiskCore

final class ClubTests: XCTestCase {
    private let server = URL(string: "https://clubs.example.com")!
    private let club = String(repeating: "0a", count: 32), code = "abcdefghijklmnopqrs-_1"

    private func match(_ kind: GameKind, _ n: Int, _ edit: (inout GameConfig) -> Void = { _ in }) -> Match {
        var c = GameConfig(kind: kind)
        edit(&c)
        return Match(config: c, players: (0..<n).map { Player(name: "P\($0)", avatar: "🐸") }, club: club)
    }

    func testLinksThereAndBack() {
        for event in [nil, code] {
            let link = ClubLink(club: club, code: code, event: event)
            XCTAssertEqual(ClubLink(link.url(server: server), server: server), link)
        }
        XCTAssertEqual(ClubLink(club: club, code: code).url(server: server).absoluteString, "https://clubs.example.com/j/\(club).\(code)")
        XCTAssertEqual(ClubLink(URL(string: "flightrisk://join/\(club).\(code)?event=\(code)")!, server: server)?.event, code)
    }

    func testOtherLinksAreRefused() {
        for bad in ["https://evil.example/j/\(club).\(code)", "http://clubs.example.com/j/\(club).\(code)", "flightrisk://leave/\(club).\(code)",
                    "flightrisk://join/\(club)", "flightrisk://join/\(club).short", "flightrisk://join/zz.\(code)", "https://clubs.example.com/"] {
            XCTAssertNil(ClubLink(URL(string: bad)!, server: server), bad)
        }
        XCTAssertNil(ClubLink(URL(string: "flightrisk://join/\(club).\(code)?event=../x")!, server: server)?.event)
    }

    func testClubSurvivesSavingAndOldGamesHaveNone() throws {
        let m = match(.x01, 2)
        let data = try JSONEncoder().encode(m)
        XCTAssertEqual(try JSONDecoder().decode(Match.self, from: data), m)
        var old = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        old["club"] = nil
        XCTAssertNil(try JSONDecoder().decode(Match.self, from: JSONSerialization.data(withJSONObject: old)).club)
    }

    func testPlaces() {
        var count = match(.countUp, 4) { $0.countUpRounds = 1 }
        for d in [Dart.single(5), .treble(20), .single(5), .single(1)] {
            count.record(.dart(d)); count.record(.dart(.miss)); count.record(.dart(.miss))
        }
        XCTAssertEqual(count.places, [2, 1, 2, 4], "level players share a place")

        var draw = match(.countUp, 3) { $0.countUpRounds = 1 }
        for d in [Dart.bull, .bull, .miss] { draw.record(.dart(d)); draw.record(.dart(.miss)); draw.record(.dart(.miss)) }
        XCTAssertEqual(draw.places, [1, 1, 3])

        var x = match(.x01, 3) { $0.x01Start = 40 }
        for d in [Dart.single(20), .miss, .miss, .single(1), .miss, .miss, .miss, .miss, .miss, .double(10)] { x.record(.dart(d)) }
        XCTAssertEqual(x.places, [1, 2, 3])
    }

    /// Everyone knocked out has no lives left, so only the order tells them apart.
    func testKillerPlacesGoByWhoLastedLonger() {
        var m = match(.killer, 3) { $0.killerNumbers = [1, 2, 3]; $0.killerLives = 1 }
        for d in [Dart.single(1), .single(3), .single(2)] { m.record(.dart(d)) }
        XCTAssertTrue(m.state.isOver)
        XCTAssertEqual(m.places, [1, 2, 3])
    }

    func testReportMatchesTheGame() throws {
        var m = match(.x01, 2) { $0.x01Start = 40 }
        m.record(.dart(.double(20)))
        let r = try JSONSerialization.jsonObject(with: JSONEncoder().encode(ClubReport(m, rev: 7))) as! [String: Any]
        XCTAssertEqual(r["rev"] as? Int, 7)
        XCTAssertEqual(r["done"] as? Bool, true)
        XCTAssertEqual(r["race"] as? Bool, true)
        XCTAssertEqual((r["match"] as? [String: Any])?["id"] as? String, m.id.uuidString)
        XCTAssertEqual((r["seats"] as? [[String: Any]])?.map { $0["place"] as? Int }, [1, 2])
        XCTAssertEqual((r["seats"] as? [[String: Any]])?.map { $0["darts"] as? Int }, [1, 0])
    }

    func testOneUnreadableGameDoesntSpoilTheClub() throws {
        let m = match(.cricket, 2), me = UUID().uuidString
        let game = String(data: try JSONEncoder().encode(m), encoding: .utf8)!
        let json = #"{"name":"The Oche","code":"\#(code)","me":"\#(me)","members":[{"id":"\#(me)","name":"Ann","avatar":"🐸","admin":true,"joined":true}],"events":[{"id":"e","title":"Friday","place":"","note":"","at":1800000000000,"host":"\#(me)","answers":{"\#(me)":"yes"}}],"live":[{"config":{"kind":"golf"}},\#(game)]}"#
        var o = try JSONDecoder().decode(ClubOverview.self, from: Data(json.utf8))
        XCTAssertEqual(o.live, [m])
        XCTAssertEqual(o.events[0].answer(of: o.me), .yes)
        XCTAssertNil(o.events[0].answer(of: UUID()))
        XCTAssertEqual(o.events[0].date, Date(timeIntervalSince1970: 1_800_000_000))
        XCTAssertEqual(o.mine?.name, "Ann")
        var next = m
        next.record(.dart(.treble(20)))
        o.update(next)
        XCTAssertEqual(o.live, [next])
        o.drop(m.id)
        XCTAssertTrue(o.live.isEmpty)
        XCTAssertEqual(try JSONDecoder().decode(ClubOverview.self, from: JSONEncoder().encode(o)), o)
    }
}

final class ClubOutboxTests: XCTestCase {
    private func match(_ club: String? = "c") -> Match {
        Match(config: GameConfig(kind: .x01), players: [Player(name: "Ann", avatar: "🐸")], club: club)
    }

    func testOnlyTheNewestStateWaits() {
        var box = ClubOutbox(), m = match()
        box.post(m)
        let first = box.parcels[0]
        m.record(.dart(.treble(20)))
        box.post(m)
        XCTAssertEqual(box.parcels.count, 1)
        box.sent(first)
        XCTAssertEqual(box.parcels.count, 1, "the older one arriving doesn't settle the newer one")
        box.sent(box.parcels[0])
        XCTAssertTrue(box.parcels.isEmpty)
    }

    func testRevisionsRiseEvenIfTheClockGoesBack() throws {
        var box = ClubOutbox()
        let m = match()
        box.post(m, now: Date(timeIntervalSince1970: 2000))
        let before = box.parcels[0].rev
        box = try JSONDecoder().decode(ClubOutbox.self, from: JSONEncoder().encode(box))
        box.post(m, calledOff: true, now: Date(timeIntervalSince1970: 1000))
        XCTAssertGreaterThan(box.parcels[0].rev, before)
        XCTAssertNil(box.parcels[0].report)
    }

    func testPrivateGamesStayPrivate() {
        var box = ClubOutbox()
        box.post(match(nil))
        XCTAssertTrue(box.parcels.isEmpty)
    }

    func testWhatIsWorthRetrying() {
        XCTAssertTrue(ClubOutbox.worthRetrying(URLError(.notConnectedToInternet)))
        XCTAssertTrue(ClubOutbox.worthRetrying(ClubRefusal(status: 503, message: "")))
        XCTAssertFalse(ClubOutbox.worthRetrying(ClubRefusal(status: 403, message: "")))
    }
}

/// The real client against the real server: `cd server && npm run dev`, then `CLUB_SERVER=http://localhost:8787 swift test`.
final class ClubServerTests: XCTestCase {
    func testAnEveningAtTheClub() async throws {
        guard let address = ProcessInfo.processInfo.environment["CLUB_SERVER"], let url = URL(string: address) else { throw XCTSkip("no server running") }
        let server = ClubServer(url: url)
        let ann = try await server.create("The Oche", me: Player(name: "Ann", avatar: "🐸"))
        var club = try await server.overview(ann)
        XCTAssertEqual(club.name, "The Oche")
        XCTAssertEqual(club.mine?.admin, true)

        // The invite, as it would arrive: a web link.
        let link = try XCTUnwrap(ClubLink(club: ann.id, code: club.code).url(server: URL(string: "https://x.example")!))
        let invite = try XCTUnwrap(ClubLink(link, server: URL(string: "https://x.example")!))
        let gogo = try await server.add(ann, name: "Gogo", avatar: "🦉")
        let info = try await server.info(invite)
        XCTAssertEqual(info.unclaimed.map(\.id), [gogo])
        let bob = try await server.join(invite, as: Player(name: "Bob", avatar: "🦆"))
        let claimed = try await server.join(invite, claim: gogo)
        XCTAssertEqual(claimed.member, gogo)
        let ipad = try await server.join(server.deviceLink(bob))
        XCTAssertEqual(ipad.member, bob.member)

        // Plans.
        try await server.plan(bob, title: "Friday league", place: "Garage", note: "", date: Date().addingTimeInterval(86400))
        club = try await server.overview(ann)
        let event = try XCTUnwrap(club.events.first)
        XCTAssertEqual(event.answer(of: bob.member), .yes)
        try await server.answer(ann, event: event.id, .maybe)
        try await server.plan(ann, event: event.id, title: "Saturday league", place: "", note: "", date: Date().addingTimeInterval(172800))
        club = try await server.overview(ann)
        XCTAssertEqual(club.events.first?.answer(of: ann.member), .maybe)
        XCTAssertEqual(club.events.first?.title, "Saturday league")
        try await server.cancel(bob, event: event.id)

        // A game, dart by dart, through the outbox.
        var config = GameConfig(kind: .x01)
        config.x01Start = 40
        var m = Match(config: config, players: club.members.filter { $0.id != gogo }.map(\.player), club: ann.id)
        var box = ClubOutbox()
        func send() async throws { box.post(m); let p = box.parcels[0]; try await server.send(p, ann); box.sent(p) }
        try await send()
        m.record(.dart(.miss))
        try await send()
        club = try await server.overview(bob)
        XCTAssertEqual(club.live, [m], "the watcher sees exactly the scorer's game")
        m.record(.dart(.double(20)))
        try await send()
        var table = try await server.table(bob, since: Date().addingTimeInterval(-60))
        XCTAssertEqual(table.map(\.points), [3, 1])
        XCTAssertEqual(table.first?.id, m.players[0].id)
        let history = try await server.games(bob)
        XCTAssertEqual(history.games.map(\.id), [m.id])
        XCTAssertEqual(history.games[0].title, "X01, 40, double out")
        let older = try await server.games(bob, before: history.games[0])
        XCTAssertTrue(older.games.isEmpty)
        let again = try await server.game(bob, m.id)
        XCTAssertEqual(again, m)
        let fame = try await server.records(bob)
        XCTAssertEqual(fame.map(\.variant), ["40, double out"])
        XCTAssertEqual(fame.first?.records.map(\.value), [2])
        // Undone, then called off.
        m.undo()
        try await send()
        table = try await server.table(bob)
        XCTAssertTrue(table.isEmpty)
        box.post(m, calledOff: true)
        try await server.send(box.parcels[0], ann)
        club = try await server.overview(bob)
        XCTAssertTrue(club.live.isEmpty)

        // Running the place.
        do { try await server.rename(bob, to: "Bob's"); XCTFail("not an admin") } catch let e as ClubRefusal { XCTAssertEqual(e.status, 403) }
        try await server.setAdmin(ann, bob.member, true)
        try await server.rename(bob, to: "Bob's")
        try await server.update(bob, Player(id: bob.member, name: "Bobby", avatar: "🤖"))
        try await server.renewInvite(ann)
        do { _ = try await server.info(invite); XCTFail("an old invite") } catch let e as ClubRefusal { XCTAssertEqual(e.status, 404) }
        try await server.remove(ann, ann.member)
        do { _ = try await server.overview(ann); XCTFail("left") } catch let e as ClubRefusal { XCTAssertEqual(e.status, 401) }
        club = try await server.overview(bob)
        XCTAssertEqual(club.mine?.name, "Bobby")
        XCTAssertEqual(club.name, "Bob's")
        try await server.close(bob)
    }
}
