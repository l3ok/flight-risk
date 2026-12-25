import FlightRiskCore
import Security
import SwiftUI

/// Gets lines recorded by Kokoro or ElevenLabs and keeps them on the iPad, so most are ready before anyone needs them.
@MainActor
final class VoiceBooth: ObservableObject {
    /// Everything stored in the defaults, for the UI tests to clear.
    static let settings = ["engine", "kokoroAddress", "kokoroVoice", "elevenVoice"]

    @Published private(set) var engine: VoiceEngine
    @Published private(set) var address: String
    @Published private var kokoroVoice: String
    @Published private var elevenVoice: String
    @Published private(set) var voices: [CloudVoice] = []
    /// What went wrong, or nil while all is well.
    @Published private(set) var trouble: String?
    @Published private(set) var connecting = false
    /// ElevenLabs credits left this month.
    @Published private(set) var credits: Int?
    /// Lines recorded out of lines wanted, while there's a batch under way.
    @Published private(set) var progress: (done: Int, total: Int)?
    @Published private(set) var bytes = 0
    @Published private(set) var hasKey = false

    private var key: String
    private var store: ClipStore
    private let samples: URL
    private let elevenBase: URL
    private var running: [String: Task<Void, Never>] = [:]
    private var batch: Task<Void, Never>?
    /// Bumped when the engine, address or key changes, so answers to old questions get ignored.
    private var era = 0
    /// Lines the server choked on, as opposed to not answering.
    private var failures = 0
    private var quietUntil = Date.distantPast
    /// After a failure there's no point asking again for a while.
    private var restingUntil = Date.distantPast

    init(testing: Bool) {
        let d = UserDefaults.standard
        engine = VoiceEngine(rawValue: d.string(forKey: "engine") ?? "") ?? .apple
        address = d.string(forKey: "kokoroAddress") ?? ""
        kokoroVoice = d.string(forKey: "kokoroVoice") ?? ""
        elevenVoice = d.string(forKey: "elevenVoice") ?? ""
        let temporary = FileManager.default.temporaryDirectory
        var folder = testing ? temporary : FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        folder.appendPathComponent("Voices")
        if testing { try? FileManager.default.removeItem(at: folder) }
        // Not the caches folder: iOS empties that, and ElevenLabs lines cost credits. They needn't fill up backups, though.
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? folder.setResourceValues(values)
        store = ClipStore(folder: folder)
        samples = temporary
        // The UI tests bring their own pretend ElevenLabs.
        let pretend = testing ? ProcessInfo.processInfo.environment["ELEVEN"].flatMap(URL.init) : nil
        elevenBase = pretend ?? VoiceAPI.eleven
        key = testing ? "" : Keychain.read() ?? ""
        hasKey = !key.isEmpty
        bytes = store.bytes
    }

    // MARK: - Settings

    func use(_ e: VoiceEngine) {
        engine = e
        UserDefaults.standard.set(e.rawValue, forKey: "engine")
        startAfresh()
    }

    func setAddress(_ typed: String) {
        address = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        UserDefaults.standard.set(address, forKey: "kokoroAddress")
        startAfresh()
    }

    /// An empty key removes it.
    func setKey(_ typed: String) {
        key = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        hasKey = !key.isEmpty
        let kept = Keychain.write(key)
        startAfresh()
        if !kept { trouble = "The key works for now, but it couldn't be saved. You'll need to enter it again next time." }
    }

    private func startAfresh() {
        era += 1
        pause()
        running.values.forEach { $0.cancel() }
        running = [:]
        voices = []
        credits = nil
        connecting = false
        trouble = nil
        restingUntil = .distantPast
        connect()
    }

    /// Fetches the list of voices, which also proves the address or key is right.
    func connect() {
        guard engine != .apple, !connecting else { return }
        let asked = era
        if engine == .kokoro {
            guard !address.isEmpty else { return }
            guard let base = VoiceAPI.address(address) else { trouble = "That address doesn't look right."; return }
            connecting = true
            Task {
                do {
                    let found = VoiceAPI.readKokoroVoices(try await VoiceAPI.send(VoiceAPI.kokoroVoices(base)))
                    guard asked == era else { return }
                    voices = found
                    trouble = found.isEmpty ? "Something answered, but it isn't a Kokoro server." : nil
                    restingUntil = .distantPast
                } catch { if asked == era { report(error) } }
                if asked == era { connecting = false }
            }
        } else {
            guard hasKey else { return }
            connecting = true
            Task {
                do {
                    let found = VoiceAPI.readElevenVoices(try await VoiceAPI.send(VoiceAPI.elevenVoices(elevenBase, key: key)))
                    guard asked == era else { return }
                    voices = found
                    if found.isEmpty { trouble = "There are no voices on that account yet." }
                    if elevenVoice.isEmpty, let first = found.first { choose(first.id) }
                } catch { if asked == era { report(error) } }
                if asked == era { connecting = false }
                await countCredits()
            }
        }
    }

    /// A key can be limited to speech only, so not knowing is fine.
    private func countCredits() async {
        let asked = era
        guard engine == .eleven, hasKey, let data = try? await VoiceAPI.send(VoiceAPI.elevenCredits(elevenBase, key: key)),
              asked == era else { return }
        credits = VoiceAPI.readElevenCredits(data)
    }

    // MARK: - Voices

    /// The chosen voice; for Kokoro, empty lets each theme cast its own.
    var chosen: String { engine == .eleven ? elevenVoice : kokoroVoice }

    func choose(_ id: String) {
        if engine == .eleven { elevenVoice = id } else { kokoroVoice = id }
        UserDefaults.standard.set(id, forKey: engine == .eleven ? "elevenVoice" : "kokoroVoice")
        restingUntil = .distantPast     // a new voice may work where the last one didn't
    }

    private func casting(_ theme: Theme) -> (voice: String, speed: Double) {
        engine == .kokoro && chosen.isEmpty ? theme.kokoro : (chosen, 1)
    }

    /// What clips are filed under.
    private func label(_ theme: Theme) -> String {
        let c = casting(theme)
        return "\(engine.rawValue) \(c.voice) \(c.speed)"
    }

    private func request(_ text: String, _ theme: Theme) -> URLRequest? {
        let c = casting(theme)
        switch engine {
        case .apple: return nil
        case .kokoro: return VoiceAPI.address(address).map { VoiceAPI.kokoroSpeech($0, text, voice: c.voice, speed: c.speed) }
        case .eleven: return key.isEmpty || c.voice.isEmpty ? nil : VoiceAPI.elevenSpeech(elevenBase, key: key, text, voice: c.voice)
        }
    }

    // MARK: - Lines

    func ready(_ text: String, theme: Theme) -> URL? { store.clip(text, voice: label(theme)) }

    /// Has a line recorded if need be, and waits up to `within` for it. A slow one still gets saved.
    func clip(_ text: String, about names: [String], theme: Theme, within: TimeInterval) async -> URL? {
        if let url = ready(text, theme: theme) { return url }
        guard Date() >= restingUntil, record(text, about: names, theme: theme) else { return nil }
        let id = label(theme) + "\n" + text
        let end = Date().addingTimeInterval(within)
        while Date() < end {
            if running[id] == nil { break }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        return ready(text, theme: theme)
    }

    /// Starts recording a line unless it's already being done.
    @discardableResult
    private func record(_ text: String, about names: [String], theme: Theme) -> Bool {
        let voice = label(theme), id = voice + "\n" + text, asked = era
        if running[id] != nil { return true }
        guard let request = request(text, theme) else { return false }
        running[id] = Task {
            do {
                let audio = try await VoiceAPI.send(request)
                if asked == era {
                    try store.save(audio, text, voice: voice, about: names)
                    bytes = store.bytes
                    trouble = nil
                }
            } catch { if asked == era { report(error) } }
            if asked == era { running[id] = nil }
        }
        return true
    }

    private func report(_ error: Error) {
        if error is CancellationError { return }
        let e = error as? VoiceError ?? .failed(error.localizedDescription)
        trouble = e.message
        // Being busy passes, and a failure may be about one line. The rest needs a person, or at least a few minutes.
        let rest: TimeInterval
        switch e {
        case .failed: rest = 2; failures += 1
        case .busy: rest = 5
        case .unreachable: rest = 60
        case .badKey, .noCredits, .needsPaidPlan: rest = 600
        }
        restingUntil = Date().addingTimeInterval(rest)
    }

    /// A free sample from ElevenLabs.
    func sample(_ v: CloudVoice) async -> URL? {
        guard let preview = v.preview, let audio = try? await VoiceAPI.send(URLRequest(url: preview, timeoutInterval: 10)) else { return nil }
        let url = samples.appendingPathComponent("sample.mp3")
        return (try? audio.write(to: url, options: .atomic)).map { url }
    }

    /// Kokoro unloads itself when nobody's playing, and takes a few seconds to come back.
    func wake() {
        guard engine == .kokoro, Date() >= restingUntil, let r = request("Ready.", .pub) else { return }
        Task { _ = try? await VoiceAPI.send(r) }
    }

    // MARK: - Recording ahead

    /// Darts are being thrown: lines needed right now go first.
    func giveWay() { quietUntil = Date().addingTimeInterval(4) }

    func retry() {
        restingUntil = .distantPast
        if voices.isEmpty { connect() }
    }

    func pause() {
        batch?.cancel()
        batch = nil
        progress = nil
    }

    /// Records every line that can be known in advance. Kokoro is free, so it does every theme; ElevenLabs only this one.
    func prepare(for names: [String], theme: Theme, gentle: Bool) {
        pause()
        guard engine != .apple, request("", theme) != nil else { return }
        var wanted: [(text: String, about: [String], theme: Theme)] = []
        var seen = Set<String>()
        for t in [theme] + (engine == .kokoro ? Theme.all.filter { $0.id != theme.id } : []) {
            let lines = Set(names).sorted().flatMap { n in Commentator.remarks(naming: n, t.narrator, gentle: gentle).map { ($0, [n]) } }
                + Commentator.fixedRemarks(t.narrator, gentle: gentle).map { ($0, []) }
            for (text, about) in lines where seen.insert(label(t) + "\n" + text).inserted { wanted.append((text, about, t)) }
        }
        let total = wanted.count
        wanted.removeAll { store.has($0.text, voice: label($0.theme)) }
        guard !wanted.isEmpty else { return }
        progress = (total - wanted.count, total)
        batch = Task {
            for (n, line) in wanted.enumerated() {
                let before = failures
                while ready(line.text, theme: line.theme) == nil, failures < before + 3 {      // three strikes and it's skipped
                    while Date() < max(quietUntil, restingUntil) || !running.isEmpty {
                        try? await Task.sleep(nanoseconds: 200_000_000)
                        if Task.isCancelled { return }
                    }
                    if Task.isCancelled { return }
                    _ = await clip(line.text, about: line.about, theme: line.theme, within: 60)
                    if Task.isCancelled { return }
                }
                progress = (total - wanted.count + n + 1, total)
                if engine == .eleven, n % 20 == 19 { await countCredits() }
                if Task.isCancelled { return }
            }
            progress = nil
            await countCredits()
        }
    }

    func forget(_ name: String) {
        for (id, task) in running where id.contains(name) { task.cancel() }
        store.forget(name)
        bytes = store.bytes
    }

    func deleteClips() {
        pause()
        store.empty()
        bytes = 0
    }
}

/// Holds the ElevenLabs key, and nothing else.
private enum Keychain {
    private static let item: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "za.flightrisk",
        kSecAttrAccount as String: "elevenlabs",
    ]

    static func read() -> String? {
        var query = item
        query[kSecReturnData as String] = true
        var found: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess, let data = found as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func write(_ key: String) -> Bool {
        let gone = SecItemDelete(item as CFDictionary)
        if key.isEmpty { return gone == errSecSuccess || gone == errSecItemNotFound }
        var new = item
        new[kSecValueData as String] = Data(key.utf8)
        new[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(new as CFDictionary, nil) == errSecSuccess
    }
}
