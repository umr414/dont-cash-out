# Design notes

One ticket asks one question. Keep the points you have or risk them for an exact hit?

For example, a target of 12 and a total of 10 let you take 10 points now. Rolling a 1 leaves you with 11 and another decision. A 2 pays 24 immediately. Anything higher loses this ticket. Previously banked points, bucks and other tickets stay safe.

## Balance

Each target is an independent uniform draw from 1 to 25 inclusive. Successive tickets can have the same number. Each throw makes one uniform draw from 1 to 6. Holding or tapping again during the spin extends that throw. The odds and the number of draws stay the same.

Players start with three tickets. A point trades for two bucks. Both the single and five-pack cost ten bucks per ticket. The 1,000-buck challenge uses the current spendable balance and records its all-time high. Spending afterwards never removes the achievement.

Run `node tools/balance.cjs` to enumerate all die outcomes for each target and compare stopping rules. A strategy that stops before the first risky roll averages 10.72 points per ticket. Rolling with four or more to go averages 11.55. Always taking the risk averages 7.40. These are expected values across random tickets, not guaranteed returns. At small targets the required first throw can bust. A player without a ticket, an active run or enough combined points and bucks for a ticket gets one free replacement.

## Committing a run

1. Pressing the silver surface creates the active ticket, decrements the inventory and saves both together. Leaving before a scratch is free.
2. A roll commits its value, resulting total and any payout before the animation. Reloading mid-throw displays the settled outcome. The display cannot reroll a number.
3. Only an open ticket accepts a roll or cash out. A result remains a receipt until dismissed. Loading a receipt never credits it again.
4. The shop can change the balances without touching the active card. Inventory distinguishes unspent points from lifetime points earned.
5. Browser saves use the local key `dont-cash-out.wallet.v1` and a last-good backup. Native saves use `user://wallet-v1.json`. Validation checks the face, target, total, roll count, outcome and ledger before loading.

## Rolling

Press **Roll** or the die to launch. The first physics step starts a turn around the vertical axis so the corners can clear the table. Holding sustains the spin. An extra tap gives it another 180 ms of drive from its current pose.

On release, a cubic ease-out brings the die to its saved face. The last eighth of that turn and the bounce ignore input. A late press cannot queue a second throw. The next press works as soon as the die lands, even during the score fade. Switching focus releases the hold. With motion off, the previous face stays still until the gesture ends.

## Ink and motion

The typesetting and illustrations share a 360-unit portrait column and a three-times raster scale. The launcher mark is centered inside the [adaptive icon safe zone](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive). Other screen sizes use the same design measurements. The action buttons stay near the thumb while surplus height goes toward the die and breathing room between groups.

| Ink | Hex | Main uses |
| --- | --- | --- |
| Paper | `#FEF6DD` | Page and die table |
| Red | `#E1202D` | Title bursts, action buttons and stamps |
| Yellow | `#EDD600` | Die, ticket, exact hit and cash out |
| Cyan | `#A0C5C6` | Target and wallet |
| Black | `#000000` | Text, outlines, offset shadows and halftones |
| Gray | `#C5C4BC` | Foil and unavailable actions |

The drawings under `tools/ink` define the anchors, corner variations and registration of each of three cels. The printed strips play at one drawing every 200 ms. Interface fades use cubic easing. The die is the sole 3D object. Its face is chosen before launch. Godot simulates the impulse, gravity, collisions and rebound while the airborne angular velocity guides the die onto that face. The ink shader uses halftone dots instead of light gradients, with an inverted shell closing the silhouette. The motion setting freezes the line work and skips the airborne animation without changing results.
