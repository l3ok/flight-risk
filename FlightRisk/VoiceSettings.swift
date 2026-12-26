import FlightRiskCore
import SwiftUI
import UIKit

/// Who reads the scores and insults out loud. Tapping a voice makes it speak.
struct VoiceSections: View {
    @ObservedObject var booth: VoiceBooth
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel

    var body: some View {
        Section {
            Toggle("Read the heckling out loud", isOn: model.$voiceOn)
            if model.voiceOn {
                VolumeSlider(name: "Voice volume", icon: "waveform", level: model.$voiceVolume, done: model.tryVoiceVolume)
            }
        } header: { SheetHeading("Voice") }
        .listRowBackground(theme.ink.opacity(0.55))
        Section {
            ForEach(VoiceEngine.allCases.filter { $0 != .device || OnDeviceVoice.available }) { e in
                VoiceRow(id: "engine-\(e.rawValue)", name: e.title, detail: "", chosen: booth.engine == e, icon: "circle") { booth.use(e) }
            }
        } header: { SheetHeading("Announcer") }
        .listRowBackground(theme.ink.opacity(0.55))
        Section {
            if booth.engine == .device {
                device
                status
            }
        } footer: {
            Text(blurb).foregroundStyle(theme.cream.opacity(0.8))
        }
        .listRowBackground(theme.ink.opacity(0.55))
        if booth.engine == .apple { AppleVoices() } else { kokoroVoices }
    }

    private var blurb: String {
        booth.engine == .apple
            ? "The announcer calls names and scores. Tap a voice to hear it. For far more natural ones, download an Enhanced or Premium English voice in the iPad's Settings, under Accessibility, then Read & Speak (or Spoken Content), then Voices. It will turn up here."
            : "The announcer calls names and scores. Kokoro runs entirely on this device, with no server or internet. Each line is made the first time it's needed, then reused. If one takes over 6 seconds, the Apple voice steps in."
    }

    @ViewBuilder private var device: some View {
        if let part = booth.download {
            VStack(alignment: .leading, spacing: 8) {
                Text(part < 1 ? "Downloading: \(Int(part * 100))%" : "Getting it ready. The first time can take a minute.")
                HStack {
                    if part < 1 { ProgressView(value: part) } else { ProgressView() }
                    Spacer()
                    textButton("Cancel") { booth.cancelInstall() }
                }
            }
        } else if !booth.installed {
            if booth.crashed {
                Text(OnDeviceVoice.setupCrashNews).font(.subheadline.weight(.bold)).foregroundStyle(theme.sun)
            }
            HStack {
                Text(booth.crashed ? "Setup didn't finish" : "Needs a one-off download of about 120 MB")
                Spacer()
                textButton(booth.crashed ? "Try again" : "Download") { booth.forgive(); booth.install() }
                    .accessibilityIdentifier("device-download")
            }
        } else {
            if booth.crashed {
                Text(OnDeviceVoice.crashNews).font(.subheadline.weight(.bold)).foregroundStyle(theme.sun)
                textButton("Try again") { booth.forgive() }
            }
            HStack {
                Text("Downloaded")
                Spacer()
                textButton("Remove") { booth.removeDevice() }
            }
        }
    }

    private func textButton(_ title: String, _ action: @escaping @MainActor () -> Void) -> some View {
        Button(title, action: action).buttonStyle(.plain).font(.body.weight(.bold)).foregroundStyle(theme.sun)
    }

    @ViewBuilder private var status: some View {
        if let trouble = booth.trouble {
            Text(trouble).font(.subheadline.weight(.bold)).foregroundStyle(theme.sun).accessibilityIdentifier("voice-trouble")
        }
        if let s = booth.lastTook {
            Text("The last line took \(String(format: "%.1f", s)) seconds to make").font(.subheadline).monospacedDigit()
        }
        if booth.bytes > 0 {
            HStack {
                Text("Recorded lines: \(max(1, booth.bytes / 1_000_000)) MB").font(.subheadline)
                Spacer()
                Button("Delete") { booth.deleteClips() }.buttonStyle(.plain).foregroundStyle(theme.sun)
            }
        }
    }

    @ViewBuilder private var kokoroVoices: some View {
        if !booth.voices.isEmpty {
            Section {
                ForEach(booth.voices) { v in
                    VoiceRow(id: v.id, name: v.name, detail: v.detail, chosen: booth.chosen == v.id) { model.audition(v) }
                }
            } header: { SheetHeading("Pick a voice") }
            .listRowBackground(theme.ink.opacity(0.55))
        }
    }
}

private struct AppleVoices: View {
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel
    @State private var speakers: [Speaker] = []

    var body: some View {
        Section {
            VoiceRow(id: "theme", name: "The usual", detail: "United Kingdom", chosen: model.speaker.isEmpty) {
                model.audition("")
            }
        }
        .listRowBackground(theme.ink.opacity(0.55))
        .task { speakers = await Task.detached { Speaker.all() }.value }
        ForEach(Speaker.Kind.allCases, id: \.self) { kind in
            let some = speakers.filter { $0.kind == kind }
            if !some.isEmpty {
                Section {
                    ForEach(some) { s in
                        VoiceRow(id: s.id, name: s.name, detail: s.accent + ["", ", enhanced", ", premium"][s.quality],
                                 chosen: model.speaker == s.id) { model.audition(s.id) }
                    }
                } header: { SheetHeading(kind.rawValue) }
                .listRowBackground(theme.ink.opacity(0.55))
            }
        }
    }
}

private struct VoiceRow: View {
    let id: String
    let name: String
    let detail: String
    let chosen: Bool
    var icon = "speaker.wave.2.fill"
    let pick: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        Button { pick() } label: {
            HStack {
                Image(systemName: chosen ? "checkmark.circle.fill" : icon)
                    .foregroundStyle(chosen ? theme.sun : theme.cream.opacity(0.5))
                    .frame(width: 30)
                Text(name).font(.body.weight(.bold))
                Spacer()
                Text(detail).font(.subheadline).opacity(0.75)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id.hasPrefix("engine-") ? id : "voice-\(id)")
    }
}
