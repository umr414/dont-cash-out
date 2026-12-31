# Test plan

Run the tests in a disposable context. Never modify a player's save.

| Area | Exercise | Inspect |
| --- | --- | --- |
| First visit | Load with no save. Check sound twice, help, motion twice, back, shop and inventory. | Clear hierarchy, visible title, first tap, paper frame, no duplicate panels. |
| Ticket | Tap Play. Press and slowly swipe the grey patch. Repeat with one tap. | One ticket spent on contact, visible cut, new target, no second card until the run ends. |
| Die | Tap Roll, tap the die, flick up, hold, tap rapidly, release, reload mid-air. | Spin starts on press. The old total stays visible while spinning. One throw adds one face. Shadow and all three ink frames fit. |
| Landing | Press again as the face becomes readable and hold through the bounce. Tap again after landing. | Late input cannot restart or queue a throw. A new press works during the score fade. |
| Interruptions | Move focus during a hold. Try with motion off and on a target of 1. | No stuck press, extra draw, premature receipt or double payout. |
| Rewards | Finish on, over and below the target. Repeat taps during the transition. | Receipt, points earned exactly once, correct next action. |
| Economy | Trade all, buy one, buy five, try insufficient funds, reach 1,000 and continue. | Correct labels, wallet, lifetime stats, free ticket only when stuck. |
| Resume | Return to title, enter the shop during a run and return. Refresh on scratch and receipt. | Same target and score, retained balances, no free re-roll or duplicate result. |
| Recovery | Corrupt the newest record. Deny storage. Test no audio. | Last good record restored, page remains usable in private contexts. |
| Layout | Check small, tall, desktop, landscape and cutouts. Rotate during a throw. | No overlapping controls or clipping. Lettering, halftones, palette and die remain consistent. |
| Interaction | Use mouse, touch, keyboard, rapid presses and one-handed play. | Press depth, hover, no accidental double action or stuck input. |
| Publishing | Load GitHub Pages fresh and compare deployed files with the local release. | Game available over HTTPS without an account. |

## Repeat the checks

With Godot 4.8, use `./tools/web.ps1 -Godot 'path/to/godot'`. The build fails on script errors as well as nonzero engine exits. The tests use an independent save and leave the player’s wallet untouched.

- `tests/rules.gd` runs 5,000 seeded tickets and checks all 1,950 possible combinations of a target, a lower total and a die face. It also exercises interrupted saves, invalid records, last-good fallback, trading and the milestone.
- `tests/dice.gd` starts from each face and throws to each face in both directions for taps, holds and bursts. It checks the first 33 ms, tries to interrupt every readable frame, counts impacts and landings, measures the physical orientation before any corrective pose and checks the projection against the tray.
- `tests/roll_input.gd` checks overlapping score fades, alternating between the button and the die, and losing focus mid-throw. It runs with motion on and off against an isolated wallet.
- `tools/web-test.cjs` drives Chromium at phone size. It uses real input and records screenshots in `builds/review/`. The suite also seeds disposable browser saves to reproduce rare boundary states independently of luck.
- The artwork is reproducible with `npm run art` in `tools/`. A fresh rebuild of the 25 printed PNGs matched the checked-in files.

After installing the tools as described in the README, run the following from the project root. For the first command, serve the Web export at port 8759.

```powershell
node tools/web-test.cjs
node tools/web-test.cjs https://umr414.github.io/dont-cash-out/
node tools/pack-local.cjs
node tools/web-test.cjs --offline
```

## First Web playtest

The clean checkout exported successfully. The rules run reported 86,476 checks. All 72 physical throws landed on their selected faces. Local playthroughs covered Chromium, Firefox and WebKit. Chromium also ran the single-file version. The public site delivered all 16 requested files with the same contents as the export.

Visual review included 320 × 568, 360 × 800, 390 × 932, desktop and a landscape rotation during a hold. The safe-area check used a simulated notch and bottom gesture area. The game remained playable with browser local storage and audio access blocked. The title drawing cycled through three distinct frames and held one frame with motion off.

## Roll controls

All 216 tap, hold and repeated-tap throws landed on the chosen face. The 60 Hz run measured 32 degrees of rotation by the second physics step. All 4,658 attempted boosts in the last eighth of the turn and the bounce were ignored. The 260 input checks passed with both motion settings.

Frame review covered a tap, a held release and a burst. The cutoff preceded the final face settling in each case. Chromium tests included holding through the landing, cancelling a touch, rotating the phone layout and releasing a hold on a target of 1. A keyboard check moved focus from Roll to Cash Out while Space was held. The die landed once and releasing Space did not cash out.

Browser testing used emulation on a desktop. Physical Android performance, touch ergonomics on hardware and system back navigation still need verification after approval for native packaging.
