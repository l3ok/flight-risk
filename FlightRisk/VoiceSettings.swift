import FlightRiskCore
import SwiftUI
import UIKit

/// Who reads the scores and insults out loud. Tapping a voice makes it speak.
struct VoiceSections: View {
    @ObservedObject var booth: VoiceBooth
    @Environment(\.theme) private var theme
    @EnvironmentObject var model: AppModel
    @State private var address = ""
    @State private var key = ""
    @FocusState private var typing: Bool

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
        } header: { SheetHeading("Where it comes from") }
        .listRowBackground(theme.ink.opacity(0.55))
        Section {
            switch booth.engine {
            case .apple: EmptyView()
            case .device: device
            case .kokoro: kokoro
            case .eleven: eleven
            }
            if booth.engine != .apple {
                status
                Picker("When lines are made", selection: Binding(get: { booth.ahead }, set: { booth.setAhead($0) })) {
                    Text("Pre-generate").tag(true)
                    Text("Real-time").tag(false)
                }
                .pickerStyle(.segmented)
                Text(timing).font(.subheadline).opacity(0.85)
            }
        } footer: {
            Text(blurb).foregroundStyle(theme.cream.opacity(0.8))
        }
        .listRowBackground(theme.ink.opacity(0.55))
        .onAppear {
            address = booth.address
            if booth.voices.isEmpty { booth.connect() }
        }
        if booth.engine == .apple { AppleVoices() } else { cloudVoices }
    }

    private var blurb: String {
        switch booth.engine {
        case .apple:
            return "Tap a voice to hear it. For far more natural ones, download an Enhanced or Premium English voice in the iPad's Settings, under Accessibility, then Read & Speak (or Spoken Content), then Voices. It will turn up here."
        case .device:
            return "Kokoro is free. After the download it runs entirely on this device, with no server or internet. The Apple voice fills any gaps."
        case .kokoro:
            return "Kokoro is free and runs on your own computer. Allow local network access if asked. The Apple voice fills any gaps."
        case .eleven:
            return "Player names and heckles are sent to ElevenLabs to be spoken, and every new line uses credits. The Apple voice fills any gaps."
        }
    }

    private var timing: String {
        if booth.ahead {
            return booth.engine.isFree
                ? "Lines for every player and theme are recorded while the app is open, starting when you close the settings. Then they play instantly."
                : "Lines for every player in this theme are recorded when you close the settings. Then they play instantly."
        }
        return booth.engine.isFree
            ? "Every line is made the moment it's needed, even if it was recorded before. Expect a pause; after 6 seconds a recording or the Apple voice steps in."
            : "Lines are made the moment they're needed. Ones already paid for are played again."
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

    @ViewBuilder private var kokoro: some View {
        HStack {
            TextField("Kokoro address, like 192.168.1.20", text: $address)
                .textFieldStyle(.plain)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($typing)
                .onSubmit { booth.setAddress(address) }
                .accessibilityIdentifier("kokoro-address")
            Button("Connect") { typing = false; booth.setAddress(address) }
                .buttonStyle(.plain)
                .font(.body.weight(.bold))
                .foregroundStyle(theme.sun)
                .accessibilityIdentifier("connect")
        }
    }

    @ViewBuilder private var eleven: some View {
        HStack {
            if booth.hasKey {
                Text("Key saved")
                Spacer()
                Button("Remove") { key = ""; booth.setKey("") }
                    .buttonStyle(.plain)
                    .font(.body.weight(.bold))
                    .foregroundStyle(theme.sun)
                    .accessibilityIdentifier("remove-key")
            } else {
                SecureField("ElevenLabs API key", text: $key)
                    .textFieldStyle(.plain)
                    .submitLabel(.done)
                    .focused($typing)
                    .onSubmit(saveKey)
                    .accessibilityIdentifier("eleven-key")
                Button("Save", action: saveKey)
                    .buttonStyle(.plain)
                    .font(.body.weight(.bold))
                    .foregroundStyle(theme.sun)
                    .accessibilityIdentifier("save-key")
            }
        }
        if let left = booth.credits { Text("\(left) credits left this month").font(.subheadline) }
    }

    private func saveKey() {
        guard !key.isEmpty else { return }
        typing = false
        booth.setKey(key)
        key = ""
    }

    @ViewBuilder private var status: some View {
        if booth.connecting {
            HStack(spacing: 10) { ProgressView(); Text("Connecting") }
        } else if let trouble = booth.trouble {
            Text(trouble).font(.subheadline.weight(.bold)).foregroundStyle(theme.sun).accessibilityIdentifier("voice-trouble")
        } else if !booth.voices.isEmpty && booth.engine != .device {
            Text("Connected").font(.subheadline.weight(.bold)).accessibilityIdentifier("voice-connected")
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

    @ViewBuilder private var cloudVoices: some View {
        if !booth.voices.isEmpty {
            Section {
                if booth.engine != .eleven {
                    VoiceRow(id: "theme", name: "Match the theme", detail: "\(theme.host) and friends", chosen: booth.chosen.isEmpty) {
                        model.audition(nil)
                    }
                }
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
            VoiceRow(id: "theme", name: "Match the theme", detail: "\(theme.host) and friends", chosen: model.speaker.isEmpty) {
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

/// How the recording is getting on, for the player screen.
struct RecordingNote: View {
    @ObservedObject var booth: VoiceBooth
    @Environment(\.theme) private var theme

    var body: some View {
        if let p = booth.progress {
            Text("Recording the insults: \(p.done) of \(p.total)")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(theme.panelText.opacity(0.75))
                .monospacedDigit()
        }
    }
}
