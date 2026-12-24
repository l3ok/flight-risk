# Flight Risk

A darts scorer for iPhone and iPad (side-by-side layout in landscape) with a heckling dartboard called Gerald.

**Games:** X01 (301/501/701, double in/out, checkout hints), Cricket (and cut-throat), Around the Clock (and turbo),
Killer, Shanghai, Halve-It, Count-Up. One to eight players (Killer needs two).

Tap the board (or use the keypad) where each dart landed. "Next" ends a turn early. Undo goes back as far as you like.
Games are saved after every dart. Sounds, spoken commentary and buzzes can each be switched off.

## Run it on an iPad with no Mac

Needs iPadOS 18 and the free Swift Playground app. `python3 scripts/make_playground.py` writes
`dist/FlightRisk.swiftpm.zip`; copy it to the iPad, unzip it in Files, open `FlightRisk.swiftpm` and press Run.
The app runs inside Swift Playground (no Home Screen icon of its own).

## Run it on your iPhone or iPad (needs a Mac with Xcode)

    brew install xcodegen
    xcodegen generate
    open FlightRisk.xcodeproj

In Xcode pick your team under Signing & Capabilities, choose your phone, and press Run.
With a free Apple ID the app stops opening after 7 days; run it again from Xcode to renew it.

## Layout

- `Sources/FlightRiskCore`: rules, board geometry, commentary, saving. `swift test` runs on macOS or Linux.
- `FlightRisk/`: the SwiftUI app.
- `scripts/make_assets.py`: regenerates the sounds and icon (needs Pillow).
