# Test plan

Run the tests in a disposable context. Never modify a player's save.

| Area | Exercise | Inspect |
| --- | --- | --- |
| First visit | Load with no save. Check sound twice, help, motion twice, back, shop and inventory. | Clear hierarchy, visible title, first tap, paper frame, no duplicate panels. |
| Ticket | Tap Play. Press and slowly swipe the grey patch. Repeat with one tap. | One ticket spent on contact, visible cut, new target, no second card until the run ends. |
| Die | Tap Roll, tap the die, flick up, hold while safe, let go, reload mid-air. | Value increases by the top face. Shadow and all three ink frames fit. A hold stops before risking a bust. |
| Rewards | Finish on, over and below the target. Repeat taps during the transition. | Receipt, points earned exactly once, correct next action. |
| Economy | Trade all, buy one, buy five, try insufficient funds, reach 1,000 and continue. | Correct labels, wallet, lifetime stats, free ticket only when stuck. |
| Resume | Return to title, enter the shop during a run and return. Refresh on scratch and receipt. | Same target and score, retained balances, no free re-roll or duplicate result. |
| Recovery | Corrupt the newest record. Deny storage. Test no audio. | Last good record restored, page remains usable in private contexts. |
| Layout | Check small, tall, desktop, landscape and cutouts. Rotate during a throw. | No overlapping controls or clipping. Lettering, halftones, palette and die remain consistent. |
| Interaction | Use mouse, touch, keyboard, rapid presses and one-handed play. | Press depth, hover, no accidental double action or stuck input. |
| Publishing | Load GitHub Pages fresh and compare deployed files with the local release. | Game available over HTTPS without an account. |
