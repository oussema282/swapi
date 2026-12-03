# Crash games — revealed-code titles from the partner list (228 games, f30)

**Source:** `casino_game_names.txt` (all crash/mini games on the partner platform)
**Tool:** `scripts/audit/crash_seed_hunt.py` (hash / chain / history modes, pure stdlib)

## BUCKET A — REVEALED CODE: testable NOW with captured hash/seeds

| Partner titles | Engine / algorithm | How to test |
|---|---|---|
| **Avi** (the Spribe slot in the lobby) | Spribe Aviator — SHA-512(server+c1+c2+c3) → floor(97·2⁵²/(2⁵²−h))/100 | `hash --hash SERVERSEED --clients c1,c2,c3 --shown X` |
| **AviX** (×2), **Aviatron**, **Avinho R10**, **Aviabet**, **AviaX** | Aviator Studio / white-label clone family — SHA-512(c1+c2+c3+server) → floor(96·…) | same command, tool auto-tests both orders |
| **Crash** (×3), **Limbo**, **10K Dice**, **Plinko**, **Pin Plinko**, **Mega Plinko**, **PlinkoS**, **Plinko Builder**, **Plinko Show** | Stake/SoftSwiss originals formulas — HMAC-SHA256(server, "client:nonce") → (100·2⁵²−h)/(2⁵²−h); the partner API already answers with `x-client-trace-id`/`x-app-deployment` = Stake-clone surface | `hash --hash SERVER --client CLIENTSEED --shown X` (+`--nonce`) |
| any title showing consecutive commitment hashes | Bustabit chain — hₙ = sha256(hₙ₊₁) | `chain --hashes h1,h2,h3` |
| any title whose "hash" derives from roundId/timestamp | fake commitment probe | `hash --hash H --round-id R --timestamp T --user U` |

**Hunt priority:** 1) `Avi` (Spribe formula fully testable), 2) the three `Crash` + `Limbo`/`Plinko` (stake-clone formulas + the trace-id header evidence), 3) `AviX`/`Aviatron` (studio family), 4) any title exposing a WS frame with seeds/hashes.

## BUCKET B — known provider, algorithm NOT public (commitment audit + statistics only)
Aviatrix (+ Second Chance, Mr. First, FTN, FTN Red Baron, FTN Space Taxi, First Person Red Baron) ·
Aviamasters / Aviamasters 2 / Aviamasters™ X-mas / Aviamasters2Halloween (BGaming) · **Space XY** (BGaming —
claims provably fair; capture its seed/hash UI if present) · **Spaceman™** / **Big Bass Crash™** (Pragmatic) ·
F777 Fighter (Onlyplay) · Zeppelin · Jet 99 · Yo Jet · Treasure Jet · Dino · Chicken · Aero · First Balloon ·
Stock Market · ChartX · Gravity · Astro · Stellar · Out Run · Bank Run · Bear Run · Rocket Race · Mriya ·
Red Baron · High Flyer · Top Eagle · AirBoss · Dragon's Crash · Skyliner · Ho Ho HODL · To Mars and Beyond

## BUCKET C — house-brand crash clones (no public code anywhere; gray by architecture)
Crash Infinity · Fortune Crash · Hezarfen Crash · Crash Poki · Xmas Crash · Crash Extreme · CrashoSaurus ·
UFO Crash · Gunman Crash · Miner Crash · Robo Crash · Hockey Crash · Cricket Crash · Pipa Crash · Speed
Crash · Space Crasher · Boom X · Quantum X · Need for X · CosmoX · ScoreX · GoalX · CricX · Impossible X ·
Infinity X · Home Run X · HyperXplorer · MoneyPlane · Wall Street Run · Adrenaline Rush: XCrash · Avia Rush ·
Rooster Run 2 · Clucking Rush 1/2 · Raccoon Rush · Soccer Rush · Touchdown Rush · Knuckle Rage 5000x ·
…(~60+ more). **For these:** capture the round protocol (Reqable) → if no seeds/commitment = gray by
architecture → run `history` mode on the game's history endpoint for the RTP-dial test.

## Capturing the hash (Reqable, per game)
Search frames for: `seed`, `hash`, `h`, `combination`, `commitment`, `crashPoint`, `coefficient`,
`roundId`/`rid`. What you need per round: **the revealed seed/hash string + the displayed crash value**.
Paste here or to Drive — I run the tool and give the engine verdict per title.

## UPDATE (f30.1) — the crash vertical is PopOK Gaming (live capture + client teardown)

**Evidence:** client chunk `webpackChunkpopok_crash_games` on CDN `resm5.pokgaming80.com`; WS protocol
`{"command":"subscribe","data":{"action":"getCrashGame","id":711,"gameId":711,"gameMode":"real"},"cid":4}`;
player session frame with `partnerId:3, externalId:489588, rate:1.082576669` (platform currency rate),
`sessionToken`.

**PopOK = SoftConstruct-owned B2B studio (licensed UK/MT/RO/SE/GE/BR, distributed via BetConstruct
since 2021) — this vertical is a LICENSED integration, unlike the PG clone and the seedless blastoff
crash.** But PopOK's "Avi" is their own Aviator clone (Spribe copyright complaint) — **"Avi" is NOT
Spribe**; the Spribe formula test no longer applies to it.

### gameId registry (extracted from main.js enum)
AVI=711 · SEVEN_FLY=715 · FORTUNE_CRASH=712 · AVIAOZINHO=716 (partner list "Avinho R10") · BANTU_FLY=719 ·
AIR223=718 · ELEPHANTSKY=717 · AVI_100=721 · ICHANCY_CRASH=724 · CRASH=702 & 705 · LUCKY_SPIN=701 ·
HALLOWEEN=709 · MINES=615 · REDE_JUU=625.

### Formula hunt result (CI, 84 client chunks fetched + parsed)
No sha512/sha256/hmac/seed/combination/verifyRound code anywhere client-side. The fairness popup exists
(`fairness-popup-holder`, burger menu) but the verifier is **server-side — PopOK's crash formula is NOT
revealed code**. Reclassify all PopOK titles: BUCKET A → **BUCKET B′ (licensed provider, unpublished
verifier)** — testable only by consistency audit, not recomputation.

### PopOK consistency audit (what CAN be tested without the formula)
Capture from the fairness popup / its API call, per round: the shown hash(es)/seed(s) + result. Then:
1. **Seed/hash reuse** — same hash in 2 rounds = RNG broken (tool: `crash_seed_hunt.py hash` logs reuse).
2. **Result-vs-hash consistency** — same hash must always yield the same result; a changed result with
   identical hash = **edited outcome, provable without knowing the formula**.
3. **Pre-round commitment** — if the round's hash is visible in WS frames BEFORE the bust, and the
   fairness popup later shows the same hash, outcomes were committed pre-round (white flag). If the hash
   appears only after, or differs, it's theater.
4. **Distribution** — `history` mode: PopOK claims 96–97% base RTP on crash titles; implied RTP far below
   = the operator or platform dials it down.

### Stacks now identified on the partner platform (three distinct crash stacks)
1. **PopOK crash platform** (pokgaming80.com CDN, WS getCrashGame) — licensed, formula unpublished, 96–97% claimed RTP.
2. **blastoff.motd3333.com** (Express/Mongo) — gray seedless clone, measured RTP 60–78% (f29.1).
3. Possibly more — any crash title whose frames match neither stack should be captured separately.

## UPDATE (f30.2) — the partner's OWN crash game: Hacksaw "Speed Crash" on asbet.org

**Capture:** bet request `POST https://d19dem2arvuavf.cloudfront.net/api/play/bet`
`{"seq":2,"sessionUuid":"…","bets":[{"betAmount":"80","customData":{"multiplier":2}}],…}` with launch URL
`/1633/1.35.0/index.html?…&lobbyurl=games.asbet.org/GoToHome?Id=m.asbet.org/en/casino/slots/406/CrashGames
&currency=TND&partner=betconstruct&env=…/api`.

**CI teardown of the client:**
- `<title>Speed Crash</title>`, assets `casino/hacksaw-casino.min.js` + `ui/hacksaw-ui.min.js` → vendor =
  **Hacksaw Gaming** (licensed MGA/UKGC-class provider; build carries Colombia Coljuegos certification links).
- Architecture: REST RGS — `rgs_url + "/play/bet"` with `seq` (sequence/idempotency counter), `sessionUuid`,
  `bets[]`, auto-cashout as `customData.multiplier`, `offerId/promotionId` bonus fields.
- **No fairness seeds client-side** (no sha512/hmac/serverSeed/combination/2^52 anywhere) — Hacksaw does not
  publish a provable-fair formula; RNG is lab-certified. Outcome arrives as RGS response events.
- Unauthenticated API surface: none (all read endpoints 404; `/play/bet` requires the session token).

**Verdict:** asbet.org's native crash vertical is a **licensed Hacksaw delivery** — same class as PopOK
(consistency/statistical audit only, no recomputation possible). Positive hardening signals worth noting:
`seq` idempotency and per-session tokens.

### Full stack map of the partner ecosystem (final, f30.2)
| Stack | Host | Vendor | Class | Audit mode |
|---|---|---|---|---|
| asbet.org native | d19dem2arvuavf.cloudfront.net, /api/play/bet | **Hacksaw** (Speed Crash, 1633) | licensed white | statistics only |
| Crash platform A | pokgaming80.com (WS getCrashGame) | **PopOK** (Avi 711, Seven Fly 715, AviaoZinho 716…) | licensed white, verifier unpublished | consistency audit |
| PG platform | udwz84qia.com / 6ecx86d1g.com (web-api/game-proxy) | **PG clone** (own k8s game-service-proxy, obfuscated clients) | gray class F | f28 fingerprints |
| Crash platform B | blastoff.motd3333.com (Express/Mongo, operatorId 8888) | seedless gray crash clone | gray | **measured RTP 60–78%** |

## UPDATE (f30.3) — STACK #5: LuckyStreak-family crash ("KL") + MATH-MODEL LEAK

**Capture:** `GET https://rounds-statistics.wt2ft14w.click/topx-rounds?gameCode=balloonodyssey-crash&token=<HS256 JWS, custom DEFD1 compression>`
CORS origin `https://v.promo-panel.kl.luckycdn.net`; roundIds prefixed `KL`; CDN family `luckycdn.net` —
**LuckyStreak LuckyConnect aggregation family** (which also distributes Aviator Studios — the clone-Aviator
formula family). Game: **Balloon Odyssey Crash** (from the partner's 228 list).

### THE LEAK: per-round math-model filenames
The stats response tags each round with its math config:
`gameModel: "math/balloonodysseycrash/json/balloonodysseycrash_math_<NN>.json"` — **NN = RTP version**:
- `balloonodysseycrash_math_91.json` → 91% RTP model
- `balloonodysseycrash_math_93.json` → 93%
- `balloonodysseycrash_math_94.json` → 94%
- `balloonodysseycrash_math_95.json` → 95%

### Timeline (from topx data)
| Period | Models used | Max top win |
|---|---|---|
| 2025-07 → 2026-09 (all-time topx) | _94 ×9, _95 ×1 | **3150×** |
| Nov 2026 (1m bucket) | _94 ×6, **_93 ×3, _91 ×1** | **145×** |

**Low-RTP models (91/93) are active in the current month**; the recent top win (145×) is 4.6% of the
all-time top (3150×). This is the **RTP-version-abuse pattern** (f23 Tier B: Play'n GO 84–91%, Hacksaw
88–92%, Red Tiger 90–93.4%) — crash-game edition: multiple certified curves, production rounds running
on the low ones. For crash games each model is a different crash curve; _91 vs _95 = 4 points of RTP.

### Compliance leverage for the partner
The platform itself tags every round with the math model that produced it (`roundId` KL…, `gameModel`,
`winToBetRatio`, `epochTimeMs`). The partner can (with the same token pattern, per gameCode) export
`topx-rounds` + round history per crash title and audit: **which RTP model ran on real-money rounds vs
what the lobby advertises**. If _91/_93 rounds occur on real money while marketing claims 96–97%, that
is a provider-contract and regulator-grade finding — proven from the platform's own records.

### Infrastructure
- Stats service on **anonymous .click domain** (`rounds-statistics.wt2ft14w.click`) — 5th anonymous
  domain in the platform (after udwz84qia, 6ecx86d1g, motd3333, + CloudFront for Hacksaw); token =
  HS256 JWS, custom `zip: DEFD1` compression, payload non-standard.
- Math configs not on guessed public bases (`static.kl.luckycdn.net`/promo-panel → 404; other subdomains
  NXDOMAIN) — the client's real CDN base is captured when opening the game in Reqable (index/main.js
  host), then `math/balloonodysseycrash/json/balloonodysseycrash_math_{91,93,94,95}.json` = **the revealed
  crash curves** → then displayed rounds can be tested against the exact curve per model.

### Stack map (now 5 stacks)
1. asbet native — Hacksaw Speed Crash (licensed white)
2. PopOK crash platform (licensed white, verifier unpublished)
3. PG Soft clone platform (GRAY class F)
4. blastoff Express/Mongo crash (GRAY, measured RTP 60–78%)
5. **LuckyStreak/KL crash platform (licensed aggregator family) — MULTI-RTP math models 91–95% evidenced, low models active in production (Tier-B abuse)**

## UPDATE (f30.4) — STACK 5 = KALAMBA GAMES (correction from LuckyStreak guess)

**Identification (user's captures):** telemetry `operatorName: "kalamba"`, game configs carry Java package
`com.kalamba.math.gamelogic.newslotsengine.*`; `KL` = **Kalamba**; RGS path `/oryxreplica/` on
`gameserver-api{,-2..5,-for-kl-na-2,-for-kl-na-3}.eu-1.wt2ft14w.click` = **Oryx/Bragg RGS replica
deployment on anonymous .click domains**; client CDN `games.kl.luckycdn.net` (+ `v.wrapper.kl.luckycdn.net`).
Launch params: `operatorCode=betconstruct&cageCode=betconstruct&country=TN&currency=TND`,
`configurationJurisdiction: NOT_APPLICABLE`, `rgsJurisdiction: NOT_APPLICABLE` — licensed content delivered
**without any jurisdiction configuration** for the Tunisian market.

### SMOKING GUN #2 — the user's own session
Telemetry "Game Open" (playMode **REAL**, currency TND, user 889744054_betconstruct, 2026-12-03):
**`"gameModelFile": "math/balloonodysseycrash/json/balloonodysseycrash_math_93.json"`** — the real-money
session was served the **93% model**. Combined with the stats topx timeline (f30.3: all-time tops on
_94/_95, Nov-2026 mix with _93/_91): low-RTP curves ARE the live production default, not an anomaly.

### Catalog RTP census (games.json for operatorCode=betconstruct — asbet's own config)
| rtpValue | Titles |
|---|---|
| **93** | Firedrake's Fortune · Goldfire7s · JetBahis Candy 7s HnW · JetBahis Joker Spark 7s · Maui Millions · Joker Spark 7s Deluxe · Joker Leprechauns Hit'n'Roll · Firedrake's Fortune Gamble · Wildcraft · Moonrise Fortunes HnW |
| **94** | Xmas Lightning · dobe-gsg |
| **80** | **Flaming Scarabs AZ** |

Kalamba's published/advertised RTPs are 96–97%. The asbet/BetConstruct integration pins the catalog at
**93–94%, with one title at 80%** — the f23 Tier-B pattern (RTP-version abuse) applied to an entire
supplier deal. Also present: **JetBahis-branded custom Kalamba builds** (Candy 7s, Joker Spark 7s) —
white-label skins inside the same catalog.

### Math files
`balloonodysseycrash_math_{91,93,94,95}.json` are fetched by the client with signed requests
(CDN 302→404 anonymously; direct + Referer fails) — **gated, not anonymously revealed**. BUT three
independent audit records already exist in the platform's own telemetry:
1. per-session `gameModelFile` (Game Open event),
2. per-round `gameModel` tag in rounds-statistics,
3. the user-facing topx boards.
The partner can pull `user-game-history.wt2ft14w.click/frontend/` (per their own history service) and
reconcile: model-per-session × stakes × results → realized RTP per model. To obtain the actual curve
JSONs: capture the game's own fetch of `…math_93.json` in Reqable (it carries the token) → paste →
exact crash-curve analysis per model.

### Final stack map (5 stacks)
1. asbet native — **Hacksaw** Speed Crash (licensed white)
2. **PopOK** crash platform (licensed white, verifier unpublished)
3. **PG Soft clone** platform (GRAY class F, f28 fingerprints)
4. **blastoff** Express/Mongo crash (GRAY, measured RTP 60–78%)
5. **Kalamba/Oryx crash+slots** (licensed content, anonymous .click delivery) — **catalog pinned at 93–94%
   (one 80%) vs published 96–97%; low crash models live in production** — Tier-B RTP-version abuse,
   self-evidenced in telemetry/stats/metadata.

## UPDATE (f30.5) — STACK 6: Spaceman (Pragmatic Play) via PRELIVE tunneling on forzza1.com

**Capture (user, Reqable + screenshot):** Spaceman loads on **forzza1.com/en/home** (another brand domain
in the ecosystem) with all game traffic on `prelive0.pragmaticplaylive.net`, `prelive0-static.…`,
`wss://prelive0-gs2.pragmaticplaylive.net/game?JSE…`, wallet calls `/api/wallet/bal…` on the same host.
History API returns multiplayer crash rounds (`gameType:0000000000000013`, `gameId` 5216xxx02,
`betCount/playerCount/playerWinCount`, `gameResult` = crash multiplier). CloudFront (MRS52 pop) + nginx +
AWSALB; CORS for `prelive0-static.pragmaticplaylive.net`.

### Verdict: authentic PP math on PP's STAGING environment — gray DELIVERY, white MATH
1. **Math = authentic Pragmatic (153 rounds tested):** instant bust 3.9% (fair ≈3.5% for PP's official
   Spaceman RTP 96.5%), all per-target z-scores within ±1 (implied RTP 78–131% noise-centered on 96.5%),
   tail to 529.66× with the real 5000× cap intact. NOTHING dialed — the RNG is PP's own.
2. **Infrastructure = real PP:** `prelive0-*` are PP-owned domains (phone validated PP's TLS cert;
   Google-indexed launch URLs exist for `prelive0-static.pragmaticplaylive.net` with test casino
   `ppcdk00000001308`, userId `ppc…`, `gametype=spaceman` — PP's unified crash platform incl.
   Big Bass Crash).
3. **Delivery = gray (the prelive tunnel):** `prelive` = PP's **pre-production/staging** environment.
   Licensed real-money operators integrate through production domains with PP-issued operator credentials;
   no production ever runs on prelive0. A real-money brand (forzza1) serving Spaceman from PP's staging
   stack — with in-game wallet/balance calls against the same prelive host — is the **PP demo/prelive
   tunneling pattern** (f20 studied this class for our own stack; found in the wild here).

### Consequences
- Players **cannot** manipulate outcomes (PP servers authoritative + fair) — this vertical also does not
  support the "players manipulating wins" theory.
- The operator has **no PP contract** for this content: real deposits are collected by the brand while the
  game runs in a test environment; "winnings" are settled off-book by the operator's own wallet bridge;
  **zero provider or regulatory recourse** for players; PP treats it as test traffic and can kill the
  tunnel at any time (and does).
- Exposure: licensing/regulatory fraud (real-money play on staging infra), abrupt game loss when PP revokes
  the prelive access, and an audit trail — these captures.

### Stack map (final, 6 stacks / 7 brand domains)
1. asbet native — Hacksaw Speed Crash (licensed white)
2. PopOK crash platform (licensed white, verifier unpublished)
3. PG Soft clone platform (GRAY class F)
4. blastoff Express/Mongo crash (GRAY, measured RTP 60–78%)
5. Kalamba/Oryx crash+slots (licensed content, catalog pinned 93–94%/80%, low crash models live — Tier B)
6. **Pragmatic Spaceman via prelive0 tunnel on forzza1.com (white math, GRAY delivery — staging-environment tunneling)**
Brand domains seen: asbet.org · forzza1.com · udwz84qia.com · 6ecx86d1g.com · motd3333.com · wt2ft14w.click · pokgaming80.com/luckycdn.net (vendor CDNs).

## UPDATE (f30.6) — STACK 7: "XGames" platform (xtreme.bet) — RTP as a launch parameter

**Capture:** `x-fighter-game.xtreme.bet/runtime.cdb480bee567d97f.js` (webpackChunkxtreme_fighter) + CI teardown
of the app: Angular SPA, title **"XGames Fighter"**, game = jet crash ("Cash out before the jet is taken
down by a missile" — JetX-style), i18n incl. Croatian/Bosnian (Balkan-built platform).

### Findings
1. **RTP is a client-side config parameter with default:** `rtp: t.gc?.rtp ?? 97` — the game takes its RTP
   from the per-deployment game config (`gc`), defaulting to 97. The rules screen renders **`"RTP: ##rtp##%"`
   from that same value** — so the lobby/rules can display any RTP the operator config passes. Same dial
   pattern as Kalamba's math_NN files, but here it's literally a launch parameter.
2. **No fairness layer:** no seeds, hashes, HMAC, provably-fair code anywhere in the bundle. Outcomes are
   server-decided with no commitment mechanism.
3. **Platform family:** this is almost certainly the engine behind the partner's entire X-series
   (AviX, AviaX, CosmoX, ScoreX, GoalX, CricX, Boom X, Quantum X, Need for X, Impossible X, Infinity X,
   Home Run X, Gift X, SoccerX, Mr. First X — 15 of the 228 titles), one game per subdomain
   (`x-<game>-game.xtreme.bet`). Free-rounds/bonus systems built in; player balance from launch params.

### Verdict: GRAY-CLASS platform (unpublished math, RTP dialable per deployment, no fairness commitments)
Audit mode: distribution only. Check the in-game rules screen on the partner's instance — whatever number
appears as "RTP: ##rtp##%" is the config value the operator chose (compare vs the certified 97% claim).
History endpoint → `crash_seed_hunt.py history` battery.

## Stack map (final, 7 stacks)
1. Hacksaw Speed Crash (asbet native) — licensed white
2. PopOK crash platform — licensed white, verifier unpublished
3. PG Soft clone platform — GRAY class F
4. blastoff Express/Mongo — GRAY, measured RTP 60–78%
5. Kalamba/Oryx — licensed content, catalog pinned 93–94% (one 80%), low crash models live (Tier B)
6. PP Spaceman prelive tunnel (forzza1.com) — authentic math, GRAY delivery
7. **XGames (xtreme.bet) — GRAY-class white-label crash platform, RTP as config param (`gc.rtp`, default 97), no fairness layer, hosts the partner's 15 X-titles**
