# Blackjack code-reveal sweep — BetClic24 44-title list (f34)

## Headline: leaked blackjack engine with rigged dealing is public code

`promexdotme/opensource-casino-8.5` (same 8.5/goldsvet pack as the f1 recovery — Laravel **VanguardLTE** namespace, `SlotSettings.php`, bank gate) publishes the complete blackjack server: `casino/app/Games/BlackJackAM/Server.php` (97 KB). Goldsvet census confirms `BlackJackAM` + `BlackjackSurrenderPT/PTM` shipped as engine games.

### The rigged mechanism (verbatim logic, published)

```php
$bank = $slotSettings->GetBank(...);
$smallBank = false; $acceptInsurance = true;
if ($bank < ($allbet * 2.5)) { $smallBank = true;          // bank can't cover a BJ payout
    if ($bank < ($allbet * 3)) { $acceptInsurance = false; } // insurance silently rejected
}
for ($i = 0; $i <= 2000; $i++) {          // RE-DEAL LOOP
    shuffle($cardsArr);                    // PHP shuffle (mt_rand, not CSPRNG)
    $totalWin = simulateFullHand();        // server simulates the whole hand
    ...
    if ($totalWin <= $bank) {              // accept ONLY if the player doesn't win
        if (!$smallBank) { reserve(allbet * 2.5); }
        break;                             // else RE-SHUFFLE AND RE-DEAL, up to 2000×
    }
}
// smallBank mode: player's FIRST card drawn from a Q/K/A reserve deck,
// and if insurance is rejected: reshuffle reserve until first card is NOT an ace
// (cardsReserveArr[0] != 'card_14_0..3' — rank 14 = ACE)
```

Consequences:
1. **Deal-until-losing**: the server discards any shuffle where the player would win more than the bank can pay — up to 2,000 re-deals. When the bank is healthy (bank ≫ bet×2.5) the first shuffle is accepted → game looks fair. When the bet is large relative to the bank, winning hands are literally deleted pre-deal.
2. **Insurance silently vanishes** when `bank < bet×3` (`acceptInsurance=false`) — an observable fingerprint: insurance availability flickers hand-to-hand.
3. **Player-blackjack suppression under stress**: smallBank mode feeds the first card from a Q/K/A reserve and the acceptance loop removes shuffles where the player lands blackjack (payout bet×2.5 = 3:2). Fair player-BJ rate ≈ 1-in-21 hands (4.7%).
4. Rules otherwise look normal (BJ pays 3:2 = bet×2.5 return, win = bet×2) — the rigging is bank-conditioned, the class-F dial pattern, blackjack edition.

## The 44 titles — classification

| Tier | Titles | Verdict |
|---|---|---|
| **R1 — leaked-engine candidates (generic names; goldsvet deploys under exactly such names)** | Blackjack (×2 tiles), Blackjack Classic, Blackjack Classic PP?, European/American Blackjack, Atlantic City, Vegas Strip, Double Exposure (both), Switch, Fast, Multihand (all), VIP, Royale, Deluxe, 3D, 7 Handed, Ultimate, Bombay, Diamond, Beto, Blackjack (generic lobby tiles) | **network-signature test required** (below). "Blackjack Beto" + "Bombay Blackjack" + "Diamond Blackjack" have no legit attribution anywhere → treat as suspects. GitHub: no math leaks for these names (only casino-fixture lists) |
| **R2 — licensed-studio titles (no leaked math)** | 21 Burn, Pirate 21, Pontoon 21, Super 7, Lucky Ladies, Double Exposure 3 Hand (Betsoft) · Supreme MHPP / SHPP, Multihand Pro, Multihand Pro 2 (Playtech Pro) · Blackjack touch (NetEnt Touch) · BlackJack Gold (Microgaming Gold) · Vegas Blackjack (NetEnt) | whitelisted pending tile-level check |
| **R3 — side-bet named tiles** | Blackjack Lucky Ladies, Super 7 Blackjack | game white, side bets high-edge (Lucky Ladies lucky-27 pays create ~99%→ side RTP varies 90–97%) → feature-but-warn |

## The signs — how to test if a tile runs the leaked math

**Sign 1 (network, 2 minutes, decisive):** Reqable one hand. Leaked-engine family signature: request `POST /game/<name>/server` with `slotEvent=bet`, response = Amatic-style hex card strings (`000010…1010…`, `strOut` FormatBox). Real licensed studios use their own SDK paths (Betsoft/Playtech/NetEnt URLs). If it posts to a goldsvet-style `/game/…/server` — same math as the published Server.php, confirmed.

**Sign 2 (insurance flicker, 5 minutes):** Play 20 hands alternating min bet and max bet. Insurance option appearing/disappearing between hands with no rule change = `acceptInsurance` bank gate = leaked engine behavior.

**Sign 3 (blackjack frequency, 100 hands, own account, min stake):** Count player blackjacks at min bet vs max bet. Fair ≈ 4.7%. If max-bet rate collapses (< 2%) or dealer blackjacks spike when you raise stakes → re-deal loop confirmed.

**Sign 4 (statistical, no stake needed):** dealer-stands/hits soft-17 rule vs the rules screen; the engine's deal loop also distorts dealer outcome distribution under stress — compare dealer-BJ rate at min vs max bet.

## Player advantage — what the revealed math gives

* **Against the rigged engine: no positive-EV exploit exists** — the re-deal loop is invisible and uncountable. The exploit is defensive: the dial triggers only when `bank < bet×2.5`, so **minimum bets are always dealt fair** (the acceptance loop passes on the first shuffle); **large bets activate the rig**. Rule: grind min-stake basic strategy only, never raise; if Sign 2/3 fires, leave the table entirely.
* **Against licensed-studio blackjack (R2):** public math applies — basic strategy ≈ −0.5% EV; choose 3:2 tables (6:5 costs +1.4% edge), S17 over H17, DAS, late surrender; avoid side bets (Super 7 / Lucky Ladies pay the lobby's worst RTPs); card counting only works on persistent shoes — RNG-per-hand clones void it.
* **Website filter rule (f23):** any tile failing Sign 1 (goldsvet network shape) → blacklist; Sign 2 or 3 positive → blacklist even if branded.

Repo references: promexdotme/opensource-casino-8.5 (Server.php), jordankid2/provider (BlackJackAM.ts wrapper), heidi-luong1109/game, robertsn808/UniversalPaymentProtocol (same pack mirrors).
