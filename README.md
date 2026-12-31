# Flight Risk

A darts scorer for iPhone and iPad (side-by-side layout in landscape) with a heckling dartboard called Gerald.

**Themes:** Gerald's Pub, Neon Nebula (cyberpunk space), Scurvy Cove (pirates), Gravely Manor (haunted), Velvet
Underlair (sixties spies), Drizzle Court (awkward British flat), Bok Braai (a has-been Benoni prop and his fire) and Chatsworth Drift (Durban
tuning and spinning). Each has
its own narrator, scenery, board, lettering, sounds and voice. Banter is savage by default; "Go easy on us" softens it.

**Games:** X01 (301/501/701, double in/out, checkout hints), Cricket (and cut-throat), Around the Clock (and turbo),
Killer, Shanghai, Halve-It, Count-Up. One to eight players (Killer needs two).

Tap the board (or use the keypad) where each dart landed; keep the finger down and slide to adjust. The board lights up
what the current player needs. Turns move on after three darts, or sooner with "End turn". Undo goes back as far as you like.
Games are saved after every dart. The hall of fame keeps the top three performances at every version of every game.
Scores and insults can be read out loud, by name, in a choice of voices (see below).
The voice, sound effects and buzzers each have a volume slider, and can be switched off.

## Clubs

Start a club, share its invite link, and play games that count. Members get:

- **Live games:** follow any club game dart by dart from anywhere.
- **Plans:** schedule a darts night, share it, and see who's in, out or keeping quiet.
- **League table:** this month or all time. A win is 3 points, second of three or more (or a draw) is 2, playing is 1, playing alone is 0.
- **Hall of fame and history** for the whole club.

One device scores; pick the club under "Who's throwing?". It works without a signal and catches up later.
There are no accounts: joining puts a key in the device's keychain. "Use this club on another device" makes a link for a second one.

Clubs live in `server/`, a Cloudflare Worker with one Durable Object per club. To run your own (the free plan will do),
first delete `routes` in `server/wrangler.jsonc` and set `workers_dev` to `true`, or put your own domain there. Then:

    cd server
    npm install
    npx wrangler login
    npm run deploy

Put the address it prints in `CLUB_SERVER` in `project.yml`, in place of the author's, and run `xcodegen generate`. If it's empty the app has no clubs.

With a paid Apple Developer account, two more things in `server/wrangler.jsonc` (then deploy again):

- `INSTALL_URL`: your TestFlight or App Store link, which invite pages offer to people without the app.
- `APPLE_TEAM_ID`: lets invites open the app without stopping at the web page. The app also needs the Associated Domains
  capability with `applinks:` and the server's address, which a free Apple ID can't have.

`npm test` runs the server's tests. For the app's client against a real server, run `npm run dev`, then
`CLUB_SERVER=http://localhost:8787 swift test` from the top folder.

## Voices

**The announcer** calls names and scores. Pick one under Settings > Voice:

- **Apple:** any English voice on the device. Free and works offline.
- **Kokoro on this device** (iOS 26 or later): far more natural and free. Needs one download of about 120 MB, then no server or internet.
  Each line is made the first time it's needed, then reused. Uses [FluidAudio](https://github.com/FluidInference/FluidAudio),
  which warns that Apple's machine-learning code can crash on some versions of iOS 26 and 27.
  If that happens the app stops using it until you say to try again. Earlier versions always crashed in our tests, so there the app
  doesn't offer it.

**The host** is the theme's own character, with a script and a recorded voice: Gerald (Gerald's Pub), Zorb-9 (Neon Nebula),
Cap'n Splinterbeard (Scurvy Cove), Morbid Mildred (Gravely Manor), Agent Dash Velour (Velvet Underlair), Clive (Drizzle
Court), Stompie van der Skrum (Bok Braai) and Jensen Naidoo (Chatsworth Drift). The scripts are in
`Sources/FlightRiskCore/MCLines.swift`.

Dash's recordings were made with [elevenlabs.io](https://elevenlabs.io) on a plan that doesn't allow commercial use, which the GPL can't
promise, so they aren't in this repository. Without recordings the announcer reads the hosts' lines too. To add your own, put one MP3 per line in
`FlightRisk/MC` before running `xcodegen generate`, each named by `MC.clip`.

**Sound effects** in `FlightRisk/Sounds` are computer-made by `scripts/make_sounds.py`. The author's copy uses ones generated with
elevenlabs.io instead, whose terms don't allow sharing them as separate files, so they aren't here either. To use your own, put them in
`FlightRisk/SFX` as `sfx_<theme>_<name>.wav`, such as `sfx_pub_thunk.wav`; anything missing falls back to the computer-made one.

Renaming or deleting a player deletes the announcer's recordings of them.

## Run it on an iPad with no Mac

Needs iPadOS 18 and the free Swift Playground app. `python3 scripts/make_playground.py --no-kokoro` writes
`dist/FlightRisk.swiftpm.zip`; copy it to the iPad, unzip it in Files, open `FlightRisk.swiftpm` and press Run.
The app runs inside Swift Playground (no Home Screen icon of its own), and without on-device Kokoro.
Leave out `--no-kokoro` for a version with it, to open in Xcode on a Mac.

## Run it on your iPhone or iPad (needs a Mac with Xcode)

Needs iOS or iPadOS 17.

    brew install xcodegen
    xcodegen generate
    open FlightRisk.xcodeproj

In Xcode pick your team under Signing & Capabilities, choose your phone, and press Run.
With a free Apple ID the app stops opening after 7 days; run it again from Xcode to renew it.

## Share it through TestFlight

Needs a paid Apple Developer account. For each upload, raise `CURRENT_PROJECT_VERSION` in `project.yml`, run `xcodegen generate`,
pick your team, choose "Any iOS Device" and then Product > Archive > Distribute App.

## Layout

- `Sources/FlightRiskCore`: rules, board geometry, commentary, saving. `swift test` runs on macOS or Linux.
- `FlightRisk/`: the SwiftUI app.
- `scripts/typecheck.sh`: type-checks the app on Linux against stand-ins for Apple's frameworks.
- `server/`: the clubs' server.
- `kokoro/`: the voice server.
- `scripts/pretend_voices.py`: stands in for both voice services in the UI tests.
- `scripts/make_sounds.py`: synthesises every sound effect (needs numpy and scipy).
- `scripts/make_icon.py`: redraws the icon (needs Pillow).
- `scripts/make_art.js`: redraws the scenery and narrators (needs Node, Chrome and Pillow).

## Licence

GPLv3, see `LICENSE`. The sounds, icon and artwork are generated by the scripts here, not sampled or copied, and are covered too.
The display fonts (Lilita One, Orbitron, Pirata One, Creepster, Shrikhand, Alfa Slab One, Boogaloo, Racing Sans One) are under the SIL Open Font License, see `FlightRisk/Fonts/licences`.
