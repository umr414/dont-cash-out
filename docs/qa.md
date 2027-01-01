# Test plan for 1.2

Check both local and hosted versions. Use disposable browser profiles and test devices for upgrade checks. Historical results at the end apply only to the earlier builds.

## Multiplayer

| Check | Expected |
| --- | --- |
| Update Android | Start a run on official 1.1 (build 7). Install 1.2 (build 9) in place. Confirm the same package, wallet, settings and active target. Cash Out Nearby must remain separate. |
| Browser upgrade | Check a 1.0 save, a preview save, both and a stable backup. The stable wallet takes priority. Next saves must use the stable key and leave preview data intact. |
| Web room | Open two independent browsers. Host on one, then use Join Table on the other. Try both the seven-character code and the invite link. Lowercase letters normalize and spaces disappear. Confirm the relay remains connected after the deal. Verify a live roll in each direction. |
| Android and browser | Test both hosting directions on separate networks. The app stays in the foreground when joining by code. Scanning an online QR opens GitHub Pages. |
| Pass & Play | Seat two or four players. Change the goal, lives and Hard Mode. Verify the red handoff, order, separate wallets, single-ticket turns, rescues and cumulative score after trades. |
| Offline web | Wait for Settings → Saves to confirm offline readiness. Restart offline and resume a solo run. Check Pass & Play. Try exporting, cancelling, importing, then rejecting a broken backup. |
| itch.io | Play opens the live game on GitHub Pages. Test a 1.1 wallet, an empty frame and blocked storage. Check the optional transfer manually without sending progress in a URL. |
| Mobile WebGL | On an Android browser with a small fragment uniform limit, open the web export and then the Android host’s QR page. Check the console for shader link errors and verify the yellow die, pips and outline after the first practice roll. Both exports must use the small light and decal budgets. |
| Local only | Block all browser requests outside the host’s LAN address. A guest can still load the game, join, finish and see every dare. PeerJS should stay unloaded. |
| Host, QR and manual join | Same Wi-Fi or hotspot, Android app hosting. Android joins with a code. Browser loads the game from the phone. Wrong code, duplicate name and full lobby give a visible refusal. |
| Rules | Guests can read the rules. Only the host can save them. Changes clear Ready votes. A player editing a proposal cannot start. |
| Privacy | Inspect the Ready packet. No name or dare text is needed with that vote. Dares leave their devices only after a confirmed result. |
| Finishing | Check a photo finish, last survivor, a tie for last, host leaving at the scores and a disconnect mid-game. Only a completed match reveals dares. |
| End screens | Winner and time, standings, one losing dare at a time, winning dare, three stamps, final button alone, bleep and a gentle fade back to the title. The winning ticket names everyone except the winner, including players who lost their last heart. Long names use a short group label. |
| Dark paper | Turn on Dark mode. In a blank strip of the background, check that the color varies with Color halftone on, stays registered when opening Settings, and returns to solid slate with printing off. |
| Theme and sound | Fresh save starts in light mode with 80% music. Change only one player's preferences. Mute the music, reload and check the setting. Check the die, ink, locks, hearts and error messages in both themes. |

### Finale review

Verify a fresh Android launch with Color halftone on. Check the title, winning dare, last stamp and return to the menu on a GLES 3.0 device. A successful shader compilation alone can miss a solid-color screen. Compare the same views with printing off.

Run `godot --path . --script tests/finish_capture.gd` with a graphical renderer. The test writes PNGs to `builds/finale/` using a temporary four-player table. Compare the torn paper, centered dare and three separate words with the [reference captures](nearby.md#at-the-table). Check the star, side marks, button edges and the longest names at phone and landscape sizes. The halftone should disappear with printing off, and the heavier red ink should disappear on returning home.

## Solo and shared controls

Run the tests in a disposable context. Never modify a player's save.

| Area | Exercise | Inspect |
| --- | --- | --- |
| First visit | Load a fresh save, dismiss How to Play, reload, then reopen with ?. | One automatic guide on a new save. Existing players resume directly. |
| Practice | Scratch, roll and take 5. Repeat and roll a 3 for 16. Skip at each stage. | The actual wallet, active ticket and records stay unchanged. |
| Settings | Open the gear on each page, drag all three sliders, use arrow keys and reload. | Values preview immediately and persist. The panel stays under the pointer during zoom. |
| Audio | Compare the title and both dialogs. Mute by channel and by speaker. | Music softens smoothly under dialogs. Effects stay clear. Closing restores the level. |
| Motion | Toggle ink and roll separately. Compare still images over multiple animation frames. | Wobble off freezes all line work. Roll animation can still run. |
| Color halftone | Compare the same patch of ivory on the title, scratch screen and settings at 100% and 115%. Switch off the effect and reload. | Dot positions match pixel for pixel. The disabled setting gives a solid paper color and persists on the loading screen. |
| Reset | Cancel, then confirm during a run. Corrupt the new primary save. | Cancel keeps the wallet. A reset keeps preferences and starts with three tickets, a new guide and an empty history in both slots. |
| Ticket | Tap Play. Press and slowly swipe the grey patch. Repeat with one tap. | One ticket spent on contact, visible cut, new target, no second card until the run ends. |
| Die | Tap Roll, tap the die, flick up, hold, tap rapidly, release, reload mid-air. | Spin starts on press. The old total stays visible while spinning. One throw adds one face. Shadow and all three ink frames fit. |
| Landing | Press again as the face becomes readable and hold through the bounce. Tap again after landing. | Late input cannot restart or queue a throw. A new press works during the score fade. |
| Interruptions | Move focus during a hold. Try with motion off and on a target of 4. | No stuck press, extra draw, premature receipt or double payout. |
| Rewards | Finish on, over and below the target. Repeat taps during the transition. | Receipt, points earned exactly once, correct next action. |
| Economy | Trade all, buy one, buy five, try insufficient funds, reach 1,000 and continue. | Correct labels, wallet, lifetime stats, free ticket only when stuck. |
| Resume | Return to title, enter the shop during a run and return. Refresh on scratch and receipt. | Same target and score, retained balances, no free re-roll or duplicate result. |
| Recovery | Corrupt the newest record. Deny storage. Test no audio. | Last good record restored, page remains usable in private contexts. |
| Layout | Check small, tall, desktop, landscape and cutouts. Rotate during a throw. | No overlapping controls or clipping. Lettering, halftones, palette and die remain consistent. |
| Interaction | Use mouse, touch, keyboard, rapid presses and one-handed play. | Press depth, hover, no accidental double action or stuck input. |
| Publishing | Load GitHub Pages fresh and compare deployed files with the local release. | Game available over HTTPS without an account. |
| Android package | Verify signatures and alignment, inspect the manifest, check both adaptive icon layers at all densities. | The app launches in portrait, all ink fits the mask and only the network permission is declared. |
| Android lifecycle | Install on an empty emulator. Try practice, system Back, settings, scratch, roll and a cold launch during a run. | The wallet stays isolated from the browser. Settings and the active ticket survive relaunch. |

## Repeat the checks

With Godot 4.8, use `./tools/web.ps1 -Godot 'path/to/godot'`. The build fails on script errors as well as nonzero engine exits. The tests use an independent save and leave the player’s wallet untouched.

- `tests/nearby.gd` connects four real Godot WebSocket peers over loopback. It also tests filtering, invalid data, Hard Mode, goal boundaries, rescues, lives, privacy, scoring and disconnects.
- `tests/nearby_layout.gd` checks 100 window and scale combinations. It includes the name and dare fields, lobby, counter reels, lock icon, receipt controls, standings, invitation and match settings.
- `tests/bridge_host.gd` runs a local host for browser testing after a Web export. Launch with `godot --headless --script tests/bridge_host.gd -- --four`, open the printed URL, choose a name, write a dare and tap Ready. Three native seats are present. One plays to a short target automatically.
- `tests/pace.gd` simulates four race configurations. [Timing model](nearby.md#match-length).
- `tests/rules.gd` runs 5,000 seeded tickets and checks all 1,950 possible combinations of a target (including old saves below 4), a lower total and a die face. It also exercises interrupted saves, invalid records, last-good fallback, trading and the milestone.
- `tests/dice.gd` starts from each face and throws to each face in both directions for taps, holds and bursts. It checks the first 33 ms, tries to interrupt every readable frame, counts impacts and landings, measures the physical orientation before any corrective pose and checks the projection against the tray.
- `tests/roll_input.gd` checks overlapping score fades, alternating between the button and the die, and losing focus mid-throw. It runs with motion on and off against an isolated wallet.
- `tests/layout.gd` resizes the real controls through 20 viewport sizes and five interface scales. It checks bounds, overlap, scratch alignment, die input, controls and dialog fit with simulated safe margins.
- `tools/web-test.cjs` drives Chromium at phone size. It uses real input and records screenshots in `builds/review/`. The suite also seeds disposable browser saves to reproduce rare boundary states independently of luck.
- `tools/table-test.cjs` uses the local `?tabs=1` diagnostic for same-browser tests. It runs without internet.
- `node tools/web-room-test.cjs https://umr414.github.io/dont-cash-out/ --relay --shop` is an opt-in live check with two Chromium processes. For a private relay, see [local tests](../server/README.md).
- `node tools/web-saves-test.cjs --local` exercises offline launch, confirmation, cancellation and rejection of invalid backup files. Repeat with `--webkit`.
- `tests/pass_play.gd` and `tests/pass_layout.gd` check turn order, tickets, scores, match completion and responsive layout.
- The artwork is reproducible with `npm run art` in `tools/`. A clean run matched all 28 game PNGs and the three Android launcher layers byte for byte.

After installing the tools as described in the README, run the following from the project root. For the first three commands, serve the Web export at port 8759.

```powershell
node tools/web-test.cjs
node tools/table-test.cjs
node tools/web-room-test.cjs
node tools/web-test.cjs https://umr414.github.io/dont-cash-out/nearby/
node tools/pack-local.cjs
node tools/web-test.cjs --offline
```

## Earlier single-player builds

### First Web playtest

The clean checkout exported successfully. The rules run reported 86,476 checks. All 72 physical throws landed on their selected faces. Local playthroughs covered Chromium, Firefox and WebKit. Chromium also ran the single-file version. The public site delivered all 16 requested files with the same contents as the export.

Visual review included 320 × 568, 360 × 800, 390 × 932, desktop and a landscape rotation during a hold. The safe-area check used a simulated notch and bottom gesture area. The game remained playable with browser local storage and audio access blocked. The title drawing cycled through three distinct frames and held one frame with motion off.

## Roll controls

All 216 tap, hold and repeated-tap throws landed on the chosen face. The 60 Hz run measured 32 degrees of rotation by the second physics step. All 4,658 attempted boosts in the last eighth of the turn and the bounce were ignored. The 260 input checks passed with both motion settings.

Frame review covered a tap, a held release and a burst. The cutoff preceded the final face settling in each case. Chromium tests included holding through the landing, cancelling a touch, rotating the phone layout and releasing a hold on a target of 1. A keyboard check moved focus from Roll to Cash Out while Space was held. The die landed once and releasing Space did not cash out.

## Responsive layout, settings and practice

A clean source export passed 86,490 rule checks, 216 throws, 260 input checks and 10,500 geometry checks. The layout suite spans 240 × 320 to 3840 × 1080, including nearly square windows and all five sampled interface sizes from 80% to 115%.

Chromium playthroughs covered a fresh wallet, skipping practice, exact and cash-out examples, an active ticket underneath the tutorial, slider drags, keyboard adjustment, rotation, cancel and confirm. A pixel comparison checked that the idle die and page stopped moving with wobble off. Additional visual checks covered a simulated cutout and bottom inset, disabled storage and audio, and the reduced-motion preference.

Tests use isolated saves. The reset test verifies the backup as well as the current wallet. The game must still start with three tickets and retain preferences if the primary record is damaged immediately after resetting.

The audio check sampled the active Web Audio output across both overlays, a loop boundary, mute and unmute. Both overlays lowered the level and reduced the high frequencies. The Windows WebKit test checks the displayed pixels after rotation as well as the WebGL framebuffer. A fallback presents the live image on a 2D canvas after the first backing-size change on that port.

## Version 0.1.0

### Browser

Chromium completed the playthrough on both the local HTTP export and GitHub Pages. All 16 public files matched the export byte for byte. The standalone HTML file also passed the offline checks for practice, input, recovery of an interrupted roll, layout and settings. The print test checked dot positions across different pages and interface scales. Disabling Color halftone restored flat paper and persisted after a reload.

### Android package

The signed APK has application ID `com.umr414.dontcashout`, version 0.1.0 (code 1), minimum API 24 and target API 36. It uses OpenGL ES 3.0. The manifest has no permission requests. The package contains ARMv7, ARM64 and x86-64 libraries, the original loop and all six license files.

Android Build Tools verified the v2 and v3 signatures and 16 KiB ZIP alignment. All 64-bit library load segments were aligned to at least 16 KiB. The foreground and monochrome ink fit inside a 66-unit circle on a 108-unit grid in all five exported launcher densities.

### Die and controls

On an Android 7.0 emulator the original transparent 3D render target lost the die while the game continued scoring. The Android export now projects the same 3D mesh into the canvas. Check the side pips, outline and shadow in motion as well as the top number after landing. Four comparison poses, including a midair rotation, matched the browser die. The physics suite exercised both rendering paths.

At 360 × 720, practice showed 5 followed by 3 and a payout of 16. Closing practice left all three tickets. A standard Android Back press closed Settings and returned to the title. Disabling line wobble and four-color printing left the physical roll active. The running total stayed at zero throughout a held throw and increased once on release.

A cold launch restored the active target of 15, score of 2 and display preferences. Cashing out left two tickets. The shop converted the two points to four bucks. Inventory recorded one real ticket, one cash-out and no practice results.

On Android 11 at 480 × 960, the same signed APK opened How to Play, accepted a scratch and spun the die while Roll was held. The total stayed at zero until release. The top face and total both showed 5. Cashing out kept 5 demo points and left the three real tickets intact.

The APK downloaded from the public release matched the tested file byte for byte and passed signature and alignment checks again. Both Android tests used x86-64 software emulators. Frame rate, touch feel, ARM execution and speaker playback remain unverified on a physical phone.

## Version 1.0.0

The first stable single-player version retains the 0.1.0 game and save format. The APK has version code 2 and the original package name. Comparing the two archives showed changes only in Android package metadata, signing entries and the Godot project settings and their index. Build Tools verified v2, v3 and v3.1 signatures, including separate verification for API 24–32 and API 33+. The original certificate fingerprint matches the playtest. The newer certificate is issued to `umr414`.

The 1.0 web build passed the local playthrough and the offline HTML checks. All 16 public files on GitHub Pages matched the release export.
