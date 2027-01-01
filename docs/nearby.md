# Multiplayer

Play on two to four devices or share one. The network modes have a buck goal and private dares. Pass & Play has a point goal.

## Getting a table together

| Mode | How to join |
| --- | --- |
| Online | One player opens **Multiplayer → Host Online** in the Android app or [web game](https://umr414.github.io/dont-cash-out/). Friends select **Join Table** and enter the seven-character code on any supported network. Use 1.2 on all devices. |
| Offline hotspot | Make a Wi-Fi hotspot or use trusted Wi-Fi. Connect all the other devices. Choose **Host Offline** on Android. Tap the code to show the QR. Guests can scan it to play in a browser, or type the six- or eight-character code into their Android app. Wi-Fi is required but mobile data can stay off. |
| Pass & Play | Open **Multiplayer → Pass & Play** on one device, choose the number of players and enter their names in turn order. No connection or room code is required. |

For online games, enter the code in the Android app to stay in it. An online QR code opens the GitHub Pages game. Each device makes an outbound connection to the room service. Keep the host and guests in the foreground.

## Sharing a device

Choose a goal from 50 to 500 points, with optional Lives and Hard Mode. The default is 100 points. Each player starts with 10 bucks. Buy one ticket, scratch it, finish the run and hand over the device when the next name appears. Trade points for more ticket money at the start of later turns. Trading leaves the cumulative score intact. Tap the blue strip for standings. Reach the goal first or be the last player with hearts. Closing the game discards this match. Your solo progress stays separate.

## Network matches

A browser guest needs WebAssembly and WebGL 2. Keep the game in the foreground. On a phone, allow local network access if prompted. If a camera cannot read the code, type the displayed local URL including the part after `#`. A guest Wi-Fi network that isolates devices can prevent joining. Try a private hotspot instead.

The host picks a goal between 50 and 750 bucks in steps of 25, plus **Shop Cooldown**, **Lives** and **Hard Mode**. Changing rules clears all Ready votes. Enter a name of up to ten characters. Under **Set the Stakes**, write one sentence of at most 39 words and 160 characters. Pick a harmless dare such as “Give the room a weather report.” Tap **Ready**. The host starts once two to four players are ready.

## At the table

- Play simultaneously. Each player starts with five tickets and no bucks. Everyone sees the same set of five distinct targets from 4 through 25, shuffled independently. Subsequent groups work the same way. Each die has an independent sequence.
- Scratch one ticket. Roll as often as you like. Use Cash Out to keep your running total. An exact hit scores twice the target. Going over pays zero. **Hard Mode** locks Cash Out with six or fewer left, even at the start of a small ticket.
- **Trade at the shop.** Tap the storefront next to the back arrow. Trade all your points for two bucks each. Only bucks count toward the race. **Trade to Win** opens the shop when one trade would reach the goal. Confirm the trade to win.
- **Buy tickets.** Choose one ticket for 10 bucks or five for 50. You can return to a scratched ticket and keep its target. Each purchase pauses buying for the whole table, including the buyer. The host sets the delay from 0 to 5 seconds in half-second steps. The default is one second. Set it to zero to remove the delay. Trading stays open.
- The host checks orders in arrival order. If two players buy at once, the first valid purchase starts the countdown. The other player keeps their bucks. A refused order never restarts the timer.
- **Rescue.** After your last ticket, if even trading all your points would leave you short of 10 bucks, lose one heart and get a ticket. Losing the final heart puts you in spectator mode. With Lives disabled, each rescue supplies one free ticket. A busy shop never costs a heart.
- Tap the arrows on the blue ticket to cycle through rivals. Its square die shows the latest throw, beside their total and target. The counters show bucks, points and tickets. Tap the center for the full standings and hearts.
- The host confirms the first player at or above the goal, or the last player with hearts. Active seats rank by bucks. Ties share a place. Eliminated players rank below the others in reverse elimination order.
- Read the standings and each losing dare, then reveal the winning one. It applies to everyone except the winner, including eliminated players, regardless of rank or ties. Tap **OKAY.** to return to the title. The solo wallet is unchanged.

<p>
  <img src="nearby-dare.png" alt="Mia’s winning dare on torn paper, addressed to Ace, Sol and Bo" width="32%">
  <img src="nearby-crash.png" alt="Don’t Crash Out in three stamped lines with a yellow star" width="32%">
</p>

## Match length

The standard default is 500 bucks. Enabling Hard Mode suggests 250 unless the host already picked a custom goal. The host can set 500 in either mode.

| Players | Normal, 500 bucks | Hard, 250 bucks |
| --- | --- | --- |
| 2 | 3m 57s | 3m 55s |
| 4 | 3m 42s | 3m 15s |

These are simulated medians from `tests/pace.gd`, with 500 matches per setting. The estimate budgets 3.25 seconds per ticket plus 1.35 seconds per roll. A shop visit adds two seconds to trade and another second to buy a bundle. The simulation excludes competing orders. Simulated players bank with four or fewer left in Normal and with seven to ten left in Hard. Lobby time and reveals are excluded. Real players can hold the die or take their time reading. There is no timer ending a race.

## Connection and privacy

**Offline Android host.** The host serves a bundled copy of the game during the lobby only. A browser guest downloads it over local HTTP on TCP 41481. The app and browser exchange small JSON messages over a direct WebSocket on TCP 41480. This path uses no external service. Use trusted Wi-Fi or a hotspot. Local connections are unencrypted and the room code encodes a local address plus a random invitation value. Keep it private. Do not expose these ports to the public internet.

**Online play.** Both the Android app and browser connect to a Cloudflare Worker with secure WebSockets. One Durable Object per room routes messages between guests and the host. The service can see the messages it forwards. The Worker does not write game data to a database. Names, scores, actions and end-of-game dares pass through the relay. There is no public room list or player account.

If you cannot join, make sure all players use 1.2 and check that the host is still in the lobby. A restricted network may block secure WebSockets. Try a different connection or use a hotspot with an Android host if everyone is together. Rooms made with the old 1.1 browser protocol are incompatible.

Keep the room code private. Players can leave and rejoin an open lobby. If a player disconnects during the race, the table closes without a dare. A completed match keeps its results.

Until the winner is confirmed, each proposed dare stays in memory on its author's device. Ready sends only a vote and rule revision. Once the final score arrives, devices exchange the lines for the reveal sequence. A missing proposal has a fallback so it cannot stall the results. The game does not save the proposals to disk. A small English filter rejects some explicit and dangerous wording. Anyone may decline a dare regardless of what the filter accepts.

## Source map

- `party/table_session.gd` coordinates a single table. `table_link.gd` selects the LAN socket or the secure relay in `party/room_relay.gd`. `platform/web/rooms.js` handles invitation links and optional development transports. See [the relay notes](../server/README.md). `guest_page.gd` serves only the specified compressed runtime files.
- `party/table_rules.gd` checks actions, evaluates the standings and declares the winner. `match_hand.gd` reuses the solo ticket and payout logic. Players send actions such as spin, trade or buy. The host reproduces each draw, confirms orders using a per-player serial number and publishes the result. The host times the pause and guests display the remaining duration. Use private rooms with friends. The shared seeds are predictable and unsuitable for wagers.
- `ui/lobby.gd`, `match_options.gd` and `table_sheet.gd` handle names, rules and invitations. `score_ticket.gd` and `standings.gd` reuse the same counter reels. `results.gd` stages the reveal locally. `finale_print.gd` fits the winning dare to the paper and stamps each word of the final panel separately. The three ink frames for each element come from `tools/ink/finale.cjs`.
- Build with `tools/web.ps1` before `tools/android.ps1`. `tools/bundle-web.ps1` makes the standalone upload ZIP. Only the APK includes the precompressed copy of the browser build.
