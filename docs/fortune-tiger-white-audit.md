# White audit — gray PG Soft engine (Fortune Tiger + 21 other titles)

**Date:** 2026-09-23 · **Target:** `matefs/pgsoft-game-recomp` (recompiled PG Soft clients + reimplemented
spin backend — the same class of gray code players might hold) · **Tool:** `scripts/audit/pgsoft_gray_audit.py`
· Method: parsed the engine's actual decision code and outcome lists, Monte-Carlo 200k spins/game on the
engine's real algorithm, seed 20260923.

## 1. How the gray engine really works (decoded)

There is **no slot math at all**. Per spin:

1. `bet = cs × ml × 5` (coin × level × 5 lines).
2. The engine rolls **one coin flip with agent-configured probabilities** (MySQL `agents` table, defaults
   in `docker/mysql/init/001-schema.sql`):
   - `probganho = 35` → P(win) = **0.35**, `probbonus = 5` → P(bonus) = **0.05**
   - overrides: user-RTP ≤ 30% → `probganhortp = 40` (catch-up), balance ≥ 100 → `probganhosaldo`,
     bet ≥ 2 → `probganhoaposta`, `isinfluencer = 1` → `probganhoinfluencer/probbonusinfluencer`
3. win → **uniform draw from a pre-baked win list** (Fortune Tiger: 483 hardcoded 3×3 grids with
   `rwsp` cell-multipliers; win = cs·ml·Σrwsp); loss → uniform from ~110 loss grids; bonus → a scheduled
   "call" (steps 7–12, or 1–6 for influencers) that later plays cartas worth up to 100×+ per cell.
4. `notcash` responses are fake spins for broke users — outcomes are decided before any animation.

## 2. Monte-Carlo results at the engine's DEFAULT dials (p_win .35 / p_bonus .05)

| Game | Win entries | Hit rate | **RTP** | Max win | p90 | Grid-collision² |
|---|---|---|---|---|---|---|
| **Fortune Tiger** | 483 | 35.0% | **159.0%** (official 96.73%) | 50× | 4.8× | **16.5%** |
| Fortune Ox | 461 | 35.1% | **518.1%** | 100× | 20× | 9.1% |
| Fortune Mouse | 325 | 35.0% | **279.5%** | 60× | 20× | 18.3% |
| Fortune Rabbit | 577 | 35.2% | **196.5%** | 140× | 10× | 8.3% |
| Fortune Dragon | 429 | 35.0% | **101.7%** | 30× | 10× | 13.0% |
| Double Fortune | 402 | 35.1% | **614.1%** | 124× | 35× | 2.6% |
| Cash Mania | 376 | 35.1% | **411.2%** | 90× | 36× | 8.9% |
| Jungle Delight | 421 | 35.0% | **432.1%** | 200× | 17× | 5.3% |
| Bikini Paradise | 430 | 35.1% | **284.7%** | 76× | 15× | 12.8% |
| Ganesha Gold | 473 | 35.0% | **161.2%** | 38× | 8.6× | 11.4% |
| Prosperity Fortune Tree | 2 | 35.1% | **291.5%** | 8.6× | 8.6× | 50% |
| Wild Bandito | 2 | 35.1% | **52.5%** | 2.6× | 2.6× | 50% |
| Rise of Apollo | 23 | 35.0% | 32.9% | 3× | 2× | 20.9% |
| Lucky Clover Lady | 23 | 35.0% | 32.9% | 3× | 2× | 20.9% |
| Chicky Run | 23 | 35.0% | 32.9% | 3× | 2× | 20.9% |
| Ultimate Striker | 17 | 35.0% | 91.5% | 4× | 1.6× | 26.6% |
| Ninja Raccoon / Piggy Gold | 1 | 35.0% | 90.7% | 1× | 1× | 100% |
| Btrfly Blossom | 2 | 35.1% | 80.8% | 2.6× | 2.6× | 50% |
| 8 further titles (dragon-tiger-luck, gdn-ice-fire, majestic-ts, shaolin-soccer, thai-river, three-cz-pigs, wild-bounty-sd, zombie-outbreak, treasures-aztec) — different list format ("CONTROLLER QUEBRA DE SPIN"), parseable on request |

**²Grid-collision** = P(two winning rounds show the identical full grid). Real PG clients draw from
independent reel strips → identical 3×3 grids are astronomically rare. Here the whole game is a finite
catalogue → collisions of 2.6–100% per pair.

## 3. Verdicts

1. **The engine manipulates players, not the reverse.** Outcome is decided by an operator dial before
   reels spin. Whoever hosts it can set any RTP per user class (catch-up dial, balance dial, bet dial,
   influencer dial). "Fairness" is a config value.
2. **Default deployment is catastrophic for the house**: FT 159%, Double Fortune 614%, Fortune Ox 518%.
   The win lists carry real-paytable multipliers but the draw is **uniform** — in the real game those
   outcomes are reel-weighted (rare). Deploying with stock dials = players extract 1.6–6× every bet,
   and a bet-and-run bot would drain it fast.
3. **Outcome shape is impossible on real PG Soft**: every win entry equally likely → the 50× grid hits
   exactly as often as the 1.8× grid; real slots are heavy-tailed. Also the max win here is ~50×
   (FT) vs the advertised **2,500×** grand prize — a site on gray code can never produce its own
   advertised max.
4. **Bonus timing is scripted** (scheduled calls, steps 7–12; influencers 1–6) — bonus clusters at
   deterministic lags are a fingerprint no real PG client produces.

## 4. Detection protocol — how your partner can spot this engine on ANY platform

Per game, per player, over ≥2,000 rounds:

| Test | Gray engine signature | Real PG Soft |
|---|---|---|
| **Grid collisions** | identical full reels recur at 1/N_entries (FT: every ~6th win repeats a grid) | ≈0 (reel strips) |
| **Win-value spectrum** | exactly N distinct win amounts (483 for FT), uniform | smooth heavy-tail, unbounded combos |
| **Hit rate** | pinned at the dial value (35.00% ± noise forever) | varies by game (20–30% typical), never flat |
| **Max win** | hard cap ≈ list max (FT 50×) | approaches advertised max over volume |
| **Bonus cadence** | deterministic lag clusters (steps 7–12) | geometric-ish, no fixed lag |
| **Per-user RTP discontinuities** | jumps at balance=100, bet=2, rtp≤30% boundaries | smooth |

Any one of these on a partner/competitor site = the gray `pgsoft-game-recomp`-class backend, i.e. the
"manipulation" is **server-side, platform-owned** — matching f27's attack class F.

## 5. Reusable artifacts

- `scripts/audit/pgsoft_gray_audit.py` — parser + MC harness, runs on any clone
  (`--recomp <path> --games fortune-tiger,fortune-ox --spins 500000`); no dependencies.
- `/tmp/recomp` — the audited clone (re-fetchable: `git clone --depth 1 https://github.com/matefs/pgsoft-game-recomp`).
- JSON results: `/tmp/pgsoft_gray_audit.json` (regenerated by the tool).

*White-hat scope: this audit used a public code clone with fictional balances only. Do not operate
these engines against real players; do not deploy PG Soft-branded content without an PG Soft agreement.*
