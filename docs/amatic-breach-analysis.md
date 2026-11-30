# Amatic Server Breach 2026 — Anatomy of the "Every-3rd-Spin" Glitch + Test Kit for Your Games

**Date:** 2026-09-23 · **Purpose:** detailed analysis of the April 2026 Amatic/Slotegrator incident (how a
provider-hosted server ended up paying every ~3rd spin), what the same attack class looks like against
YOUR 8.5 deployment, and ready-to-run tools that test your own games for susceptibility.

---

## 1. The incident — verified timeline & facts

| Fact | Value | Source |
|---|---|---|
| Start | **Friday 2026-04-17, ~18:00 CEST** | NEXT.io exclusive |
| End | **Saturday 2026-04-18, 23:30 CEST** (~29.5h exposure) | 15m.com trade-channel report |
| Target | **The server hosting Amatic games for Slotegrator clients** (hosted/aggregated delivery model) | NEXT.io, Slotegrator statement |
| Affected titles | **Book of Aztec, Lucky Joker 10, Lucky Joker 10 Extra Gifts, Lucky Joker 10 Cashspins, Lucky Joker 20** | NEXT.io, gamblingnews.com |
| Symptom | Games "corrupted" → **prizes on approximately every third spin** | all sources |
| Player impact | One user turned **$3.50 → $1,200**; RU-forum players mass-played; some withdrawals succeeded, others got accounts frozen/banned | NEXT.io |
| Vendor response | Slotegrator: "issue entirely on Amatic's side, on the server infrastructure where the games were hosted"; reconciliation complaints persist months later | Slotegrator LinkedIn / review corpus |
| Root cause | **Not publicly disclosed** (no published detection method, reconciliation, or forensic detail) | 15m.com |

## 2. How a hosted game server ends up paying every 3rd spin

No official forensic report exists, so the mechanism below is the standard anatomy of this failure class
(and matches every observable symptom). Four plausible vectors, in decreasing likelihood:

1. **Server compromise → math/config tampering (most likely).** In the hosted model the game outcome is
   generated server-side; the server carries the game math (reel strips, paytable, feature config) and a
   round-state machine. An intrusion (RCE, stolen panel credentials, exposed admin API) that corrupts the
   per-game config or the RNG-mapping produces exactly this signature: a state machine falls into a branch
   where a **deterministic counter drives forced wins** (`spin_index % 3 == 0 → win`). "Every 3rd spin" is
   the fingerprint of a *counter/state* bug, not of random corruption — random corruption gives noisy,
   irregular patterns.
2. **Config/paytable swap.** Hosted servers hold per-operator/per-currency math configs. A wrong file
   mount, a partially-deployed update, or an attacker swapping a config can replace the reel strips with
   win-dense ones. The Lucky Joker family shares one engine across 4 variants — one corrupted shared
   config explains why 4 variants + Book of Aztec broke simultaneously.
3. **Outcome-relay tampering.** The aggregator (Slotegrator APIgrator) relays server outcomes to operator
   platforms. A compromised relay can rewrite loss responses into wins. Slotegrator's statement
   ("entirely on Amatic's side") points away from this — but an operator can never fully exclude a
   middle-layer compromise, which is why **operator-side win-rate monitoring is mandatory** either way.
4. **Round-state replay/injection by attackers.** If the round protocol trusts a client/relay-supplied
   state (round id, counter, "respin" flag), an attacker can replay or forge round states that force win
   branches. This is the vector YOUR deployment must be hardened against (§3).

The window (29.5h) tells its own story: detection was **player-forum-driven, not monitoring-driven** —
nobody at the provider or aggregator alarmed on 33% hit rates or 3× RTP for more than a day.

## 3. What this means for YOUR platform (two delivery models)

**Model A — your local engines (the 116 published titles).** Math runs in `app/Games/<Name>/` on YOUR
server (`Server.php` + libs). The Amatic vector maps to:
- **(A1) Host tampering** — someone edits engine files on your box (the exact equivalent of the Amatic
  breach). Defense: file-integrity manifest (`engine_integrity.sh`, below) + the release sha256 gating you
  already run in CI.
- **(A2) Protocol tampering** — the spin endpoint trusting client-supplied fields. Your engines already
  recompute everything server-side, but the dangerous inputs are: bet/coin/lines fields (`c`, `l`),
  purchase/`pur` flags, `index`/`counter` state, and idempotency of repeated requests. Tested by
  `spin_probe.py` (below).
- **(A3) Balance race** — parallel requests double-spending or double-crediting. Tested in T4.

**Model B — hosted/third-party games (any tunnel or aggregator you add later, e.g. the PP demo tunnel or
any future aggregator).** The Amatic incident is precisely this model's failure mode: the provider's
server corrupts and YOUR players burn YOUR bank with no local control. Defense = the same win-rate/RTP
monitoring (`winrate_audit.sql` below) + a per-provider kill switch (ability to disable a game instantly)
+ round-reconciliation terms in any aggregator contract (Slotegrator's clients are still fighting
reconciliation months later — get the liability clause first).

## 4. Detection math (how fast you should have caught it)

Let a game's nominal hit rate be `p0` and per-spin return variance `v` (in bet units). After `N` spins of
stake `b`, realized RTP has standard error ≈ `sqrt(v/N)` (bet units) — for a typical high-volatility slot
`v ≈ 15–25`.

- A "win every 3rd spin with feature-sized wins" glitch drives RTP to ≥200–300% instantly: **300–500
  monitored spins flag it at 3σ**. At 0.2 stakes and one player doing 500 spins/hour, that's under an hour.
- Hit-rate alone is NOT sufficient: base-game hit rates legitimately run 20–35%, so 33% alone can be
  normal. Always combine: **hit rate AND realized RTP AND win-size distribution** (`winrate_audit.sql`
  computes all three; `spin_probe.py` alerts on RTP > nominal + 3σ or hit rate > 45%).
- **Per-user view catches exploiters fastest** — one abuser concentrating 2,000 spins on a glitched game
  shows a personal RTP ≫ 100% long before the whole-game aggregate moves.

## 5. The test kit (run against YOUR deployment only)

All three tools live in `scripts/audit/`:

### 5.1 `spin_probe.py` — endpoint tamper + anomaly battery (your own site)
Modes:
- `--mode gs2c` — uses the proven gs2c/PP contract (`POST /game/<Name>/server` with
  `action/c/l/index/counter/bl/pur`) for your PP-style engines.
- `--mode replay` — paste ONE captured spin request (from browser DevTools → copy as cURL/JSON); the tool
  mutates and replays it. Works for **any** engine type including AM.

Tests: T0 baseline 200 spins (hit rate + realized RTP vs nominal); T1 bet tamper (`bet=0`, negative,
float, 10×, dropped fields — server must reject or debit exactly); T2 replay idempotency (same request
twice — must debit twice or reject, never credit twice); T3 state-field manipulation (`counter/index/pur`
forced values); T4 parallel-request race (5 concurrent spins — balance delta must equal exactly 5 bets
minus exactly the reported wins); T5 anomaly signature (every-3rd-spin detector).

Usage:
```
python3 scripts/audit/spin_probe.py --base https://your-site.com --user testuser --pass '***' \
    --game TheDogHouse --mode gs2c --spins 200 --bet 0.2
python3 scripts/audit/spin_probe.py --base https://your-site.com --user testuser --pass '***' \
    --mode replay --capture-file spin_capture.json --spins 50
```
Full instructions are in the tool header. Run on a TEST account with a small balance, never on production
players' accounts.

### 5.2 `winrate_audit.sql` — the "Amatic signature" detector over your live DB
Three queries: (1) per-game hit rate / realized RTP vs nominal, flags at hit>45% or RTP>1.10; (2) per-user
exploiter detector (single accounts with sustained RTP ≫ 1 over ≥200 spins); (3) per-day drift (catches
a sudden corruption event like the 29.5h Amatic window). Uses `w_game_log` (`bet`, `win` columns — adapt
column names if your schema differs) plus the proven `w_games.stat_in/stat_out` aggregate view.

### 5.3 `engine_integrity.sh` — host-tampering watch (defense against the actual Amatic vector)
Builds a sha256 manifest of `app/Games/**/Server.php`, `PragmaticLib/*.php`, `init.php`; cron-able; on
mismatch prints exactly which math file changed on the server (the file-edit equivalent of the Amatic
breach would be caught within minutes instead of 29.5 hours). Pair with a CI release hash so the manifest
baseline is trusted.

## 6. Response playbook (if the detector fires)

1. **Kill switch:** disable the affected game(s) instantly (your standard: known-broken games are hidden,
   never shipped — extend it to runtime: a `w_games.status` toggle + cache clear).
2. Freeze withdrawals for accounts with bets on the affected game in the anomaly window (do NOT mass-ban
   blindly — the Amatic aftermath shows the reputational cost; use round-level voids).
3. Void affected rounds from the log (round-level reconciliation, not balance-level clawback).
4. Preserve evidence: snapshot `w_game_log` rows + engine file hashes before touching anything.
5. If the game is hosted/third-party: notify the provider/aggregator in writing immediately and reference
   the liability clause; the 29.5h Amatic gap is your argument for immediate suspension rights.

## 7. Sources

- NEXT.io exclusive (timeline, titles, $3.50→$1,200): next.io/news/casino/exclusive-hack-amatic-free-money-glitch (2026-04-29)
- gamblingnews.com summary (2026-04-30)
- 15m.com aggregator-layer analysis (2026-04-24: window Sat 23:30 CEST, no public root cause)
- newsnet5.com (2026-04-30), Slotegrator LinkedIn statement; igamingplatformproviders.com review (reconciliation complaints)
