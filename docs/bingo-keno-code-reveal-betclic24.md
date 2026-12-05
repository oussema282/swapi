# Video-bingo / keno code-reveal sweep — BetClic24 111-title list (f35)

## Headline: the leaked pack rigs bingo and keno exactly like blackjack — and the double-up is forced to lose

`promexdotme/opensource-casino-8.5` (1,000 engine dirs) ships complete keno + video-bingo servers. Both drawn games carry the same **re-draw-until-losing loop** (class-F bank dial):

**KenoEGT/Server.php** (verbatim):
```php
$bank = $slotSettings->GetBank(...);
for ($i = 0; $i <= 2000; $i++) {
    shuffle($balls);                       // 80 balls
    $drawnNumbers = first 20;              // draw
    $totalWin = $betline * $curPays[$matches];
    if ($totalWin <= $bank) break;         // accept ONLY if payout fits the bank
}                                          // else re-draw, up to 2000×
```

**BingoAM/Server.php** (verbatim): same structure — `for ($gloop = 1; $gloop <= 2000; $gloop++) { shuffle(80); score card; if ($winall <= $bank) accept; }` (Amatic-hex wire: `103010…` + hex ball string).

**Gamble (double-up) is explicitly rigged** (KenoEGT gamble case):
```php
$isGambleWin = rand(1, GetGambleSettings());     // ~1-in-N by config
if (GetBank(...) < ($totalWin * 2)) { $isGambleWin = 0; }   // forced LOSS when bank low
```
The player-visible 50/50 red/black double-up becomes a **guaranteed loss** whenever the operator's bank is under 2× the pending win — i.e. precisely after the player's bigger wins.

**Jackpot control hook:** `$jackRandom = ($jackState['isJackPay'] ? 1 : 0)` — the jackpot payment timing is operator-flagged, not purely drawn.

## The 111 titles — classification

| Tier | Titles | Verdict |
|---|---|---|
| **R2 — licensed-studio cluster (Caleta Gaming, Brazilian video-bingo)** | Baile Funk Bingo, Bingo Pescaria, Caipirinha Keno, Samba Rio Bingo, Bingolândia/Bingolação, Bingolícia, Boto Bingo, Cataratas Bingo, Bingo Riberinhos, Bingo Trevo da Sorte, Bingo Fada da Fortuna, Bingo Gatinho, Bingo Hortinha, Bingo Iglu, Bingo Pirata, Bingo Senor Taco, Bingo Tornado, Bingo Bruxaria, Bingo Cientista Doidão, Bingo Billion Llama, Bingo Saga Loca, Señorita Calavera, Muertitos (+ Muertitos Video Bingo), El Mariachi, Dama da Fortuna, Coliseu Bingo, Super Bola | Caleta-style branded catalog (aggregated via BGaming/SoftSwiss). Whitelist pending one network spot-check. Typical video-bingo RTP 90–95%, published in rules |
| **R2 — other attributed** | iRich Bingo (JDB) · Book of Keno (Tom Horn) · FashionTV Aqua Boutique Bingo (FashionTV Gaming group) · Super Hot Bingo (retro-brand style) | whitelist pending spot-check |
| **R1 — generic-name suspects (goldsvet deploys under exactly these names; leaked engines: BingoAM, KenoEGT, KenoPop1x2, SuperBallKenoIB, LuckyKenoPP, DuckyPowerBallKenoRS, GoldenEggKenoPLP, LastBlastKenoGV, TropicalVacationKenoGV, SweetAlchemyBingoPG)** | Bingo Bingo, Bingo 3, Bingo Star, Bingo Power, Bingooo, Bingo Machine, Bonus Bingo, Elf Bingo, Fortune Bingo, Jackpot Bingo, Lucky Bingo, Magic Lamp Bingo, Pearls of Bingo, Super Bingo, Just A Bingo, Instant Bingo, Extra Bingo, 88 Bingo 88, Halloween Bingo, Amazonia Bingo, Atlantis Bingo, Candyland Bingo, Calaca Bingo, Calavera Bingo, Fruitverse Bingo, Mayan Riches Bingo, Sheng Xiao Bingo, Golden Dragon Bingo, Valhalla Bingo, Grandma Bingo, Amazon Wildlife Bingo, Piggy Show Bingo, Koi Bingo, Betina Bingo, Bingo Empire, Bingo Adventure, Bingo Carnaval, Bingo Halloween, Bingo 75, Bingo 90, Bingo Goal, Bingo Soccer, Go Go Bingo, Go Goal BIngo, Tomatina Bingo, West Hunter Bingo, Chocolate Planet, Halloween Groove Bingo, El Dorado, Egyptian Riches Gold, Underwater, Carnival, The gold of Poseidon, Catch a Fish, + all Keno tiles (Rainbow Keno, Banana Keno, Jungle Keno, Halloween Keno, Magical Keno, Keno Rush, Keno Goal, Amaterasu Keno, The Candy Keno, Zodiac Bingo) | **network fingerprint test required** — tier flips to blacklist on match |

## The signs — is a tile running the leaked math?

1. **Network fingerprint (decisive, 1 hand):** Reqable → keno family responds `{"responseEvent":"spin","responseType":"bet","serverResponse":{…,"reelsSymbols":[]}}` on a goldsvet `/game/<name>/server` route; bingo family responds Amatic-hex `103010…` + length-prefixed hex ball string. Licensed studios (Caleta/BGaming aggregation) use their own SDK hosts.
2. **Gamble collapse (5 min, min stake):** win once, then take the double-up 20–30 times, repeat after bigger wins. If win-rate dips far below ~49–50% right after larger wins → `isGambleWin = 0` bank gate = leaked engine.
3. **Big-hit suppression (own account, min vs 2× stake, ~100 rounds):** hit-rate on top paytable tier collapsing at higher stakes = the re-draw loop.
4. **Draw uniformity (free):** bingo history draws should be uniform over 1–80; persistent gaps = doctored machine (weak signal, needs volume).

## Player advantage — what the revealed math gives

* **Never take the double-up on gray tiles** — published code forces it to lose when bank < win×2. It is the single worst-EV button in the entire lobby (worse than any slot).
* **Min-stake only on suspect tiles:** the re-draw loop accepts the first draw whenever `bank ≥ win` — small bets are dealt fair by construction; large bets arm the rig. Same rule as blackjack: grind min, never scale.
* **Jackpot-linked bingo on gray tiles:** payment timing is operator-flagged (`isJackPay`) — jackpot chase value can be throttled silently. Do not promote jackpot tiles without a fairness capture.
* **On whitelisted (Caleta/attributed) video bingo:** RTP is fixed and published (90–95%); card-count/extra-card buying shifts variance, not EV. Keno: RTP identical across pick-counts; fewer picks = flatter variance for longer sessions.
* **Website filter rule (f23):** R1 tiles failing the network fingerprint → blacklist; any tile showing the gamble-collapse signature → blacklist regardless of branding; R2 cluster → feature freely, note RTP in rules.

Repo references: promexdotme/opensource-casino-8.5 (`app/Games/KenoEGT/Server.php`, `app/Games/BingoAM/Server.php`, + 8 more keno/bingo engines); engine title census ZeusbyteInc/goldsvet docs/GAMES.md.
