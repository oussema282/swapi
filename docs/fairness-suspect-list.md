# Fairness suspect list — 228 crash/mini titles swept for leaked math (f31)

**Method:** 225 unique titles (3 dupes: AviX ×2, Crash ×3) each searched independently on GitHub code
search (quoted-name + casino/bet context, 225 queries) + 14 family/math-file probes. Evidence criteria:
published server/engine code, math/config files, hash generators, or platform-config dials. Noise
(catalogs, changelogs, unrelated repos) discarded. Same-session stack identification (f30–f30.6) used as
the grouping layer.

**Headline:** for these 225 crash/mini titles, **no per-title crash math is published anywhere on
GitHub** — no leaked engine for Aviatrix, Aviamasters, PopOK, Hacksaw, XGames, Kalamba, Spribe-class,
Turbo, Galaxsys, TaDa, Onlyplay, Gaming Corps or the house clones. What IS published: two gray PG slot
backends (30 titles), a Mascot integration leak (with TLS keys), and — decisive for fairness — the
**platform-side RTP dials captured in production**. The suspect list is therefore stack-based.

## THE SUSPECT LIST — games to test (priority order)

### P1 — blastoff-hosted crash (gameId 67722) — PROVEN UNFAIR ✅ measured
Platform: Express/Mongo seedless clone, `operatorId 8888`, outcome = uncommitted server number.
**Measured:** implied RTP 60–78% across targets (n=100), instant-bust 10% (z=+3.15).
**From the 228 list:** the crash title the partner runs on motd3333.com (match via lobby host).
**Test:** `crash_seed_hunt.py history` on /api/game/history — 500+ rounds → per-target RTP table + z-scores.

### P2 — Balloon Odyssey Crash (Kalamba/Oryx) — RTP-model mixing evidenced ✅
Platform: `games.kl.luckycdn.net` + Oryx RGS on wt2ft14w.click. **Captured:** per-round math-model tags
(`balloonodysseycrash_math_91/93/94/95.json`), all-time tops on _94/_95 (3150×), Nov-2026 mixing _93/_91
(top 145×), **user's own REAL TND session served math_93**.
**Test:** (a) Reqable-capture the game's own `math_93.json` fetch → exact crash-curve extraction; (b)
export rounds-statistics per gameCode → model × results reconciliation; (c) chi-square vs the _91 vs _95
curves.

### P3 — Kalamba slots on the partner integration (13 titles, catalog-pinned low RTP) ✅ evidenced
Firedrake's Fortune · Goldfire7s · JetBahis Candy 7s HnW · JetBahis Joker Spark 7s · Maui Millions ·
Joker Spark 7s Deluxe · Joker Leprechauns Hit'n'Roll · Firedrake's Fortune Gamble · Wildcraft ·
Moonrise Fortunes HnW (all **93%**) · Xmas Lightning · dobe-gsg (**94%**) · **Flaming Scarabs AZ (80%)**
— vs Kalamba's published 96–97%. `configurationJurisdiction: NOT_APPLICABLE` for TN/TND.
**Test:** games.json export (already captured) + realized-RTP reconciliation from user-game-history.

### P4 — The 15 X-titles (XGames/xtreme.bet) — RTP as a config parameter ✅ evidenced
AviX · AviaX · CosmoX · ScoreX · GoalX · CricX · Boom X · Quantum X · Need for X · Impossible X ·
Infinity X · Home Run X · Gift X · SoccerX · Mr. First X.
Engine: `rtp: t.gc?.rtp ?? 97` — the operator passes the RTP; rules screen renders `"RTP: ##rtp##%"`.
No fairness layer, no commitments.
**Test:** open each X-game → rules screen → record displayed RTP (one screenshot per title); history
endpoint → distribution battery. Any value ≠ 97 = the dial.

### P5 — PG-branded titles on the clone platform (partner lobby, PG Soft logo) — engine decoded ✅
The matefs/pgsoft-game-recomp + felpszn/api-pgsoft-node backends (30+ titles, same linhaganho JSON
pattern) prove the gray class. Fortune Tiger/Ox/Rabbit/Mouse/Dragon et al. run agent-dialled P(win)=0.35
with uniform draws from pre-baked grids.
**Test:** Reqable on the PG lobby (udwz84qia/6ecx86d1g hosts) → Spin responses → f28 fingerprints
(constant hashr/sid, wc 31/17, ≤483 distinct win values, hit rate pinned 35%, max win ≤50×).

### P6 — PopOK titles (14) — unverifiable fairness (consistency-audit bucket)
Avi (711) · Seven Fly (715) · Fortune Crash (712) · AviaoZinho (716) · Bantu Fly (719) · Air223 (718) ·
ElephantSky (717) · Avi_100 (721) · iChancy Crash (724) · Crash (702/705) · Lucky Spin (701) ·
Halloween Crash (709) · Mines (615) · Rede Juu (625).
Licensed SoftConstruct family, claimed 96–97%, verifier server-side and unpublished (84 client chunks
parsed). PopOK's Avi is their own clone (Spribe complaint).
**Test:** fairness-popup capture per round → hash/seed-reuse + same-hash-different-result consistency;
WS frames pre-bust check; 20-round history battery vs 96–97% claim.

### P7 — Mascot titles — integration code + TLS keys leaked (new find, this sweep)
`wagooigi/CasinoCoaster` ships Mascot's integration controller (`slots/mascot/CC.JS`, 25 KB catalog +
launch logic, `backend/controllers/crash/index.js`) **plus live TLS keys** (`apikey.pem`, `client.crt`).
Partner titles likely on Mascot: CRASH, HAMSTER, CRASH! · Paper Lanterns Crash Game · Fly High: Arabian
Nights. Math itself not published.
**Test:** distribution battery on history; treat as compromise-risk (keys leaked → launch/spoof risk).

## EXPLICITLY FAIR (do not put on the suspect list)
- **Spaceman (Pragmatic, forzza1.com prelive tunnel):** math measured authentic — 153 rounds, all z ±1,
  RTP centered 96.5%, real 5000× cap. Delivery is gray (staging env) but outcomes are fair.
- **Speed Crash (Hacksaw, asbet native):** licensed, lab-certified RNG, no dial evidence, `seq`
  idempotency + session tokens. Statistics-only monitoring.

## Sweep log (evidence found / not found)
- **Found:** Mascot integration + keys (CC.JS); 2nd PG gray backend (felpszn/api-pgsoft-node, 30 titles
  same linhaganho pattern); PopOK-API-name clones (Sealva-Devs/Crypto-Casino-Game crashController,
  post04/rustchance-api-wrapper — same `getCrashGame` WS action, no title math); an Aviamasters client
  copy (bubbls/UGS-Assets — renderer/UI only, no math); JetX JS/Py predictors (junk/predictor class).
- **Not found anywhere:** Aviatrix · Aviamasters (server math) · PopOK engine · Hacksaw engine ·
  XGames server · Kalamba math JSONs (`balloonodysseycrash` 0 GitHub hits) · Spribe-class servers ·
  Hezarfen/CrashoSaurus/Crash Poki/Rede Juu · any of the ~60 house-brand clones.
- Rate-limit note: 3 probes (aviatrix/aviamasters/hacksaw/xgames refinements) ran after the main sweep;
  covered by the probes above.

## Bottom line
The unfairness evidence in this ecosystem is **operational, not published**: RTP dials live in platform
config (Kalamba model files, XGames `gc.rtp`, PG clone agent table, blastoff's hardcoded curve), and the
dials are provably set below advertised RTP in production. Test the P1–P5 groups first — every test is
already tooled (`crash_seed_hunt.py`, `pgsoft_gray_audit.py`, f28 fingerprint battery).
