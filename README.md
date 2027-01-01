# Don't Cash Out! 1.2

[Play in your browser](https://umr414.github.io/dont-cash-out/) · [Download for Android](https://github.com/umr414/dont-cash-out/releases/download/v1.2/DontCashOut.apk) · [itch.io](https://justspector414.itch.io/dont-cash-out) · [Release notes](https://github.com/umr414/dont-cash-out/releases/tag/v1.2)

Scratch a ticket, roll toward the target and decide when to bank your points. Hit the number exactly for double. Go over and the ticket pays nothing. Play solo, race friends online or pass one phone around.

<p>
  <img src="docs/nearby-home.png" alt="Title screen with multiplayer and solo options" width="24%">
  <img src="docs/nearby-lobby.png" alt="Set the stakes in the lobby" width="24%">
  <img src="docs/nearby-play.png" alt="The storefront beside Back opens the shop during a match" width="24%">
  <img src="docs/nearby-winner.png" alt="Winner's spotlight" width="24%">
</p>

**Updating from 1.1?** Install the new APK over the official app to keep your solo save. Use 1.2 on every device in an online match. The earlier Nearby and Relay Test apps have separate storage.

## Play together

| Mode | How to start | How to win |
| --- | --- | --- |
| Online | In the Android app or [browser](https://umr414.github.io/dont-cash-out/), open **Multiplayer → Host Online**. Friends choose **Join Table** and type the seven-character code. Different networks work. | Trade points in the shop to reach the buck goal. The default is 500. |
| Hotspot | On Android choose **Host Offline**. Everyone connects to the same Wi-Fi or phone hotspot. Mobile data can stay off. Android guests enter the short code. Browser guests scan the host’s local QR. | The same race for bucks, without an internet connection. |
| Pass & Play | Choose **Multiplayer → Pass & Play**, enter 2–4 names and hand over the device after each ticket. | Race to 100 points or choose a goal from 50 to 500. Trading does not lower your score. |

Each player has their own balance. In a network match, each player writes a secret dare before tapping **Ready**. The winning dare applies to everyone else. Keep it friendly. Anyone can pass. Only the host can change match settings. Keep the game in the foreground during a network match.

**Shop.** Tap the storefront beside Back to trade your points for bucks. Buy a ticket for 10 bucks or a pack of five for 50. Purchases pause buying for everyone for one second by default, adjustable from 0 to 5 seconds. Trading stays open. Pass & Play sells one ticket at a time and has no cooldown.

Online matches use a Cloudflare WebSocket relay. Entering the code in the APK keeps you in the app. Scanning an online QR opens the browser game. See [rules, connection help and privacy](docs/nearby.md).

## Browser saves and offline play

Use the [direct game](https://umr414.github.io/dont-cash-out/). After it loads online, **Settings → Saves** shows when Solo and Pass & Play are ready offline. On iPhone or iPad, open the game in Safari and choose **Share → Add to Home Screen**. Enable **Open as Web App** when offered. Start it online once.

Use **Settings → Saves** to save a file or copy a code before changing sites, browsers or devices. The new itch.io launcher opens the game on GitHub Pages. If an old itch.io save is available there, choose **Copy my old itch.io save**. In the game, open **Settings → Saves → Copy or paste a save code**, paste it, check the values and choose **Restore**. A browser, a Home Screen app and the Android app can have separate local saves. There is no automatic cloud sync.

## Play solo

A fresh save starts with a free practice round. Follow the arrows from the yellow captions to the silver patch and each button. Take 5 points or roll again for an exact hit, then trade your points and buy another ticket. Tap **Skip** to leave early. Use **? → Try It** to replay the lesson, even during a run. Practice leaves your tickets, wallet, active card and records untouched.

1. Scratch or tap the foil to reveal a number from 4 through 25. Your first touch spends one ticket and locks that target.
2. Tap **Roll**. Hold or tap again while the die spins to keep it moving. Once the top face starts to settle, that throw is locked. It adds one number to your total.
3. **Cash Out** banks your current total as points. Match the target exactly for twice its value. Go over and this ticket pays zero.
4. In the **Shop**, trade all banked points for 2 bucks each. A ticket costs 10 bucks. Your first three are free.
5. Track your balance and records in **Inventory**. Reaching 1,000 bucks marks the achievement permanently. You can keep playing.

Tap the die or flick it up to throw. If you run out of tickets and cannot afford another after exchanging your points, the shop gives you one free replacement.

Bucks are fictional. There are no payments, ads or prizes. The wallet and current run are saved locally in this browser or on this device. Clearing site data removes browser saves.

The Android app plays offline in portrait on Android 7.0 or later with OpenGL ES 3.0. The APK includes 32-bit ARM, 64-bit ARM and x86-64. It has its own save, separate from the browser. Install future updates over the existing app to keep your tickets and records.

## Settings

Use the **gear** beside **?**. The game previews your changes as you drag.

- Adjust **Sound effects** and **Music** separately. The speaker on the title screen mutes both. Music starts at 80% on fresh saves and softens under open panels. Drag it to zero to silence only the music.
- Use **Dark mode** to switch between ivory and slate paper on this device.
- Set **Interface size** from 80% to 115%. The game fits the screen and switches to two columns in landscape. The settings panel stays in place while you adjust the size.
- **Color halftone** adds a four-color print texture to ivory and slate paper, artwork, buttons and the die. Switch it off for the original flat fills.
- Turn off **Line wobble** to keep the ink still. **Roll animation** controls the spinning die independently.
- **Reset Progress** asks for confirmation. It clears the current ticket, balances and records, keeps your settings and starts you over with three tickets and the guide.

## Run from source

Open `project.godot` in Godot **4.8 stable** with the Compatibility renderer, then run the main scene. The finished artwork is checked in. Node is only used for optional development tools.

For the browser build install the matching Godot Web export templates. This command imports the project, checks rules, physical throws, controls, layouts and four local peers, then exports to `builds/web` and packs the same game into `guest_web/` for Android.

```powershell
./tools/web.ps1 -Godot 'path/to/godot'
./tools/bundle-web.ps1
python -m http.server 8759 --bind 127.0.0.1 --directory builds/web
```

The optional bundle command writes `builds/DontCashOut-Web.zip` with `index.html` at the root. Open [localhost](http://127.0.0.1:8759/). The [single-threaded Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) needs WebAssembly and WebGL 2. The published build is on the `gh-pages` branch of this repository. The separate `./tools/bundle-itch.ps1` command packages the itch.io launcher with a local save transfer option. It points to the same GitHub Pages game.

The production relay accepts browser connections from the published origins. For a different host, run a separate service, update its allowed origins and change `network/cash/room_service` in your copy of `project.godot` before export. See [relay development and local test instructions](server/README.md).

To rebuild the optional standalone copy, run `node tools/pack-local.cjs` after exporting. Open `builds/Dont Cash Out.html` in a current Chromium browser. This offline file has a separate save from GitHub Pages.

For the optional browser checks, run `npm ci`, `npx playwright install chromium` and `npm run check:web` inside `tools/` while the local server is running. To reprint the artwork, use `npm run art` and reimport in Godot.

### Build for Android

Build the Web version first after any game changes. Install the Godot 4.8 Android export templates, JDK 17 and Android SDK with Platform 36, Build Tools 36.1.0, platform tools and the latest command-line tools. Point Godot's Android editor settings at the JDK and SDK. Set `JAVA_HOME` and `ANDROID_HOME` to the same directories.

Use a private keystore outside the repository. Supply its path, alias and password through `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. The key and store should use the same password. Run this in PowerShell 7 on Windows.

```powershell
./tools/android.ps1 -Godot 'path/to/godot_console.exe'
```

The Android preset exports an unsigned staging file. The script checks the notices, aligns the APK, signs it and verifies the result before replacing `builds/android/DontCashOut.apk`. For updates, keep the same application ID and signing key and increment `version/code` in `export_presets.cfg`. The displayed version comes from `project.godot`.

The published game uses `com.umr414.dontcashout`. Its current signing certificate has subject `CN=umr414`. An [Android v3.1 signing lineage](https://source.android.com/docs/security/features/apksigning/v3-1) links it to the playtest. Android 13 and later see the current certificate. Devices on API 24 through 32 see the original one. To reproduce this rotation, supply `DCO_PREVIOUS_STORE` (the original single-key keystore), `DCO_PREVIOUS_PASSWORD` and `DCO_SIGNING_LINEAGE` alongside the current credentials. Other projects with a single signing key can omit all three. Keep both keys, their passwords and the lineage backed up outside the repository.

## Project map

| Path | Responsibility |
| --- | --- |
| `app/` | Main scene, safe margins, navigation and page transitions |
| `game/` | Standalone ticket rules, wallet transactions and save recovery |
| `party/` | Race rules, Pass & Play, hands, private proposals, invites and network connections |
| `server/` | Cloudflare Worker and per-room Durable Object for online matches |
| `ui/` | Responsive pages, practice, settings, shared buttons, sliders, text and foil mask |
| `dice/` | Rigid body, collision tray, beveled mesh and unlit ink shaders |
| `art/` | Printed animation strips, icons, fonts and font licenses |
| `audio/` | Original loop, dialog filter and synthesized paper, die, stamp and coin effects |
| `tools/`, `tests/` | Art sources, browser checks, rules, physics and layout tests |
| `platform/` | Browser shell and Android launcher layers |
| `licenses/` | Engine and dependency notices for both builds |

## Credits

The optional legacy browser transport includes [PeerJS](third_party/peerjs/) with [license notices](licenses/peerjs.txt). Room invites use a [vendored QR generator](third_party/qr/) under its [MIT license](licenses/qr-generator.txt). Made with [Godot Engine](https://godotengine.org/). See the [engine license](licenses/godot.txt) and [dependency notices](licenses/godot-dependencies.txt). The last panel uses hand-set [Bangers by Vernon Adams](https://github.com/googlefonts/bangers/tree/ca6d2f15db343ee373e9c62a127f3a48cd251228) under the [SIL Open Font License](licenses/bangers-OFL.txt). The other lettering uses Lilita One, Barlow, Barlow Condensed and Archivo Black with their [OFL notices](art/fonts/). The four main colors are from Nathan Kirby’s [Blank VHS Box](https://lospec.com/palette-list/blank-vhs-box).
