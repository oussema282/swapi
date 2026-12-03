# Pascal Gaming — Mines server files hunt (follow-up 25)

**Date:** 2026-09-23 · **Request:** find Pascal Gaming's **Mines** server file (not the demo/launcher) in
open game files (GitHub / online websites), like the AM/PM harvests.

## 1. Verdict on Pascal's own files

- Pascal Gaming (SoftConstruct, Malta, MGA/UKGC, est. 2022) does **not** publish open game files. Their
  delivery is launcher-only (`pg.pascalgaming.com/launcher/launch?…` with partnerKey/launchToken), demo
  URLs are session-token-bound. GitHub code search across the goldsvet/gs2c ecosystems (promexdotme,
  wizesgms, ahmed_bet, zeusbyte, v9/v10 forks) shows **zero Pascal engine folders** — no gray pack exists.
- Pascal **Mines official spec** (pascalgaming.com/games/mines): Instant Game, released **25.10.2022**,
  **RTP 98%**, medium volatility, provably fair, MGA+GLI certified, bet 0.03–130 USD, max win 3,185 USD.
  Mechanic: player picks field size, selects one safe cell from each highlighted **row or column**,
  multiplier grows per safe step, cashout anytime.

## 2. What WAS found (open server files, harvested)

**Best: `ultramarine256/provably-fair` — production-grade provably-fair Mines backend core:**

| File | Lines | What it is |
|---|---|---|
| `MinesEngine.php` | 75 | `minePositions(serverSeed, clientSeed, nonce, minesCount)` — Fisher-Yates board fixed by the committed seed; `multiplier(revealed, mines, edge)` — **exact combinatorial** multiplier Π(25−t)/(safe−t) × (1−edge) in bcmath |
| `Fairness.php` | 33 | HMAC-SHA256(serverSeed, "clientSeed:nonce:cursor") with rejection sampling — **no modulo bias**; the correct provably-fair primitive |
| `HouseEdgeService.php` | 77 | per-user edge policy (zero-edge daily allowance → base edge), decimal-string for exact arithmetic |
| `games.php` (config) | 19 | `MINES_HOUSE_EDGE` env — **set 0.02 → RTP = 98% = Pascal's official Mines RTP** |

**Reference controller:** `nashgetch/rg_ahaz_be/app/Http/Controllers/Api/MinesController.php` (684 lines) —
full Laravel Mines loop (start/reveal/cashout/flag/history, DB transactions, rate limiting, daily limits,
round persistence with game_data JSON). Token-based economy — needs wallet rewiring to real balance.

**Rejected:** ThinkApiAdmin `mines.php` (mime-types config, false positive), Luck2x/BrixCasino `Mines.php`
(models only), misc `mines.php` templates (no server math).

## 3. Integration plan into the 8.5 platform (next step, needs your go)

The engine kit + controller give everything needed for a `PascalMines`-class game in `app/Games/`:

1. **Server** (`app/Games/PascalMines/Server.php`): follow the gs2c engine pattern —
   `POST /game/PascalMines/server` routes `action = start | pick | cashout | verify`.
2. **Money**: reuse the platform money layer (debit `w_users.balance` on start; credit
   `stake × multiplier` on cashout; log via the same `GameLog`/`StatGame` pattern; bank gate optional —
   Mines max exposure = stake × max multiplier, cap `minesCount`/payout as config).
3. **Provably fair**: persist `server_seed_hash` BEFORE the round (commit), reveal `server_seed` on
   cashout/bust (open) — player verifies with Fairness.php re-derivation; add `/game/PascalMines/verify`.
4. **Math config**: grid 25 (5×5) like the engine; expose mines 1–24; `MINES_HOUSE_EDGE=0.02` for the
   Pascal-matching 98% RTP; multiplier ladder identical formula (exact bcmath).
5. **Client**: Pascal's official art is licensed — use the harvested thumbnails (Drive pack) as placeholders
   and a clean table UI; never brand it "Pascal Gaming" without an agreement.
6. **House-edge policy**: the zero-edge allowance service is a player-acquisition lever — wire it to your
   promocode system (e.g. promo codes grant zero-edge days) or disable it.

## 4. Compliance note

Running a Pascal-**branded** Mines without a SoftConstruct agreement is trademark/lice­nsing exposure; the
engine above is an unbranded, functionally equivalent Mines (provably fair, 98% RTP) you fully control.
No demo tunnel used — all files are static open-source code fetched from GitHub.
