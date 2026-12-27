import XCTest
@testable import FlightRiskCore

final class VoiceTests: XCTestCase {
    /// The recordings are found by their words, so the words have to be fixed.
    func testTheHostsScriptIsFixedAndCoversEverything() {
        for narrator in Narrator.allCases { check(narrator) }
        // A name for the file that must never change, or the recordings go missing.
        XCTAssertEqual(MC.clip("Bust, baby! And not the kind I like.", .spy), "mc_spy_e4298c7a697b59e9")
    }

    private func check(_ narrator: Narrator) {
        let mc = MC.of(narrator)
        XCTAssertEqual(mc.everything.count, 106)
        XCTAssertEqual(Set(mc.everything.map { MC.clip($0, narrator) }).count, 106)
        XCTAssertFalse(mc.everything.contains { $0.contains("{") || $0.contains("[") || $0.contains("*") })
        let topics = Set(EventKind.allCases.map(\.rawValue) + Moment.allCases.filter { $0 != .idle }.map(\.rawValue))
        XCTAssertEqual(Set(mc.topics), topics)
        var teller = Commentator(seed: 5)
        for kind in EventKind.allCases {
            for _ in 0..<20 {
                guard let said = teller.remark([GameEvent(kind, 0, victim: 1, value: 7)], narrator: narrator) else { continue }
                XCTAssertTrue(mc.everything.contains(said), said)
            }
        }
    }

    func testTheHostGoesEasy() {
        let rough = Set(Commentator.pool(.missedCheckout, .spy, gentle: false)), soft = Set(Commentator.pool(.missedCheckout, .spy, gentle: true))
        XCTAssertTrue(soft.isStrictSubset(of: rough))
    }

    func testTheAnnouncer() {
        let names = ["Ann", "Bo"], turn = TurnSummary(player: 0, darts: [], points: 26, bust: false)
        func call(_ e: GameEvent..., turn: TurnSummary? = nil) -> String? { Announcer.call(e, names: names, turn: turn) }
        XCTAssertEqual(call(turn: turn), "Ann, 26.")
        XCTAssertEqual(call(GameEvent(.awfulTurn, 0, value: 26), turn: turn), "Ann, 26.")
        XCTAssertNil(call(GameEvent(.miss, 0)))
        XCTAssertNil(call(GameEvent(.dud, 0)), "no points in killer")
        XCTAssertEqual(call(GameEvent(.leadChange, 0, victim: 1), turn: turn), "Ann, 26, and takes the lead.")
        XCTAssertEqual(call(GameEvent(.leadChange, 1, victim: 0), turn: turn), "Ann, 26. Bo takes the lead.")
        XCTAssertEqual(call(GameEvent(.maximum, 0, value: 180), turn: turn), "Ann!")
        XCTAssertEqual(call(GameEvent(.eliminated, 0, victim: 1)), "Bo is out.")
        XCTAssertEqual(call(GameEvent(.closed, 1, value: 25)), "Bo closes the bull.")
        XCTAssertEqual(call(GameEvent(.win, 1, victim: 0)), "Game over. Bo wins!")
    }

    func testKokoroVoices() {
        let v = KokoroVoice.named(["bm_george", "af_heart", "zf_xiaoyi", "odd"])
        XCTAssertEqual(v.map(\.name), ["George", "Heart"])
        XCTAssertEqual(v.first?.detail, "Man, United Kingdom")
    }

    func testClipsKeepTheirFormat() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        var store = ClipStore(folder: dir)
        try store.save(Data([0, 0, 0, 28]) + Data("ftypM4A ".utf8), "Hi Al", voice: "v", about: ["Al"])
        try store.save(Data("ID3 and so on".utf8), "Bye Al", voice: "v", about: ["Al"])
        store = ClipStore(folder: dir)
        XCTAssertEqual(store.clip("Hi Al", voice: "v")?.pathExtension, "m4a")
        XCTAssertEqual(store.clip("Bye Al", voice: "v")?.pathExtension, "mp3")
        store.forget("Al")
        XCTAssertEqual(ClipStore(folder: dir).bytes, 0)
    }

    func testClipsSurviveARestartAndForgetPeople() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        var store = ClipStore(folder: dir)
        try store.save(Data(count: 10), "Hi Al", voice: "a/../b", about: ["Al"])
        try store.save(Data(count: 20), "Al beat Bo", voice: "a/../b", about: ["Bo", "Al"])
        try store.save(Data(count: 5), "Calculator", voice: "a/../b", about: [])
        try store.save(Data(count: 7), "Hi Al", voice: "other", about: ["Al"])
        try store.save(Data(count: 11), "Hi Al", voice: "a/../b", about: ["Al"])
        XCTAssertEqual(store.bytes, 43)
        store = ClipStore(folder: dir)
        XCTAssertEqual(store.bytes, 43)
        XCTAssertEqual(try Data(contentsOf: XCTUnwrap(store.clip("Hi Al", voice: "a/../b"))).count, 11)
        store.forget("Bo")
        XCTAssertFalse(store.has("Al beat Bo", voice: "a/../b"))
        XCTAssertTrue(store.has("Hi Al", voice: "other"))
        store.forget("Al")
        XCTAssertEqual(store.bytes, 5)
        XCTAssertEqual(ClipStore(folder: dir).bytes, 5)
        XCTAssertTrue(store.has("Calculator", voice: "a/../b"))
        store.empty()
        XCTAssertEqual(ClipStore(folder: dir).bytes, 0)
    }

}
