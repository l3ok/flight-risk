// Signatures copied from FluidAudio 0.18.8.
import Foundation
public struct DownloadProgress: Sendable { public let fractionCompleted: Double }
public typealias ProgressHandler = @Sendable (DownloadProgress) -> Void
public enum KokoroAneVariant: Sendable { case english }
public enum KokoroAneVocoderPrecision: Sendable { case automatic, float16, float32 }
public enum MLComputeUnits: Sendable { case cpuOnly, cpuAndGPU, all, cpuAndNeuralEngine }    // really CoreML's
public struct KokoroAneComputeUnits: Sendable {
    public var vocoder: MLComputeUnits
    public static var `default`: KokoroAneComputeUnits { fatalError() }
}
public enum KokoroAneConstants { public static let englishVoices: [String] = [] }
public struct KokoroAneSynthesisResult: Sendable { public let samples: [Float]; public let sampleRate: Int }
public enum KokoroAneResourceDownloader {
    @discardableResult public static func ensureModels(variant: KokoroAneVariant = .english, directory: URL? = nil, additionalModelNames: Set<String> = [], progressHandler: ProgressHandler? = nil) async throws -> URL { fatalError() }
    @discardableResult public static func ensureVoicePack(_ voice: String, repoDirectory: URL, variant: KokoroAneVariant = .english) async throws -> URL { fatalError() }
}
public actor KokoroAneManager {
    public init(variant: KokoroAneVariant = .english, defaultVoice: String? = nil, directory: URL? = nil, computeUnits: KokoroAneComputeUnits = .default, vocoderPrecision: KokoroAneVocoderPrecision = .automatic) {}
    public func initialize(preloadVoices: Set<String>? = nil) async throws {}
    public func synthesizeDetailed(text: String, voice: String? = nil, speed: Float = 1) async throws -> KokoroAneSynthesisResult { fatalError() }
    public func cleanup() async {}
}
