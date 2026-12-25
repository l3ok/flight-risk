#!/usr/bin/env python3
"""Packs the app into dist/FlightRisk.swiftpm, which Swift Playground on an iPad can open and run without a Mac.
An app playground is a single module, so the core sources are copied in beside the app and the import is dropped."""
import shutil, zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIST = ROOT / "dist"
OUT = DIST / "FlightRisk.swiftpm"

PACKAGE = """// swift-tools-version: 5.9
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "FlightRisk",
    platforms: [.iOS("16.1")],
    products: [
        .iOSApplication(
            name: "Flight Risk",
            targets: ["AppModule"],
            bundleIdentifier: "za.flightrisk",
            displayVersion: "1.0",
            bundleVersion: "1",
            appIcon: .asset("AppIcon"),
            accentColor: .presetColor(.yellow),
            supportedDeviceFamilies: [.pad, .phone],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeRight(.when(deviceFamilies: [.pad])),
                .landscapeLeft(.when(deviceFamilies: [.pad])),
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ],
            capabilities: [
                .appTransportSecurity(configuration: .init(allowsLocalNetworking: true)),
                .localNetwork(purposeString: "Flight Risk talks to the Kokoro voice server you set up at home.")
            ]
        )
    ],
    targets: [
        .executableTarget(name: "AppModule", path: ".", resources: [.process("Resources")])
    ]
)
"""

shutil.rmtree(DIST, ignore_errors=True)
(OUT / "Resources").mkdir(parents=True)
(OUT / "Package.swift").write_text(PACKAGE)

for source in sorted((ROOT / "Sources" / "FlightRiskCore").glob("*.swift")) + sorted((ROOT / "FlightRisk").glob("*.swift")):
    text = source.read_text().replace("import FlightRiskCore\n", "")
    assert not (OUT / source.name).exists(), f"two files called {source.name}"
    (OUT / source.name).write_text(text)

for wav in (ROOT / "FlightRisk" / "Sounds").glob("*.wav"):
    shutil.copy(wav, OUT / "Resources")
for art in (ROOT / "FlightRisk" / "Art").glob("*"):
    shutil.copy(art, OUT / "Resources")
for font in (ROOT / "FlightRisk" / "Fonts").rglob("*.*"):    # the licences have to travel with them
    shutil.copy(font, OUT / "Resources")
shutil.copytree(ROOT / "FlightRisk" / "Assets.xcassets", OUT / "Assets.xcassets")

with zipfile.ZipFile(DIST / "FlightRisk.swiftpm.zip", "w", zipfile.ZIP_DEFLATED) as z:
    for f in sorted(OUT.rglob("*")):
        if f.is_file():
            z.write(f, f.relative_to(DIST))
print(DIST / "FlightRisk.swiftpm.zip")
