import FlightRiskCore
import SwiftUI
import UIKit

enum Screen { case home, setup, play }

enum Mood { case idle, happy, shocked, sad }

struct Splash: Equatable { let id: Int; let text: String }

@MainActor
final class AppModel: ObservableObject {
    @Published var screen = Screen.home { didSet { keepAwake() } }
    @Published private(set) var save: SaveData
    @Published private(set) var quip: String
    @Published private(set) var mood = Mood.idle
    /// Bumped on every remark so the mascot can wobble.
    @Published private(set) var quipCount = 0
    /// Where each dart was tapped, by its place in the match, in board radii from the bull.
    /// Darts from the keypad or an earlier launch aren't here; the board puts those mid-bed.
    @Published private(set) var taps: [Int: CGPoint] = [:]
    @Published private(set) var splash: Splash?
    @Published var themeID: String {
        didSet {
            UserDefaults.standard.set(themeID, forKey: "theme")
            let hello = gerald.line(.greeting, narrator: theme.narrator, gentle: gentle)
            say(hello)
            if voiceOn { speak(nil, host: hello) }
            }
    }
    var theme: Theme { Theme.named(themeID) }

    @AppStorage("sounds") var soundsOn = true
    @AppStorage("voice") var voiceOn = false
    /// The announcer's Apple voice, or empty for the usual one.
    @AppStorage("speaker") var speaker = ""
    @AppStorage("haptics") var hapticsOn = true
    @AppStorage("keypad") var keypad = false
    @AppStorage("gentle") var gentle = false
    /// How loud everything is, from 0 to 1.
    @AppStorage("voiceVolume") var voiceVolume = 1.0
    @AppStorage("effectsVolume") var effectsVolume = 1.0
    @AppStorage("buzzerVolume") var buzzerVolume = 1.0

    private var gerald = Commentator(seed: UInt64.random(in: 0 ... .max))
    private let audio = SoundBoard()
    /// Makes the announcer's lines with Kokoro.
    let booth: VoiceBooth
    /// Counts spoken lines, so one that arrives late can tell it's been overtaken.
    private var turnToTalk = 0
    private let file: URL

    init() {
        let testing = ProcessInfo.processInfo.arguments.contains("-uitest")
        let folder = testing ? FileManager.default.temporaryDirectory : URL.documentsDirectory
        file = folder.appendingPathComponent("flightrisk.json")
        if testing {
            try? FileManager.default.removeItem(at: file)
            for key in ["keypad", "speaker", "theme", "voice", "gentle", "voiceVolume", "effectsVolume", "buzzerVolume"] + VoiceBooth.settings { UserDefaults.standard.removeObject(forKey: key) }
        }
        booth = VoiceBooth(testing: testing)
        save = SaveData.load(from: file)
        let id = UserDefaults.standard.string(forKey: "theme") ?? Theme.pub.id
        themeID = id
        var teller = Commentator(seed: UInt64.random(in: 0 ... .max))
        quip = teller.line(.greeting, narrator: Theme.named(id).narrator,
                           gentle: UserDefaults.standard.bool(forKey: "gentle"))
        setLevels()
    }

    var match: Match? { save.match }
    var unfinished: Match? { save.match.flatMap { $0.state.isOver || !$0.canUndo ? nil : $0 } }

    /// The phone sits by the board during a game, so it mustn't lock.
    func keepAwake() { UIApplication.shared.isIdleTimerDisabled = screen == .play }

    private func persist() { try? save.write(to: file) }

    // MARK: - Players

    func addPlayer(name: String, avatar: String) -> Player {
        let p = Player(name: name, avatar: avatar)
        save.roster.append(p)
        persist()
        return p
    }

    func updatePlayer(_ p: Player) {
        let old = save.roster.first { $0.id == p.id }?.name
        save.update(p)
        persist()
        dropClips(of: old)
    }

    /// Their records stay in the hall of fame.
    func deletePlayer(_ p: Player) {
        save.roster.removeAll { $0.id == p.id }
        persist()
        dropClips(of: p.name)
    }

    /// Unless someone else goes by the same name.
    private func dropClips(of name: String?) {
        if let name, !save.roster.contains(where: { $0.name == name }) { booth.forget(name) }
    }

    /// For the odd game that was only somebody testing the buttons.
    func strike(_ r: Record) {
        save.history.removeAll { $0.id == r.match }
        persist()
    }

    // MARK: - Volume

    private func setLevels() {
        audio.voiceLevel = Float(voiceVolume)
        audio.effectsLevel = Float(effectsVolume)
        audio.buzzerLevel = Float(buzzerVolume)
    }

    /// Lets people hear the level they've just set.
    func tryVoiceVolume() {
        setLevels()
        speak("Volume, \(Int((voiceVolume * 100).rounded())).", host: gerald.line(.greeting, narrator: theme.narrator, gentle: gentle))
    }

    func tryEffectsVolume() {
        setLevels()
        audio.play("thunk", theme: theme.id)
    }

    func tryBuzzerVolume() {
        setLevels()
        audio.play("airhorn", theme: theme.id, buzzer: true)
    }

    // MARK: - Voices

    /// A name and a score, which is what the announcer is for.
    private static let sample = "Player one, 140. Player two needs 32."

    /// Tries out the Apple voice just picked.
    func audition(_ id: String) {
        speaker = id
        voiceOn = true
        audio.recast()
        speak(Self.sample)
    }

    /// The same for a Kokoro voice, which may have to be downloaded first.
    func audition(_ voice: KokoroVoice) {
        booth.choose(voice.id)
        voiceOn = true
        speak(Self.sample, patience: 20)
    }

    func hush() {
        turnToTalk += 1
        audio.hush()
    }

    /// The announcer calls `call`, then the theme's host says `host` in his own voice.
    private func speak(_ call: String?, host: String? = nil, names: [String] = [], after: TimeInterval = 0, patience: TimeInterval = 6) {
        turnToTalk += 1
        let ticket = turnToTalk, narrator = theme.narrator
        audio.stopTalking()
        Task {
            if let call {
                guard await announce(call, names: names, after: after, patience: patience, ticket: ticket) else { return }
            }
            guard let host else { return }
            let wait = call == nil ? after : 0
            // Without a recording the announcer reads it out instead.
            if let url = Files.url(MC.clip(host, narrator), "mp3"), audio.play(clip: url, after: wait) { return }
            _ = await announce(host, names: [], after: wait, patience: patience, ticket: ticket)
        }
    }

    /// Returns once it's been said, or false if something newer has taken over.
    private func announce(_ text: String, names: [String], after: TimeInterval, patience: TimeInterval, ticket: Int) async -> Bool {
        let asked = Date()
        let url = booth.engine == .apple ? nil
            : await booth.clip(text, about: names.filter { text.contains($0) }, within: after + patience)
        guard ticket == turnToTalk else { return false }      // still saved for next time
        let left = max(0, after - Date().timeIntervalSince(asked))
        if url.map({ audio.play(clip: $0, after: left) }) != true { audio.say(text, speaker: speaker, after: left) }
        // The Apple voice takes a moment to admit that it's speaking.
        let least = Date().addingTimeInterval(left + 0.3), most = Date().addingTimeInterval(left + 15)
        while Date() < least || (audio.talking && Date() < most) {
            try? await Task.sleep(nanoseconds: 40_000_000)
            guard ticket == turnToTalk else { return false }
        }
        return true
    }

    // MARK: - Playing

    func start(_ config: GameConfig, players: [Player]) {
        var config = config
        config.killerNumbers = []       // every Killer game draws new numbers
        save.sync(Match(config: config, players: players))
        persist()
        mood = .happy
        splash = nil
        taps = [:]
        let opening = gerald.line(.start, name: players[0].name, narrator: theme.narrator, gentle: gentle)
        say(opening)
        screen = .play
        hush()
        if voiceOn {
            booth.wake()
            if MC.of(theme.narrator) != nil {
                speak("\(players[0].name) to throw first.", host: opening, names: [players[0].name], after: 0.4)
            }
        }
        if soundsOn {
            audio.warm(theme.id)
            audio.play("pop", theme: theme.id)
        }
    }

    /// Same game and crew, with the next person throwing first.
    func rematch() {
        guard let m = match else { return }
        start(m.config, players: Array(m.players.dropFirst()) + Array(m.players.prefix(1)))
    }

    /// The only way a dart gets into the game.
    func record(_ entry: Entry, at tap: CGPoint? = nil) {
        guard var m = save.match, !m.state.isOver else { return }
        taps[m.entries.count] = tap
        let thrower = m.state.current
        let names = m.players.map(\.name)
        let events = m.record(entry)
        save.sync(m)
        persist()

        let turnEnded = m.state.isOver || m.state.turnDarts.isEmpty
        let remark = gerald.remark(events, names: names, narrator: theme.narrator, gentle: gentle)
        if let remark { say(remark) }
        mood = Self.mood(for: events.first?.kind)

        let effect = Self.sound(for: events.first?.kind)
        if soundsOn {
            if case .dart(let d) = entry { audio.play(d.isMiss ? "boing" : "thunk", theme: theme.id) }
            // The dart lands first, then the world reacts.
            if let effect { audio.play(effect, theme: theme.id, after: entry == .pass ? 0 : 0.14, under: voiceOn, buzzer: true) }
        }
        let stamps = theme.stamps
        if let word = events.compactMap({ stamps[$0.kind] }).first {
            splash = Splash(id: (splash?.id ?? 0) + 1, text: word)
        }
        if hapticsOn { audio.buzz(strong: events.contains { [.win, .bust, .maximum, .eliminated, .shanghai].contains($0.kind) }) }

        if voiceOn {
            // Leave the effect room for its punchline.
            let wait = soundsOn && effect != nil ? 0.9 : 0.25
            let scored = turnEnded && m.config.kind != .killer && m.config.kind != .clock ? m.state.lastTurn : nil
            if MC.of(theme.narrator) != nil {
                let call = Announcer.call(events, names: names, turn: scored)
                if call != nil || remark != nil { speak(call, host: remark, names: names, after: wait) }
            } else if let remark {
                speak(remark, names: names, after: wait)
            } else if let scored {
                speak("\(names[thrower]), \(scored.points)", names: names, after: wait)
            }
        }
    }

    func undo() {
        guard var m = save.match, m.canUndo else { return }
        m.undo()
        taps[m.entries.count] = nil
        save.sync(m)
        persist()
        mood = .shocked
        splash = nil
        let excuse = gerald.line(.undo, narrator: theme.narrator, gentle: gentle)
        say(excuse)
        hush()
        if soundsOn { audio.play("pop", theme: theme.id) }
        if voiceOn, MC.of(theme.narrator) != nil { speak(nil, host: excuse, after: 0.2) }
    }

    func clearSplash(_ id: Int) {
        if splash?.id == id { splash = nil }
    }

    /// Someone is taking their time.
    func dawdle() {
        guard let m = save.match, !m.state.isOver, screen == .play else { return }
        mood = .idle
        say(gerald.line(.idle, name: m.players[m.state.current].name, narrator: theme.narrator, gentle: gentle))
    }

    private func say(_ text: String) {
        quip = text
        quipCount += 1
    }

    private static func mood(for kind: EventKind?) -> Mood {
        switch kind {
        case .win, .shanghai, .maximum, .bigTurn, .closed, .opened: return .happy
        case .bullseye, .eliminated, .selfHit, .lifeTaken, .becameKiller, .leadChange, .treble: return .shocked
        case .bust, .halved, .awfulTurn, .threeMisses, .miss, .missedCheckout, .dud: return .sad
        case .draw, nil: return .idle
        }
    }

    private static func sound(for kind: EventKind?) -> String? {
        switch kind {
        case .win, .shanghai: return "fanfare"
        case .maximum, .bigTurn: return "airhorn"
        case .bullseye: return "ding"
        case .treble, .closed, .opened: return "zap"
        case .bust, .halved, .selfHit: return "trombone"
        case .threeMisses, .missedCheckout: return "groan"
        case .awfulTurn, .dud: return "quack"
        case .eliminated, .lifeTaken, .becameKiller: return "doom"
        case .draw, .leadChange, .miss, nil: return nil
        }
    }
}
