# Don’t Cash Out! multiplayer development notes

Version 1.2 uses a shared relay for online play. The public endpoint is set in `project.godot`. The Android app and the game on GitHub Pages use the same protocol. The itch.io launcher links to GitHub Pages.

## How to pick a mode

| Mode | Where to start | Connection | Scoring |
| --- | --- | --- | --- |
| Online | Host Online, then Join Table | Both devices connect out to the same secure WebSocket service. Share the seven-character code. | A race for bucks with private dares. |
| Hotspot | Host Offline on Android | Everyone joins the same hotspot or trusted Wi-Fi. Android guests enter the six- or eight-character code. Browser guests scan the host’s local QR. | The same rules as an online table. |
| Pass & Play | Multiplayer → Pass & Play | One device. No network, lobby server or player accounts. | 50–500 cumulative points or the last survivor. |

The web host and the Android host use the same online protocol. An Android player can enter a seven-character code directly in the updated app. A normal HTTPS link or QR still opens the web game. In 1.1, entering that code in the APK intentionally opens a browser. Updating the web page cannot replace code inside an already installed APK.

A hotspot needs Wi-Fi switched on for guests. Cellular data can be off. Guest isolation, firewall rules and browser restrictions on local network access can prevent a local connection. With no network at all, use Pass & Play.

## How it works

- `party/table_session.gd` owns a network match. The host still validates moves, issues rolls and settles shop orders. Players send commands. They cannot submit an arbitrary new score.
- `party/table_link.gd` chooses a LAN WebSocket, the shared room service, or the existing browser-only development path. The old web build uses PeerJS for signaling and attempts a direct connection. Signaling alone does not guarantee a working path between two networks.
- `party/room_relay.gd` is a Godot WebSocketPeer on both platforms. All players initiate connections to the service over WSS. Neither device needs a public address or port forwarding. No WebRTC, TURN credentials, browser handoff or microphone is involved on this path.
- `room.mjs` uses one SQLite-backed Durable Object per room code. The first seat is the host. Up to three guests can exchange messages with it. A guest cannot address another guest. The server attaches the sender ID to each message, limits frame size and message rate, refuses new arrivals after the deal, and closes the room when the host goes away. Hibernation keeps socket attachments available between events. No game database is used.
- The relay sees the traffic it forwards. TLS protects the connection to it. A proposed dare remains on its author's device until the confirmed result. Anyone with a code can try to join before the deal. Use private rooms with friends. Keep the game in the foreground. There is no host migration or mid-match reconnection.
- `party/pass_table.gd` and `party/pass_hand.gd` keep one wallet per player in memory. The entry order stays fixed while the leaderboard sorts separate rows. Each player starts with 10 bucks and no tickets. Buy a single ticket, scratch and finish one run. The banked payout increases both spendable points and lifetime score. Trade the former for more ticket money. The total score never goes down.
- A player who cannot fund another ticket loses one heart and receives one rescue ticket. The last heart eliminates them. With lives off, a rescue has no penalty. Hard Mode locks Cash Out within six of the target. The table skips eliminated seats and ends on the goal or the last survivor. Closing the local game discards this match. The solo wallet is independent.
- On a direct HTTPS page, `platform/web/worker.js` caches one integrity-checked version of the game for solo or shared-device play. Use Settings → Saves to back up before switching browsers or installing a Home Screen app. On iPhone, open the direct game in Safari, use Share → Add to Home Screen and enable Open as Web App when offered. Launch from that icon and restore your backup there. An embedded itch.io view, a normal browser tab and an installed app may have different storage. Backups cannot recover data that was already erased.

## Run the relay privately

Use Node 22 or newer and Wrangler 4. The local Worker runs entirely on this machine. Start it from the repository root. The origin list below is for local tests.

```powershell
npx wrangler@4 dev --local --config server/wrangler.toml --ip 127.0.0.1 --port 8797 --var 'WEB_ORIGINS:http://127.0.0.1:8759,http://localhost:8759'
```

Use a second terminal with Godot 4.8 available as `godot`. Import scripts before running the tests from a clean checkout.

```powershell
godot --headless --path . --import
node server/check.cjs
godot --headless --path . --script tests/nearby.gd
godot --headless --path . --script tests/nearby.gd -- --relay
godot --headless --path . --script tests/pass_play.gd
godot --headless --path . --script tests/pass_layout.gd
godot --headless --path . --script tests/nearby_layout.gd
```

The relay test sets the loopback address for that process. For a browser playtest, put `cash/room_service="ws://127.0.0.1:8797"` under `[network]` in a disposable copy of `project.godot`. Export web with `./tools/web.ps1` and serve only `builds/web` on 127.0.0.1 port 8759. Android Emulator uses `ws://10.0.2.2:8797` for the same development machine. These two addresses are the only plain WebSocket development exceptions for internet rooms. A real phone needs a secure public endpoint.

```powershell
node tools/web-room-test.cjs http://127.0.0.1:8759/ --relay --shop
node tools/web-saves-test.cjs --local
node tools/web-saves-test.cjs --local --webkit
```

Run the save tests with Playwright's Chromium and WebKit browsers installed. Each starts and then stops its own loopback server. The tests exercise an active ticket after a browser restart, file and code restore, rejected backups and cancellation. They do not use an existing player profile.

## Deploying another relay

Only the owner needs a Cloudflare account. Use Workers Free with the SQLite binding in `wrangler.toml`. Check the [current quotas](https://developers.cloudflare.com/durable-objects/platform/pricing/) before launch. Reaching a free limit can interrupt online games. No player account, domain purchase or paid database is required.

1. Validate packaging locally with `npx wrangler@4 deploy --config server/wrangler.toml --dry-run`. This sends no release.
2. For an approved relay deployment, sign in with Wrangler and deploy the same configuration without `--dry-run`. The public endpoint is separate from the APK, GitHub Pages and itch.io. Check the returned HTTPS address at `/health`. Expect `DCO rooms v4`. Keep credentials outside the repository.
3. Confirm `WEB_ORIGINS` matches the actual HTTPS origins of the game and any itch.io game frame. Native Godot connections have no Origin header. Never allow every browser origin to fix a typo.
4. Use the returned workers.dev hostname with the `wss://` scheme as `network/cash/room_service` in the client project. Do not include the health path or a room code. The value is public. Never embed credentials. An empty value retains the prior browser transport and disables native internet hosting until a service is selected.
5. Export web first, then build Android with the same endpoint and existing signing lineage. Use a higher Android version code than the released APK. Test an upgrade with a started solo ticket. Do not distribute emulator endpoints.
6. Test Android hosting for a browser, browser hosting for the app, Android to Android and Safari. Put one device on cellular data with Wi-Fi off and the other on a different internet connection. Check that each roll appears on the other device, only one purchase succeeds during the shared cooldown and dares stay private until the result. Repeat across the intended countries before claiming that route works.
7. Turn off mobile data and check the separate Android hotspot path. Finally, disconnect all networking and play Pass & Play. Internet service failure must not interfere with either local mode.

Publish the game on GitHub Pages and update the APK together. The room service and client releases are independent. Old 1.1 PeerJS rooms are incompatible with the 1.2 relay. `RoomCode.WEB_GAME` opens the public online game. The hotspot QR always points to the host’s local page.

To use another site, update the origins in `wrangler.toml`, the invite URL, the canonical URL in `platform/web/pocket.js` and the Play link in `platform/itch/index.html`. Package the itch.io launcher with `tools/bundle-itch.ps1`. Its link opens a separate tab. Its optional copy button reads the old browser wallet locally and emits a code that the game validates before restoration. The launcher never adds the wallet to a link or posts it to the relay.
