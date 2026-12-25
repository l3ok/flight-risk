import AVFoundation
import UIKit

/// A voice the caller can use.
struct Speaker: Identifiable, Sendable {
    enum Kind: String, CaseIterable, Sendable { case proper = "Voices", silly = "Silly voices", retro = "Retro robots" }
    let id: String
    let name: String
    let language: String
    let accent: String
    /// How natural it sounds: 0 comes with the iPad, 1 and 2 are the bigger downloads.
    let quality: Int
    let kind: Kind

    /// Every English voice on this device, the most natural first. Slow the first time, so don't ask for it while drawing.
    static func all() -> [Speaker] {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("en") }.map { v in
            let region = v.language.split(separator: "-").last.map(String.init) ?? ""
            let place = Locale.current.localizedString(forRegionCode: region) ?? v.language
            let quality = v.quality == .default ? 0 : v.quality == .enhanced ? 1 : 2
            return Speaker(id: v.identifier, name: v.name, language: v.language, accent: place, quality: quality, kind: kind(v.identifier))
        }.sorted {
            $0.quality != $1.quality ? $0.quality > $1.quality : ($0.accent, $0.name) < ($1.accent, $1.name)
        }
    }

    private static func kind(_ id: String) -> Kind {
        if id.contains("eloquence") { return .retro }
        return id.contains("speech.synthesis.voice") ? .silly : .proper
    }
}

/// Effects, the spoken caller and haptics. The ambient session mixes with the user's music and obeys the mute switch.
final class SoundBoard {
    private var players: [String: AVAudioPlayer] = [:]
    private let synth = AVSpeechSynthesizer()
    private var clip: AVAudioPlayer?
    private var thunks = 0
    var voiceLevel: Float = 1
    /// Darts, taps and the like.
    var effectsLevel: Float = 1
    /// The airhorn, the trombone and the rest of the reactions.
    var buzzerLevel: Float = 1
    /// The best voice found for each theme's accent.
    private var casting: [String: AVSpeechSynthesisVoice] = [:]

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
    }

    /// Loads the sounds every turn needs, so the first dart isn't late.
    func warm(_ theme: String) {
        for name in ["thunk", "thunk2", "thunk3", "boing", "zap"] { player(name, theme)?.prepareToPlay() }
    }

    /// The theme's own version of a sound; the pub's have no prefix.
    private func player(_ name: String, _ theme: String) -> AVAudioPlayer? {
        let key = theme + "_" + name
        if players[key] == nil, let url = Files.url(key, "wav") ?? Files.url(name, "wav") {
            players[key] = try? AVAudioPlayer(contentsOf: url)
        }
        return players[key]
    }

    /// `after` waits a moment; `under` fades the sound down to make way for speech.
    func play(_ name: String, theme: String, after: TimeInterval = 0, under: Bool = false, buzzer: Bool = false) {
        var name = name
        if name == "thunk" {        // three takes in turn, or it sounds like a machine
            thunks = (thunks + 1) % 3
            name = ["thunk", "thunk2", "thunk3"][thunks]
        }
        guard let p = player(name, theme) else { return }
        p.stop()
        p.currentTime = 0
        let level = buzzer ? buzzerLevel : effectsLevel
        p.volume = level
        if after > 0 { p.play(atTime: p.deviceCurrentTime + after) } else { p.play() }
        if under { p.setVolume(0.3 * level, fadeDuration: 1.3) }
    }

    /// `speaker` is the id of a chosen voice; without one the theme casts its own.
    func say(_ text: String, speaker: String, theme: Theme, after: TimeInterval = 0) {
        stopTalking()
        let u = AVSpeechUtterance(string: text)
        if !speaker.isEmpty, let v = AVSpeechSynthesisVoice(identifier: speaker) {
            u.voice = v     // someone picked this one for how it sounds, so leave it alone
        } else {
            u.voice = voice(for: theme)
            u.pitchMultiplier = theme.pitch
            u.rate = theme.rate
        }
        u.preUtteranceDelay = after
        u.volume = voiceLevel
        synth.speak(u)
    }

    /// Plays a recorded line, or returns false if the file is no good.
    @discardableResult
    func play(clip url: URL, after: TimeInterval = 0) -> Bool {
        stopTalking()
        guard let p = try? AVAudioPlayer(contentsOf: url) else { return false }
        clip = p
        p.volume = voiceLevel
        return after > 0 ? p.play(atTime: p.deviceCurrentTime + after) : p.play()
    }

    func stopTalking() {
        synth.stopSpeaking(at: .immediate)
        clip?.stop()
        clip = nil
    }

    private func voice(for theme: Theme) -> AVSpeechSynthesisVoice? {
        if let hit = casting[theme.id] { return hit }
        let best = Speaker.all().first { $0.kind == .proper && $0.language == theme.accentCode }
        let v = best.flatMap { AVSpeechSynthesisVoice(identifier: $0.id) } ?? AVSpeechSynthesisVoice(language: theme.accentCode)
        casting[theme.id] = v
        return v
    }

    /// Voices may have been downloaded while the app was in the background.
    func recast() { casting = [:] }

    func hush() {
        stopTalking()
        for p in players.values where p.isPlaying { p.setVolume(0, fadeDuration: 0.15) }
    }

    @MainActor
    func buzz(strong: Bool) {
        UIImpactFeedbackGenerator(style: strong ? .heavy : .light).impactOccurred()
    }
}
