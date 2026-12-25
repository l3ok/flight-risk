import FlightRiskCore
import SwiftUI

struct HomeView: View {
    @State private var showSettings = false
    @State private var showStats = false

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
        .sheet(isPresented: $showStats) { StatsView() }
    }

    private var icons: some View {
        HStack(spacing: 10) {
            Button { showStats = true } label: { Image(systemName: "trophy.fill") }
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
            .font(theme.title(size))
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
                    .font(theme.title(18))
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

    var body: some View { Text(text).font(theme.title(20)).foregroundStyle(theme.sun).textCase(nil) }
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
                    Toggle("Read the heckling out loud", isOn: model.$voiceOn)
                    Toggle("Buzzes", isOn: model.$hapticsOn)
                } header: { SheetHeading("Noise") } footer: {
                    Text("Sounds follow the ringer switch and play alongside your music.").foregroundStyle(theme.cream.opacity(0.8))
                }
                .listRowBackground(theme.ink.opacity(0.55))
            }
            .modifier(ThemedSheet())
            .navigationTitle("Settings")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}

struct StatsView: View {
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if model.save.history.isEmpty {
                    Text("No games finished yet. The hall is empty and echoey.").listRowBackground(theme.ink.opacity(0.55))
                } else {
                    Section {
                        ForEach(model.save.roster) { p in
                            let s = model.save.stats(for: p.id)
                            HStack {
                                Text("\(p.avatar) \(p.name)")
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text("\(s.won) won of \(s.played)").bold()
                                    if s.bestAverage > 0 {
                                        Text("best avg \(s.bestAverage, specifier: "%.1f")").font(.caption)
                                    }
                                }
                            }
                        }
                    } header: { SheetHeading("Players") }
                    .listRowBackground(theme.ink.opacity(0.55))
                    Section {
                        ForEach(model.save.history.prefix(30)) { r in
                            VStack(alignment: .leading) {
                                Text("\(r.kind.emoji) \(r.kind.title): \(Self.winners(r))").bold()
                                Text(r.date, style: .date).font(.caption)
                            }
                        }
                    } header: { SheetHeading("Recent games") }
                    .listRowBackground(theme.ink.opacity(0.55))
                }
            }
            .modifier(ThemedSheet())
            .navigationTitle("Hall of fame")
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    private static func winners(_ r: MatchResult) -> String {
        let names = r.players.filter { r.winners.contains($0.id) }.map(\.name).joined(separator: " & ")
        return r.winners.count > 1 ? "draw, \(names)" : "\(names) won"
    }
}
