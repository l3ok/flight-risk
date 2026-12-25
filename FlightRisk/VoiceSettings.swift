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
            Picker("Voices from", selection: Binding(get: { booth.engine }, set: { booth.use($0) })) {
                ForEach(VoiceEngine.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("engine")
            switch booth.engine {
            case .apple: EmptyView()
            case .kokoro: kokoro
            case .eleven: eleven
            }
            if booth.engine != .apple { status }
        } header: { SheetHeading("Voice") } footer: {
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
        case .kokoro:
            return "Kokoro is free and runs on your own computer. Lines are recorded for every player and theme while the app is open, then kept on this device, so they work anywhere. Allow local network access if asked. The Apple voice fills any gaps."
        case .eleven:
            return "Player names and heckles are sent to ElevenLabs to be spoken, and every new line uses credits. Lines for this theme are recorded when you close the settings, then kept on this device. The Apple voice fills any gaps."
        }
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
        } else if !booth.voices.isEmpty {
            Text("Connected").font(.subheadline.weight(.bold)).accessibilityIdentifier("voice-connected")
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
                if booth.engine == .kokoro {
                    VoiceRow(id: "theme", name: "Match the theme", detail: "\(theme.host) and friends", chosen: booth.chosen.isEmpty) {
                        model.audition(nil)
                    }
                }
                ForEach(booth.voices) { v in
                    VoiceRow(id: v.id, name: v.name, detail: v.detail, chosen: booth.chosen == v.id) { model.audition(v) }
                }
            } header: { SheetHeading("\(booth.engine.title) voices") }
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
    let pick: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        Button { pick() } label: {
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
        .accessibilityIdentifier("voice-\(id)")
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
