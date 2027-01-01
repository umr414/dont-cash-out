# Game design notes

For the race rules, room codes and private reveals, see [Nearby](nearby.md). The wallet below describes Play Solo.

One ticket asks one question. Keep the points you have or risk them for an exact hit?

For example, a target of 12 and a total of 10 let you take 10 points now. Rolling a 1 leaves you with 11 and another decision. A 2 pays 24 immediately. Anything higher loses this ticket. Previously banked points, bucks and other tickets stay safe.

## Balance

Each target is an independent uniform draw from 4 to 25 inclusive. Successive tickets can have the same number. Each throw makes one uniform draw from 1 to 6. Holding or tapping again during the spin extends that throw. The odds and the number of draws stay the same.

Players start with three tickets. A point trades for two bucks. Both the single and five-pack cost ten bucks per ticket. The 1,000-buck challenge uses the current spendable balance and records its all-time high. Spending afterwards never removes the achievement.

Run `node tools/balance.cjs` to enumerate all die outcomes for each target and compare stopping rules. A strategy that stops before the first risky roll averages 12.06 points per ticket. Rolling with four or more to go averages 13.00. Always taking the risk averages 8.30. These are expected values across random tickets, not guaranteed returns. At small targets the required first throw can bust. A player without a ticket, an active run or enough combined points and bucks for a ticket gets one free replacement.

## Committing a run

1. Pressing the silver surface creates the active ticket, decrements the inventory and saves both together. Leaving before a scratch is free.
2. A roll commits its value, resulting total and any payout before the animation. Reloading mid-throw displays the settled outcome. The display cannot reroll a number.
3. Only an open ticket accepts a roll or cash out. A result remains a receipt until dismissed. Loading a receipt never credits it again.
4. The shop can change the balances without touching the active card. Inventory distinguishes unspent points from lifetime points earned.
5. Browser saves use the local key `dont-cash-out.wallet.v1` and a last-good backup. If both are absent, the game reads the preview wallet from the same browser origin. All new saves go to the stable key. Native saves use `user://wallet-v1.json`. Validation checks the face, target, total, roll count, outcome and ledger before loading.

## First play and resets

How to Play opens for a new wallet. Dismissing the guide or finishing practice records that it has been seen. Older saves resume directly with their previous sound and motion preferences. A confirmed reset replaces both save slots with the new wallet, keeps the settings and shows the guide again.

Practice uses the same scratch surface and die controls as a live ticket. A fixed target of 8 and a first roll of 5 make the decision concrete. Cash Out keeps 5 demo points. Rolling again shows a 3 and pays 16 demo points for the exact hit. Practice keeps its own state, so it can be opened over a live ticket without changing the target, results, money or next random draw.

![Settings](nearby-settings.png)

## Rolling

Press **Roll** or the die to launch. The first physics step starts a turn around the vertical axis so the corners can clear the table. Holding sustains the spin. An extra tap gives it another 180 ms of drive from its current pose.

On release, a cubic ease-out brings the die to its saved face. The last eighth of that turn and the bounce ignore input. A late press cannot queue a second throw. The next press works as soon as the die lands, even during the score fade. Switching focus releases the hold. With motion off, the previous face stays still until the gesture ends.

## Ink and motion

The artwork uses a three-times raster scale. The launcher mark is centered inside the [adaptive icon safe zone](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive). The page fits the safe area around cutouts and gesture bars. A 360 × 640 reference layout stacks controls in portrait. A 704 × 410 reference layout puts art on the left and decisions on the right in landscape and square windows. Excess space becomes a margin on very wide or tall screens. The interface slider adjusts the game within those bounds. Dialogs fit independently to keep their controls reachable during a resize.

![The landscape layout keeps the die clear of the score and controls](landscape.png)

| Ink | Hex | Main uses |
| --- | --- | --- |
| Paper | `#FEF6DD` | Page and die table |
| Red | `#E1202D` | Title bursts, action buttons and stamps |
| Yellow | `#EDD600` | Die, ticket, exact hit and cash out |
| Cyan | `#A0C5C6` | Target and wallet |
| Black | `#000000` | Text, outlines, offset shadows and halftones |
| Slate | `#212E46` | Dark paper with light lettering. Saturated fills, outlines and shadows keep their original inks. |
| Gray | `#C5C4BC` | Foil and unavailable actions |

The drawings under `tools/ink` define the anchors, corner variations and registration of each of three cels. The printed strips play at one drawing every 200 ms. Interface fades use cubic easing. Switching off Line wobble freezes the drawings and die outline. Roll animation controls the throw separately. New browser saves honor the system preference for reduced motion.

The die is the only 3D object. Godot simulates its impulse, gravity, collisions and rebound. While it is airborne, its angular velocity guides it toward the face chosen before launch.

Both builds use the same beveled mesh, physical pose, orthographic camera and three ink frames. The browser draws the mesh in a 3D viewport. On Android a vertex shader projects the same triangles onto the canvas to avoid losing the die on drivers that mishandle transparent 3D buffers. Both paths use `dice/print_face.gdshaderinc` for the pips, outlines and dotted shading. The tray applies the yellow ink to the finished silhouette.

## Four-color printing

The color halftone shader samples the finished page once. It separates each fill into cyan, magenta, yellow and black and varies dot area with ink coverage. The four square grids use 15°, 75°, 0° and 45°, following [Adobe’s screen angles](https://helpx.adobe.com/indesign/desktop/print/ink-and-color-management/specify-halftone-frequency-and-resolution.html) modulo 90°. They share an origin at the top left of the screen. This keeps the dots in place across art, buttons and dialogs while outlines wobble and the die rolls.

The short edge fits 72 cells, with a four-pixel minimum period for small displays. Ivory and slate get separate impression strengths on the same grids. Slate holds a visible four-ink texture at 14% strength while black strokes stay solid. Disabling Color halftone bypasses the entire screen pass and restores the original flat colors. The ink shadows and side shading drawn into the original illustrations remain.

## Sound

The initial mix is 80% effects and 80% music. The 48-second original loop plays continuously across pages. Opening a dialog fades the music down by 5.5 dB and lowers the filter cutoff to 1,050 Hz. Closing it restores the mix. The filter only affects the music. The final censor tone belongs to Sound effects. Quick mute, each volume and the visual settings persist locally.
