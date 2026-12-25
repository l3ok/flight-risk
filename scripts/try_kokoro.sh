#!/bin/sh
# Downloads the on-device Kokoro model and speaks a line for each theme with the app's own code. Needs a Mac.
# Usage: scripts/try_kokoro.sh FOLDER
set -e
mkdir -p "$1"
out=$(cd "$1" && pwd)
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
mkdir -p "$work/Sources/Try"
cp "$root/FlightRisk/OnDeviceVoice.swift" "$work/Sources/Try/"
cat > "$work/Package.swift" <<END
// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "Try", platforms: [.macOS(.v14)],
    dependencies: [.package(name: "FlightRiskCore", path: "$root"),
                   .package(url: "https://github.com/FluidInference/FluidAudio.git", exact: "0.18.8")],
    targets: [.executableTarget(name: "Try", dependencies: ["FlightRiskCore", .product(name: "FluidAudio", package: "FluidAudio")])])
END
cat > "$work/Sources/Try/Try.swift" <<'END'
import AVFoundation
import Foundation

@main struct Try {
    @MainActor static func main() async throws {
        setvbuf(stdout, nil, _IOLBF, 0)     // so a crash doesn't swallow what came before
        let out = URL(fileURLWithPath: CommandLine.arguments[1])
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let device = OnDeviceVoice(folder: folder)
        let cast = [("bm_george", 1.0), ("am_michael", 1.05), ("bm_fable", 0.95), ("bf_emma", 0.9),
                    ("bm_lewis", 1.05), ("bm_daniel", 1.0), ("bf_isabella", 1.0)]
        precondition(!device.installed && !device.crashed)
        var start = Date()
        try await device.install(voices: cast.map(\.0)) { _ in }
        print("installed in", Date().timeIntervalSince(start), "s;", OnDeviceVoice.voices.count, "voices")
        precondition(device.installed)
        for (voice, speed) in cast {
            for (n, text) in ["Thandi, 26. My grandmother throws better, and she's a lamp.", "Veejay, 180!"].enumerated() {
                start = Date()
                let audio = try await device.speak(text, voice: voice, speed: speed)
                let took = Date().timeIntervalSince(start)
                let file = out.appendingPathComponent("\(voice)-\(n + 1).m4a")
                try audio.write(to: file)
                let length = try AVAudioPlayer(contentsOf: file).duration
                print(voice, n + 1, "took", took, "s for", length, "s of speech,", audio.count, "bytes")
                precondition(length > 0.6 && length < 15 && audio.dropFirst(4).starts(with: Data("ftyp".utf8)))
            }
        }
        // The note is only there while it works, so what's left of a crash is recognised and a normal exit isn't.
        precondition(!OnDeviceVoice(folder: folder).crashed && OnDeviceVoice(folder: folder).installed)
        try Data().write(to: folder.appendingPathComponent("working"))
        let after = OnDeviceVoice(folder: folder)
        precondition(after.crashed)
        do { _ = try await after.speak("Hello", voice: "bm_george", speed: 1); preconditionFailure("spoke after a crash") } catch {}
        after.forgive()
        precondition(!OnDeviceVoice(folder: folder).crashed)
        let size = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.fileSizeKey])!
            .reduce(0) { $0 + (((try? ($1 as! URL).resourceValues(forKeys: [.fileSizeKey]))?.fileSize) ?? 0) }
        print("model on disk:", size / 1_000_000, "MB")
        device.delete()
        precondition(!device.installed)
    }
}
END
cd "$work"
swift build -c release
app="$(swift build -c release --show-bin-path)/Try"
"$app" "$out" && exit
code=$?
# Say where it crashed: the report turns up a few seconds later.
sleep 20
report=$(ls -t "$HOME"/Library/Logs/DiagnosticReports/Try*.ips 2>/dev/null | head -1)
[ -n "$report" ] && python3 - "$report" <<'END'
import json, sys
text = open(sys.argv[1]).read().split("\n", 1)[1]
r = json.loads(text)
print("crash:", r.get("exception"), r.get("termination"), r.get("vmRegionInfo", "")[:600])
images = r["usedImages"]
for f in r["threads"][r["faultingThread"]]["frames"][:30]:
    print("  ", images[f["imageIndex"]].get("name"), f.get("symbol"), f.get("symbolLocation"))
END
exit $code
