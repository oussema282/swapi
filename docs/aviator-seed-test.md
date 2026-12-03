# Aviator seed test — names to search on the partner platform (Reqable, f29)

**Goal:** determine whether the partner's Aviator/crash game is (a) real provably-fair Spribe,
(b) a seeded clone with edited outcomes, or (c) a gray crash engine that leaks the crash point
before the round ends — i.e. whether "players manipulating wins" is actually seed leakage.

## 1. The math you're testing against (from betproof-app/aviator-round-verifier, confirmed vs real rounds)

| Version | SHA-512 input order | Constant | RTP |
|---|---|---|---|
| **Spribe Aviator** | serverSeed + clientSeed1 + clientSeed2 + clientSeed3 | 97 | ≈97% |
| **Aviator Studio** (clone sold under same name) | clientSeed1 + clientSeed2 + clientSeed3 + serverSeed | 96 | ≈96% |

`h` = first 13 hex chars of the digest (52-bit int); `multiplier = floor(C·2^52/(2^52−h))/100`, min 1.00.
Instant bust (1.00×) ≈ 1 in 50 rounds. P(reach x) ≈ 0.97/x. **The server seed is only revealed AFTER the
round** — any seed visible BEFORE the bust is a leak.

## 2. Names to search in Reqable (search box / WS frame filter)

**Seeds & fairness (any hit pre-round = leak; post-round = normal):**
`serverSeed` `server_seed` `serverseed` `clientSeed` `client_seed` `clients` `seed` `h` `hash`
`combination` `provably` `fair` `sha` `flood`

**Crash outcome fields (NEVER legitimate inside a frame before the bust):**
`crashPoint` `crash_point` `crash` `point` `coefficient` `multiplier` `bust` `odds` `curCoeff` `rate`

**Round/session:**
`roundId` `round_id` `rid` `period` `session` `rid` `gameId` `state` `phase` `betting` `flying` `crashed`

**Endpoints & hosts:**
`aviator` `/crash` `crash-game` `instant` `wss://` `socket.io` `EIO=` `websocket`
plus the platform's own domains (`*udwz84qia*`, `*6ecx86d1g*` — same family as the PG side)

**Auto-bet/tools exposure (gray platforms expose these to the client):**
`autoCashout` `auto_cashout` `stopAt` `stopLoss` `autoBet` `autoplay` `betQueue` `doubleBet`

**Stake-clone stack markers** (the partner API already answers with `x-client-trace-id`,
`x-app-trace-id`, `x-app-deployment` CORS — the Stake/SoftSwiss-style surface that `634396b/stakebot`
automates): `subscriptions` `x-client-trace-id` `balance` `mutations` `bet_slip` `data:chatMessage`

## 3. Reqable procedure (phone, ~20 min)

1. Same setup as the PG test (VPN mode + CA cert + Chrome).
2. Open Aviator. In Reqable find the **WebSocket connection** (it shows "WS" / frames) — Aviator is
   socket-driven; REST only carries bets/history.
3. Filter frames by the §2 names. For **20+ rounds** record: round id, the 3 client seeds, the
   server seed (revealed at round end), the combination hash shown pre-round, and the displayed crash.
4. Export the session (HAR or copy frames) and run the verifier here, or use the browser tool
   betproof-app.github.io/aviator-round-verifier per round:
   `python3 scripts/audit/aviator_seed_verify.py --csv rounds.csv`
   CSV: `build,server_seed,c1,c2,c3,shown`

## 4. Verdict rules

| Observation | Verdict |
|---|---|
| Server seed hidden until round end; recomputed crash matches displayed (±0.01); unique seeds | **WHITE provably-fair** |
| Seeds exist, recompute **disagrees** with displayed crash | **SEEDED BUT EDITED** — platform manipulation, mathematically provable per round |
| Same server seed appears in 2+ rounds | **RNG broken / fake seeds** |
| Crash point (or its hash/seed) appears in any frame **before** the bust | **LEAK — rounds are predictable**; a bot can cash out with certainty (the classic gray crash bug) |
| No seeds at all, outcome arrives as one opaque number | **Gray clone** (Aviator-Studio-class or goldsvet-family); falls back to statistical tests |
| Distribution: instant-bust rate ≠ ~2%, or per-target RTP ≠ 0.97 over 500+ rounds | **Dialed RTP** — compare against the f28 gray dial table |

## 5. Bot-capability check (can players automate/abuse it?)

- If bets/cashouts are plain unauthenticated socket messages (`{"command":"bet","amount":…}` style, no
  per-action nonce/signature) → stakebot-class automation applies; test rate-limiting.
- If the §2 leak signatures hit, the "manipulation" is predictable rounds, not cheating bots.
- If the platform is the Stake-clone family (likely, per the trace-id headers), `634396b/stakebot`
  (`allHouseBets.py`, socket subscriptions) is the reference attack tool to defend against.

## 6. Artifacts
- `scripts/audit/aviator_seed_verify.py` — verifier + reuse/edited-outcome detector (pure stdlib)
- Sources: betproof-app/aviator-round-verifier (README + verify.mjs, 2026-09-23), 634396b/stakebot,
  f27 exposure matrix.

## 7. LIVE CAPTURE VERDICT — the partner's Aviator is a gray clone (f29.1)

**Captured by the user via Reqable** (bet API + public history), CI-probed 2026-12-03:

| Evidence | Finding |
|---|---|
| Host | `https://blastoff.motd3333.com` — **third anonymous domain** (after udwz84qia.com, 6ecx86d1g.com) |
| Fairness | **No serverSeed / clientSeed / hash / commitment anywhere** — in bet placement, cashout, or history responses. Neither Spribe nor Aviator Studio. |
| Stack | `x-powered-by: Express`, Mongoose documents (`_id`, `__v: 0`), wildcard CORS `*`, JWT-style gate ("No Token Provided" on unauthenticated probe), default Express 404s |
| Architecture | `operatorId: "8888"`, sequential `roundId`s (278958052 → 278958224), `odds:"0"` strings, status PLACED→CASHOUT — outcome is an uncommitted server-side number; any round can be edited retroactively |
| History distribution (n=100, `/api/game/history`) | instant bust 1.00×: **10%** (fair ≈3.9%, z=+3.15) · implied RTP: 1.5×→**78%**, 2×→**70%**, 3×→**63%**, 5×→**70%**, 10×→**60%** — vs Spribe's 97% · top round 33.88× |

**Verdict: gray crash clone with dialed-down RTP (~60–78%) and zero provable fairness.** The platform
decides every round server-side with no cryptographic commitment — "player manipulation" is neither
needed nor provable here; the only party who can manipulate outcomes is the platform itself.
The partner **cannot** audit disputes: with no committed seeds there is no way to verify any round,
ever. Recommended demand to the upstream: round-level seed commitment + history RTP, or drop the
provider. Statistical monitoring per f27 §3 remains the only defense.

Remaining phone test (optional): open the game's WebSocket in Reqable → Frames and check whether any
frame carries the round's crash value before the visual bust (leak check) and whether bets are plain
unauthenticated messages (bot-ability check).
