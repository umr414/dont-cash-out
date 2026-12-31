# Don't Cash Out!

[Play in your browser](https://umr414.github.io/dont-cash-out/) · [Download the Android APK](https://github.com/umr414/dont-cash-out/releases/download/v1.0.0/DontCashOut.apk) · [How the game works](docs/game.md) · [Test plan](docs/qa.md)

**Version 1.0** is the first stable single-player release by [umr414](https://github.com/umr414). You can install the signed Android update over the 0.1.0 playtest and keep your progress.

**Can you win 1,000 bucks?** Scratch a ticket, roll toward its target and decide whether to keep your points or risk them for double.

<p>
  <img src="docs/title.png" alt="Title, play, shop and inventory" width="24%">
  <img src="docs/scratch.png" alt="Scratch the silver patch to activate a ticket" width="24%">
  <img src="docs/decision.png" alt="Five away from the target with a choice to roll again or cash out" width="24%">
  <img src="docs/perfect.png" alt="An exact hit pays twice the target" width="24%">
</p>

## Play

On your first visit, **How to Play** opens automatically. **Try It** gives you a free practice ticket. **Got It** skips straight to the title. Use **?** on any screen to practice again, even during a run. Practice never spends tickets or changes your records.

1. Scratch or tap the foil to reveal a number from 1 through 25. Your first touch spends one ticket and locks that target.
2. Tap **Roll**. Hold or tap again while the die spins to keep it moving. Once the top face starts to settle, that throw is locked. It adds one number to your total.
3. **Cash Out** banks your current total as points. Match the target exactly for twice its value. Go over and this ticket pays zero.
4. In the **Shop**, trade all banked points for 2 bucks each. A ticket costs 10 bucks. Your first three are free.
5. Track your balance and records in **Inventory**. Reaching 1,000 bucks marks the achievement permanently. You can keep playing.

Tap the die or flick it up to throw. If you run out of tickets and cannot afford another after exchanging your points, the shop gives you one free replacement.

Bucks are fictional. There are no payments, ads or prizes. The wallet and current run are saved locally in this browser or on this device. Clearing site data removes browser saves.

The Android app plays offline in portrait on Android 7.0 or later with OpenGL ES 3.0. The APK includes 32-bit ARM, 64-bit ARM and x86-64. It has its own save, separate from the browser. Install future updates over the existing app to keep your tickets and records.

## Settings

Use the **gear** beside **?**. The game previews your changes as you drag.

- Adjust **Sound effects** and **Music** separately. The speaker on the title screen mutes both. The original music loop starts quietly after the browser allows audio and softens under Help and Settings.
- Set **Interface size** from 80% to 115%. The game fits the screen and switches to two columns in landscape. The settings panel stays in place while you adjust the size.
- **Color halftone** adds a four-color print texture to the paper, artwork, buttons and die. Switch it off for the original flat fills.
- Turn off **Line wobble** to keep the ink still. **Roll animation** controls the spinning die independently.
- **Reset Progress** asks for confirmation. It clears the current ticket, balances and records, keeps your settings and starts you over with three tickets and the guide.

## Run from source

Open `project.godot` in Godot **4.8 stable** with the Compatibility renderer, then run the main scene. The finished artwork is checked in. Node is only used for optional development tools.

For the browser build install the matching Godot Web export templates. This command imports the project, checks the rules, physical throws, inputs and layouts, and exports to `builds/web`.

```powershell
./tools/web.ps1 -Godot 'path/to/godot'
python -m http.server 8759 --bind 127.0.0.1 --directory builds/web
```

Open [localhost](http://127.0.0.1:8759/). The [single-threaded Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) needs WebAssembly and WebGL 2. The published build is on the `gh-pages` branch of this repository.

To rebuild the optional standalone preview, run `node tools/pack-local.cjs` after exporting. Open `builds/Dont Cash Out.html` in a current Chromium browser. This offline file has a separate save from GitHub Pages.

For the optional browser checks, run `npm ci`, `npx playwright install chromium` and `npm run check:web` inside `tools/` while the local server is running. To reprint the artwork, use `npm run art` and reimport in Godot.

### Build for Android

Install the Godot 4.8 Android export templates, JDK 17 and Android SDK with Platform 36, Build Tools 36.1.0, platform tools and the latest command-line tools. Point Godot's Android editor settings at the JDK and SDK. Set `JAVA_HOME` and `ANDROID_HOME` to the same directories.

Use a private keystore outside the repository. Supply its path, alias and password through `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. The key and store should use the same password. Run this in PowerShell 7 on Windows.

```powershell
./tools/android.ps1 -Godot 'path/to/godot_console.exe'
```

The Android preset exports an unsigned staging file. The script checks the notices, aligns the APK, signs it and verifies the result before replacing `builds/android/DontCashOut.apk`. For updates, keep the same application ID and signing key and increment `version/code` in `export_presets.cfg`. The displayed version comes from `project.godot`.

For the published game, the current signing certificate has subject `CN=umr414`. An [Android v3.1 signing lineage](https://source.android.com/docs/security/features/apksigning/v3-1) links it to the playtest. Android 13 and later see the current certificate. Devices on API 24 through 32 see the original one. To reproduce this rotation, supply `DCO_PREVIOUS_STORE` (the original single-key keystore), `DCO_PREVIOUS_PASSWORD` and `DCO_SIGNING_LINEAGE` alongside the current credentials. Other projects with a single signing key can omit all three. Keep both keys, their passwords and the lineage backed up outside the repository.

## Project map

| Path | Responsibility |
| --- | --- |
| `app/` | Main scene, safe margins, navigation and page transitions |
| `game/` | Standalone ticket rules, wallet transactions and save recovery |
| `ui/` | Responsive pages, practice, settings, shared buttons, sliders, text and foil mask |
| `dice/` | Rigid body, collision tray, beveled mesh and unlit ink shaders |
| `art/` | Printed animation strips, icons, fonts and font licenses |
| `audio/` | Original loop, dialog filter and synthesized paper, die, stamp and coin effects |
| `tools/`, `tests/` | Art sources, browser checks, rules, physics and layout tests |
| `platform/` | Browser shell and Android launcher layers |
| `licenses/` | Engine and dependency notices for both builds |

## Credits

Made with [Godot Engine](https://godotengine.org/). See the [engine license](licenses/godot.txt) and [dependency notices](licenses/godot-dependencies.txt). The lettering uses Lilita One, Barlow, Barlow Condensed and Archivo Black with their [OFL notices](art/fonts/). The four main colors are from Nathan Kirby’s [Blank VHS Box](https://lospec.com/palette-list/blank-vhs-box).
