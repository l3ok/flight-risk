import AVFoundation
import UIKit

/// Effects, the spoken caller and haptics. The ambient session mixes with the user's music and obeys the mute switch.
final class SoundBoard {
    private var players: [String: AVAudioPlayer] = [:]
    private let voice = AVSpeechSynthesizer()

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
    }

    /// Plays the theme's own version of a sound if it has one.
    func play(_ name: String, theme: String, if enabled: Bool) {
        guard enabled else { return }
        let key = theme + "_" + name
        if players[key] == nil, let url = Files.url(key, "wav") ?? Files.url(name, "wav") {
            players[key] = try? AVAudioPlayer(contentsOf: url)
        }
        players[key]?.currentTime = 0
        players[key]?.play()
    }

    func say(_ text: String, pitch: Float, rate: Float) {
        voice.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: "en-GB")
        u.pitchMultiplier = pitch
        u.rate = rate
        voice.speak(u)
    }

    @MainActor
    func buzz(strong: Bool) {
        UIImpactFeedbackGenerator(style: strong ? .heavy : .light).impactOccurred()
    }
}
