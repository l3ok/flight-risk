import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Where the spoken voice comes from.
public enum VoiceEngine: String, CaseIterable, Identifiable, Sendable {
    case apple, device, kokoro, eleven
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .apple: return "Apple"
        case .device: return "Kokoro on this device"
        case .kokoro: return "Kokoro on a server"
        case .eleven: return "ElevenLabs"
        }
    }
    /// Costs nothing per line, so there's no harm in recording plenty.
    public var isFree: Bool { self != .eleven }
}

public struct CloudVoice: Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let detail: String
    /// A free sample to listen to, if the service has one.
    public var preview: URL? = nil
}

extension Commentator {
    /// Remarks that never change, so they can be recorded once.
    public static func fixedRemarks(_ narrator: Narrator, gentle: Bool) -> [String] {
        remarks(narrator, gentle).filter { !$0.contains("{") }
    }

    /// Remarks where this name is the only thing that varies. Ones with scores or two names have too many versions to
    /// record ahead.
    public static func remarks(naming name: String, _ narrator: Narrator, gentle: Bool) -> [String] {
        remarks(narrator, gentle).compactMap { line in
            let player = line.contains("{player}"), victim = line.contains("{victim}")
            guard player != victim, !line.contains("{value}") else { return nil }
            return line.replacing(player ? "{player}" : "{victim}", with: name)
        }
    }

    private static func remarks(_ narrator: Narrator, _ gentle: Bool) -> [String] {
        var seen = Set<String>()
        return EventKind.allCases.flatMap { pool($0, narrator, gentle: gentle) }.filter { seen.insert($0).inserted }
    }
}

/// Recorded lines on disk: one folder per voice, with file names that say which players are mentioned.
public struct ClipStore {
    private let folder: URL
    private var clips: [String: [String: (file: String, bytes: Int)]] = [:]
    public private(set) var bytes = 0

    public init(folder: URL) {
        self.folder = folder
        let fm = FileManager.default
        for voice in (try? fm.contentsOfDirectory(atPath: folder.path)) ?? [] {
            let dir = folder.appendingPathComponent(voice)
            for file in (try? fm.contentsOfDirectory(atPath: dir.path)) ?? [] where [".mp3", ".m4a"].contains(String(file.suffix(4))) {
                let size = (try? fm.attributesOfItem(atPath: dir.appendingPathComponent(file).path)[.size] as? NSNumber)?.intValue ?? 0
                clips[voice, default: [:]][String(file.prefix(16))] = (file, size)
                bytes += size
            }
        }
    }

    /// The same on every launch, unlike Swift's own hashes.
    static func hash(_ s: String) -> String {
        let h = s.utf8.reduce(0xcbf2_9ce4_8422_2325 as UInt64) { ($0 ^ UInt64($1)) &* 0x100_0000_01b3 }
        let hex = String(h, radix: 16)
        return String(repeating: "0", count: 16 - hex.count) + hex
    }

    public func has(_ text: String, voice: String) -> Bool { clips[Self.hash(voice)]?[Self.hash(text)] != nil }

    public func clip(_ text: String, voice: String) -> URL? {
        let v = Self.hash(voice)
        return clips[v]?[Self.hash(text)].map { folder.appendingPathComponent(v).appendingPathComponent($0.file) }
    }

    public mutating func save(_ audio: Data, _ text: String, voice: String, about names: [String]) throws {
        let v = Self.hash(voice), key = Self.hash(text)
        let dir = folder.appendingPathComponent(v)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = ([key] + Set(names).sorted().map(Self.hash)).joined(separator: "_")
            + (audio.dropFirst(4).starts(with: Data("ftyp".utf8)) ? ".m4a" : ".mp3")
        try audio.write(to: dir.appendingPathComponent(file), options: .atomic)
        if let old = clips[v]?[key] {
            bytes -= old.bytes
            if old.file != file { try? FileManager.default.removeItem(at: dir.appendingPathComponent(old.file)) }
        }
        clips[v, default: [:]][key] = (file, audio.count)
        bytes += audio.count
    }

    /// Deletes everything that mentions someone, in every voice.
    public mutating func forget(_ name: String) {
        let mark = "_" + Self.hash(name)
        for (voice, lines) in clips {
            for (key, clip) in lines where clip.file.contains(mark) {
                try? FileManager.default.removeItem(at: folder.appendingPathComponent(voice).appendingPathComponent(clip.file))
                clips[voice]?[key] = nil
                bytes -= clip.bytes
            }
        }
    }

    public mutating func empty() {
        try? FileManager.default.removeItem(at: folder)
        clips = [:]
        bytes = 0
    }
}

public enum VoiceError: Error, Equatable {
    /// Nobody answered.
    case unreachable
    case badKey
    case noCredits
    /// The free plan can't use every voice.
    case needsPaidPlan
    case busy
    case failed(String)
    /// Something on this device, already in plain words.
    case local(String)

    public var message: String {
        switch self {
        case .unreachable: return "No answer. Check the address, and that you're on the right network."
        case .badKey: return "ElevenLabs didn't accept that key, or the key isn't allowed to do this."
        case .noCredits: return "ElevenLabs is out of credits, so the Apple voice is filling in."
        case .needsPaidPlan: return "ElevenLabs wants a paid plan for that voice. Try another."
        case .busy: return "The voice server is busy."
        case .failed(let why): return "The voice server said: \(why)"
        case .local(let why): return why
        }
    }
}

/// The two voice services, as plain web requests.
public enum VoiceAPI {
    public static let eleven = URL(string: "https://api.elevenlabs.io")!

    /// Makes sense of whatever was typed: "192.168.1.20", "kokoro:8880" or a full https address.
    public static func address(_ typed: String) -> URL? {
        var s = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.hasSuffix("://") else { return nil }
        while s.hasSuffix("/") { s.removeLast() }
        guard !s.isEmpty else { return nil }
        if !s.contains("://") { s = "http://" + s }
        guard var c = URLComponents(string: s), c.scheme == "http" || c.scheme == "https",
              let host = c.host, !host.isEmpty else { return nil }
        if c.scheme == "http" && c.port == nil { c.port = 8880 }
        return c.url
    }

    public static func kokoroVoices(_ base: URL) -> URLRequest { get(base, "v1/audio/voices") }

    public static func kokoroSpeech(_ base: URL, _ text: String, voice: String, speed: Double) -> URLRequest {
        post(base, "v1/audio/speech", ["model": "kokoro", "input": text, "voice": voice, "speed": speed, "response_format": "mp3"])
    }

    public static func elevenVoices(_ base: URL, key: String) -> URLRequest {
        signed(get(base, "v2/voices", [URLQueryItem(name: "page_size", value: "100")]), key)
    }

    public static func elevenCredits(_ base: URL, key: String) -> URLRequest { signed(get(base, "v1/user/subscription"), key) }

    /// Flash is the cheapest model per character.
    public static func elevenSpeech(_ base: URL, key: String, _ text: String, voice: String) -> URLRequest {
        signed(post(base, "v1/text-to-speech/\(voice)", ["text": text, "model_id": "eleven_flash_v2_5"],
                    [URLQueryItem(name: "output_format", value: "mp3_44100_64")]), key)
    }

    public static func send(_ request: URLRequest) async throws -> Data {
        let data: Data, reply: URLResponse
        do { (data, reply) = try await URLSession.shared.data(for: request) } catch is CancellationError {
            throw CancellationError()
        } catch {
            if (error as? URLError)?.code == .cancelled { throw CancellationError() }
            throw VoiceError.unreachable
        }
        let code = (reply as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw problem(code, data) }
        return data
    }

    static func problem(_ code: Int, _ body: Data) -> VoiceError {
        let json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
        let detail = json?["detail"] as? [String: Any]
        let status = (detail?["status"] ?? detail?["code"]) as? String ?? ""
        if status.contains("quota") || status.contains("credit") { return .noCredits }
        switch code {
        case 401, 403: return .badKey
        case 402: return .needsPaidPlan
        case 429, 503: return .busy
        default: return .failed((detail?["message"] ?? json?["error"] ?? json?["detail"]) as? String ?? "error \(code)")
        }
    }

    /// English voices only. Some servers list plain names, others objects with an id.
    public static func readKokoroVoices(_ data: Data) -> [CloudVoice] {
        let list = ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any])?["voices"] as? [Any] ?? []
        return kokoroVoices(named: list.compactMap { $0 as? String ?? ($0 as? [String: Any])?["id"] as? String })
    }

    /// Kokoro's names start with the accent and sex: "bm_george".
    public static func kokoroVoices(named ids: [String]) -> [CloudVoice] {
        let places: [Character: String] = ["a": "United States", "b": "United Kingdom"]
        return ids.compactMap { id in
            let parts = id.split(separator: "_", maxSplits: 1)
            guard parts.count == 2, parts[0].count == 2, let place = parts[0].first.flatMap({ places[$0] }) else { return nil }
            let name = parts[1].split(separator: "_").map(\.capitalized).joined(separator: " ")
            return CloudVoice(id: id, name: name, detail: (parts[0].last == "f" ? "Woman, " : "Man, ") + place)
        }.sorted { ($0.detail, $0.name) < ($1.detail, $1.name) }
    }

    public static func readElevenVoices(_ data: Data) -> [CloudVoice] {
        let list = ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any])?["voices"] as? [[String: Any]] ?? []
        return list.compactMap { v in
            // The id becomes part of a web address, so take nothing odd.
            guard let id = v["voice_id"] as? String, !id.isEmpty, id.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else { return nil }
            let labels = v["labels"] as? [String: Any] ?? [:]
            let detail = ["accent", "gender"].compactMap { labels[$0] as? String }.joined(separator: ", ")
            return CloudVoice(id: id, name: v["name"] as? String ?? id, detail: detail,
                              preview: (v["preview_url"] as? String).flatMap(URL.init).flatMap { $0.scheme == "https" ? $0 : nil })
        }
    }

    /// Credits left this month.
    public static func readElevenCredits(_ data: Data) -> Int? {
        guard let j = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let used = j["character_count"] as? NSNumber, let limit = j["character_limit"] as? NSNumber else { return nil }
        return max(0, limit.intValue - used.intValue)
    }

    private static func get(_ base: URL, _ path: String, _ query: [URLQueryItem] = []) -> URLRequest {
        var c = URLComponents(url: base.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty { c.queryItems = query }
        return URLRequest(url: c.url!, timeoutInterval: 10)
    }

    private static func post(_ base: URL, _ path: String, _ body: [String: Any], _ query: [URLQueryItem] = []) -> URLRequest {
        var r = get(base, path, query)
        r.httpMethod = "POST"
        r.timeoutInterval = 40      // the first line has to wait for the model to load
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try? JSONSerialization.data(withJSONObject: body)
        return r
    }

    private static func signed(_ request: URLRequest, _ key: String) -> URLRequest {
        var r = request
        r.setValue(key, forHTTPHeaderField: "xi-api-key")
        return r
    }
}
