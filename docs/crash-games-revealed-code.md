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
