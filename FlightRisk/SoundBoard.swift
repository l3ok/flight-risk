import AVFoundation
import UIKit

/// Effects, the spoken caller and haptics. The ambient session mixes with the user's music and obeys the mute switch.
final class SoundBoard {
    private var players: [String: AVAudioPlayer] = [:]
    private let voice = AVSpeechSynthesizer()

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
    }

    func play(_ name: String, if enabled: Bool) {
        guard enabled else { return }
        if players[name] == nil, let url = Self.url(for: name) {
            players[name] = try? AVAudioPlayer(contentsOf: url)
        }
        players[name]?.currentTime = 0
        players[name]?.play()
    }

    /// Xcode puts the sounds in the app itself; Swift Playground may nest them in a resource bundle inside it.
    private static func url(for name: String) -> URL? {
        if let url = Bundle.main.url(forResource: name, withExtension: "wav") { return url }
        let nested = Bundle.main.urls(forResourcesWithExtension: "bundle", subdirectory: nil) ?? []
        return nested.lazy.compactMap { Bundle(url: $0)?.url(forResource: name, withExtension: "wav") }.first
    }

    func say(_ text: String) {
        voice.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: "en-GB")
        u.pitchMultiplier = 1.15
        voice.speak(u)
    }

    @MainActor
    func buzz(strong: Bool) {
        UIImpactFeedbackGenerator(style: strong ? .heavy : .light).impactOccurred()
    }
}
