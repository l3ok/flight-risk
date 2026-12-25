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
            say(gerald.line(.greeting, narrator: theme.narrator, gentle: gentle))
            prepareVoices()
        }
    }
    var theme: Theme { Theme.named(themeID) }

    @AppStorage("sounds") var soundsOn = true
    @AppStorage("voice") var voiceOn = false
    /// The chosen voice, or empty to let each theme use its own.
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
    /// Makes lines with Kokoro or ElevenLabs.
    let booth: VoiceBooth
    /// Counts spoken lines, so one that arrives late can tell it's been overtaken.
    private var turnToTalk = 0
    private var settingsOpen = false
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
        booth.arrived = { [weak self] in self?.prepareVoices() }
        prepareVoices()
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
        prepareVoices()
        return p
    }

    func updatePlayer(_ p: Player) {
        let old = save.roster.first { $0.id == p.id }?.name
        save.update(p)
        persist()
        dropClips(of: old)
        prepareVoices()
    }

    /// Their records stay in the hall of fame.
    func deletePlayer(_ p: Player) {
        save.roster.removeAll { $0.id == p.id }
        persist()
        dropClips(of: p.name)
        prepareVoices()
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
        speak(gerald.line(.greeting, narrator: theme.narrator, gentle: gentle), names: [], after: 0)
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

    /// Speaks a line in the voice just picked.
    func audition(_ id: String) {
        speaker = id
        voiceOn = true
        audio.recast()
        turnToTalk += 1
        audio.say(gerald.line(.greeting, narrator: theme.narrator, gentle: gentle), speaker: id, theme: theme)
    }

    /// The same for a Kokoro or ElevenLabs voice.
    func audition(_ voice: CloudVoice?) {
        booth.choose(voice?.id ?? "")
        voiceOn = true
        turnToTalk += 1
        let ticket = turnToTalk
        audio.stopTalking()
        let line = gerald.line(.greeting, narrator: theme.narrator, gentle: gentle)
        Task {
            // ElevenLabs has free samples; no sense paying to hear one.
            let url = voice?.preview != nil ? await booth.sample(voice!) : await booth.clip(line, about: [], theme: theme, within: 20)
            if let url, ticket == turnToTalk { audio.play(clip: url) }
        }
    }

    /// Recording waits until the settings are closed, so trying out voices doesn't start a batch for each.
    func settingsOpened() {
        settingsOpen = true
        booth.pause()
    }

    func settingsClosed() {
        settingsOpen = false
        hush()
        prepareVoices()
    }

    func prepareVoices() {
        guard voiceOn, !settingsOpen else { return booth.pause() }
        booth.prepare(for: save.roster.map(\.name), theme: theme, gentle: gentle)
    }

    func hush() {
        turnToTalk += 1
        audio.hush()
    }

    /// A recording if there is one or it can be made in time, otherwise the Apple voice.
    private func speak(_ text: String, names: [String], after: TimeInterval) {
        turnToTalk += 1
        let ticket = turnToTalk, theme = self.theme
        audio.stopTalking()
        guard booth.engine != .apple else { return audio.say(text, speaker: speaker, theme: theme, after: after) }
        let live = booth.live
        if !live, let url = booth.ready(text, theme: theme), audio.play(clip: url, after: after) { return }
        let asked = Date()
        Task {
            let url = await booth.clip(text, about: names.filter { text.contains($0) }, theme: theme,
                                       within: after + (booth.ahead ? 1.4 : 6), fresh: live)
            guard ticket == turnToTalk else { return }      // still saved for next time
            let left = max(0, after - Date().timeIntervalSince(asked))
            if let url, audio.play(clip: url, after: left) { return }
            audio.say(text, speaker: speaker, theme: theme, after: left)
        }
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
        say(gerald.line(.start, name: players[0].name, narrator: theme.narrator, gentle: gentle))
        screen = .play
        hush()
        if voiceOn { booth.wake(theme) }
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
            booth.giveWay()
            // Leave the effect room for its punchline.
            let wait = soundsOn && effect != nil ? 0.9 : 0.25
            if let remark {
                speak(remark, names: names, after: wait)
            } else if turnEnded, m.config.kind != .killer, m.config.kind != .clock, let t = m.state.lastTurn {
                speak("\(names[thrower]), \(t.points)", names: names, after: wait)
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
        say(gerald.line(.undo, narrator: theme.narrator, gentle: gentle))
        hush()
        if soundsOn { audio.play("pop", theme: theme.id) }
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
