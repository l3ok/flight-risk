import FlightRiskCore
import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject var model: AppModel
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
                        ThemePicker(height: min(124, geo.size.height * 0.165), rows: 2)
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
                ThemePicker(height: 60)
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
            if model.clubs.server != nil {
                Button { model.clubs.isOpen = true } label: { Image(systemName: "person.3.fill") }
                    .buttonStyle(GhostButtonStyle(width: 56, height: 50))
                    .accessibilityLabel("Clubs")
            }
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
            .shadow(color: theme.ink, radius: 2)       // an outline, for the busier scenes
            .shadow(color: theme.ink.opacity(0.7), radius: 5)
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

/// Every world, one tap away.
struct ThemePicker: View {
    var height: CGFloat = 100
    var rows = 3
    @EnvironmentObject var model: AppModel

    var body: some View {
        let all = Theme.all
        VStack(spacing: 12) {
            ForEach(0..<rows, id: \.self) { row in
                // Shared out so that no row has a gap.
                HStack(spacing: 12) {
                    ForEach(all[(all.count * row / rows)..<(all.count * (row + 1) / rows)]) { card($0) }
                }
            }
        }
    }

    private func card(_ t: Theme) -> some View {
        Button { model.themeID = t.id } label: {
            ThemeCard(theme: t, height: height, chosen: model.themeID == t.id)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(t.name)
        .accessibilityIdentifier("theme-\(t.id)")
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
                    .minimumScaleFactor(0.5)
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
struct ThemedSheet: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(theme.background.ignoresSafeArea())
            .foregroundStyle(theme.cream)
            .tint(theme.sun)
    }
}

struct SheetHeading: View {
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
                    if model.soundsOn {
                        VolumeSlider(name: "Sound effects volume", icon: "target", level: model.$effectsVolume, done: model.tryEffectsVolume)
                        VolumeSlider(name: "Buzzers volume", icon: "megaphone.fill", level: model.$buzzerVolume, done: model.tryBuzzerVolume)
                    }
                    // iPads have nothing to buzz with.
                    if UIDevice.current.userInterfaceIdiom == .phone { Toggle("Vibration", isOn: model.$hapticsOn) }
                } header: { SheetHeading("Noise") } footer: {
                    Text("Sounds follow the ringer switch and play alongside your music.").foregroundStyle(theme.cream.opacity(0.8))
                }
                .listRowBackground(theme.ink.opacity(0.55))
                VoiceSections(booth: model.booth)
            }
            .modifier(ThemedSheet())
            .navigationTitle("Settings")
            .toolbar { Button("Done") { dismiss() } }
            .onDisappear { model.hush() }
        }
    }
}

/// Plays an example when let go.
struct VolumeSlider: View {
    let name: String
    let icon: String
    @Binding var level: Double
    let done: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(theme.sun).frame(width: 28)
            VStack(alignment: .leading, spacing: 0) {
                Text(name).font(.subheadline.weight(.semibold))
                Slider(value: $level, in: 0...1) { if !$0 { done() } }
                    .accessibilityLabel(name)
                    .accessibilityIdentifier(name)
            }
            Text("\(Int((level * 100).rounded()))%").monospacedDigit().frame(width: 52, alignment: .trailing)
        }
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
                        GameRecords(kind: kind, tables: tables.filter { $0.kind == kind }) { model.strike($0) }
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

struct GameRecords: View {
    let kind: GameKind
    let tables: [RecordTable]
    /// Nil if it isn't theirs to do.
    let strike: ((Record) -> Void)?
    @Environment(\.theme) private var theme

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
            if let strike { Button("Strike it off", role: .destructive) { strike(r) } }
        }
        .accessibilityElement(children: .combine)
    }
}
