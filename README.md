# Don't Cash Out!

[Play on GitHub Pages](https://umr414.github.io/dont-cash-out/) · [How the game works](docs/game.md) · [Test plan](docs/qa.md)

**Can you win 1,000 bucks?** Scratch a ticket, roll toward its target and decide whether to keep your points or risk them for double.

<p>
  <img src="docs/title.png" alt="Title, play, shop and inventory" width="24%">
  <img src="docs/scratch.png" alt="Scratch the silver patch to activate a ticket" width="24%">
  <img src="docs/decision.png" alt="Five away from the target with a choice to roll again or cash out" width="24%">
  <img src="docs/perfect.png" alt="An exact hit pays twice the target" width="24%">
</p>

## Play

1. Scratch or tap the foil to reveal a number from 1 through 25. Your first touch spends one ticket and locks that target.
2. Tap **Roll**. Hold or tap again while the die spins to keep it moving. Once the top face starts to settle, that throw is locked. It adds one number to your total.
3. **Cash Out** banks your current total as points. Match the target exactly for twice its value. Go over and this ticket pays zero.
4. In the **Shop**, trade all banked points for 2 bucks each. A ticket costs 10 bucks. Your first three are free.
5. Track your balance and records in **Inventory**. Reaching 1,000 bucks marks the achievement permanently. You can keep playing.

Tap the die or flick it up to throw. The speaker controls sound. The question mark opens the rules and motion switch. If you run out of tickets and cannot afford another after exchanging your points, the shop gives you one free replacement.

Bucks are fictional. There are no payments, ads or prizes. The wallet and current run are saved locally in this browser or on this device. Clearing site data removes browser saves.

## Run from source

Open `project.godot` in Godot **4.8 stable** with the Compatibility renderer, then run the main scene. The finished artwork is checked in. Node is only used for optional development tools.

For the browser build install the matching Godot Web export templates. This command imports the project, checks the rules and physical throws, and exports to `builds/web`.

```powershell
./tools/web.ps1 -Godot 'path/to/godot'
python -m http.server 8759 --bind 127.0.0.1 --directory builds/web
```

Open [localhost](http://127.0.0.1:8759/). The [single-threaded Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) needs WebAssembly and WebGL 2. The published build is on the `gh-pages` branch of this repository.

To rebuild the optional standalone preview, run `node tools/pack-local.cjs` after exporting. Open `builds/Dont Cash Out.html` in a current Chromium browser. This offline file has a separate save from GitHub Pages.

For the optional browser checks, run `npm ci`, `npx playwright install chromium` and `npm run check:web` inside `tools/` while the local server is running. To reprint the artwork, use `npm run art` and reimport in Godot.

## Project map

| Path | Responsibility |
| --- | --- |
| `app/` | Main scene, safe margins, navigation and page transitions |
| `game/` | Standalone ticket rules, wallet transactions and save recovery |
| `ui/` | Title, play, shop and inventory, shared buttons, text and foil mask |
| `dice/` | Rigid body, collision tray, beveled mesh and unlit ink shaders |
| `art/` | Printed animation strips, icons, fonts and font licenses |
| `audio/` | Short synthesized paper, die, stamp and coin effects |
| `tools/`, `tests/` | Optional art sources, browser checks, rules and physics tests |
| `platform/` | Browser shell and engine notices |

The repository includes a Web export preset. Android packaging is deferred until playtesting is approved.

## Credits

Made with [Godot Engine](https://godotengine.org/). See the [engine license](platform/web/licenses/godot.txt) and [dependency notices](platform/web/licenses/godot-dependencies.txt). The lettering uses Lilita One, Barlow, Barlow Condensed and Archivo Black with their [OFL notices](art/fonts/). The four main colors are from Nathan Kirby’s [Blank VHS Box](https://lospec.com/palette-list/blank-vhs-box).
