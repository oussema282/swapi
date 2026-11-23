# Sports Betting Section — Free-Odds Study + Build Spec (follow-up 22)

**Date:** 2026-09-23 · **Goal:** ready-to-deploy sports betting section for the 8.5 (VanguardLTE, Laravel 8)
platform, using **free odds data**, compatible with the existing code (users/balance/shops), deliverable as a
prompt package for the Replit agent. Research phase only — nothing built on our side.

---

## 1. Provider research (free tiers, verified 2026)

| Provider | Free tier | What it gives | Role in our design |
|---|---|---|---|
| **The Odds API** (the-odds-api.com) | **500 credits/mo, permanent, no card** [2](https://sharpapi.io/compare/best-sports-betting-apis), [3](https://sportsdataapi.com/comparison/free-sports-betting-api) | 70+ sports, 40+ bookmakers, h2h/spreads/totals, decimal format, quota headers | **Odds feed** (prematch 1X2) |
| **API-Sports / API-Football** | **100 req/day** [1](https://www.apisports.net/best/free-football-apis) | Fixtures, live scores, final results, 1,000+ leagues | **Results / settlement source** |
| football-data.org | free forever, 12 competitions, 10 req/min [4](https://www.thestatsapi.com/blog/best-football-api) | Fixtures + results, major EU leagues (attribution required) | Fallback results source |
| Betfair Exchange API | free, delayed, rate-limited [3](https://sportsdataapi.com/comparison/free-sports-betting-api) | Exchange odds | Rejected (KYC + delay) |
| SportsGameOdds | 1,000 objects/mo [3](https://sportsdataapi.com/comparison/free-sports-betting-api) | 30+ sports, 80+ books | Backup odds source |

**Chosen combo: The Odds API (odds) + API-Football (results).** Both have permanent free tiers, no card.

The Odds API v4 mechanics [5](https://the-odds-api.com/liveapi/guides/v4/):
- `GET /v4/sports/?apiKey=…` — list of sport keys (no quota cost).
- `GET /v4/sports/{sport_key}/odds/?apiKey=…&regions=eu&markets=h2h&oddsFormat=decimal` — **1 credit per (market × region) per sport per call**; response = events with `bookmakers[].markets[].outcomes[{name, price}]`, event `id`, `commence_time`, `home_team`/`away_team`; response headers `x-requests-remaining` / `x-requests-used`.

**Free-tier budget (fits 500 credits/mo):**

| Sync config | Credits |
|---|---|
| 2 sports × h2h × 1 region (eu), every 3h (8 runs/day) | 16/day → **480/mo** ✅ |
| 3 sports every 3h | 720/mo ❌ (needs 4h+ cadence or paid tier) |

Recommended default sports: `soccer_epl`, `soccer_uefa_champs_league` (verify exact keys via `/v4/sports/` — Tunisia Ligue 1 exists in the catalog as `soccer_tunisia_ligue_1`-style key if you want local markets).

---

## 2. Existing open-source code reviewed ("best code" scan)

| Repo | Stack | Takeaway |
|---|---|---|
| **promexdotme/laravel-social-gaming** [1st search hit](https://github.com/promexdotme/laravel-social-gaming) | **Laravel 12 suite — SAME family our gs2c engines came from (f19)** | v2.0 ships a **sportsbook module**: sports/event management, odds configuration, betslips, settlement workflows. Use as *reference* for schema/flow (do not import — Laravel 12 vs our Laravel 8) |
| **shem4soul/Node-Bet-casino-sportsbook** [1st search hit](https://github.com/shem4soul/Node-Bet-casino-sportsbook) | Node+TS+Postgres, production-style | Best settlement-rules reference: 12 market types, acca recomputation (void leg = 1.00), **odds-change protection, idempotency keys, max-payout cap**, and — important — **feed auto-settlement OFF by default ("wrong results pay out real money"); human confirms** |
| **cjones55/sportsbook** [1st search hit](https://github.com/cjones55/sportsbook) | Node 22 + SQLite, zero deps | Practical quota math ("one sport refresh ≈ 3 credits on free plan"), 30-min line cache, price re-check at placement, no bets after kickoff |
| **thelee141/bte** [1st search hit](https://github.com/thelee141/bte) | TS+Prisma+Postgres | Architecture reference: atomic bet placement, double-entry ledger, idempotency, append-only corrections |
| **tiracatalin/sports-betting-platform** [1st search hit](https://github.com/tiracatalin/sports-betting-platform) | university project | Confirms the standard pitfalls: server-side odds recompute, balance check + deduction inside one DB transaction to avoid double-spend |

**Verdict:** no existing OS project drops into Laravel 8 Vanguard. Build a **thin native module** (~7 files)
borrowing the patterns above; total ≈ 600 lines. The prompt below is the full spec.

---

## 3. Architecture (native module in 8.5)

```
TheOddsAPI ──(3h cron, 2 sports, h2h, eu)──> sport_events + sport_odds  (best odds × (1−margin))
User ──POST /sport/bet──> DB::transaction { lock user, lock event+odds, validate,
                             debit w_users.balance, insert sport_bets + sport_bet_selections }
Admin (or artisan) ──> enter verified result (API-Football lookup by teams+date as helper)
                       sport:result → sport:grade-auto → credit winners, refund voids
```

Key decisions (mirroring the reviewed projects):
1. **Odds shown = best decimal price across bookmakers × (1 − margin)**, margin default 5%, clamp ≥ 1.01. Stored at sync time; placement stores `odds_at_placement` (server-side recompute — never trust client odds).
2. **No bets after kickoff** (`commence_time` past or status ≠ open → reject).
3. **Money correctness:** balance check + debit inside `DB::transaction` with `lockForUpdate` on the user row (double-spend guard); single bets only in v1 (accumulators = phase 2).
4. **Settlement is human-confirmed** (per Node-Bet precedent): results entered/verified by admin (API-Football used as a lookup helper), then grading is automatic (`won` → credit `stake × odds_at_placement`, `void` → refund). Real money ⇒ no silent auto-settle from a fuzzy feed match.
5. **Caps:** min stake 0.5, max stake = min(config, balance), max payout 2,000 TND, max 5 open bets/user, rate-limit 10 bets/min — responsible-limiting built in (18+ gate on the page).
6. **Ledger:** every debit/credit also writes the platform's `transactions` row (mirror the shape used by existing deposit code) so the wallet history stays consistent.

## 4. Schema (4 tables)

- `sport_events`: external_id (unique), sport_key, league, home_team, away_team, commence_time, status (open/started/finished/cancelled), result (home/draw/away), score, timestamps.
- `sport_odds`: event_id FK, outcome (home/draw/away), label (team name / "Draw"), odds decimal(7,2), fetched_at; unique(event_id, outcome).
- `sport_bets`: user_id, stake, odds, payout, status (pending/won/lost/void), settled_at, timestamps.
- `sport_bet_selections`: bet_id FK, event_id, outcome, label, odds (odds_at_placement).

## 5. Deliverable

The full Replit prompt (with complete code: migration, models, sync command, bet controller, grade command,
admin grade routes, blade bet slip, scheduler, .env, verification checklist) was delivered in chat alongside
this document. Expected free-tier consumption: odds sync 480 credits/mo; API-Football ~4–8 calls/day.

## 6. Compliance note (operator responsibility)

Online betting in Tunisia is a state-monitored gray zone — the module ships with 18+ gating, stake/payout
caps and an open-bet limit as minimum responsible-gambling controls; operator decides final terms, KYC and
jurisdiction exposure. Nothing in the module touches the casino engines or the promocode system.
