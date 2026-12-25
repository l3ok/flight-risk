import FlightRiskCore
import SwiftUI

struct HomeView: View {
    @State private var showSettings = false
    @State private var showHall = false

    var body: some View {
        Adaptive {
            GeometryReader { geo in
                HStack(alignment: .bottom, spacing: 36) {
                    VStack(alignment: .leading, spacing: 0) {
                        Logo(size: min(118, geo.size.width * 0.105))
                        Spacer(minLength: 10)
                        HomeGreeting(face: min(300, geo.size.height * 0.4))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .trailing, spacing: 16) {
                        icons
                        Spacer(minLength: 0)
                        ThemePicker(height: min(124, geo.size.height * 0.165))
                        HomeButtons()
                    }
                    .frame(width: geo.size.width * 0.45)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        } tall: {
            VStack(spacing: 16) {
                HStack(alignment: .top) {
                    Logo(size: 66)
                    Spacer()
                    icons
                }
                Spacer(minLength: 0)
                HomeGreeting(face: 150)
                Spacer(minLength: 0)
                ThemePicker(height: 92)
                HomeButtons()
            }
            .frame(maxWidth: 600)
            .padding(20)
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .fullScreenCover(isPresented: $showHall) { HallOfFameView() }   // room for the games side by side
    }

    private var icons: some View {
        HStack(spacing: 10) {
            Button { showHall = true } label: { Image(systemName: "trophy.fill") }
                .buttonStyle(GhostButtonStyle(width: 56, height: 50))
                .accessibilityLabel("Hall of fame")
            Button { showSettings = true } label: { Image(systemName: "gearshape.fill") }
                .buttonStyle(GhostButtonStyle(width: 56, height: 50))
                .accessibilityLabel("Settings")
        }
    }
}

private struct HomeGreeting: View {
    let face: CGFloat
    @EnvironmentObject var model: AppModel

    var body: some View {
        HStack(spacing: 18) {
            Host(mood: .happy, beat: model.quipCount).frame(width: face, height: face)
            SpeechBubble(text: model.quip, size: 21)
        }
    }
}

private struct Logo: View {
    let size: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        Text("FLIGHT\nRISK")
            .titleFont(size, theme)
            .lineLimit(2)
            .minimumScaleFactor(0.5)
            .foregroundStyle(theme.sun)
            .shadow(color: theme.tomato, radius: 0, x: 0, y: size * 0.045)
            .shadow(color: .black.opacity(0.5), radius: 12, y: 10)
            .accessibilityLabel("Flight Risk")
    }
}

private struct HomeButtons: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 14) {
            if let m = model.unfinished {
                Button("Resume \(m.config.kind.title)") { model.screen = .play }
                    .buttonStyle(BigButtonStyle(tone: .go, height: 60))
            }
            Button("NEW GAME") { model.screen = .setup }
                .buttonStyle(BigButtonStyle(height: 84))
                .accessibilityLabel("New game")
        }
    }
}

/// Four worlds, one tap apart.
struct ThemePicker: View {
    var height: CGFloat = 100
    @EnvironmentObject var model: AppModel

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
            ForEach(Theme.all) { t in
                Button { model.themeID = t.id } label: {
                    ThemeCard(theme: t, height: height, chosen: model.themeID == t.id)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.name)
                .accessibilityIdentifier("theme-\(t.id)")
            }
        }
    }
}

private struct ThemeCard: View {
    let theme: Theme
    let height: CGFloat
    let chosen: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14)
        // The colour sets the size; the art fills it without pushing the grid around.
        theme.plum
            .frame(height: height)
            .overlay {
                if let art = Files.image("\(theme.id)_thumb", "jpg") {
                    Image(uiImage: art).resizable().scaledToFill()
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if let face = Files.image("\(theme.id)_idle", "png") {
                    Image(uiImage: face).resizable().scaledToFit().frame(height: height * 0.68).padding(.trailing, 4)
                }
            }
            .overlay(alignment: .bottomLeading) {
                Text(theme.name)
                    .titleFont(18, theme)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(Color.white)
                    .shadow(color: .black, radius: 3)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(LinearGradient(colors: [Color.black.opacity(0), Color.black.opacity(0.75)], startPoint: .top, endPoint: .bottom))
            }
            .clipShape(shape)
            .overlay(shape.stroke(chosen ? theme.sun : Color.white.opacity(0.35), lineWidth: chosen ? 4 : 2))
            .overlay(alignment: .topLeading) {
                if chosen {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(theme.sun)
                        .shadow(color: .black, radius: 3)
                        .padding(8)
                }
            }
            .contentShape(shape)
    }
}

/// Gives a system list or form the theme's colours.
private struct ThemedSheet: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(theme.background.ignoresSafeArea())
            .foregroundStyle(theme.cream)
            .tint(theme.sun)
    }
}

private struct SheetHeading: View {
    let text: String
    @Environment(\.theme) private var theme

    init(_ text: String) { self.text = text }

    var body: some View { Text(text).titleFont(20, theme).foregroundStyle(theme.sun).textCase(nil) }
}

struct SettingsView: View {
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ThemePicker()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                } header: { SheetHeading("Theme") }
                Section {
                    Toggle("Go easy on us", isOn: model.$gentle)
                } header: { SheetHeading("Banter") }
                .listRowBackground(theme.ink.opacity(0.55))
                Section {
                    Toggle("Sound effects", isOn: model.$soundsOn)
                    Toggle("Buzzes", isOn: model.$hapticsOn)
                } header: { SheetHeading("Noise") } footer: {
                    Text("Sounds follow the ringer switch and play alongside your music.").foregroundStyle(theme.cream.opacity(0.8))
                }
                .listRowBackground(theme.ink.opacity(0.55))
                VoiceSections()
            }
            .modifier(ThemedSheet())
            .navigationTitle("Settings")
            .toolbar { Button("Done") { dismiss() } }
            .onDisappear { model.hush() }
        }
    }
}

/// Who reads the scores and insults out loud. Tapping one makes it speak.
private struct VoiceSections: View {
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel
    @State private var speakers: [Speaker] = []

    var body: some View {
        Section {
            Toggle("Read the heckling out loud", isOn: model.$voiceOn)
            row(id: "", name: "Match the theme", detail: "\(theme.host) and friends")
        } header: { SheetHeading("Voice") } footer: {
            Text("Tap a voice to hear it. For far more natural ones, download an Enhanced or Premium English voice in the iPad's Settings, under Accessibility, then Read & Speak (or Spoken Content), then Voices. It will turn up here.")
                .foregroundStyle(theme.cream.opacity(0.8))
        }
        .listRowBackground(theme.ink.opacity(0.55))
        .task { speakers = await Task.detached { Speaker.all() }.value }
        ForEach(Speaker.Kind.allCases, id: \.self) { kind in
            let some = speakers.filter { $0.kind == kind }
            if !some.isEmpty {
                Section {
                    ForEach(some) { s in
                        row(id: s.id, name: s.name, detail: s.accent + ["", ", enhanced", ", premium"][s.quality])
                    }
                } header: { SheetHeading(kind.rawValue) }
                .listRowBackground(theme.ink.opacity(0.55))
            }
        }
    }

    private func row(id: String, name: String, detail: String) -> some View {
        let chosen = model.speaker == id
        return Button { model.audition(id) } label: {
            HStack {
                Image(systemName: chosen ? "checkmark.circle.fill" : "speaker.wave.2.fill")
                    .foregroundStyle(chosen ? theme.sun : theme.cream.opacity(0.5))
                    .frame(width: 30)
                Text(name).font(.body.weight(.bold))
                Spacer()
                Text(detail).font(.subheadline).opacity(0.75)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id.isEmpty ? "voice-theme" : "voice-\(id)")
    }
}

/// The three best performances at every game.
struct HallOfFameView: View {
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let tables = model.save.hallOfFame()
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 16, alignment: .top)], spacing: 16) {
                    ForEach(GameKind.allCases) { kind in
                        GameRecords(kind: kind, tables: tables.filter { $0.kind == kind })
                    }
                }
                Text("Races count the darts it took to win, the rest count points. Hold a record to strike it off.")
                    .font(.footnote.weight(.semibold))
                    .opacity(0.8)
                    .padding(.top, 8)
            }
            .padding(.horizontal, 18)
            .modifier(ThemedSheet())
            .navigationTitle("Hall of fame")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}

private struct GameRecords: View {
    let kind: GameKind
    let tables: [RecordTable]
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                if let art = Files.image("game_\(kind.rawValue)", "png") {
                    Image(uiImage: art).resizable().scaledToFit().frame(width: 44, height: 44)
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(kind.title).titleFont(23, theme).foregroundStyle(theme.accent)
                    Text(kind.isRace ? "Fewest darts to win" : "Highest score").font(.caption.weight(.bold)).opacity(0.75)
                }
            }
            if tables.isEmpty {
                Text("No records yet. Shocking.").font(.subheadline.weight(.semibold)).opacity(0.7).padding(.vertical, 6)
            }
            ForEach(tables) { t in
                Text(t.variant).font(.subheadline.weight(.heavy)).opacity(0.85).padding(.top, 2)
                ForEach(Array(t.records.enumerated()), id: \.element.id) { place, r in row(place, r) }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }

    private func row(_ place: Int, _ r: Record) -> some View {
        HStack(spacing: 8) {
            Text(["🥇", "🥈", "🥉"][min(place, 2)]).font(.title2)
            Text(r.player.avatar).font(.title2)
            VStack(alignment: .leading, spacing: 0) {
                Text(r.player.name).font(.headline.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6)
                Text(r.date, style: .date).font(.caption).opacity(0.7)
            }
            Spacer()
            Text(String(r.value)).font(.system(size: 28, weight: .black, design: .rounded)).monospacedDigit()
        }
        .contentShape(Rectangle())
        .contextMenu {
            Button("Strike it off", role: .destructive) { model.strike(r) }
        }
        .accessibilityElement(children: .combine)
    }
}
