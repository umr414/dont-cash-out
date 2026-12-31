# Nearby · preview 1

**Race to the buck target before your friends do.** The winner reveals the dare for last place. Everyone can pass.

## Getting a table together

| Where the host plays | How to join |
| --- | --- |
| Android preview | Connect to the same trusted Wi-Fi or phone hotspot. Host a table, then tap the code. Guests can scan the QR with their camera and open the link in a browser. Android guests can also type the code in the app. |
| Browser test | Choose **Host in Tabs**. Open another tab at the same URL in the same browser profile on that device and choose **Join Table**. The five-character code only works in that browser context. |
| Godot on a computer | Run the Web export first to include the local guest page. Choose the network address that the guests can reach. |

A browser guest needs WebAssembly and WebGL 2. Keep the game in the foreground. On a phone, allow local network access if prompted. If a camera cannot read the code, type the displayed local URL including the part after `#`. A guest Wi-Fi network that isolates devices can prevent joining. Try a private hotspot instead.

The host picks a goal between 50 and 750 bucks in steps of 25, plus **Lives** and **Hard Mode**. Changing rules clears all Ready votes. Enter a name of up to ten characters. Under **Set the Stakes**, write one sentence of at most 39 words and 160 characters. Pick a harmless dare such as “Give the room a weather report.” Tap **Ready**. The host starts once two to four players are ready.

## At the table

- Play simultaneously. Each player starts with five tickets and no bucks. Everyone sees the same set of five distinct targets from 4 through 25, shuffled independently. Subsequent groups work the same way. Each die has an independent sequence.
- Scratch one ticket. Roll as often as you like. Use Cash Out to keep your running total. An exact hit scores twice the target. Going over pays zero. **Hard Mode** locks Cash Out with six or fewer left, even at the start of a small ticket.
- Each point immediately pays two bucks. Points stay on the leaderboard as a lifetime total for this race. Once your last ticket resolves, the game buys one more for ten bucks if possible. Reaching the goal wins before this purchase.
- If you cannot pay, a single rescue costs one of your three hearts. Losing the final heart puts you in spectator mode. With Lives disabled, each rescue supplies one free ticket and no one is eliminated.
- Tap the arrows on the blue ticket to cycle through rivals. Its square die shows the latest throw, beside their total and target. The counters show bucks, points and tickets. Tap the center for the full standings and hearts.
- The host confirms the first player at or above the goal, or the last player with hearts. Active seats rank by bucks. Ties share a place and a last-place tie shares the prompt. Eliminated players rank below them in reverse elimination order.
- Read the standings and each losing dare, then reveal the winning one. Tap **OKAY.** to return to the title. The solo wallet is unchanged.

## Match length

The standard default is 500 bucks. Enabling Hard Mode suggests 250 unless the host already picked a custom goal. The host can set 500 in either mode.

| Players | Normal, 500 bucks | Hard, 250 bucks |
| --- | --- | --- |
| 2 | 3m 32s | 3m 21s |
| 4 | 3m 22s | 2m 49s |

These are simulated medians from `tests/pace.gd`, with 500 matches per setting. The estimate budgets 3.25 seconds per ticket plus 1.35 seconds per roll. Simulated players bank with four or fewer left in Normal and with seven to ten left in Hard. Lobby time and reveals are excluded. Real players can hold the die or take their time reading. There is no timer ending a race.

## Connection and privacy

The Android host serves the bundled game during the lobby only. A guest downloads the same Web export over local HTTP on TCP 41481. The room then exchanges small JSON messages over a direct WebSocket on TCP 41480. Browser and app guests play at the same table. The browser test substitutes BroadcastChannel for the network connection. No matchmaking server, accounts, cloud saves or public directory are involved.

Use a trusted network. The room code encodes a local address and random invitation value. It is not a password. The prototype uses unencrypted local connections. Keep the code private and do not expose these ports to the public internet. Remote matchmaking and reconnecting mid-race are outside this preview. If a player disconnects during the race, the table closes without a dare. Players can leave and rejoin an open lobby.

Until the winner is confirmed, each proposed dare stays in memory on its author's device. Ready sends only a vote and rule revision. Once the final score arrives, devices exchange the lines for the reveal sequence. A missing proposal has a fallback so it cannot stall the results. The game does not save the proposals to disk. A small English filter rejects some explicit and dangerous wording. Anyone may decline a dare regardless of what the filter accepts.

## Source map

- `party/table_session.gd` coordinates a single table. `table_link.gd` switches between direct sockets and browser tabs. `guest_page.gd` serves only the specified compressed runtime files.
- `party/table_rules.gd` checks actions, evaluates the standings and declares the winner. `match_hand.gd` reuses the solo ticket and payout logic. Only a command such as spin or land is submitted. The host reproduces the draw and publishes the result. This is a friends-only prototype with predictable shared seeds, unsuitable for wagers.
- `ui/lobby.gd`, `match_options.gd` and `table_sheet.gd` handle names, rules and invitations. `score_ticket.gd` and `standings.gd` reuse the same counter reels. `results.gd` stages the reveal locally.
- Build with `tools/web.ps1` before `tools/android.ps1`. `tools/bundle-web.ps1` makes the standalone upload ZIP. Only the APK includes the precompressed copy of the browser build.
