import FlightRiskCore
import SwiftUI

struct HomeView: View {
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel
    @State private var showSettings = false
    @State private var showStats = false

    var body: some View {
        Adaptive {
            HStack(spacing: 48) {
                VStack(spacing: 24) {
                    title
                    Host(mood: .happy).frame(maxWidth: 260)
                }
                VStack(spacing: 18) {
                    SpeechBubble(text: model.quip)
                    ThemePicker()
                    buttons
                }
                .frame(maxWidth: 420)
            }
            .padding(32)
        } tall: {
            VStack(spacing: 18) {
                Spacer()
                title
                Host(mood: .happy).frame(maxWidth: 170)
                SpeechBubble(text: model.quip)
                Spacer()
                ThemePicker()
                buttons
            }
            .frame(maxWidth: 560)
            .padding(20)
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sheet(isPresented: $showStats) { StatsView() }
    }

    private var title: some View {
        Text("FLIGHT\nRISK")
            .font(theme.title(62))
            .multilineTextAlignment(.center)
            .lineSpacing(-8)
            .foregroundStyle(theme.sun)
            .shadow(color: theme.tomato, radius: 0, x: 5, y: 5)
            .rotationEffect(.degrees(-4))
    }

    @ViewBuilder private var buttons: some View {
        if let m = model.unfinished {
            Button("Resume \(m.config.kind.title)") { model.screen = .play }
                .buttonStyle(BigButtonStyle(tone: .go))
        }
        Button("New game") { model.screen = .setup }
            .buttonStyle(BigButtonStyle())
        HStack(spacing: 14) {
            Button("Hall of fame") { showStats = true }
                .buttonStyle(BigButtonStyle(tone: .info))
            Button("Settings") { showSettings = true }
                .buttonStyle(BigButtonStyle(tone: .plain))
        }
    }
}

/// Four worlds, one tap apart.
struct ThemePicker: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        HStack(spacing: 10) {
            ForEach(Theme.all) { t in
                Button {
                    model.themeID = t.id
                } label: {
                    VStack(spacing: 2) {
                        thumbnail(t)
                        Text(t.name).font(.caption2.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .padding(6)
                    .frame(maxWidth: .infinity)
                    .background(t.plum, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(model.themeID == t.id ? t.sun : t.ink,
                                                                       lineWidth: model.themeID == t.id ? 4 : 2))
                }
                .buttonStyle(.plain)
                .foregroundStyle(t.cream)
                .accessibilityIdentifier("theme-\(t.id)")
            }
        }
    }

    @ViewBuilder private func thumbnail(_ t: Theme) -> some View {
        if let art = Files.image("\(t.id)_idle", "png") {
            Image(uiImage: art).resizable().aspectRatio(1, contentMode: .fit).frame(maxHeight: 54)
        } else {
            Text(t.pin).font(.title)
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Theme") {
                    Picker("Theme", selection: $model.themeID) {
                        ForEach(Theme.all) { Text("\($0.name), with \($0.host)").tag($0.id) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section("Banter") {
                    Toggle("Go easy on us", isOn: model.$gentle)
                }
                Section("Noise") {
                    Toggle("Sound effects", isOn: model.$soundsOn)
                    Toggle("Read the heckling out loud", isOn: model.$voiceOn)
                    Toggle("Buzzes", isOn: model.$hapticsOn)
                }
                Section {
                    Text("Sounds follow the ringer switch and play alongside your music.")
                        .font(.footnote)
                }
            }
            .navigationTitle("Settings")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}

struct StatsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if model.save.history.isEmpty {
                    Text("No games finished yet. The hall is empty and echoey.")
                } else {
                    Section("Players") {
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
                    }
                    Section("Recent games") {
                        ForEach(model.save.history.prefix(30)) { r in
                            VStack(alignment: .leading) {
                                Text("\(r.kind.emoji) \(r.kind.title): \(Self.winners(r))").bold()
                                Text(r.date, style: .date).font(.caption)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Hall of fame")
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    private static func winners(_ r: MatchResult) -> String {
        let names = r.players.filter { r.winners.contains($0.id) }.map(\.name).joined(separator: " & ")
        return r.winners.count > 1 ? "draw, \(names)" : "\(names) won"
    }
}
