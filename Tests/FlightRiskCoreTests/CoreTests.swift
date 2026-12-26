import XCTest
@testable import FlightRiskCore

private func match(_ kind: GameKind, _ n: Int, _ edit: (inout GameConfig) -> Void = { _ in }) -> Match {
    var c = GameConfig(kind: kind)
    edit(&c)
    return Match(config: c, players: (0..<n).map { Player(name: "P\($0)", avatar: "🐸") })
}

private extension Match {
    @discardableResult
    mutating func play(_ darts: Dart...) -> [GameEvent] { darts.flatMap { record(.dart($0)) } }
    mutating func pass() { record(.pass) }
}

final class BoardTests: XCTestCase {
    func testEverySectorAndRing() {
        for (i, n) in Board.order.enumerated() {
            for offset in [-8.9, 0, 8.9] {
                let a = (Double(i) * 18 + offset) * .pi / 180
                func hit(_ r: Double) -> Dart { Board.dart(x: r * sin(a), y: -r * cos(a)) }
                XCTAssertEqual(hit(0.3), .single(n))
                XCTAssertEqual(hit(0.58), .treble(n))
                XCTAssertEqual(hit(0.75), .single(n))
                XCTAssertEqual(hit(0.93), .double(n))
                XCTAssertEqual(hit(1.01), .miss)
            }
        }
        XCTAssertEqual(Board.dart(x: 0, y: 0), .bull)
        XCTAssertEqual(Board.dart(x: 0.12, y: 0), .outerBull)
        XCTAssertEqual(Board.dart(x: 0, y: -0.93), .double(20))
        XCTAssertEqual(Board.dart(x: 0.93, y: 0), .double(6))
        XCTAssertEqual(Board.dart(x: 0, y: 0.93), .double(3))
        XCTAssertEqual(Board.dart(x: -0.93, y: 0), .double(11))
    }

    func testEveryBedHasAPointInsideIt() {
        for n in 1...20 { for m in 1...3 {
            let p = Board.point(for: Dart(n, m))
            XCTAssertEqual(Board.dart(x: p.x, y: p.y), Dart(n, m))
        } }
        for d in [Dart.bull, .outerBull, .miss] {
            let p = Board.point(for: d)
            XCTAssertEqual(Board.dart(x: p.x, y: p.y), d)
        }
    }

    func testDartsAreClamped() {
        XCTAssertEqual(Dart(25, 3), .bull)
        XCTAssertEqual(Dart(21, 2), .miss)
        XCTAssertEqual(Dart(0, 3).score, 0)
        XCTAssertEqual([Dart.bull.label, Dart.outerBull.label, Dart.treble(20).label], ["BULL", "25", "T20"])
    }
}

final class X01Tests: XCTestCase {
    func testTurnsAndScores() {
        var m = match(.x01, 2)
        let e = m.play(.treble(20), .treble(20), .treble(20))
        XCTAssertEqual(m.state.players[0].score, 321)
        XCTAssertEqual(m.state.current, 1)
        XCTAssertTrue(e.contains { $0.kind == .maximum })
        XCTAssertEqual(m.state.players[0].average, 180)
    }

    func testBustRestoresTurnStartAndEndsTurn() {
        for (bad, start) in [(Dart.treble(20), 301), (.single(19), 301), (.single(20), 301)] {
            var m = match(.x01, 2) { $0.x01Start = start }
            m.play(.treble(20), .treble(20), .treble(20)); m.pass()   // P0 on 121
            m.play(.treble(20), .single(20), .single(1)); m.pass()    // P0 on 40
            XCTAssertEqual(m.state.players[0].score, 40)
            // over (60), leaving 1 the long way, and reaching 0 without a double
            let darts: [Dart] = bad == .single(19) ? [.single(19), .single(20), .single(1)] : bad == .single(20) ? [.single(20), .single(20)] : [bad]
            var events: [GameEvent] = []
            for d in darts { events += m.record(.dart(d)); if events.contains(where: { $0.kind == .bust }) { break } }
            XCTAssertTrue(events.contains { $0.kind == .bust }, "\(darts)")
            XCTAssertEqual(m.state.players[0].score, 40)
            XCTAssertEqual(m.state.current, 1)
        }
    }

    func testLeavingOneIsABustAndBullIsADouble() {
        var m = match(.x01, 1) { $0.x01Start = 41 }
        XCTAssertTrue(m.play(.double(20)).contains { $0.kind == .bust })
        XCTAssertEqual(m.state.players[0].score, 41)
        var b = match(.x01, 1) { $0.x01Start = 50 }
        XCTAssertTrue(b.play(.bull).contains { $0.kind == .win })
        XCTAssertEqual(b.state.winners, [0])
        XCTAssertTrue(b.record(.dart(.single(1))).isEmpty)
    }

    func testDoubleInCountsTheOpeningDouble() {
        var m = match(.x01, 1) { $0.doubleIn = true }
        m.play(.treble(20))
        XCTAssertEqual(m.state.players[0].score, 501)
        XCTAssertNil(m.state.checkoutHint)
        m.play(.double(10), .single(5))
        XCTAssertEqual(m.state.players[0].score, 476)
    }

    func testSingleOut() {
        var m = match(.x01, 1) { $0.x01Start = 21; $0.doubleOut = false }
        m.play(.single(20))
        XCTAssertEqual(m.state.players[0].score, 1)
        m.play(.single(1))
        XCTAssertEqual(m.state.winners, [0])
    }

    func testCheckouts() {
        XCTAssertEqual(Checkout.route(170, darts: 3, doubleOut: true), [.treble(20), .treble(20), .bull])
        for n in [169, 168, 166, 165, 163, 162, 159, 171, 180, 1] {
            XCTAssertNil(Checkout.route(n, darts: 3, doubleOut: true), "\(n)")
        }
        for n in 2...170 where ![169, 168, 166, 165, 163, 162, 159].contains(n) {
            let r = Checkout.route(n, darts: 3, doubleOut: true)
            XCTAssertEqual(r?.map(\.score).reduce(0, +), n)
            XCTAssertEqual(r?.last?.isDouble, true)
        }
        XCTAssertEqual(Checkout.route(40, darts: 1, doubleOut: true), [.double(20)])
        XCTAssertNil(Checkout.route(100, darts: 1, doubleOut: true))
        // Sensible routes, not just valid ones: 41 used to be treble 13, double 1.
        XCTAssertEqual(Checkout.route(41, darts: 3, doubleOut: true), [.single(1), .double(20)])
        XCTAssertEqual(Checkout.route(60, darts: 3, doubleOut: true), [.single(20), .double(20)])
        XCTAssertEqual(Checkout.route(100, darts: 3, doubleOut: true), [.treble(20), .double(20)])
        XCTAssertEqual(Checkout.route(110, darts: 3, doubleOut: true), [.treble(20), .bull])
        for n in 41...60 where n != 50 {
            XCTAssertEqual(Checkout.route(n, darts: 2, doubleOut: true)?.first?.multiplier, 1, "\(n)")
        }
        XCTAssertEqual(Checkout.route(20, darts: 3, doubleOut: false), [.single(20)])
    }
}

final class CricketTests: XCTestCase {
    private let closers: [Dart] = [.treble(20), .treble(19), .treble(18), .treble(17), .treble(16), .treble(15), .bull, .outerBull]

    func testSurplusScoresOnlyWhileAnOpponentIsOpen() {
        var m = match(.cricket, 2)
        m.play(.treble(20), .treble(20), .miss)
        XCTAssertEqual(m.state.players[0].score, 60)
        m.play(.treble(20), .treble(20), .miss)
        XCTAssertEqual(m.state.players[1].score, 0)
    }

    func testBullMarks() {
        var m = match(.cricket, 2)
        m.play(.bull, .outerBull, .bull)
        XCTAssertEqual(m.state.players[0].marks[25], 3)
        XCTAssertEqual(m.state.players[0].score, 50)
    }

    func testClosingEverythingWhileBehindIsNotAWin() {
        var m = match(.cricket, 2)
        m.pass()
        m.play(.treble(20), .treble(20), .miss)         // P1 leads by 60
        for d in closers { if m.state.current == 1 { m.pass() }; m.play(d) }
        XCTAssertTrue(Self.closedAll(m, 0))
        XCTAssertFalse(m.state.isOver)
        m.pass(); m.pass()                              // a fresh turn for P0
        m.play(.treble(19), .single(19))                // scores 76, passes 60
        XCTAssertEqual(m.state.winners, [0])
    }

    func testSoloCloseWins() {
        var m = match(.cricket, 1)
        for d in closers { m.play(d) }
        XCTAssertEqual(m.state.winners, [0])
    }

    func testCutThroatGivesPointsAwayAndLowestWins() {
        var m = match(.cricket, 3) { $0.cutThroat = true }
        m.play(.treble(20), .single(20), .miss)
        XCTAssertEqual(m.state.players.map(\.score), [0, 20, 20])
        m.pass(); m.pass()
        for d in closers.dropFirst() { while m.state.current != 0 { m.pass() }; m.play(d) }
        XCTAssertEqual(m.state.winners, [0])
    }

    private static func closedAll(_ m: Match, _ p: Int) -> Bool {
        GameState.cricketNumbers.allSatisfy { m.state.players[p].marks[$0] == 3 }
    }
}

final class OtherGameTests: XCTestCase {
    func testClock() {
        var m = match(.clock, 1)
        m.play(.single(2), .treble(1), .single(2))
        XCTAssertEqual(m.state.players[0].progress, 2)
        for n in 3...20 { m.play(.single(n)) }
        XCTAssertFalse(m.state.isOver)
        m.play(.outerBull)
        XCTAssertEqual(m.state.winners, [0])
    }

    func testTurboClockNeverSkipsTheBull() {
        var m = match(.clock, 1) { $0.turbo = true }
        for n in [1, 4, 7, 10, 13, 16, 19] { m.play(.treble(n)) }
        XCTAssertEqual(m.state.players[0].progress, 20)
        XCTAssertFalse(m.state.isOver)
    }

    func testKiller() {
        var m = match(.killer, 3) { $0.killerNumbers = [1, 2, 3] }
        m.play(.single(2))                       // not a killer yet: nothing
        XCTAssertEqual(m.state.players[1].lives, 3)
        let e = m.play(.single(1), .treble(2))   // becomes killer, takes all three of P1's lives
        XCTAssertEqual(e.filter { $0.kind == .becameKiller }.count, 1)
        XCTAssertTrue(m.state.players[1].isOut)
        XCTAssertEqual(m.state.current, 2, "eliminated player is skipped")
        m.pass()
        m.play(.treble(3))
        XCTAssertEqual(m.state.winners, [0])
    }

    func testKillerSelfEliminationEndsTheTurn() {
        var m = match(.killer, 3) { $0.killerNumbers = [1, 2, 3] }
        m.play(.single(1), .treble(1))
        XCTAssertTrue(m.state.players[0].isOut)
        XCTAssertEqual(m.state.current, 1)
        XCTAssertFalse(m.state.isOver)
    }

    func testStrictKillerNeedsDoubles() {
        var m = match(.killer, 2) { $0.killerNumbers = [1, 2]; $0.casualKiller = false }
        m.play(.single(1), .treble(1), .double(1))
        XCTAssertTrue(m.state.players[0].isKiller)
        m.pass()
        m.play(.single(2), .double(2))
        XCTAssertEqual(m.state.players[1].lives, 2)
    }

    func testKillerNumbersAreUnique() {
        let m = match(.killer, 8)
        XCTAssertEqual(Set(m.config.killerNumbers).count, 8)
    }

    func testShanghaiWinsAtOnce() {
        var m = match(.shanghai, 2)
        let e = m.play(.single(1), .double(1), .treble(1))
        XCTAssertEqual(e.map(\.kind).filter { $0 == .shanghai || $0 == .win }, [.shanghai, .win])
        XCTAssertEqual(m.state.winners, [0])
    }

    func testShanghaiOnPointsAndTie() {
        var m = match(.shanghai, 2) { $0.shanghaiRounds = 1 }
        m.play(.single(1), .single(20), .miss)
        m.play(.single(1), .miss, .miss)
        XCTAssertEqual(m.state.winners, [0, 1])
    }

    func testHalveIt() {
        var m = match(.halveIt, 1)
        m.play(.single(15), .single(1), .miss)
        XCTAssertEqual(m.state.players[0].score, 55)
        let e = m.play(.single(1), .single(1), .single(1))
        XCTAssertEqual(m.state.players[0].score, 27)
        XCTAssertTrue(e.contains { $0.kind == .halved })
        m.pass()                                    // a passed turn hits nothing either
        XCTAssertEqual(m.state.players[0].score, 13)
        for _ in 0..<6 { m.pass() }
        XCTAssertEqual(m.state.winners, [0])
    }

    func testCountUpEndsAfterLastRound() {
        var m = match(.countUp, 2) { $0.countUpRounds = 2 }
        m.play(.single(20)); m.pass(); m.pass(); m.pass()
        XCTAssertFalse(m.state.isOver)
        m.play(.miss, .miss, .single(5))
        XCTAssertEqual(m.state.winners, [0])
    }

    func testLeadChange() {
        var m = match(.countUp, 2)
        m.play(.single(20)); m.pass(); m.play(.miss); m.pass()
        m.pass()
        let e = m.play(.treble(20), .miss, .miss)
        XCTAssertEqual(e.first { $0.kind == .leadChange }, GameEvent(.leadChange, 1, victim: 0))
    }
}

final class AimTests: XCTestCase {
    private func numbers(_ m: Match) -> Set<Int> { Set(m.state.aims.map(\.number)) }

    func testAims() {
        var x = match(.x01, 1) { $0.x01Start = 40 }
        XCTAssertEqual(x.state.aims, [.double(20)])
        x = match(.x01, 1)
        XCTAssertTrue(x.state.aims.isEmpty)
        x = match(.x01, 1) { $0.doubleIn = true }
        XCTAssertEqual(x.state.aims.count, 21)

        var c = match(.cricket, 2)
        XCTAssertEqual(numbers(c), Set(GameState.cricketNumbers))
        c.play(.treble(20))
        XCTAssertTrue(numbers(c).contains(20), "closed, but still scoring")
        c.pass(); c.play(.treble(20)); c.pass()
        XCTAssertFalse(numbers(c).contains(20), "closed by everyone")

        var k = match(.clock, 1)
        k.play(.single(1))
        XCTAssertEqual(k.state.aims, [.single(2), .double(2), .treble(2)])

        var h = match(.halveIt, 1)
        h.pass(); h.pass()
        XCTAssertEqual(h.state.aims.count, 21, "any double")

        var v = match(.killer, 3) { $0.killerNumbers = [1, 2, 3] }
        XCTAssertEqual(numbers(v), [1])
        v.play(.single(1))
        XCTAssertEqual(numbers(v), [2, 3])
        v.play(.treble(2))
        XCTAssertEqual(numbers(v), [3], "nobody aims at the dead")
        XCTAssertTrue(match(.countUp, 1).state.aims.isEmpty)
    }

    func testOnlySomeGamesTakeAnyPartOfANumber() {
        let x = match(.x01, 1) { $0.x01Start = 41 }
        XCTAssertEqual(x.state.aims.count, 1)
        XCTAssertEqual(x.state.aims.first?.multiplier, 1, "a single first")
        XCTAssertFalse(x.state.aimsAtWholeNumbers, "the treble next to it would ruin the finish")
        XCTAssertFalse(match(.x01, 1) { $0.doubleIn = true }.state.aimsAtWholeNumbers)
        XCTAssertTrue(match(.cricket, 2).state.aimsAtWholeNumbers)
        XCTAssertTrue(match(.killer, 2) { $0.casualKiller = true }.state.aimsAtWholeNumbers)
        XCTAssertFalse(match(.killer, 2) { $0.casualKiller = false }.state.aimsAtWholeNumbers)
    }

    func testDartsStayInTheBoardUntilTheNextThrow() {
        var m = match(.countUp, 2)
        XCTAssertTrue(m.dartsInBoard.isEmpty)
        for n in 1...3 { m.play(.single(n)) }
        XCTAssertEqual(m.dartsInBoard.map(\.entry), [0, 1, 2])
        m.play(.single(4))
        XCTAssertEqual(m.dartsInBoard.map(\.entry), [3])
        m.pass()
        XCTAssertEqual(m.dartsInBoard.map(\.entry), [3])
        XCTAssertEqual(m.dartsInBoard.map(\.dart), [.single(4)])
        m.pass()
        XCTAssertTrue(m.dartsInBoard.isEmpty)
    }

    func testRanking() {
        var m = match(.countUp, 3) { $0.countUpRounds = 1 }
        m.play(.single(5)); m.pass(); m.play(.single(1)); m.pass(); m.play(.single(20)); m.pass()
        XCTAssertEqual(m.state.ranking, [2, 0, 1])
        let x = match(.x01, 2)
        XCTAssertEqual(x.state.ranking, [0, 1])
    }
}

final class MatchTests: XCTestCase {
    func testUndoAcrossTurnsBustsAndWins() {
        var m = match(.x01, 2) { $0.x01Start = 101 }
        m.play(.treble(20), .single(1), .double(20))    // P0 wins
        XCTAssertTrue(m.state.isOver)
        m.undo()
        XCTAssertFalse(m.state.isOver)
        XCTAssertEqual(m.state.players[0].score, 40)
        m.play(.treble(20))                             // bust
        XCTAssertEqual(m.state.current, 1)
        m.undo()
        XCTAssertEqual(m.state.current, 0)
        XCTAssertEqual(m.state.turnDarts, [.treble(20), .single(1)])
        m.undo(); m.undo(); m.undo()
        XCTAssertEqual(m.state, match(.x01, 2) { $0.x01Start = 101 }.state)
    }

    func testSaveRoundTripAndHistory() throws {
        var m = match(.x01, 2) { $0.x01Start = 40 }
        var save = SaveData()
        save.roster = m.players
        save.sync(m)
        XCTAssertTrue(save.history.isEmpty)
        m.play(.double(20)); save.sync(m)
        XCTAssertEqual(save.history.first?.winners, [m.players[0].id])

        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
        defer { try? FileManager.default.removeItem(at: url); try? FileManager.default.removeItem(at: url.appendingPathExtension("bad")) }
        try save.write(to: url)
        XCTAssertEqual(SaveData.load(from: url), save)

        m.undo(); save.sync(m)
        XCTAssertTrue(save.history.isEmpty)

        try Data("junk".utf8).write(to: url)
        XCTAssertEqual(SaveData.load(from: url), SaveData())
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.appendingPathExtension("bad").path))
    }
}

final class HallOfFameTests: XCTestCase {
    private let ann = Player(name: "Ann", avatar: "🐸"), bob = Player(name: "Bob", avatar: "🦆")

    private func play(_ save: inout SaveData, day: Double, _ kind: GameKind, _ entries: [Entry], set: (inout GameConfig) -> Void = { _ in }) {
        var c = GameConfig(kind: kind)
        set(&c)
        var m = Match(config: c, players: [ann, bob], date: Date(timeIntervalSince1970: day * 86400))
        for e in entries { m.record(e) }
        XCTAssertTrue(m.state.isOver)
        save.sync(m)
    }

    func testRaceKeepsTheThreeFewestDartsAndTheEarlierTie() {
        var save = SaveData()
        let miss = Entry.dart(.miss), out = Entry.dart(.double(20))
        for (day, wasted) in [(1.0, 2), (2, 0), (3, 1), (4, 0)] {
            play(&save, day: day, .x01, Array(repeating: miss, count: wasted) + [out]) { $0.x01Start = 40 }
        }
        let tables = save.hallOfFame()
        XCTAssertEqual(tables.map(\.variant), ["40, double out"])
        XCTAssertEqual(tables[0].records.map(\.value), [1, 1, 2])
        XCTAssertEqual(tables[0].records.map { $0.date.timeIntervalSince1970 / 86400 }, [2, 4, 3])
        XCTAssertEqual(Set(tables[0].records.map(\.player.name)), ["Ann"])
    }

    func testSkippingATurnCostsThreeDarts() {
        var save = SaveData()
        play(&save, day: 1, .x01, [.pass, .pass, .dart(.miss), .dart(.double(20))]) { $0.x01Start = 40 }
        XCTAssertEqual(save.hallOfFame()[0].records.map(\.value), [5])
    }

    func testBystanderWinnersOnlyPayForTheirOwnTurns() {
        var save = SaveData()
        // Ann becomes a killer, Bob does too, then Ann shoots herself.
        play(&save, day: 1, .killer, [.dart(.single(1)), .pass, .dart(.single(2)), .pass, .dart(.treble(1))]) { $0.killerNumbers = [1, 2] }
        let r = save.hallOfFame()[0].records
        XCTAssertEqual(r.map(\.player.name), ["Bob"])
        XCTAssertEqual(r.map(\.value), [3])
    }

    func testScoreGamesRankEveryoneAndVariantsStayApart() {
        var save = SaveData()
        play(&save, day: 1, .countUp, [.dart(.treble(20)), .pass, .dart(.single(5)), .pass]) { $0.countUpRounds = 1 }
        play(&save, day: 2, .countUp, [.pass, .dart(.single(9)), .pass, .pass, .pass]) { $0.countUpRounds = 2 }
        let t = save.hallOfFame()
        XCTAssertEqual(t.map(\.variant), ["1 round", "2 rounds"])
        XCTAssertEqual(t[0].records.map(\.value), [60, 5])
        XCTAssertEqual(t[1].records.map(\.value), [9], "a nil score is no record")
    }

    func testUndoTakesTheRecordBack() {
        var save = SaveData()
        play(&save, day: 1, .x01, [.dart(.double(20))]) { $0.x01Start = 40 }
        var m = save.match!
        m.undo()
        save.sync(m)
        XCTAssertTrue(save.hallOfFame().isEmpty)
    }

    func testRecordsOutliveTheTrim() {
        var save = SaveData()
        play(&save, day: 1, .x01, [.dart(.double(20))]) { $0.x01Start = 40 }
        for day in 2...230 { play(&save, day: Double(day), .x01, [.dart(.miss), .dart(.double(20))]) { $0.x01Start = 40 } }
        XCTAssertEqual(save.hallOfFame()[0].records.map(\.value), [1, 2, 2])
        XCTAssertLessThanOrEqual(save.history.count, 203)
    }

    func testRenameReachesEverything() {
        var save = SaveData()
        save.roster = [ann, bob]
        play(&save, day: 1, .x01, [.dart(.double(20))]) { $0.x01Start = 40 }
        var new = ann
        new.name = "Annie"; new.avatar = "👽"
        save.update(new)
        XCTAssertEqual(save.roster, [new, bob])
        XCTAssertEqual(save.match?.players, [new, bob])
        XCTAssertEqual(save.hallOfFame()[0].records.map(\.player), [new])
        save.roster.removeFirst()
        XCTAssertEqual(save.hallOfFame()[0].records.count, 1, "deleting a player keeps their records")
    }
}

final class CommentaryTests: XCTestCase {
    private let frequent: Set<EventKind> = [.miss, .bust, .awfulTurn, .threeMisses, .treble, .closed, .leadChange, .dud]

    func testEveryNarratorHasPlentyToSayAndNeverRepeatsItself() {
        for narrator in Narrator.allCases {
            for kind in EventKind.allCases {
                let savage = Commentator.pool(kind, narrator, gentle: false)
                let least = MC.of(narrator) != nil ? 3 : frequent.contains(kind) ? 20 : 8     // recordings cost money
                XCTAssertGreaterThanOrEqual(savage.count, least, "\(narrator) \(kind)")
                XCTAssertEqual(Set(savage).count, savage.count, "duplicate line in \(narrator) \(kind)")
                // A win is the only event with a victim that can also happen without one.
                if kind == .win { XCTAssertGreaterThanOrEqual(savage.filter { !$0.contains("{victim}") }.count, 5) }
                XCTAssertGreaterThanOrEqual(Commentator.pool(kind, narrator, gentle: true).count, 2, "\(narrator) \(kind)")
                for line in savage + Commentator.pool(kind, narrator, gentle: true) {
                    let s = Commentator.fill(line, GameEvent(kind, 0, victim: 1, value: 7), ["Ann", "Bob"])
                    XCTAssertFalse(s.contains("{"), s)
                }
            }
            for moment in Moment.allCases {
                var teller = Commentator(seed: 2)
                for gentle in [false, true] {
                    XCTAssertGreaterThanOrEqual(Commentator.pool(moment, narrator, gentle: gentle).count, 3)
                    XCTAssertFalse(teller.line(moment, name: "Ann", narrator: narrator, gentle: gentle).contains("{"))
                }
            }
        }
    }

    /// Events must carry whatever their lines ask for.
    func testRealGamesNeverLeaveAPlaceholder() {
        var rng = SeededGenerator(seed: 7)
        var teller = Commentator(seed: 1)
        var seen: Set<EventKind> = []
        // What each kind of event sometimes turns up without.
        var lacksValue: Set<EventKind> = [], lacksVictim: Set<EventKind> = []
        for kind in GameKind.allCases {
            for round in 0..<60 {
                var m = match(kind, max(kind.minPlayers, 1 + round % 4)) {
                    $0.x01Start = 101; $0.cutThroat = round % 2 == 0; $0.doubleIn = round % 3 == 0
                }
                for _ in 0..<2000 where !m.state.isOver {
                    let n = Int.random(in: 0...21, using: &rng)
                    var dart = Dart(n == 21 ? 25 : n, Int.random(in: 1...3, using: &rng))
                    // Random throwers can miss a finish for ever, so sometimes aim for it.
                    if let aim = m.state.checkoutHint?.first, Bool.random(using: &rng) { dart = aim }
                    let events = m.record(.dart(dart))
                    for e in events {
                        seen.insert(e.kind)
                        if e.value == nil { lacksValue.insert(e.kind) }
                        if e.victim == nil { lacksVictim.insert(e.kind) }
                    }
                    let said = teller.remark(events, names: ["a", "b", "c", "d"], narrator: .ghost, gentle: round % 5 == 0)
                    XCTAssertFalse(said?.contains("{") ?? false, said ?? "")
                    XCTAssertFalse(m.state.players[m.state.current].isOut && !m.state.isOver)
                }
                if kind != .clock { XCTAssertTrue(m.state.isOver, "\(kind) never ends \(round) \(m.config) \(m.state.players)") }
            }
        }
        XCTAssertTrue(seen.isSuperset(of: [.dud, .missedCheckout]))
        for narrator in Narrator.allCases {
            for kind in seen {
                for line in Commentator.pool(kind, narrator, gentle: false) + Commentator.pool(kind, narrator, gentle: true) {
                    XCTAssertFalse(line.contains("{value}") && lacksValue.contains(kind), "\(narrator) \(kind) \(line)")
                    // Only a win copes without a victim: its other lines get used instead.
                    XCTAssertFalse(line.contains("{victim}") && lacksVictim.contains(kind) && kind != .win, "\(narrator) \(kind) \(line)")
                }
            }
        }
    }

    func testDudMissedCheckoutAndLastPlace() {
        var c = match(.cricket, 2)
        XCTAssertTrue(c.play(.single(1), .single(2), .miss).contains { $0.kind == .dud })
        XCTAssertFalse(c.play(.single(20), .miss, .miss).contains { $0.kind == .dud })
        var x = match(.x01, 1) { $0.x01Start = 40 }
        XCTAssertEqual(x.play(.single(1), .single(1), .single(1)).first { $0.kind == .missedCheckout }?.value, 40)
        var far = match(.x01, 1) { $0.x01Start = 170 }
        XCTAssertFalse(far.play(.treble(20), .single(20), .single(20)).contains { $0.kind == .missedCheckout })
        var over = match(.x01, 1) { $0.x01Start = 40 }
        let bust = over.play(.treble(20))
        XCTAssertTrue(bust.contains { $0.kind == .bust })
        XCTAssertFalse(bust.contains { $0.kind == .missedCheckout })
        var w = match(.countUp, 3) { $0.countUpRounds = 1 }
        w.play(.single(20)); w.pass(); w.play(.single(1)); w.pass()
        let e = w.play(.single(5), .miss, .miss)
        XCTAssertEqual(e.first { $0.kind == .win }?.victim, 1)
    }

    func testOnlyAClosedNumberIsCalledBull() {
        for narrator in Narrator.allCases {
            for kind in [EventKind.awfulTurn, .halved, .closed] {
                for line in Commentator.pool(kind, narrator, gentle: false) where line.contains("{value}") {
                    let s = Commentator.fill(line, GameEvent(kind, 0, value: 25), ["Ann"])
                    XCTAssertEqual(s.contains("25"), kind != .closed, s)
                }
            }
        }
    }

    func testNoRepeatUntilThePoolIsUsedUpNorAcrossTheReshuffle() {
        var teller = Commentator(seed: 3)
        let pool = Commentator.pool(.bust, .robot, gentle: false).count
        let said = (0..<pool * 20).compactMap { _ in teller.remark([GameEvent(.bust, 0)], names: ["Ann"], narrator: .robot) }
        XCTAssertEqual(Set(said.prefix(pool)).count, pool)
        XCTAssertFalse(zip(said, said.dropFirst()).contains { $0 == $1 })
    }
}

/// Players and history must survive updates to the app.
final class OldSaveTests: XCTestCase {
    func testSaveFromVersionOneStillLoads() throws {
        let json = #"""
        {"history":[{"winners":["9935122F-BB4C-46AE-94C7-B50EF2392C45"],"id":"4F97F844-2E6F-4157-B9BD-A959BF5CB010","kind":"x01","date":819839699.3070036,"averages":[120,0],"players":[{"avatar":"🐸","id":"9935122F-BB4C-46AE-94C7-B50EF2392C45","name":"DB"},{"avatar":"🐝","id":"8E73E5EA-7E6D-468A-94A8-CC3314F9D092","name":"Chud"}]}],"roster":[{"id":"9935122F-BB4C-46AE-94C7-B50EF2392C45","avatar":"🐸","name":"DB"},{"name":"Chud","id":"8E73E5EA-7E6D-468A-94A8-CC3314F9D092","avatar":"🐝"}],"match":{"config":{"x01Start":301,"kind":"x01","killerLives":3,"doubleOut":true,"shanghaiRounds":7,"countUpRounds":8,"cutThroat":false,"casualKiller":true,"doubleIn":false,"turbo":false,"killerNumbers":[]},"date":819839699.306757,"players":[{"avatar":"🐸","id":"9935122F-BB4C-46AE-94C7-B50EF2392C45","name":"DB"},{"id":"8E73E5EA-7E6D-468A-94A8-CC3314F9D092","name":"Chud","avatar":"🐝"}],"id":"3F665E08-EB7F-4E5B-8BE3-973E987F3FA9","entries":[{"dart":{"_0":{"number":20,"multiplier":3}}},{"pass":{}}]}}
        """#
        let save = try JSONDecoder().decode(SaveData.self, from: Data(json.utf8))
        XCTAssertEqual(save.roster.map(\.name), ["DB", "Chud"])
        XCTAssertEqual(save.history.count, 1)
        XCTAssertTrue(save.hallOfFame().isEmpty, "games from before there were records are left out")
        XCTAssertEqual(save.match?.state.players[0].score, 241)
    }
}
