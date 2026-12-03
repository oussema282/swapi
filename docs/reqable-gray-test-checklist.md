# Reqable phone test — is my partner site's Fortune Tiger gray? (f28 companion)

## Setup (Android, no root)
1. Install Reqable (Play Store / reqable.com) → allow VPN permission.
2. HTTPS tab → enable "HTTPS decryption" → Install certificate → CA certificate (Android Settings).
3. Decrypt hosts: *.asbet.org, *pgsoft*, *game-api*, *betconstruct* (or all).
4. Use Chrome (mobile web), NOT the native app (apps ignore user CAs). iOS: VPN + CA profile, enable full trust.

## Capture
- Own test account, fixed min bet (cs 0.08 ml 1), 100 spins.
- Watch hosts: white = provider/CDN domains + signed tokens; gray = site's own domain/VPS with paths /game-api/fortune-tiger/v2/Spin, /v2/GameInfo/Get, /web-api/game-proxy/v2/*.
- Reqable → session → Export HAR → upload to Drive.

## 7 gray fingerprints in each Spin response (from audited matefs/pgsoft-game-recomp engine)
1. dt.si.hashr identical on all losses: 0:2;5;4#3;3;6#7;3;6#MV#3.0#MT#1#MG#0#
2. dt.si.sid / psid always 1758600495495052800
3. dt.si.wc only 31 (loss) or 17 (win)
4. Win amounts repeat exactly (483 distinct); max ~50x bet — 2,500x impossible
5. Hit rate pinned ~35%
6. Bonus always 7-12 spins after trigger
7. Losing orl 9-number grids repeat within ~50 spins (~110 loss grids)

## Verdict
Any of #1/#2/#3/#7 = gray engine (server-side RTP dialing, class F). Real PG Soft cannot produce them.

## Statistical fallback (no HTTPS decrypt possible)
100 spins fixed bet: wins 30-40 (gray dial 35%), duplicate exact win amounts, max win <= 50x.
