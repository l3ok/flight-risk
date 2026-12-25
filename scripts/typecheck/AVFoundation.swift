import Foundation
public class AVAudioPlayer { public init(contentsOf: URL) throws {}; public var currentTime = 0.0; @discardableResult public func play() -> Bool { true } }
public class AVAudioSession { public enum Category { case ambient }; public static func sharedInstance() -> AVAudioSession { AVAudioSession() }; public func setCategory(_ c: Category) throws {} }
public enum AVSpeechBoundary { case immediate }
public class AVSpeechSynthesizer { public init() {}; @discardableResult public func stopSpeaking(at: AVSpeechBoundary) -> Bool { true }; public func speak(_ u: AVSpeechUtterance) {} }
public class AVSpeechSynthesisVoice { public init?(language: String?) {} }
public class AVSpeechUtterance { public init(string: String) {}; public var voice: AVSpeechSynthesisVoice?; public var pitchMultiplier: Float = 1; public var rate: Float = 0 }
