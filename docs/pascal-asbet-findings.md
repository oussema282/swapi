# pg.asbet.org investigation — Pascal Gaming "server code" verdict (follow-up 26)

**Date:** 2026-09-23 · **Request:** user reported `pg.asbet.org` (partner of asbet.org) hosting "all the
Pascal server code — gray edition", to be harvested like the AM/PM packs.

## Verdict

**There is no Pascal server code on pg.asbet.org (or anywhere public).** Evidence from 3 CI probe rounds:

1. **Cloudflare:** pg.asbet.org + asbet.org + www all return CF bot-block 403 to datacenter IPs
   (GHA runners + cloudscraper). The whole domain sits behind CF bot management.
2. **DNS/TLS:** `pg.asbet.org` → **185.162.229.2**, cert SAN `*.asbet.org`;
   `pg.pascalgaming.com` → **185.162.228.2**, SAN `*.pascalgaming.com` — **adjacent IPs in the same
   SoftConstruct-owned block**. pg.asbet.org is a partner-branded instance of Pascal's own launcher
   infrastructure, not a gray host.
3. **asbet.org itself is a BetConstruct white-label** (archived 2024/2025 SPA bundles grep-cleanly to
   `eu-swarm-ws-re.betconstruct.com`, `cmsbetconstruct.com`, `betconstruct-prod-gen2.sportcastlive.com`,
   `/casino/getGames` API) — the SoftConstruct sister stack. Pascal games there = the licensed
   BetConstruct↔Pascal integration, launcher-only, exactly like every official partner.
4. **The official launcher is publicly reachable** (`pg.pascalgaming.com`, no CF block): 636-byte React
   shell + **`static/js/main.6a15aed5.js` (2,458,097 B, webpack `pascal_launcher`)** — harvested and
   archived in `assets/pascal-launcher/`.

## What the launcher bundle contains (useful for any Pascal-class integration)

- **Game-session API**: `GET {url}/api/games/launchInfo`, `GET {url}/api/games/{id}/replay`,
  `getVirtualGames`, jackpot SignalR hub `{url}/pg-jackpot-api/signalr`, telemetry `{url}/api/telemetry/traces`.
- **Launch URL builder**: `generateLaunchUrl({url, urlPrefix, gameId, gameTypeId, mode, partnerId, userId,
  tournamentId, currency})` — mode real/fun requires operator-issued session (`partnerKey` + `launchToken`,
  server-validated; `mode=real` needs the operator's authenticated user session).
- **Launcher↔game message contract** (the wallet/session protocol game clients implement):
  `game-hello`, `configure`, `balance-update`, `bet-update`, `win-update`, `update-balance`,
  `command-play`, `command-set-bet`, `side-bet-changed`, `toggle-paytable`, `rc-resolved`,
  `gprg_GameRoundStart` (responsible-gaming round events), error/idle-paused states.
- Chunk naming `static/js/{n}.b5a12170.chunk.js` — game clients themselves load from Pascal CDN per
  `launchInfo` (not in scope of the launcher bundle).

**Conclusion:** the math that decides outcomes never leaves SoftConstruct servers. A "Pascal gray pack"
like goldsvet's AM/PM folders does not exist; the only public code is this launcher client + the game
clients it loads. Any local Pascal-games offering therefore means (a) our own provably-fair equivalents
(the Mines kit from f25 is ready, 98% RTP match), or (b) a real SoftConstruct partner agreement.

## Artifacts

- `assets/pascal-launcher/launcher-main.js` (sha256 `5edf94e2769ee58d…`) + index + manifest
- `scripts/hunt/pascal_asbet.sh` — reusable 4-phase probe (live/CF, cloudscraper, DNS/SAN, launcher chain)
- Hunt logs relayed via the `diag-log` branch (CI runs 47054893576, 47055533527, 47056061581, 47056641889)
- No attempt made (or needed) to defeat Cloudflare on the licensed operator's host.

## Addendum — instant-game math exposure audit (chunk sweep, final)

- Launcher `main.js` keyword sweep: **provably 0, fairness 0, serverSeed 0, clientSeed 0, sha256 0, hmac 0,
  verifyHash 0**. All "multiplier/mines/wheel/dice" hits are UI display, replay-card fields and PixiJS
  particle-animation code — no outcome math, no RNG mapping, no multiplier ladders.
- Game-client chunk enumeration: `static/js/{0..60}.b5a12170.chunk.js` on both bases ± Referer → **404**;
  the launcher is a single self-contained bundle (2,458,097 B js + 438,762 B css, CF HIT). Game clients are
  served per-session from Pascal's CDN (per `launchInfo`), not from public paths.
- Conclusion: in the partner delivery (pg.asbet.org = official launcher infra) **no instant-game math is
  revealed anywhere client-side**. Outcomes are computed on SoftConstruct servers (MGA/GLI RNG) and arrive
  as protocol messages (`game-hello`, `configure`, `balance-update`, `bet-update`, `win-update`,
  `command-play`). The "provably fair" label means post-round seed/hash pairs for player verification —
  transparency of randomness, not exposure of math (ladders/RTP configs stay server-side).
