# Don't Cash Out! 1.1

[Play in your browser](https://umr414.github.io/dont-cash-out/) · [Download for Android](https://github.com/umr414/dont-cash-out/releases/download/v1.1/DontCashOut.apk) · [itch.io](https://justspector414.itch.io/dont-cash-out) · [Release notes](https://github.com/umr414/dont-cash-out/releases/tag/v1.1)

Roll toward the number on your ticket, bank a safe payout or hit the target exactly for double. In Nearby, race up to three friends for bucks. The winner sets a dare for everyone else, including anyone who ran out of hearts. Anyone can pass.

<p>
  <img src="docs/nearby-home.png" alt="Title screen with multiplayer and solo options" width="24%">
  <img src="docs/nearby-lobby.png" alt="Set the stakes in the lobby" width="24%">
  <img src="docs/nearby-play.png" alt="The storefront beside Back opens the shop during a match" width="24%">
  <img src="docs/nearby-winner.png" alt="Winner's spotlight" width="24%">
</p>

**Updating on Android?** Install 1.1 over the existing Don't Cash Out! app to keep your solo progress. The experimental Cash Out Nearby app keeps its own save. In the same browser and on the same site, 1.1 keeps your original wallet or picks up the preview wallet if there’s no original save.

## Play together

**Phone and laptop, both in a browser.** Open the [web game](https://umr414.github.io/dont-cash-out/) on each device. Choose **Multiplayer** and enter different names. On one device, tap **Host Web Room**. On the other, choose **Join Table**, enter the seven-character code without spaces and confirm. You can also tap the host’s code and scan the QR. Keep the host in the foreground.

**Offline with an Android host.** Connect to the same trusted Wi-Fi network or hotspot. In **Don’t Cash Out!**, choose **Multiplayer**, enter a name and tap **Host Table**. Friends with the app can enter the six- or eight-character code under **Join Table**. For a browser guest, tap the host’s code and scan the QR or open the displayed local URL. The phone serves the game. This works without internet.

**At the table.** Use the same game version on all devices. Choose the target and rules under **Match Settings**. Each player writes a short private dare, then taps **Ready**. The host taps **Start**. The default race is to 500 bucks. Hard Mode locks Cash Out with six or fewer to go and suggests 250 bucks. With Lives on, spending your last heart eliminates you. The last player standing also wins.

Web rooms use [PeerJS Cloud](https://peerjs.com/server/cloud) and Google STUN for setup. Game messages travel directly between devices. Some networks block direct connections. If a web room won’t connect, try the same Wi-Fi or the offline Android option. [Rules, privacy and connection details](docs/nearby.md)

**Shop.** Tap the storefront beside the back arrow to trade your points for bucks. Only bucks count toward the goal. Buy one ticket for 10 bucks or five for 50. Each purchase pauses buying for everyone for one second by default. Trading stays open. The host can change the delay in **Match Settings** from 0 to 5 seconds in half-second steps.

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

The optional bundle command writes `builds/DontCashOut-Web.zip` with `index.html` at the root. Open [localhost](http://127.0.0.1:8759/). The [single-threaded Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) needs WebAssembly and WebGL 2. The published build is on the `gh-pages` branch of this repository.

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
| `party/` | Race rules, per-player hands, private proposals, invites and network connections |
| `ui/` | Responsive pages, practice, settings, shared buttons, sliders, text and foil mask |
| `dice/` | Rigid body, collision tray, beveled mesh and unlit ink shaders |
| `art/` | Printed animation strips, icons, fonts and font licenses |
| `audio/` | Original loop, dialog filter and synthesized paper, die, stamp and coin effects |
| `tools/`, `tests/` | Art sources, browser checks, rules, physics and layout tests |
| `platform/` | Browser shell and Android launcher layers |
| `licenses/` | Engine and dependency notices for both builds |

## Credits

Online room setup uses [PeerJS](third_party/peerjs/) with [license notices](licenses/peerjs.txt). Room invites use a [vendored QR generator](third_party/qr/) under its [MIT license](licenses/qr-generator.txt). Made with [Godot Engine](https://godotengine.org/). See the [engine license](licenses/godot.txt) and [dependency notices](licenses/godot-dependencies.txt). The last panel uses hand-set [Bangers by Vernon Adams](https://github.com/googlefonts/bangers/tree/ca6d2f15db343ee373e9c62a127f3a48cd251228) under the [SIL Open Font License](licenses/bangers-OFL.txt). The other lettering uses Lilita One, Barlow, Barlow Condensed and Archivo Black with their [OFL notices](art/fonts/). The four main colors are from Nathan Kirby’s [Blank VHS Box](https://lospec.com/palette-list/blank-vhs-box).
