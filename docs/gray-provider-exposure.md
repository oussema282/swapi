# Gray provider files — exposure matrix for the partner fairness investigation (f27)

**Date:** 2026-09-23 · **Question:** *"players may have another provider's game files and are using
them"* — which gray game copies exist right now, what can a player actually do with them, and how do we
detect exploitation on the partner site.

---

## 1. The threat model — what leaked files actually enable

Owning gray files alone never beats a **licensed server-side** game. The danger exists only when one of
these bridges forms:

| # | Attack class | Prerequisite | What the player gains |
|---|---|---|---|
| A | **Same-engine exploit** | the site itself runs leaked server engines (goldsvet/PragmaticLib family) | player with the same pack knows the exact RNG + pay logic → forced wins. *Proven on our own stack (f21): SafariKing ≈204% RTP exploit, BookofTutPM ≈159%, frozen-prefix pays, 24 capped engines 33–86% RTP.* |
| B | **Protocol bots** | site exposes the provider protocol to clients (gs2c `doInit/doSpin/doCollect`, `mgckey`) | automation, bet tampering, captcha bypass — see `634396b/stakebot` below |
| C | **Wallet-callback manipulation** | site uses a self-built "seamless wallet" connector (gray modules) | forged win callbacks, rebet-after-void, double-credit at the bridge |
| D | **Weak provably-fair seeds** | in-house crash/mines/dice with seed reuse or short server seeds | prediction; verifier tools make leaks *reproducible* as public proof |
| E | **Client decompilation** | site trusts client-reported outcomes, or client carries reel bands/weights that map to server RNG | math knowledge; PG Soft Cocos clients are demonstrably decompilable (`matefs/pgsoft-game-recomp`) |
| F | **"Controllable" gray aggregation** | the *platform* (or its upstream) bought a gray aggregator | the provider side is the manipulator — partner is the victim, not the players |

**For asbet.org specifically:** last turn proved its Pascal delivery is official SoftConstruct launcher
infra with **zero math client-side**, and its front is the BetConstruct stack. So class A does not apply
to Pascal there. If player manipulation IS happening on asbet, the realistic vectors are **B** (bots
against hosted providers' session endpoints), **C** (any self-built wallet bridge on partner
sub-platforms), **D** (any in-house instant games), or **F** (a gray aggregator somewhere in their
supply chain).

---

## 2. What is gray right now (census, checked 2026-09-23)

### 2a. The mega-packs (whole-catalog leaks)
| Source | Scale | Notes |
|---|---|---|
| `ZeusbyteInc/goldsvet` (+Telegram gate) | **1,802 titles, public tree** | Live Laravel platform incl. new 2026 migrations (daily win budgets — they are patching abuse); `docs/GAMES.md` = full census: Playtech 124, Greentube/Novomatic 159, EGT 133, Amatic 106, KA 66, Gamomat 57, Wazdan 32, Casino Tech 30, NetEnt 23, Aristocrat 22, Igrosoft 17, NetGame 25, Vela 25, PP 13, Play'n GO 8, Skywind 11, iSoftBet 11, Belatra 10, fish/arcade 30, +797 "Pragmatic-compatible local engines" |
| `777scripts/goldsvet` | 1,350+ titles (55 GB) | turnkey seller clone |
| `promexdotme/laravel-social-gaming` | 87 gs2c engines | (prior recon) |
| goldsvet v9/v10 mirrors (tamdinh, goldsvet10, codeberg.netplayer) | ~1,200 | older generation |

### 2b. Leaked server engines (goldsvet / PragmaticLib family — attack class A)
- `robertsn808/UniversalPaymentProtocol` — full `Casino/app/Games/{Piggie7,Super7s,Monkeys,GoldRush,GoldenOx,FireHot5,HotToBurn,GreatReef,...}/PragmaticLib/` with `WinPermission.php` (the bank-gated pay check).
- `hwangseungukuk/casinogma`, `adowning/phpcas`, `nuxcasino-bot/golds` — more PragmaticLib clones; **`nuxcasino-bot/golds` commits a live `.env`** (operator credential leak) and ships PTWebSocket arcade/fish servers (KA Gaming, VP engines).
- `basaihinn-prog/zserver` — AI-assisted gs2c-protocol reimplementation (`api/public/games/gs2c/openGame.do`).
- `babyline00/ahmed_bet` — goldsvet views + `public/vs20egypt/gs2c/openGame.do` static stubs.

### 2c. Player-side attack tooling (attack class B — the important one for the partner)
- **`634396b/stakebot`** — working Stake/SoftSwiss bot: `core/http/pragmatic.py` speaks raw gs2c
  (`doInit`/`doSpin`/`doCollect`, params `symbol`, `c` credit, `l` line, `mgckey`,
  `softswiss.pragmaticplay.net/gs2c/reloadBalance.do`) plus `captcha_bypass.py`, `allHouseBets.py`,
  socket layer, challenge farm. **Any casino exposing SoftSwiss-style PP sessions is automatable by this
  exact code.**
- `betproof-app/aviator-round-verifier` — recomputes Spribe Aviator rounds from seeds (SHA-512) → players can *prove* round outcomes; also a template for class-D verification abuse.
- Aviator prediction/signal bots (`anya12forger12-max/Aviator-Automated-Betika-Bot`, `NYLESmop/...`, `d3p2ursoul/Prediction2030x`) — mostly scamware, but the Betika bot is a real automation harness.

### 2d. Commercial gray integrations (attack classes C/F)
- **mintscripts.net module #65** (advertised via `lakeviceroyyank/casino-slot-api-integration-sdk`) —
  turnkey **Pragmatic Play + Hacksaw** connector, "3,000+ titles", seamless wallet callbacks, PHP 8.2/Laravel/Node — a *bought* bridge; every such bridge is a class-C attack surface.
- **`waalive12/slot-API`** — Chinese gray aggregator, explicitly "**可控的**" (controllable), PG / PP /
  JILI / TADA via "protocol-analysis compatibility adapters", contact t.me/shui8777 — platform-side RTP
  control sold as a service (class F).
- `QuantumEngine/telegram-mini-app-crypto-casino-sports-betting-engine` — Telegram casino engine (same scene as the partner's telegram_payment_agent ecosystem).
- `matefs/pgsoft-game-recomp` — decompiled **PG Soft** clients (Cocos, Fortune Tiger et al.) re-hosted with an unofficial TS backend + wallet simulator — class E proof.

### 2e. Confirmed absent from the gray scene
- **Pascal Gaming** — no pack/server files anywhere (f25/f26, exhausted).
- Hacksaw / Nolimit / Push: no public server engines found — only commercial connector modules (mintscripts) and engine *inspired* clones (`JohannesL2/react-pixi-slot-engine`).

---

## 3. Partner self-check (run on the partner's own codebase/CDN, not on asbet)

Grep your codebase + static assets for these fingerprints. **Any hit = attackable via class A/B:**

| Fingerprint | Means |
|---|---|
| `app/Games/*/PragmaticLib/` or `WinPermission.php` | leaked PP engine family is running → players with the pack know your RNG |
| route `/game/{name}/server`, `gameService`, `RELOAD_BALANCE` | gs2c-style endpoint → automatable by stakebot-class bots |
| `openGame.do`, `mgckey`, `doInit/doSpin/doCollect` in *your* code | SoftSwiss-style session exposure |
| `PTWebSocket/`, `arcade_server/`, fish/KA engines | goldsvet arcade family |
| `html5Game.php?gameName=` | goldsvet launcher |
| seamless-wallet callbacks built in-house (`/wallet/bet`, `/wallet/win` without per-round nonce+signature) | class-C bridge |

**Log signatures of ACTIVE exploitation** (what the partner's security should hunt in round logs):
1. Spin intervals < 1.5 s sustained or perfectly regular intervals (automation — stakebot pattern).
2. Same `mgckey`/session token replayed across IPs/user agents (session theft or bot farm).
3. Wins clustered at pay-cap boundaries (WinPermission `W ≤ bank − bet/2` riding — players probe the bank gate).
4. Per-player realized RTP > nominal + 3σ over 300–500 spins (same alert rule as the Amatic incident playbook, f24).
5. `c`/`l` (credit/line) parameter anomalies: values outside the game's official bet ladder.
6. Multi-account clustering on one device fingerprint hitting instant games only.
7. For in-house provably-fair games: repeated identical `clientSeed` + incrementing `nonce` with win-rate far above combinatorial expectation.

---

## 4. Immediate recommendations to the partner

1. **Fingerprint sweep first (§3)** — it takes an hour and answers "are we class A/B attackable" definitively.
2. **Export round logs** (player_id, game, bet, win, ts, ip, ua, session_id for the suspicious period) — the statistical hunt can be run offline against them (per-player RTP σ-tests, timing entropy, boundary-riding detection). This is the same kit as the Amatic audit (`scripts/audit/spin_probe.py`, `winrate_audit.sql`), pointed at players instead of engine drift.
3. **Harden instant games** (if any are in-house): commit-hash-before-round fairness, ≥32-byte server seeds, per-round nonce, signed wallet callbacks with per-round idempotency keys.
4. **Rate-limit + bot-gate the game session endpoints** (stakebot's whole workflow dies with per-session spin throttling + behavioral captcha).
5. **Supply-chain check**: if any game lobby is fed through a bought connector module (mintscripts-class) or a "controllable" aggregator, audit it — class F manipulation comes from the platform side and will look exactly like "players winning too much."

## 5. Sources

- `ZeusbyteInc/goldsvet` docs/GAMES.md (census of 1,802 leaked titles) · `777scripts/goldsvet` · `robertsn808/UniversalPaymentProtocol` · `hwangseungukuk/casinogma` · `adowning/phpcas` · `nuxcasino-bot/golds` (incl. `.env` leak) · `basaihinn-prog/zserver` · `634396b/stakebot` · `betproof-app/aviator-round-verifier` · `lakeviceroyyank/casino-slot-api-integration-sdk` (mintscripts.net module #65) · `waalive12/slot-API` (t.me/shui8777) · `matefs/pgsoft-game-recomp` · `QuantumEngine/telegram-mini-app-crypto-casino-sports-betting-engine` — all fetched 2026-09-23 via GitHub API.
- Prior session evidence: f21 exploit measurements (SafariKing 204% / BookofTutPM 159%), f24 Amatic playbook, f25/f26 Pascal absent-from-gray verdict.
