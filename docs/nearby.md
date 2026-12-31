# Nearby · multiplayer snapshot

**Race to the buck target before your friends do.** The winner sets a dare for every other player. Anyone can pass.

## Getting a table together

| Where the host plays | How to join |
| --- | --- |
| Android preview | Connect to the same trusted Wi-Fi or phone hotspot. Host a table, then tap the code. Guests can scan the QR with their camera and open the link in a browser. Android guests can also type the code in the app. |
| Browser on a phone or computer | Open the [web preview](https://umr414.github.io/dont-cash-out/nearby-shop/) on each device. Enter different names. Choose **Host Web Room** on one device. On each other device choose **Join Table**, enter the seven-character code and confirm. The host can also tap the code to share a link or QR. |
| Godot on a computer | Run the Web export first to include the local guest page. Choose the network address that the guests can reach. |

Use the same snapshot on all devices. Room codes have no spaces. Browser rooms use seven characters and need internet access for setup. Entering a web code in the Android preview opens the browser for that game. Native Android rooms use six or eight characters. They work offline, including for browser guests who load the game directly from the host.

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

**Android host.** The host serves a bundled copy of the game during the lobby only. A browser guest downloads it over local HTTP on TCP 41481. The app and browser exchange small JSON messages over a direct WebSocket on TCP 41480. This path uses no external service. Use trusted Wi-Fi or a hotspot. Local connections are unencrypted and the room code encodes a local address plus a random invitation value. Keep it private. Do not expose these ports to the public internet.

**Web host.** Choosing an online room loads the bundled [PeerJS library](../third_party/peerjs/). [PeerJS Cloud](https://peerjs.com/server/cloud) introduces browsers using a temporary room ID. Google STUN helps them find reachable addresses. These services receive connection metadata. Peers may learn each other’s network addresses. Names, scores and postgame dares use direct WebRTC data channels. There is no TURN relay, account or public room list. The game closes its signaling connection when the race starts.

If a web room won’t connect, check that both devices have the updated site, that the host is still in the lobby, and that both browsers support WebRTC. Some networks block direct connections. Try the same Wi-Fi or use the Android host and scan its local QR. If the page still offers only a tab test, open the published link in a fresh tab and reload.

Keep the room code private. Players can leave and rejoin an open lobby. If a player disconnects during the race, the table closes without a dare. A completed match keeps its results.

Until the winner is confirmed, each proposed dare stays in memory on its author's device. Ready sends only a vote and rule revision. Once the final score arrives, devices exchange the lines for the reveal sequence. A missing proposal has a fallback so it cannot stall the results. The game does not save the proposals to disk. A small English filter rejects some explicit and dangerous wording. Anyone may decline a dare regardless of what the filter accepts.

## Source map

- `party/table_session.gd` coordinates a single table. `table_link.gd` switches between local sockets, browser WebRTC and a same-browser diagnostic. `platform/web/rooms.js` manages the web connections. `guest_page.gd` serves only the specified compressed runtime files.
- `party/table_rules.gd` checks actions, evaluates the standings and declares the winner. `match_hand.gd` reuses the solo ticket and payout logic. Players send actions such as spin, trade or buy. The host reproduces each draw, confirms orders using a per-player serial number and publishes the result. The host times the pause and guests display the remaining duration. This is a friends-only prototype with predictable shared seeds, unsuitable for wagers.
- `ui/lobby.gd`, `match_options.gd` and `table_sheet.gd` handle names, rules and invitations. `score_ticket.gd` and `standings.gd` reuse the same counter reels. `results.gd` stages the reveal locally. `finale_print.gd` fits the winning dare to the paper and stamps each word of the final panel separately. The three ink frames for each element come from `tools/ink/finale.cjs`.
- Build with `tools/web.ps1` before `tools/android.ps1`. `tools/bundle-web.ps1` makes the standalone upload ZIP. Only the APK includes the precompressed copy of the browser build.
