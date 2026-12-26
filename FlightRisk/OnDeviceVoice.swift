import AVFoundation
import FlightRiskCore
import Foundation
#if canImport(FluidAudio)
import FluidAudio
#endif

/// Kokoro running on this device, by way of FluidAudio. The model is downloaded once and then needs no network.
///
/// Apple's machine-learning code has crashed on some versions of iOS 26 and 27 while running this model, and an app can't
/// catch that. So a note is left on disk while it works: finding one at launch means the last attempt never finished.
@MainActor
final class OnDeviceVoice {
    #if canImport(FluidAudio)
    /// Before iOS 26, Apple's code runs out of stack on any line over a second or so, and takes the app down with it.
    static var available: Bool {
        if #available(iOS 26, macOS 26, *) { return true }
        return false
    }
    #else
    static let available = false        // the no-Mac build for Swift Playground leaves FluidAudio out
    #endif

    private let folder: URL
    private var note: URL { folder.appendingPathComponent("working") }
    private var receipt: URL { folder.appendingPathComponent("complete") }
    private var atWork = 0
    /// The last attempt never finished, so nothing runs until someone says to try again.
    private(set) var crashed: Bool

    init(folder: URL) {
        self.folder = folder
        crashed = FileManager.default.fileExists(atPath: folder.appendingPathComponent("working").path)
    }

    /// The whole model arrived and has started up at least once.
    var installed: Bool { Self.available && FileManager.default.fileExists(atPath: receipt.path) }

    func forgive() {
        crashed = false
        clearNote()
    }

    /// Being closed by a person isn't a crash, so the note goes when the app leaves the screen.
    func clearNote() { try? FileManager.default.removeItem(at: note) }

    private func guarded<T>(_ work: () async throws -> T) async throws -> T {
        // A file and not the user defaults: those are written later, which is too late for a crash.
        try Data().write(to: note, options: .atomic)
        atWork += 1
        defer {
            atWork -= 1
            if atWork == 0 { clearNote() }
        }
        return try await work()
    }

    #if canImport(FluidAudio)
    private var manager: KokoroAneManager?

    /// American and British voices; the others were made for different languages.
    static var voices: [String] {
        KokoroAneConstants.englishVoices.filter { ["af", "am", "bf", "bm"].contains(String($0.prefix(2))) }
    }

    /// Fetches the model and `voices`, then starts it up, which is slow the first time.
    func install(voices: [String], progress: @escaping @Sendable (Double) -> Void) async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var place = folder
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? place.setResourceValues(values)
        let repo = try await KokoroAneResourceDownloader.ensureModels(variant: .english, directory: folder) {
            progress($0.fractionCompleted)
        }
        for v in voices { _ = try await KokoroAneResourceDownloader.ensureVoicePack(v, repoDirectory: repo) }
        progress(1)
        try Task.checkCancellation()
        try await guarded { _ = try await started() }
        try Data().write(to: receipt, options: .atomic)
    }

    private func started() async throws -> KokoroAneManager {
        if let manager { return manager }
        // The full-precision vocoder is only for passages over 16 seconds; no heckle is that long.
        // Getting the vocoder ready for the Neural Engine takes more memory than a 3 GB iPad allows an app (1,850 MB), and
        // iOS then closes it. The CPU needs far less.
        var units = KokoroAneComputeUnits.default
        units.vocoder = .cpuOnly
        let m = KokoroAneManager(directory: folder, computeUnits: units, vocoderPrecision: .float16)
        try await m.initialize()
        manager = m
        return m
    }

    /// One line as an M4A file.
    func speak(_ text: String, voice: String, speed: Double) async throws -> Data {
        guard !crashed else { throw VoiceError.local(Self.crashNews) }
        let said = try await guarded { try await started().synthesizeDetailed(text: text, voice: voice, speed: Float(speed)) }
        try Task.checkCancellation()
        let rate = Double(said.sampleRate)
        return try await Task.detached { try Self.pack(said.samples, rate: rate) }.value
    }

    func unload() {
        guard let m = manager else { return }
        manager = nil
        Task { await m.cleanup() }
    }
    #else
    static let voices: [String] = []
    func install(voices: [String], progress: @escaping @Sendable (Double) -> Void) async throws {}
    func speak(_ text: String, voice: String, speed: Double) async throws -> Data { throw VoiceError.local("Not in this version.") }
    func unload() {}
    #endif

    func delete() {
        unload()
        try? FileManager.default.removeItem(at: folder)
        crashed = false
    }

    static let crashNews = "The app closed while Kokoro was working, so it's been stopped. If you closed it yourself, just try again. If it keeps happening, Kokoro doesn't get on with this version of iOS: use another voice."

    static let setupCrashNews = "The app closed while Kokoro was being set up. If you closed it yourself, just try again. If it keeps happening, this device can't run Kokoro: use another voice."

    /// Levels a line out like the Kokoro server does, and squeezes it to about a tenth of the size.
    nonisolated static func pack(_ samples: [Float], rate: Double) throws -> Data {
        let peak = samples.reduce(0) { max($0, abs($1)) }
        guard peak > 0, peak.isFinite else { throw VoiceError.local("Kokoro didn't say anything.") }
        let gain = 0.89 / peak
        let out = samples.map { $0 * gain } + [Float](repeating: 0, count: Int(rate * 0.08))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".m4a")
        defer { try? FileManager.default.removeItem(at: url) }
        try write(out, rate: rate, to: url)
        return try Data(contentsOf: url)
    }

    /// On its own because the file is only finished once `file` is gone.
    nonisolated private static func write(_ samples: [Float], rate: Double, to url: URL) throws {
        let file = try AVAudioFile(forWriting: url, settings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: rate, AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 48_000,
        ])
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else { throw VoiceError.local("Couldn't save the recording.") }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        for (i, s) in samples.enumerated() { channel[i] = s }
        try file.write(from: buffer)
    }
}
