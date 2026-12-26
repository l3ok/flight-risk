import Foundation
public class AVAudioPlayer { public init(contentsOf: URL) throws {}; public var currentTime = 0.0; public var volume: Float = 1; public var isPlaying: Bool { false }; public var deviceCurrentTime: TimeInterval { 0 }
    @discardableResult public func play() -> Bool { true }; @discardableResult public func play(atTime: TimeInterval) -> Bool { true }; @discardableResult public func prepareToPlay() -> Bool { true }
    public func stop() {}; public func setVolume(_ v: Float, fadeDuration: TimeInterval) {} }
public class AVAudioSession { public enum Category { case ambient }; public static func sharedInstance() -> AVAudioSession { AVAudioSession() }; public func setCategory(_ c: Category) throws {} }
public enum AVSpeechBoundary { case immediate }
public enum AVSpeechSynthesisVoiceQuality: Int { case `default` = 1, enhanced, premium }
public class AVSpeechSynthesizer { public init() {}; public var isSpeaking: Bool { false }; @discardableResult public func stopSpeaking(at: AVSpeechBoundary) -> Bool { true }; public func speak(_ u: AVSpeechUtterance) {} }
public class AVSpeechSynthesisVoice { public init?(language: String?) {}; public init?(identifier: String) {}; public class func speechVoices() -> [AVSpeechSynthesisVoice] { [] }
    public var language: String { "" }; public var identifier: String { "" }; public var name: String { "" }; public var quality: AVSpeechSynthesisVoiceQuality { .default } }
public class AVSpeechUtterance { public init(string: String) {}; public var voice: AVSpeechSynthesisVoice?; public var pitchMultiplier: Float = 1; public var rate: Float = 0; public var preUtteranceDelay: TimeInterval = 0; public var volume: Float = 1 }
public let AVFormatIDKey = "", AVSampleRateKey = "", AVNumberOfChannelsKey = "", AVEncoderBitRateKey = ""
public let kAudioFormatMPEG4AAC: UInt32 = 0
public typealias AVAudioFrameCount = UInt32
public class AVAudioFormat {}
public class AVAudioPCMBuffer { public init?(pcmFormat: AVAudioFormat, frameCapacity: AVAudioFrameCount) {}
    public var frameLength: AVAudioFrameCount = 0; public var floatChannelData: UnsafePointer<UnsafeMutablePointer<Float>>? { nil } }
public class AVAudioFile { public init(forWriting: URL, settings: [String: Any]) throws {}; public var processingFormat: AVAudioFormat { AVAudioFormat() }
    public func write(from: AVAudioPCMBuffer) throws {} }
