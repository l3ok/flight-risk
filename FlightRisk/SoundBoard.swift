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
        if players[name] == nil, let url = Bundle.main.url(forResource: name, withExtension: "wav") {
            players[name] = try? AVAudioPlayer(contentsOf: url)
        }
        players[name]?.currentTime = 0
        players[name]?.play()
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
