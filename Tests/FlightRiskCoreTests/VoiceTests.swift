import XCTest
@testable import FlightRiskCore

final class VoiceTests: XCTestCase {
    func testLinesToRecordAheadAreFinished() {
        for n in Narrator.allCases {
            for gentle in [false, true] {
                let fixed = Commentator.fixedRemarks(n, gentle: gentle)
                let named = Commentator.remarks(naming: "Zed", n, gentle: gentle)
                XCTAssertGreaterThan(fixed.count, 10)
                XCTAssertGreaterThan(named.count, 20)
                XCTAssertFalse((fixed + named).contains { $0.contains("{") })
                XCTAssertFalse(named.contains { !$0.contains("Zed") })
                XCTAssertEqual(Set(fixed + named).count, fixed.count + named.count)
            }
        }
    }

    /// What's recorded ahead has to be letter for letter what the game later says.
    func testTheGameSaysWhatWasRecorded() {
        let ready = Set(Commentator.fixedRemarks(.pirate, gentle: false) + Commentator.remarks(naming: "Ann", .pirate, gentle: false))
        var teller = Commentator(seed: 5)
        let said = (0..<40).compactMap { _ in teller.remark([GameEvent(.bust, 0)], names: ["Ann"], narrator: .pirate) }
        XCTAssertEqual(said.count, 40)
        for s in said { XCTAssertTrue(ready.contains(s), s) }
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

    func testAddresses() {
        for (typed, want) in [("192.168.1.20", "http://192.168.1.20:8880"), (" kokoro:9000/ ", "http://kokoro:9000"),
                              ("http://kokoro", "http://kokoro:8880"), ("https://k.example.net", "https://k.example.net"),
                              ("10-0-0-1-via-1", "http://10-0-0-1-via-1:8880")] {
            XCTAssertEqual(VoiceAPI.address(typed)?.absoluteString, want)
        }
        for bad in ["", "  ", "http://", "ftp://x", "file:///etc"] { XCTAssertNil(VoiceAPI.address(bad), bad) }
    }

    func testRequests() throws {
        let k = VoiceAPI.kokoroSpeech(URL(string: "http://h:8880")!, "Say \"hi\"", voice: "bm_george", speed: 0.9)
        XCTAssertEqual(k.url?.absoluteString, "http://h:8880/v1/audio/speech")
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(k.httpBody)) as? [String: Any])
        XCTAssertEqual(body["input"] as? String, "Say \"hi\"")
        XCTAssertEqual(body["voice"] as? String, "bm_george")
        let e = VoiceAPI.elevenSpeech(VoiceAPI.eleven, key: "secret", "Hi", voice: "abc")
        XCTAssertEqual(e.url?.absoluteString, "https://api.elevenlabs.io/v1/text-to-speech/abc?output_format=mp3_44100_64")
        XCTAssertEqual(e.value(forHTTPHeaderField: "xi-api-key"), "secret")
        XCTAssertEqual(e.httpMethod, "POST")
    }

    func testReplies() {
        let plain = VoiceAPI.readKokoroVoices(Data(#"{"voices":["bm_george","af_heart","zf_xiaoyi","odd"]}"#.utf8))
        XCTAssertEqual(plain.map(\.name), ["George", "Heart"])
        XCTAssertEqual(plain.first?.detail, "Man, United Kingdom")
        XCTAssertEqual(VoiceAPI.readKokoroVoices(Data(#"{"voices":[{"id":"bf_emma","name":"x"}]}"#.utf8)).map(\.id), ["bf_emma"])
        let e = VoiceAPI.readElevenVoices(Data(#"{"voices":[{"voice_id":"Ab1","name":"Rex","labels":{"accent":"irish","gender":"male"},"preview_url":"https://x/y.mp3"},{"voice_id":"../x","name":"bad"}]}"#.utf8))
        XCTAssertEqual(e.map(\.id), ["Ab1"])
        XCTAssertEqual(e[0].detail, "irish, male")
        XCTAssertNotNil(e[0].preview)
        XCTAssertEqual(VoiceAPI.readElevenCredits(Data(#"{"character_count":9000,"character_limit":10000}"#.utf8)), 1000)
        XCTAssertNil(VoiceAPI.readElevenCredits(Data("nope".utf8)))
        XCTAssertEqual(VoiceAPI.problem(401, Data(#"{"detail":{"status":"quota_exceeded","message":"m"}}"#.utf8)), .noCredits)
        XCTAssertEqual(VoiceAPI.problem(401, Data(#"{"detail":{"status":"invalid_api_key"}}"#.utf8)), .badKey)
        XCTAssertEqual(VoiceAPI.problem(402, Data()), .needsPaidPlan)
        XCTAssertEqual(VoiceAPI.problem(500, Data(#"{"error":"oops"}"#.utf8)), .failed("oops"))
    }

    /// Only runs when there's a server to talk to: KOKORO=192.168.1.20 swift test
    func testARealKokoroServer() async throws {
        guard let typed = ProcessInfo.processInfo.environment["KOKORO"] else { throw XCTSkip("no server given") }
        let base = try XCTUnwrap(VoiceAPI.address(typed))
        let voices = VoiceAPI.readKokoroVoices(try await VoiceAPI.send(VoiceAPI.kokoroVoices(base)))
        XCTAssertTrue(voices.contains { $0.id == "bm_george" })
        let audio = try await VoiceAPI.send(VoiceAPI.kokoroSpeech(base, "Hello, Thandi.", voice: "bm_george", speed: 1))
        XCTAssertGreaterThan(audio.count, 4000)
        do {
            _ = try await VoiceAPI.send(VoiceAPI.kokoroSpeech(base, "Hello", voice: "nobody", speed: 1))
            XCTFail("that voice doesn't exist")
        } catch { XCTAssertEqual(error as? VoiceError, .failed("no such voice")) }
    }
}
