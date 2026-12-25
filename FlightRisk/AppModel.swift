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

    private var gerald = Commentator(seed: UInt64.random(in: 0 ... .max))
    private let audio = SoundBoard()
    private let file: URL

    init() {
        let testing = ProcessInfo.processInfo.arguments.contains("-uitest")
        let folder = testing ? FileManager.default.temporaryDirectory : URL.documentsDirectory
        file = folder.appendingPathComponent("flightrisk.json")
        if testing {
            try? FileManager.default.removeItem(at: file)
            for key in ["keypad", "speaker", "theme"] { UserDefaults.standard.removeObject(forKey: key) }
        }
        save = SaveData.load(from: file)
        let id = UserDefaults.standard.string(forKey: "theme") ?? Theme.pub.id
        themeID = id
        var teller = Commentator(seed: UInt64.random(in: 0 ... .max))
        quip = teller.line(.greeting, narrator: Theme.named(id).narrator,
                           gentle: UserDefaults.standard.bool(forKey: "gentle"))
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
        save.update(p)
        persist()
    }

    /// Their records stay in the hall of fame.
    func deletePlayer(_ p: Player) {
        save.roster.removeAll { $0.id == p.id }
        persist()
    }

    /// For the odd game that was only somebody testing the buttons.
    func strike(_ r: Record) {
        save.history.removeAll { $0.id == r.match }
        persist()
    }

    // MARK: - Voices

    /// Speaks a line in the voice just picked.
    func audition(_ id: String) {
        speaker = id
        voiceOn = true
        audio.recast()
        audio.say(gerald.line(.greeting, narrator: theme.narrator, gentle: gentle), speaker: id, theme: theme)
    }

    func hush() { audio.hush() }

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
        audio.hush()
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
            if let effect { audio.play(effect, theme: theme.id, after: entry == .pass ? 0 : 0.14, under: voiceOn) }
        }
        let stamps = theme.stamps
        if let word = events.compactMap({ stamps[$0.kind] }).first {
            splash = Splash(id: (splash?.id ?? 0) + 1, text: word)
        }
        if hapticsOn { audio.buzz(strong: events.contains { [.win, .bust, .maximum, .eliminated, .shanghai].contains($0.kind) }) }

        if voiceOn {
            // Leave the effect room for its punchline.
            let wait = soundsOn && effect != nil ? 0.9 : 0.25
            if let remark {
                audio.say(remark, speaker: speaker, theme: theme, after: wait)
            } else if turnEnded, m.config.kind != .killer, m.config.kind != .clock, let t = m.state.lastTurn {
                audio.say("\(names[thrower]), \(t.points)", speaker: speaker, theme: theme, after: wait)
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
        audio.hush()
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
