# Broken / Glitched / Math-Problem Slots — "Do NOT Feature" Reference List (follow-up 23)

**Date:** 2026-09-23 · **Purpose:** list of slot titles/providers with *reported* broken RTP, glitches or
mathematical problems — players, testers, courts, news — so the website never features or advertises them.
Every external entry says what was *reported* and by whom; "reported" ≠ proven. Internal entries (our own
vendored engines) are measured facts from our own studies.

---

## Tier A — Provider-side incidents (documented)

| Provider | Game / System | Version / Date | What was reported | Source |
|---|---|---|---|---|
| **NetEnt** | Street Fighter II: The World Warrior | Released **2020-05-21**; patched re-release days later | Pulled days after launch: launch phase paid out far too often (repeated max wins across streamers at many stakes); company disabled it, fixed the problem, re-released | [1](https://www.the-players-edge.com/casino-articles/new-slot-releases-for-2020/), [4](https://casinokix.io/slots/street-fighter-ii-the-world-warrior/) |
| **Red Tiger** | Daily/Monster jackpot network (games using the jackpot pot display) | Software change **2020-09-01** | Pot IDs incorrectly mapped after animation changes — Daily Jackpot and Monster Jackpot were **swapped**; players were shown the Monster Prize when they had won the Daily Prize; operator paid out (~£1M); Red Tiger accepted the error in court documents | [4](https://www.reddit.com/r/programming/comments/1j4d4z9/online_slot_game_ui_bug_costs_betting_firm_almost/) |
| **Amatic Industries** | Book of Aztec, Lucky Joker series (via Slotegrator-fed platforms) | Server breach **2026-04-17** | Cyberattack on Amatic's server network caused wins on ~**every third spin**; players (notably RU-speaking communities) accumulated large wins — some withdrawals succeeded, others got accounts banned. **Directly relevant: this is the provider family of the site's AM pack — do not market these titles as "hot" or reprint exploit clips** | [1](https://www.newsnet5.com/news/amatic-industries-slot-game-server-breach-massive-payouts/) |
| **Aristocrat** (land-based) | Mystery Bonus award logic | Bulletin **2010**; Iowa Supreme Court ruling **2015-04** | "Rare occurrence" bonus glitch displayed $41.7M bonus on a $10k-max machine; court voided it ($1.85 real); manufacturer had privately flagged the bug in 2010. Precedent for the "malfunction voids all pays" clause — put that clause in the site T&C | [3](https://arstechnica.com/tech-policy/2015/04/sorry-grandma-that-42-million-slot-machine-jackpot-was-a-computer-glitch/) |
| **Pragmatic Play** (via Stake) | Game-round void incident | Player complaint **2023-01-11** | Provider-side "issue with game rounds": rounds voided and refunded; at least one settled bonus paid an impossible multiplier (2.4× where the game's minimum bonus is 4×). Shows Pragmatic glitches do occur and get handled by mass voids — reputational risk when marketing these titles with "guaranteed minimum bonus" claims | [1](https://www.askgamblers.com/casino-complaints/stake-casino-slot-glitch-then-scam) |

Not included (checked, no bug): Microgaming Mega Moolah record wins (€19.4M etc.) are legit jackpots, not
glitches; SOFTSWISS corporate/anti-fraud news is governance, not game math. A recurring forum claim that
"SOFTSWISS found 363 exploit rounds" could **not** be verified this session — excluded.

## Tier B — Reported RTP-version abuse (not bugs — deceptive math configs)

Independent RTP spot-checks of live casinos found per-title RTP cuts far below official values — never
copy a title's advertised RTP from another casino; the same title commonly ships in multiple RTP versions:

- **Play'n GO** titles measured down to **84–91%** at several casinos (e.g. 87% at Neon54, 84% at Axwin) — Play'n GO hides per-game RTP in the UI, only server responses reveal it [1](https://casinosincanada.com/content/checking-rtp-at-casinos-from-the-rating-bull-run-bets-lazybar-onluck-and-others/), [2](https://casinosincanada.com/content/checking-the-rtp-of-casinos-from-the-rating-betandyou-neon-54-slotozen-and-others/)
- **Red Tiger** titles at **90–93.4%** across many casinos (e.g. Athens Megaways 94.7%) [1](https://casinosincanada.com/content/checking-rtp-at-casinos-from-the-rating-bull-run-bets-lazybar-onluck-and-others/), [2](https://casinosincanada.com/content/checking-the-rtp-of-casinos-from-the-rating-betandyou-neon-54-slotozen-and-others/)
- **Hacksaw Gaming** at **88–92%**; **NetEnt Twin Spin at 91.05%** at 77Spins; **Yggdrasil 90.5%**; Push Gaming 94% in places [1](https://casinosincanada.com/content/checking-rtp-at-casinos-from-the-rating-bull-run-bets-lazybar-onluck-and-others/), [2](https://casinosincanada.com/content/checking-the-rtp-of-casinos-from-the-rating-betandyou-neon-54-slotozen-and-others/), [3](https://casinosincanada.com/content/checking-rtp-at-casinos-winnerz-zet-bet-zip-casino-and-others/)

## Tier C — Player-report clusters (reputation risk, not proven bugs)

- **Pragmatic Play** owns the largest "rigged" complaint volume (Trustpilot pages of 1★ reviews citing
  dead-spin streaks, bonus buys under cost, missing max wins) [5](https://nz.trustpilot.com/review/pragmaticplay.com?page=8), [3](https://bitcointalk.org/index.php?topic=5540053.0), [2](https://forum.askgamblers.com/topic/13749-pragmatic-play-dead-spins-insanity/) — no mathematical evidence, but avoid any marketing that quotes their max-win/minimum-bonus claims.

## Tier D — OUR OWN vendored engines (measured — do not feature / do not promote)

From `docs/bonus-promocode-math-study.md` + errata (simulator `scripts/study/bonus_sim.py`), pack version
**amatic-replit-ready v8** (zip sha256 `22136ac6…`, 116 published; gs2c engine ids 9101–9134):

| Class | Engines (exact names) | Problem | Action |
|---|---|---|---|
| **Exploit (blacklist everywhere: promos, bonus-buy pages, featured)** | **SafariKing** (any scatter pays 4× total bet, +147.4% RTP → ≈204% total), **BookofTutPM** (scatter-dense strips, +108% → ≈159% total) | Payout-orientation / strip-density bugs, measured | Hide from promocode pool; apply the Replit fix prompt before any featuring |
| **Broken math (base-game only, 33–86% RTP)** | TheDogHouse, TweetyHouse, Super7s, StrikingHot5, WildGladiators (86.4% incl. +54.5% scatter overpay), BigBassBonanza, BigBassSplash, BigBassKeepingitReel, BiggerBassBonanza, BiggerBassBlizzard, ChristmasBigBassBonanza, DayofDead, CowboysGold, WildPixies, WildBooster, VampiresvsWolves, ReturnOfTtheDead, ChilliHeat, PirateGold, PyramidKing, RiseOfSamurai3, WildWestGold, TheTigerWarrior, TalesofEgypt (≈33–35%) | Base scatter cap `$limit=1` + missing `settings_fs` → FS round unreachable → real RTP far below the official figures shown in UI | Never display official RTP numbers for these; either fix (restore FS settings + strips) or present as "for fun" versions |
| **Unverified cluster math** | GatesofOlympus, SweetBonanza, SweetBonanzaXmas, StarlightPrincess, CandyVillage, BonanzaGold, WildBeachParty, **SugarRush** | Tumble/FS math unaudited; **SugarRush deployed stat anomaly: 1.66 in / 80.5 out (≈4,800%)** | Audit before featuring; hide SugarRush until the anomaly is explained |

Standing rule already in force: known-broken engines are hidden, never shipped (v8 pipeline gate).

## Maintenance routine

1. Re-verify each external entry before publishing any "these games are buggy" claim publicly — this file
   is internal guidance only; several entries are *reports*, and repeating them as facts about live
   products carries legal risk.
2. Before featuring any title: confirm its exact version/variant (RTP versions differ per market), run the
   demo math check (our probe pattern), and check for a "pulled/fixed" history like Street Fighter II.
3. Keep the malfunction clause ("malfunction voids all pays and plays") in the site T&C — the Aristocrat
   precedent shows it is the operator's only protection when a display glitch strikes.
