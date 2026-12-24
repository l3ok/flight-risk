import FlightRiskCore
import SwiftUI

struct HomeView: View {
    @EnvironmentObject var model: AppModel
    @State private var showSettings = false
    @State private var showStats = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("FLIGHT\nRISK")
                .font(.system(size: 64, weight: .black, design: .rounded))
                .multilineTextAlignment(.center)
                .lineSpacing(-8)
                .foregroundStyle(Theme.sun)
                .shadow(color: Theme.tomato, radius: 0, x: 5, y: 5)
                .rotationEffect(.degrees(-4))
            Gerald(mood: .happy).frame(maxWidth: 210)
            SpeechBubble(text: model.quip)
            Spacer()
            if let m = model.unfinished {
                Button("Resume \(m.config.kind.title)") { model.screen = .play }
                    .buttonStyle(BigButtonStyle(fill: Theme.mint))
            }
            Button("New game") { model.screen = .setup }
                .buttonStyle(BigButtonStyle())
            HStack(spacing: 14) {
                Button("Hall of fame") { showStats = true }
                    .buttonStyle(BigButtonStyle(fill: Theme.sky))
                Button("Settings") { showSettings = true }
                    .buttonStyle(BigButtonStyle(fill: Theme.cream))
            }
        }
        .padding(20)
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sheet(isPresented: $showStats) { StatsView() }
    }
}

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Noise") {
                    Toggle("Sound effects", isOn: model.$soundsOn)
                    Toggle("Gerald talks out loud", isOn: model.$voiceOn)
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
