# Fairness suspect list — full lobby sweep (651 titles, list 2) (f32)

**Method:** identical to f31 — every title searched independently on GitHub code search (651 queries,
run on CI with a fresh token; completed 651/651) + cross-check against the **Zeusbyte 1,802-title leaked
goldsvet census** (engine families AM/PT/GT/GM/PG) + the f30–f30.6 stack identifications.

## Sweep result

**651 queries → ZERO leaked code.** No hash generator, math file, or server engine is published for any
of these titles. Same conclusion as the crash list: slot math for this ecosystem is not on GitHub. The
only published engines are in the goldsvet mega-pack — and 16 lobby titles match it.

## THE SUSPECT LIST (slots lobby, priority order)

### S1 — 56 PopOK-family titles — the dominant stack, fairness unverifiable from code
Crazy Poki · Temple of Heroes · Yummy · Ultra Wheel · Range Wheel · Lucky Spin · Mines · Indiana Mines ·
Age of Vikings · Book of Sherlock · Moonlight Angel · BonBon · Nemrut · Jaguar Dojo · Alpaca Pays ·
Lion's Legacy · Triple Sevens · Fiesta · Papai Noel da Fortuna · Deus da Fortuna · Electric Crash ·
Lucky Patrick's Day · Fruitball · Novel of Alexander · Lost Treasure · Sultan's Tale · Royal Hot Lucky
Coin 20/40 · Fenix da Lava · Garuda da Fortuna · Macaco Milionario · Rico Rabbit/Tiger/DJ · Red Hot Line
1/2 · Magic Time · Master Raccoon · Huga Chaga · Ronin · Time Travelers · Fortune Empire · Wild Matador ·
Mega Wheel · Eye on the Money · Trigger Tree · Night Wolf · Buffalo Bahati · Chicken Revenge · Matatu Juu ·
Rede Juu · Corrida Rica + more.
Engine: unpublished (verifier server-side, same as PopOK crash). Claimed RTP 96–97%.
**Tests:** rules-screen RTP per title (screenshot battery); history distribution battery; PopOK-API
consistency checks (hash reuse / same-hash-different-result) where the fairness popup exists.

### S2 — 16 leaked-pack matches — PUBLISHED ENGINES, class-A risk if self-hosted
**Magic Idol** (goldsvet `magicidolAM` — Amatic engine) · **Ultra Hot** (`ultrahotdxGT` — Greentube) ·
**Geisha** (`geishastoryPT` — Playtech family) · **Jacks or Better** (AM) · **Casino Hold'em** (PG) ·
**Super Duper** (Moorhuhn, GM) · **Buzzin' Bugs** · **Crazy Party** · **Treasures of Osiris** (exact
matches) · **Roulette / French / Double / Bullet / Golden / Blazing Heat / Non-Stop Roulette**
(the goldsvet Playtech-roulette family).
These are the ONLY lobby titles whose engines exist as published gray code (inside the 1,802-title
Zeusbyte pack). f21 proved such engines carry exploitable math (SafariKing 204%, frozen-prefix pays,
capped engines 33–86% RTP).
**Decisive test:** capture the delivery host for one of them (Reqable). If it's the platform's own
infrastructure (k8s/clone like the PG stack) → **class A CONFIRMED: unfair by architecture** — players
holding the same pack know the exact RNG+pay logic. If it's official provider delivery → white.
Secondary: RTP screen + history battery regardless of host.

### S3 — Remaining ~595 titles — no published math; statistical monitoring only
Includes: EGT/Gamomat/Novomatic-style classics, Asian/Samba/Brazilian-geo skins, crash/arcade
(Plinko variants, Balloon Odyssey if present), Keno/Bingo/Wheel tables.
**Tests:** per-game: lobby host attribution (Reqable, one capture per unknown stack) → rules-screen RTP →
history battery (`crash_seed_hunt.py history`).

## Cleared by prior evidence (not suspect)
- **Avi / PopOK crash set** — licensed SoftConstruct family (delivery white; fairness consistency tests
  remain advisable but nothing suggests manipulation).
- **Spaceman (PP prelive)** — math measured authentic (delivery gray, outcomes fair).
- **Hacksaw Speed Crash** — certified, hardened.

## Bottom line for the partner
Two lists (228 crash + 651 lobby = 876 titles, 876 individual code searches) → **zero published math
except the goldsvet-pack matches (16 titles) and the known gray backends (PG 30, Mascot 1)**. Every
fairness question therefore reduces to: **which stack serves the game, and what RTP is configured** —
the dials we've already proven (Kalamba 93–94%, XGames `gc.rtp`, PG agent table, blastoff curve) are the
mechanism of any unfairness. The rules-screen RTP battery (one screenshot per title) + history batteries
are the fastest full-coverage tests.
