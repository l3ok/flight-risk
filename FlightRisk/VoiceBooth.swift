import FlightRiskCore
import SwiftUI

/// Looks after the announcer's Kokoro voice. Each line is made the first time it's needed, then kept and reused.
@MainActor
final class VoiceBooth: ObservableObject {
    /// Everything stored in the defaults, for the UI tests to clear.
    static let settings = ["engine", "kokoroVoice"]
    private static let usual = "bm_george"

    @Published private(set) var engine: VoiceEngine
    @Published private(set) var chosen: String
    /// What went wrong, or nil while all is well.
    @Published private(set) var trouble: String?
    @Published private(set) var bytes = 0
    /// How long the last line took to make, in seconds.
    @Published private(set) var lastTook: Double?
    /// Whether the model is here, and how far along it is if it's on its way.
    @Published private(set) var installed = false
    @Published private(set) var download: Double?
    @Published private(set) var crashed = false

    private var store: ClipStore
    private let device: OnDeviceVoice
    private var installing: Task<Void, Never>?
    private var onScreen = true
    private var running: [String: Task<Void, Never>] = [:]
    /// After a failure there's no point asking again for a while.
    private var restingUntil = Date.distantPast

    init(testing: Bool) {
        let d = UserDefaults.standard
        engine = VoiceEngine(rawValue: d.string(forKey: "engine") ?? "") ?? .apple
        let voice = d.string(forKey: "kokoroVoice") ?? ""
        chosen = voice.isEmpty ? Self.usual : voice
        var folder = testing ? FileManager.default.temporaryDirectory
            : FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        device = OnDeviceVoice(folder: folder.appendingPathComponent("Kokoro"))
        folder.appendPathComponent("Voices")
        if testing { try? FileManager.default.removeItem(at: folder) }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? folder.setResourceValues(values)
        store = ClipStore(folder: folder)
        bytes = store.bytes
        installed = device.installed
        crashed = device.crashed
        if engine == .device && !OnDeviceVoice.available { engine = .apple }
    }

    var voices: [KokoroVoice] { installed ? KokoroVoice.named(OnDeviceVoice.voices) : [] }

    // MARK: - Settings

    func use(_ e: VoiceEngine) {
        guard e != engine else { return }
        if e != .device { device.unload() }
        engine = e
        lastTook = nil
        trouble = nil
        restingUntil = .distantPast
        UserDefaults.standard.set(e.rawValue, forKey: "engine")
    }

    func choose(_ id: String) {
        chosen = id
        UserDefaults.standard.set(id, forKey: "kokoroVoice")
        restingUntil = .distantPast     // a new voice may work where the last one didn't
    }

    func install() {
        guard installing == nil else { return }
        trouble = nil
        download = 0
        installing = Task {
            do {
                try await device.install(voices: [chosen]) { part in
                    Task { @MainActor in if self.download != nil { self.download = part } }
                }
            } catch {
                if !Task.isCancelled { trouble = "That didn't work: \(error.localizedDescription)" }
            }
            installing = nil
            download = nil
            installed = device.installed
        }
    }

    func cancelInstall() { installing?.cancel() }

    func removeDevice() {
        running.values.forEach { $0.cancel() }
        device.delete()
        installed = false
        crashed = false
    }

    /// After a crash, when someone wants to give it another go.
    func forgive() {
        device.forgive()
        crashed = false
        restingUntil = .distantPast
    }

    /// The app is leaving the screen, where Kokoro isn't allowed to work.
    func leave() {
        onScreen = false
        device.clearNote()
    }

    func comeBack() {
        onScreen = true
        restingUntil = .distantPast
    }

    // MARK: - Lines

    func ready(_ text: String) -> URL? { store.clip(text, voice: label) }

    /// What clips are filed under.
    private var label: String { "device \(chosen) 1.0" }

    /// Has a line made if need be, and waits up to `within` for it. A slow one still gets saved.
    func clip(_ text: String, about names: [String], within: TimeInterval) async -> URL? {
        if let url = ready(text) { return url }
        guard Date() >= restingUntil, installed, !crashed, onScreen else { return nil }
        let id = label + "\n" + text, voice = label
        if running[id] == nil {
            running[id] = Task {
                await make(text, about: names)
                running[id] = nil
            }
        }
        let end = Date().addingTimeInterval(within)
        while Date() < end, running[id] != nil { try? await Task.sleep(nanoseconds: 50_000_000) }
        return store.clip(text, voice: voice)
    }

    private func make(_ text: String, about names: [String]) async {
        let start = Date(), voice = label
        do {
            let audio = try await device.speak(text, voice: chosen, speed: 1)
            lastTook = Date().timeIntervalSince(start)
            try store.save(audio, text, voice: voice, about: names)
            bytes = store.bytes
            trouble = nil
        } catch is CancellationError {
        } catch {
            trouble = (error as? VoiceError)?.message ?? "Kokoro had trouble: \(error.localizedDescription)"
            restingUntil = Date().addingTimeInterval(2)
        }
    }

    /// Kokoro needs a few seconds to start up, so that's best done before the first dart.
    func wake() {
        guard engine == .device, installed, !crashed, onScreen, Date() >= restingUntil else { return }
        Task { _ = try? await device.speak("Ready.", voice: chosen, speed: 1) }
    }

    func forget(_ name: String) {
        for (id, task) in running where id.contains(name) { task.cancel() }
        store.forget(name)
        bytes = store.bytes
    }

    func deleteClips() {
        store.empty()
        bytes = 0
    }
}
