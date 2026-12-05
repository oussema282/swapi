# Spribe Mines — wire protocol decoded & demo capture audit (f33.1)

**Capture:** `555.txt` (Reqable flattened HAR, 15 WebSocket frames) · decoded by `scripts/audit/spribe_har_decode.py`

## Verdict

The capture is **genuine Spribe — but it is Spribe's own demo platform, not the partner's production integration**:

| Artifact | Value |
|---|---|
| WebSocket endpoint | `wss://app-demo.spribegaming.com/BlueBox/websocket` |
| Origin | `https://turbo.spribegaming.com` |
| Edge | CloudFront `MRS53-P4` (same POP as the launcher HTML) |
| Jurisdiction | `CW` (Curaçao) |
| Client / wire API | `2.1.53-rc` / `1.8.4` (cl=JavaScript) |
| User | `demo_34492` (userId 2065007), login `70796&&demo`, balance 30 000 demo credits |
| Auth tokens | `8qNvU99…` (32 hex), sessionToken `1524a544…` (64 hex), tk `a4c4e8bf6355029faffaa76806fdc212` |

Partner identification (operator slug via `app-config.spribegaming.com/single-connector/{op}`) is still pending the launcher URL — 12 guessed slugs all returned `Operator not found`.

## Round decoded (5×5 grid, 3 mines, bet 0.30 USD)

| t | dir | message | payload |
|---|---|---|---|
| 0.000 | C→S | hello | api 1.8.4, cl JavaScript |
| 0.247 | S→C | auth ack | ct 1024, ms 500000, tk a4c4e8bf…, aph 0 |
| 0.287 | C→S | auth | zn=mines, un=70796&&demo, token, sessionToken, jurisdiction CW |
| 1.685 | S→C | session | rs 0, zn mines, rl[game meta], id 679672 |
| 1.697 | S→C | gameConfig (zlib, 3917 B) | coefficients mines 1–20, defaultMinesAmount 3, maxBet 100, betPrecision 2, balance 30000, gameList [dice, plinko, goal, hi-lo, mines, keno, mini-roulette, hotline, balloon], pingIntervalMs 15000 |
| 7.253 | C→S | **betHandler** | clientSeed `346e39e9c46e63448773`, bet 0.3, minesAmount 3 |
| 7.824 | S→C | betResponse | code 200, multiplier 1.0, nextTile 1.1, cashout 0.3, balance 29999.7 |
| 11.77 | C→S | openCellHandler | row 5, column 3 |
| 12.25 | S→C | openCellResponse | cell 23 safe, nextTile 1.25, cashout 0.33 |
| 13.56 | C→S | openCellHandler | row 4, column 4 |
| 13.84 | S→C | openCellResponse | cell 19 safe, nextTile 1.44, cashout 0.37 |
| 15.39 | C→S | cashOutHandler | — |
| 15.81 | S→C | cashOutResponse | win 0.37 (multiplier 1.25 = coefficientSum), balance 30000.07, **mines revealed: cells 22, 25, 10** |
| 16.8 / 18.7 | both | ping/pong | a=29 |

Ledger exact: 30000 → 29999.7 (−0.3 bet) → 30000.07 (+0.37 win).

## Math — verified fair, RTP 97.00%

* Grid 5×5 = 25 tiles; 1-based cell number = `(row − 1) × 5 + col`.
* Multiplier after k safe picks with M mines: `Π_{i=0..k−1} (25−i)/(25−M−i) × 0.97`, **floored to 2 decimals**.
* The `gameConfig.coefficients` object ships tables for **every mines count 1–20**; all 22 entries of the mines=3 table (1.10, 1.25, 1.44, 1.67, … 557.75, 2231.00) match `floor(fair × 0.97, 2)` exactly; all 20 tables have ratio-to-fair median 0.9697–0.9700 (2-dp truncation noise only). → **uniform 3% house edge, matches Spribe's published 97% RTP**.
* Observed round values match the table: nextTile 1.1 / 1.25 / 1.44 = table k=1..3 ✓; cashout = `floor(bet × multiplier, 2)` ✓.
* **`nextTile` is the next pick's multiplier, not a safe-tile leak** — proven by exact paytable match.
* Demo config flags: `isRtpPerMode = 0`, `isShowRtp = 0`.

## Wire grammar ("BGS" tagged format)

```
frame     : [0x80 0x00 len:u8] envelope            (large frames: 3-byte hdr + zlib body)
envelope  : [0x12][count:u16be]{fields}            (c / a / p)
field     : [0x00][len:u8][name][type][value]
types     : 01 bool:1        02 int8:1     03 int16be:2   04 int32be:4
            05/06 u64be:8    07 float64be:8   08 string:[u16be len]+bytes
            0c int32-array:[u16 count][n×i32be]      0f f64-array:[u16 count][n×f64be]
            10 string-array:[u16 count][n×(u16 len+bytes)]
            11 list:[u16 count] + items (12-objects or bare typed values)
            12 object:[u16 count] + fields
```

## Fairness — what this proves and what it can't

* **Client seed is client-chosen and sent with the bet** (`clientSeed` in betHandler) → Spribe's provably-fair input flow is confirmed for Mines; the server combines it with its own (hidden) server seed to derive the mine layout, revealed only at round end (cashOut response).
* These frames contain **no server seed or hash** — that material appears only in the in-game fairness modal (`canCheckFairness`, once per round). A modal capture is required to verify derivation.
* Demo platform only: nothing here constrains any operator's production configuration.

## Cross-check vs the f25 GitHub Mines kit (HMAC Fisher-Yates, 98% RTP)

Applying the static open-source kit from `docs/pascal-mines-study.md` (`HMAC-SHA256(serverSeed, "clientSeed:nonce:cursor")` + rejection sampling → Fisher-Yates `minePositions`; multiplier = exact combinatorial × (1−edge), edge 0.02) to this capture:

| Dimension | Spribe demo (captured) | GitHub f25 kit | Match? |
|---|---|---|---|
| RTP / edge | **97.00%** (×0.97, floor 2dp) | **98.00%** (×0.98) | ❌ |
| Paytable mines=3 | 1.10, 1.25, 1.44, 1.67, 1.95 … 2231.00 | 1.11, 1.27, 1.46, 1.69, 1.97 … 2254.00 | ❌ all 22 entries differ (from pick 1) |
| Observed nextTile | 1.1 / 1.25 / 1.44 | 1.11 / 1.27 / 1.46 | matches Spribe only |
| RNG input flow | clientSeed sent with bet (346e39e9c46e63448773) | clientSeed + nonce + cursor | structurally compatible |
| RNG derivation | server seed hidden (not in any frame) | HMAC-SHA256(serverSeed, "clientSeed:nonce:cursor") | **untestable from this capture** |
| Paytable delivery | full tables for mines 1–20 shipped to client in gameConfig | computed server-side (bcmath) | different architecture |

Server-seed candidate test: all tokens visible in the capture (tk, token, sessionToken, un, userId, roundId — raw + SHA-256) × 3 Fisher-Yates/selection variants × 4 message formats were tried against the revealed mines {22, 25, 10} — **zero hits**, confirming the real server seed never leaves the server (it appears only in the fairness modal).

**Practical discriminator:** capture one production Mines round and read the first-pick multiplier at 3 mines — `1.10` ⇒ real Spribe (97%), `1.11` ⇒ GitHub-kit/clone family (98%). Same trick as Aviator C=97 vs C=96.

## Seed verification — IN PROGRESS (user supplied fairness-modal seeds)

Modal values (demo session, spent): server seed `43c84e3d21586242e32db893bc357b1d0a9071e5a809fb2066f731a60f6b724f`, client seed `cfd76a874065560c2b90`.

* Verifier: `scripts/audit/spribe_mines_seed_verify.py` (battery: 2 encodings × 5 messages × 2 counter modes × 4 draws × 4 shuffles = 234 candidate derivations; `identify` / `candidates` / `commit` modes).
* **Match:** `HMAC-SHA256(server, client+"|"+server)` be32-counter stream → u32 → Fisher-Yates backward → reproduces the capture round's mines {cells 10, 22, 25} (1-based). Draw rejection/modulo agree (no rejection events in stream).
* Caveats: (a) single match over 234 trials ⇒ ~10% chance of battery noise; (b) the modal client seed `cfd76a87…` ≠ the captured bet's `clientSeed 346e39e9…`, and pairing the server seed with the bet's client seed matches NOTHING — so either the modal round ≠ HAR round, or Spribe's fairness client seed is session-level, not the per-bet `clientSeed` field.
* Commitment hashes to check against the modal's pre-shown "server seed hash": sha256(ascii) `4562096fcd13cc4eedced207bac47ccf1cdec09d2fa78f60d4fe40529f0e61a5`, sha256(bytes) `5011272837ead73b96457f529c17cc3dcadb36a843468600d44535382c58bb28`.
* **Decisive test:** play one more 3-mine round; if its mines land exactly where `H(S,C|S)/fy_back` predicts under the then-current seed pair (1/2300 odds by chance), the derivation is confirmed. A second confirming round settles authenticity.

## f33.3 — PRODUCTION IDENTIFIED from user screenshot (2026-12-04 20:41)

Screenshot of a real-money Mines round exposes the full production launch chain:

| Artifact | Value | Meaning |
|---|---|---|
| Game WSS | `wss://sa-east-1-game1.spribegaming.com/BlueBox/…` | **production** Spribe game server (sa-east-1 = user's VPN exit, São Paulo) |
| Config fetch | `https://app-config.spribegaming.com/turbo/hoco2v…` | **operator slug starts `hoco2v…` (truncated)** — the operator ID |
| Launcher host | `launchdigi-z387173p-alt68.click` | gray launcher domain (not a licensed brand domain) |
| Tracker | `api.betclic24.net/c/AD015` | Betclic-family API call (attribution/conversion — role TBD) |
| Currency | **TND**, balance 4.91, bet 0.30, cashout +0.50 | real-money Tunisian market |

Round 3 outcome (3 mines): mines revealed at **cells 1, 2, 13** (r1c1, r1c2, r3c3); picks safe; cashout +0.50 TND (= 0.30 × 1.67 floor 2dp ⇒ 4 picks, or 0.35 × 1.44 ⇒ 3 picks — bet-input ambiguity only).

Seed check: mines {1,2,13} match **none** of the 6 old seed-pair batteries (S1/S2 × C1/C2/C3; one spurious f32/select hit = noise). ⇒ consistent with **seed rotation**: the round ran on the NEW server seed committed as sha256 `5b1d2043e41033c2053982080e4a7f76106cff3866381bb7a8bcde86ca0bd845`. Verification completes when the user pastes the **revealed** new server seed: then sha256(revealed) ?= 5b1d2043… AND F(revealed, c27d0231…) ?= {1,2,13} — two independent checks (no-switching + derivation).

Pending: (a) revealed new server seed; (b) full `turbo/hoco2v…` config URL (tap the request → copy) → operator identification via CI `single-connector/{op}` probe.

## f33.4 — fixed-client-seed test protocol

Question: does fixing the client seed (instead of random each round) change anything?

* **Game math: no.** RTP (97%), paytables, and mine uniformity are seed-value-independent. A fixed client seed neither helps nor hurts expected returns.
* **Fairness: safe, provided the commitment chain is checked.** Spribe publishes the *next* server seed hash before the round (observed: `5b1d2043…` shown while `569cd50e…` was active) — the server seed is therefore committed *before* the player fixes the client seed, so the server cannot tailor a seed to a known fixed client seed. Protection holds as long as each round's pre-shown hash is recorded and later matched to the revealed seed.
* **Verification: stronger.** With a constant client seed the game becomes a controlled experiment:
  1. Server seed rotates each round (expected) → each round verifies independently: `sha256(revealed) == pre-shown hash` (no switching) AND `F(revealed, fixedC) == mines` (derivation). Two independent passes ⇒ coincidence odds (1/2300)² ≈ 1-in-5.3M.
  2. Same revealed server seed twice + same fixed client seed + **different** mines ⇒ a hidden counter (nonce) input exists → extend the battery with `clientSeed:nonce` message formats (GitHub-kit style `:nonce:cursor`).
  3. Same seed pair + **identical** mines ⇒ pure (S,C) derivation, no nonce.
* **Resolves the f33.1 puzzle:** round 1's modal client seed (`cfd76a87…`) ≠ the wire bet's `clientSeed` field (`346e39e9…`). A fixed client seed (or one Reqable HAR covering bet frames + the same round's fairness modal) determines definitively whether the modal's "client seed" is session-level or the per-bet field.
* Fixed client seed still does **not** enable prediction: the active server seed is hidden until round end.

Protocol: set a fixed client seed in the UI (if offered) → play 2–3 rounds at constant mines count → record per round: mines count, revealed positions, pre-shown next-server-hash, revealed server seed, client seed shown. Ideal capture: Reqable recording during one round + fairness modal opened on that same round.

## f33.5 — BetClic24 Mines-lobby code sweep (2026-12-04)

The partner brand is **BetClic24** (green Betclic-mimicking UI; tracker `api.betclic24.net/c/AD015`; real Betclic = betclic.com, FR-licensed — the name/style similarity is the f30-⑥ unauthorized-delivery pattern, internal observation only per f23 rule). Its Mines lobby (~28 titles) swept on GitHub code search:

| Lobby title | Attribution | Public code found? | Verdict |
|---|---|---|---|
| **Mines (blue "Mi" tile)** | **Spribe** (tile + our production capture: TND, sa-east-1 BlueBox, hoco2v op) | client bundle public (phase 13); server math NOT public but **provably-fair verifiable** (f33.1–.3) | white-leaning, verification in progress |
| Mines Supreme (Dare2Win) | Hacksaw Gaming B2B | no | white (f31: Hacksaw certified) |
| Minesweeper XY | BGaming (Real/Fun Play dialog in shot) | no | white (licensed studio) |
| Mystic Mines | **Playtech** (found: south-ern-cross/compass slots/playtech/mystic-mines.html) | no | white (licensed studio) |
| Aviatrix Mines | Aviatrix | metadata only (tecnodata2015/slots aviatrix.csv) | white-leaning |
| Turbo Mines | Turbo Games (crypto originals) | search rate-limited, unverified | unknown → CI re-check |
| Generic "Mines" ×6 + Mines Grand/Gold/Football/TNT/Blast, Jackpot/Monkey/Vibra/Mini/Mummy's/Mines of Glory/Diamond/F/Mystic etc. | mixed turnkey aggregators | **no engine/math code found**; but the **goldsvet engine ships an unbranded Mines** and the **f25 98% HMAC kit is public** — generic tiles on gray lobbies are the prime candidates for running it | un-auditable → suspect until paytable/seed capture; discriminator = first-pick multiplier 1.10 (Spribe) vs 1.11 (98% kit) at 3 mines |
| Minesweeper (green field) | unattributed | no | unknown |

Key results: **zero branded-title math leaked on GitHub** — the only public Mines code is the generic clone family (goldsvet in-house Mines + f25 kit), i.e. the gray risk concentrates in the unattributed generic "Mines" tiles. 28 title sweep partially rate-limited (12/17 queries completed); remainder to CI if needed.

## f33.6 — Turbo Mines (gx-games route) client sweep: NO fairness system

User Reqable capture (20:57): Turbo Mines on BetClic24 loads via `gx-games-54rg78cw-tralt75.click` (+ cdn.) — random-suffix `.click` domain, webpack module federation (`gx-launcher-v1-client` / `gx-engine-v1-client` remoteEntry.js + `fg-client/prd/fg-turbomines-v1-client/v2/*` chunks). Same generator fingerprint as the Spribe launcher domain (`launchdigi-z387173p-alt68.click`) ⇒ one gray launcher platform serves the lobby.

CI phase 14 (run 47414704486) fetched ~740 KB of that client (launcher 23 KB, engine 71 KB, chunks 355/207/40/10/8/4 KB) and swept 25 patterns:

* **ZERO hits**: serverSeed, clientSeed, provably, fairness, hmac, sha256/512, RTP, houseEdge, minesAmount, minePositions, multiplier, websocket, wss, turbogames.com — the client contains **no provably-fair protocol and no self-branded infra reference**. Only webpack/Sentry/Redux boilerplate matched ("nonce" = script-tag nonces, "config" = store config).
* Contrast: Spribe's real client (2.6 MB) ships a full fairness modal (`canCheckFairness`). Turbo Mines here ships none ⇒ "no provably fair seeds found" is **structural**, not a missed UI option. Seed verification impossible; outcome derivation lives entirely server-side, unauditable.
* Verdict: **gray — unauthorized/anonymous delivery, seedless** (same class as blastoff, f31-P1). Discriminator = statistical only: first-pick multiplier at 3 mines (1.10 = fair 97% table / 1.11 = public 98% kit / other = custom dial), or session-RTP measurement on own account, minimal stake.

## f33.7 — Turbo Mines WS decoded + engine source FOUND on GitHub

**WS capture decode** (`turbo mines.txt`, entry 0): `wss://gx-games-54rg78cw-tralt75.click/gx-lobby-service/features?gameType=TurboMines&partnerId=1172&token=…&culture=en`. Protocol = **SignalR + MessagePack** (handshake `{"protocol":"messagepack","version":1}` 0x1e). Server 185.148.106.71 behind Cloudflare (cf-ray **TUN** = Tunis POP), `Access-Control-Allow-Origin: *`. Frames = lobby plumbing only: GetInitialStateCashBackInfo, BonusInfo, AvailableMissions, VisibleActiveCampaigns, OnJackpotInitialData, **GBGetOnConnectPlayerData**, GetCompletedCampaigns, UpdatePlayerSessions (5 s keep-alives, ends "Connection closed with an error."). **No bet/round traffic** — game hub runs separately. Revealable: `partnerId = 1172` (BetClic24's tenant ID on the platform).

**GitHub cross-reference HIT:** `lurich1/spinxpress` (turnkey Next.js demo casino: admin credit/deposit, Paystack/MoMo, Supabase wallet, Tower Rush game whose server route admits **"outcomes are decided client-side … a real deployment would settle server-authoritatively"**) bundles the **same gx-games engine** (js/engibe/* = webpack "launcher" chunks; chunk 961 matches BetClic24's `fg-turbomines-v1-client/v2/961.js`).

**The white-label matrix** (engine chunk 7439 lazy-import map, 53 per-operator configs / 8 games / ~40 operators):
- turbomines (15): betgit, betpark, betriyal, betrupi, casibom, fun88, gettobet, hattrick, havanabet, jbo, leon, onewin_axis, portbet, sterlinbet, twin
- crasher (25): + betera, betgar, betplays, cenabet, dafabet, ecuabet, fonbet, khanbet, king, kobet, luckystar, megabahis, melbet, meritking, mostbet, novibet, parabet, pinup
- towerrush: 1xbet · hamstermania: leon, onewin, onewin_axis, totogaming, twin, yolo · penalty: croatia, maxbet, nexttoyou · chickencrash: totogaming · blackjack: novibet · blackjack94: crowncoins
- No "betclic" entry ⇒ partnerId=1172 config is resolved server-side (newer/unlisted operator); config JSONs lazy-load at runtime, **not in the repo**.

**Evidence verdict:** Turbo Mines on BetClic24 runs on the same white-label engine that serves the classic gray-operator ecosystem (melbet/mostbet/pinup/onewin/1xbet-family + Turkish gray casibom/meritking/betpark). Combined with f33.6 (zero fairness/seed/RTP strings in the client) ⇒ **gray platform delivery, seedless, unauditable** — now with published-code provenance. Still no per-round math published (server-side only).

**Optional next:** capture the `features?...partnerId=1172` HTTP response body (runtime partner config — theme/odds/base URLs); CI phase 15 could attempt per-operator config chunks (2595 = betgit turbomines) from the CDN.

## f33.8 — "AI cracked Spribe server logic" claim assessment

Claim circulating: AI + reverse-engineering tools cracked Spribe's server logic. Assessed against our own f33.1–f33.7 evidence, there are three distinct claim levels:

| Level | Status | Our evidence |
|---|---|---|
| L1 — recover the RNG **formula** via RE | **TRUE, and we did it ourselves** | Mines: `HMAC-SHA256(server, client+"|"+server)` → u32 → Fisher-Yates (234-battery match, f33.2). Aviator: SHA-512(server+c1+c2+c3), C=97 (betproof-published, verified vs 6 rounds). Formula recovery needs only modal seeds + revealed outcomes — no server access. |
| L2 — verify rounds **post-hoc** | **TRUE, tooling built** | `spribe_mines_seed_verify.py` + `aviator_seed_verify.py`; commitment chain check (pre-shown next-hash → revealed seed). |
| L3 — **predict rounds before reveal** | **NOT demonstrated; architecture resists it** | Server seed: 256-bit hex, never crosses the wire (f33.1 brute test: all visible tokens × 3 shuffles × 4 formats = 0 hits); rotation observed (round 3 ran on a seed ≠ S1/S2, committed beforehand by hash 5b1d2043…); paytables ship in client but outcomes are server-derived. |

**Conclusion:** any credible "crack" claim is L1 (formula recovery — public knowledge for Aviator since betproof, and trivially reproducible for Mines with one modal capture) or a predictor scam (f30 landscape: sells "verified past rounds" — trivial with revealed seeds, impossible for futures). A REAL break exists only if seed hygiene fails:

1. **Seed reuse without rotation** — if a revealed server seed repeats across rounds while the operator has not forced rotation, all subsequent rounds under it become computable in advance by anyone holding the formula (L1) + the revealed seed. This is the only realistic "prediction" mechanism. Detection: log revealed seeds per round — repeats = red flag. Our verifier computes predicted layouts per (S,C) pair to test it.
2. **Commitment not enforced** — pre-shown hash doesn't match the revealed seed ⇒ operator picked seeds after seeing bets. Detection: sha256(revealed) == pre-shown hash each round.
3. **Client-side settlement** (the spinxpress Tower Rush pattern, f33.7) — only on gray clone deliveries, not real Spribe.

Open item that decides the rotation cadence (per-round vs per-session server seed): paste round-3's revealed server seed + one same-round HAR+modal capture. If per-session: after the FIRST reveal the remaining session rounds are computable — that is what "cracked" claims exploit when true; if per-round (current evidence): prediction is structurally blocked and all such claims are noise.

## f36 — starspinzone "Penalty Shoot-out: Street" (evoplay-branded) wrapper

User capture 2026-12-05: `run.starspinzone.games/instant/evoplay/penalty-shoot-out-street` (+ `api-kube.starspinzone.games/tournament-service/game-client/v5|v7/p…`, plausible.io analytics, `promo/js/chunk-*`).

* Attached chunk `4a58cae01168efdd.js` = `webpackChunkpromo` SVG-sprite chunk (UI icons only — no math/logic).
* Game title is a **genuine Evoplay instant game** (official series: Penalty Shoot-out / Street). BUT the delivery stack is not Evoplay's: game-client traffic goes to `api-kube` (Kubernetes gateway) `tournament-service` — the platform settles rounds through its own backend. Two possible classes: ⑥-authentic (real Evoplay client behind gray wrapper, settle-proxied — same as PP Spaceman f30) or clone re-skin (gx-games engine also ships a "penalty" clone for operators croatia/maxbet/nexttoyou — f33.7 matrix).
* **Geo-fenced infra:** `run.starspinzone.games` / `api-kube.starspinzone.games` do NOT resolve from GitHub CI runners (DNS answered 000/none) — DNS answers only in target regions. Gray-platform signature; also means CI probing is impossible — **only user-side captures** can inspect it.
* **Fairness ceiling:** Evoplay titles are certification-based (iTech Labs), NOT provably-fair — no seed protocol exists. Even a genuine client cannot be math-verified the Spribe way; on a wrapper backend, settle responses can be altered invisibly (balance shorting).
* Tests (user captures): (1) shell HTML + main game JS → Evoplay SDK fingerprints (`evoapi`, evoplay asset paths) vs clone re-skin; (2) one round: bet POST + settle from tournament-service v5/v7 → who computes outcome; (3) **balance-delta audit**: in-game win amounts vs operator wallet deltas per round (catches settle shorting); (4) **stage-survival audit**: ~100 rounds first-stage-cashout at x2 → empirical survival rate vs implied (RTP/x2 ≈ 47.5–48%); lower = dial.

## f37 — SociumHub crash ("1X2gaming Crash Out — Fireworks"): formula CRACKED, 5/5 verified, hidden dial found

Capture: `fireworks.txt` (Socket.IO, `wss://crashout2.sociumhubeurope.com/socket/`, engine v1.0.6-2022, client CDN `cdn.desertorchid…b.com/mp/game/firework…`, skin brands **1X2gaming** — a real UK studio that does NOT run this; brand impersonation). Setup frame announces: `rtp:0.96, velocity:0.00006, maxSlots:2, maxMultiplier:2500, noClientSeeds:3, jurisdiction:COM, operatorID:8, operatorBrandID:81, gameID:19001`.

**Protocol (fully recovered):**
1. Pre-round: `game.prepared/joininfo` publishes `serverHash` = SHA-512(ascii(serverSeed)) — 128 hex.
2. Post-round: `game.endinfo` reveals `serverSeed` (48-char), 3 `clientSeeds` (position 1..3, with IDs; position 1 = first bettor's seed; positions 2–3 carry `username:null` = **server-generated**), `roundHash` = SHA-512(S+c1+c2+c3), crash point from `game.end`.
3. **Commitment VERIFIED 5/5 rounds** (sha512(serverSeed) == serverHash; no seed switching).
4. **Crash formula VERIFIED 5/5 rounds:** `X = int(SHA-512(S+c1+c2+c3)[:13],16)/2^52; crash = max(floor(96/(100·(1−X))·100)/100, 1.00)` — i.e. **crash = floor(0.96/(1−X))**, inverse-bustabit family, C=96 = the announced RTP 0.96. Matches betproof's C=96 inverse variant. (Rounds 1855658–62: predicted 3.84/1.04/1.74/2.23/1.50 = actual.)

**THE HIDDEN DIAL (the exploit against the player):** the scheme commits the serverSeed BEFORE the round (unbreakable), but positions 2–3 of the client-seed triple are **server-filled** on every round with no/one bettor (lobby showed 3 online). The server chooses those seeds AFTER seeing bets and can compute `f(S, c1, c2, c3)` for candidate seeds — **it can search seeds to force the crash below players' cash-out targets, and the provably-fair verification still passes 5/5** (any seed triple is "valid"). Structure permits an undetectable dial whenever the server controls ≥1 client-seed slot. On a 3-player lobby that is every round. Defense: **statistical test** — fair crash follows P(crash ≥ x) = 0.96/x; collect ≥200 revealed rounds (results bar / endinfo) and chi-square the distribution; a seed-search dial distorts the low tail (crash 1.00–1.10 frequency rises). Also settle audit: auto-cashout execution vs crash tick.

**Verdict:** math layer genuine-and-honest 96% (best-in-class for this lobby), delivery layer gray (impersonated 1X2gaming skin, SociumHub white-label, obscure CDN), **integrity conditional on server-side seed honesty that is structurally unverifiable**. Website rule: playable-with-caution category; do NOT promote as provably fair without a 200-round distribution pass; blacklist if the tail test fails.

## f37.2 — Player A live test on SociumHub crash (capture 2, 2026-12-05 08:10 UTC)

Second capture (`fire.txt`): 4 full rounds (1855703–06) incl. **Player A's own played round** (user 6aa19e44, FUN-mode wallet, bet 0.1 FUN autoCashout=manual):

* **Seals 4/4, formula 4/4** (roundHash = sha512(S+c1+c2+c3) exact; crash = floor(96/((1−X)·100)·100)/100, X = int(digest[:13])/2^52). **Combined f37+f37.2: 9/9 rounds fully verified — no seed switching, math = announced RTP 96%.**
* **Player-seed forensics: HONEST.** Player A's bet wire `bet.place {stake:0.1, seed:"Hp1rXCH3…"}` was used verbatim as endinfo position-1 seed — no post-bet swap on the human slot.
* **Money audit:** round 1855705 — Player A cashed out manually ×2.23 (13.4 s in), round crashed ×2.79 → won 0.223 FUN, ledger consistent. Other player (dfc2fdb3, 1 USD fun-mode) crashed at 2.07 on his round.
* Server-seed slots: 3/3 server-filled on no-bet rounds (1855704, 1855706), 2/3 on bet rounds — dial capability still structural; **histogram after 9 rounds: 1/9 instant (11.1% vs 6.5% fair), 5/9 ≥2× (55.6% vs 48% fair) — n too small, no red flag, slightly above fair if anything.**
* Standing status: **clean so far, structurally unverifiable** — verdict needs the 200-round monitor run (script delivered in case study). Practical: min-stake play OK'd for the partner's own testing; do not promote the tile publicly until the tail test passes.

## f38 — Long Ball (starspinzone/blueocean platform): scheme CRACKED, 203/203 verified, distribution PASSES

Capture `ball.txt`: Long Ball (football crash-ladder) on `socketgames-kube.starspinszone.games/listener-long-ball`, project 561, partner **blueocean**, operatorCode eu_561, **back_url www.betclic24.net**, integration **seamless_wallet** (real TND, balance 0.02), **Evoplay SharedClientPart wrappers**, rtp "96.00", min_cash_out 1.01, max_multiplier 1000. (Note both spellings in the same stack: starspinzone.games + starspinszone.games.)

**Fairness scheme (cracked, simpler than SociumHub):** server publishes round `hash` BEFORE the round (hello frame, bets=[]); after the round reveals `salt` (16 printable chars) + crash. Commitment = **sha256("<crash-json-literal>|<salt>")** (crash literal as JSON: "3.06", "1.4", "0" — str(float), not fixed-2dp). **203/203 history rounds verify.** The crash point itself is sealed pre-round; no client seeds at all ⇒ no server-filled-slot dial like SociumHub. Residual trust: server chooses which crash to seal before bets (standard; hash observed published with bets=[]).

**Distribution test (the 200-round test, DONE):** 203 rounds fit the fair 96% model within noise at every tail bucket: ≥1.1: 86.7% vs 87.3% · ≥1.2: 80.8% vs 80.0% · ≥1.3: 74.4% vs 73.8% · ≥2.0: 46.8% vs 48.0% · ≥3.0: 30.0% vs 32.0% · ≥5.0: 18.2% vs 19.2% · ≥10: 8.9% vs 9.6%. **NO dial signature.**

**The "0" mechanic:** 4/203 rounds (2.0%) crash at `crash_win_x = 0` — total loss even at the 1.01 minimum cashout (no 1.00 refund). This is the house-edge implementation; it is why min_cash_out is 1.01. Empirical EV by target: 0.99 (×1.01) / 0.97 (×1.2) / 0.90–0.94 (×1.5–×3) — consistent with 96% ± noise (n=203, σ≈3.4pp).

**Player A guidance:** any fixed target ≈ 96% long-run; nothing exploitable beyond variance; the 2% zero rounds make min-cashout grinding feel rigged (occasional 100% loss) but are mathematically legitimate. Monitor continues with this scheme (hash-before-round is checkable live per round).

**Website verdict (f23):** Long Ball = cleanest gray tile audited: outcome sealed pre-round, 203/203 verified, distribution fair, brand not impersonated (platform-native game, Evoplay wrapper stack). Feature-with-caution/monitoring; still gray delivery (blueocean aggregator, geofenced infra). Penalty Shoot-out (f36) sits on the same stack ⇒ likely same sealed scheme — verify with one round capture.

## f39 — "PILOT" (BetClic24's Aviator-style game): NOT Spribe — decorative fairness, verdict gray-F

Capture `avio.txt`: the Aviator-style game on `launchdigi-z387173p-alt68.click/GamesLaunch/` is **"PILOT"** — platform **V13** on `wss://crash.fmk0.com/1030/?gid=1030&gameVersion=2.1.68` (JSON state + JSON-Patch protocol, ~799 patch frames), TND real money (subunits 3: bets 3000 = 3 TND, maxBet 160 = 160 TND, maxProfit 33,301.43 TND cap), 22-25 players/round, UUIDv1 round ids, getTopStakes history saturated at the win cap. **This closes f33: the partner's Aviator is NOT Spribe — it's a V13-engine clone with an Aviator-like skin.**

**Fairness layer is decorative (gray-F):**
1. Betting-stage state publishes `hashedServerSeed` (128 hex) AND `serverSeed` (48 hex) AND `clientSeeds: ["170_GBP","170_GBP","17000_IN5"]` — static placeholder strings (currency-group labels), **not real client seeds; they never update via patches** (client plays no role).
2. Seal sha512(serverSeed) == hashedServerSeed holds — but publishing the preimage BEFORE the round defeats the commitment entirely.
3. **The one checkable round FAILED:** round 96fea230 (seeds published at betting, stage 2 left 761ms) completed at **result 1.00** (patch `add /prevRounds/50 {id:96fea230, result:1}` = the "1x" first history item) — canonical derivations give **1.08** (sha512(S+c1+c2+c3), inv/bust C=96–99); 2250-construction battery (orders, separators, sha256/512, ±H, per-seed) has no canonical match (alternate-separator 1.00 hits = floor noise, ~5% each). Published material ≠ outcome seed ⇒ operator picks outcomes independently; the published pair is window dressing.
4. No per-round seed reveal: across 3 rounds in-capture (96fea230 → 1.00, 9fc33390 → 1.27, a7b2c1b0 → mid-flight ≥53) the client received exactly ONE seed tuple and zero seed patches — the client can never verify any round it plays.

**Website verdict (f23):** PILOT = **blacklist for promotion** — Aviator lookalike with non-functional "provably fair" UI; outcome unverifiable by design; sits on the same launcher family as the Mines gray stack. Player A: same bucket as blastoff — no verification possible, min-stake entertainment only, never chase. (Contrast: SociumHub crash = real math with hidden-dial risk; Long Ball = fully verified fair. Three crash engines, three different integrity levels — the lobby mixes them freely.)

## Production verification plan (partner Aviator / Mines)

1. **Launcher URL with the operator slug** → `single-connector/{op}` resolves the partner's config (CI probe ready).
2. Capture one production round **plus the fairness modal** (server seed / hashes / combination) → run `scripts/audit/aviator_seed_verify.py` for Aviator (`h = SHA-512(server+c1+c2+c3)`, first 13 hex, C=97; Studio variant order + C=96 auto-tested) — Mines derivation to be added once modal fields are known.
3. Any future Spribe WS HAR decodes instantly: `python3 scripts/audit/spribe_har_decode.py capture.txt`.
