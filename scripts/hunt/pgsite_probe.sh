#!/usr/bin/env bash
# pgsite_probe.sh — compare a PG-protocol platform's hosted game clients against the
# gray recomp repo (matefs/pgsoft-game-recomp). White-hat infra fingerprinting only.
set -uo pipefail
LOG=/tmp/pgray.log; : > "$LOG"
OUT=/tmp/pgray; rm -rf "$OUT"; mkdir -p "$OUT"
UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"
log(){ echo "$@" | tee -a "$LOG"; }

log "=== phase 1: locate hosted Fortune Tiger client (gid 126) ==="
for h in m.udwz84qia.com public.udwz84qia.com api.6ecx86d1g.com m.6ecx86d1g.com public.6ecx86d1g.com; do
  for p in "/126/index.html" "/pages/126/index.html" "/game/126/index.html"; do
    u="https://$h$p"
    code=$(curl -m 15 -sS -A "$UA" -o /tmp/ft.bin -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
    sz=$(stat -c%s /tmp/ft.bin 2>/dev/null || echo 0)
    log "$u -> $code ($sz B)"
    if [ "$code" = "200" ] && [ "$sz" -gt 500 ]; then
      cp /tmp/ft.bin "$OUT/ft_index.html"; log "SAVED from $u"
      break 2
    fi
  done
done

if [ -s "$OUT/ft_index.html" ]; then
  log "--- site client index.html:"
  head -c 800 "$OUT/ft_index.html" | tr -d '\0' | tee -a "$LOG" | head -12
  grep -oaE '[A-Za-z0-9._/-]+\.(js|json|css)' "$OUT/ft_index.html" | sort -u > "$OUT/site_assets.txt"
  log "--- site asset filenames ($(wc -l < "$OUT/site_assets.txt")):"
  head -25 "$OUT/site_assets.txt" | tee -a "$LOG"
fi

log ""
log "=== phase 2: gray repo reference (dist/public/126) ==="
gh api "repos/matefs/pgsoft-game-recomp/git/trees/HEAD?recursive=1" --jq '.tree[] | select(.type=="blob") | .path' 2>/dev/null \
  | grep "^dist/public/126/" > "$OUT/gray126.txt"
log "gray repo 126 files: $(wc -l < "$OUT/gray126.txt")"
sed 's#^dist/public/126/##' "$OUT/gray126.txt" > "$OUT/gray126_names.txt"
head -25 "$OUT/gray126_names.txt" | tee -a "$LOG"

gh api "repos/matefs/pgsoft-game-recomp/contents/dist/public/126/index.html" --jq '.content' 2>/dev/null | base64 -d > "$OUT/gray_index.html" 2>/dev/null
if [ -s "$OUT/gray_index.html" ]; then
  grep -oaE '[A-Za-z0-9._/-]+\.(js|json|css)' "$OUT/gray_index.html" | sort -u > "$OUT/gray_assets.txt"
  log "--- gray repo client asset filenames:"
  head -25 "$OUT/gray_assets.txt" | tee -a "$LOG"
  log ""
  log "=== phase 3: asset-name intersection (site vs gray repo) ==="
  if [ -s "$OUT/site_assets.txt" ]; then
    sort "$OUT/site_assets.txt" > "$OUT/s.sorted"; sort "$OUT/gray_assets.txt" > "$OUT/g.sorted"
    COMM=$(comm -12 "$OUT/s.sorted" "$OUT/g.sorted")
    n=$(echo -n "$COMM" | grep -c . || true)
    log "MATCHING FILENAMES: ${n:-0}"
    [ -n "$COMM" ] && echo "$COMM" | tee -a "$LOG"
    gs=$(wc -l < "$OUT/g.sorted")
    log "overlap ratio: ${n:-0}/$gs gray assets also present on site"
  fi
fi

log ""
log "=== phase 4: API wrapper shape probe (catalog + gamename, no auth) ==="
for u in \
  "https://api.6ecx86d1g.com/web-api/game-proxy/v2/GameName/Get" \
  "https://api.6ecx86d1g.com/web-api/game-proxy/v2/BetSummary/Get"; do
  log "--- POST $u"
  code=$(curl -m 15 -sS -A "$UA" -H "Content-Type: application/json" -H "Origin: https://m.udwz84qia.com" \
    -X POST -d '{}' -o /tmp/api.bin -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  log "HTTP $code  $(head -c 400 /tmp/api.bin 2>/dev/null | tr -d '\0' | tee -a "$LOG" | head -4)"
done


log ""
log "=== phase 5: blastoff crash platform (motd3333.com) ==="
for u in \
  "https://blastoff.motd3333.com/api/game/history" \
  "https://blastoff.motd3333.com/api/game/current" \
  "https://blastoff.motd3333.com/api/game/config" \
  "https://blastoff.motd3333.com/api/config" \
  "https://blastoff.motd3333.com/api/status" \
  "https://blastoff.motd3333.com/api/user" \
  "https://blastoff.motd3333.com/api/agents" \
  "https://blastoff.motd3333.com/api-docs" \
  "https://blastoff.motd3333.com/" ; do
  code=$(curl -m 15 -sS -A "$UA" -o /tmp/bl.bin -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  log "--- GET $u -> $code"
  log "HDRS: $(curl -m 15 -sSI -A "$UA" "$u" 2>>"$LOG" | grep -iE "^(HTTP|x-powered|access-control|server|content-type)" | tr '\n' ' ' | head -c 300)"
  head -c 500 /tmp/bl.bin 2>/dev/null | tr -d '\0' | tee -a "$LOG" | head -6
done


log ""
log "=== phase 6: popok crash client (pokgaming80.com) ==="
mkdir -p "$OUT/popok"
for u in \
  "https://resm5.pokgaming80.com/crashgames/" \
  "https://resm5.pokgaming80.com/crashgames/index.html" \
  "https://resm5.pokgaming80.com/crashgames/config.json" \
  "https://resm5.pokgaming80.com/crashgames/games.json" \
  "https://resm5.pokgaming80.com/crashgames/manifest.json" \
  "https://api.pokgaming80.com/" ; do
  code=$(curl -m 15 -sS -A "$UA" -o /tmp/pok.bin -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  log "--- GET $u -> $code ($(stat -c%s /tmp/pok.bin 2>/dev/null || echo 0) B)"
  if [ "$code" = "200" ] && [ -s /tmp/pok.bin ]; then
    case "$u" in
      */crashgames/|*/index.html) cp /tmp/pok.bin "$OUT/popok/index.html" ;;
      *) head -c 400 /tmp/pok.bin | tr -d '\0' | tee -a "$LOG" | head -4 ;;
    esac
  fi
done
if [ -s "$OUT/popok/index.html" ]; then
  log "--- popok index asset refs:"
  grep -oaE '(src|href)="[^"]+\.(js|json|css)[^"]*"' "$OUT/popok/index.html" | head -14 | tee -a "$LOG"
  i=0
  for j in $(grep -oaE 'src="[^"]+\.js[^"]*"' "$OUT/popok/index.html" | sed -E 's/src="//; s/"$//' | head -5); do
    case "$j" in
      http*) JU="$j" ;;
      /*)    JU="https://resm5.pokgaming80.com$j" ;;
      *)     JU="https://resm5.pokgaming80.com/crashgames/$j" ;;
    esac
    i=$((i+1))
    code=$(curl -m 25 -sS -A "$UA" -o "$OUT/popok/chunk_$i.js" -w "%{http_code}" "$JU" 2>>"$LOG" || echo err)
    log "--- popok js $i: $JU -> $code ($(stat -c%s "$OUT/popok/chunk_$i.js" 2>/dev/null || echo 0) B)"
  done
fi
log "--- popok fairness/math sweep:"
for f in "$OUT"/popok/*.js; do
  [ -f "$f" ] || continue
  for pat in "provably" "serverSeed" "server_seed" "clientSeed" "client_seed" "combination" "sha512" "sha-512" "hmac" "4503599627370496" "getCrashGame" "gameMode" "Crash Poki" "Hezarfen" "SEVEN_FLY" "fairness" "verifyRound" "checkFair" "2\*\*52|1e52"; do
    hits=$(grep -oaE ".{50}${pat}.{90}" "$f" 2>/dev/null | head -2)
    [ -n "$hits" ] && { log "  [$(basename "$f") | $pat]"; echo "$hits" | tee -a "$LOG"; }
  done
done
log "--- game registry (numeric ids -> titles):"
grep -oaE '[0-9]{2,4}:"[^"]{3,40}"' "$OUT"/popok/*.js 2>/dev/null | head -40 | tee -a "$LOG"
grep -oaE '(title|name|gameName):"[^"]{3,40}"' "$OUT"/popok/*.js 2>/dev/null | head -40 | tee -a "$LOG"


log ""
log "=== phase 7: popok all-chunks formula hunt ==="
mkdir -p "$OUT/pokchunks"
# rebuild the chunk map from main.js (chunk_3.js) and fetch each chunk once
python3 - <<'PY' > /tmp/chunkurls.txt
import re
s = open("/tmp/pgray/popok/chunk_3.js", encoding="utf-8", errors="replace").read()
pairs = {}
for m in re.findall(r'\{[0-9]+:"[a-f0-9]{8}"(?:,[0-9]+:"[a-f0-9]{8}")+\}', s):
    pairs.update(dict(re.findall(r'(\d+):"([a-f0-9]{8})"', m)))
for cid, h in sorted(pairs.items(), key=lambda x: int(x[0])):
    print(f"https://resm5.pokgaming80.com/crashgames/static/js/{cid}.{h}.chunk.js {cid}")
PY
n=0
while read -r u cid; do
  [ -z "$u" ] && continue
  code=$(curl -m 20 -sS -A "$UA" -o "$OUT/pokchunks/c$cid.js" -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  [ "$code" != "200" ] && log "chunk $cid -> $code"
  n=$((n+1))
  [ $n -ge 90 ] && break
done < /tmp/chunkurls.txt
log "fetched: $(ls "$OUT"/pokchunks/ 2>/dev/null | wc -l) chunks"
log ""
log "--- formula sweep over all chunks:"
for f in "$OUT"/pokchunks/*.js; do
  [ -f "$f" ] || continue
  for pat in "sha-?512" "sha-?256" "hmac" "4503599627370496" "2\*\*52" "pow\(2,52\)" "provably" "serverSeed" "clientSeed" "combination" "crashPoint" "verifyRound" "checkFairness" "fairnessPopup" "roundHash" "gameHash"; do
    hits=$(grep -oaE ".{45}${pat}.{95}" "$f" 2>/dev/null | head -2)
    [ -n "$hits" ] && { log "  [$(basename "$f") | $pat]"; echo "$hits" | tee -a "$LOG"; }
  done
done
log ""
log "--- crash math candidates (floor/97/96/100 patterns):"
grep -lE "4503599627370496|2\*\*52|pow\(2,52\)" "$OUT"/pokchunks/*.js 2>/dev/null | tee -a "$LOG"
for f in $(grep -lE "4503599627370496|2\*\*52|pow\(2,52\)" "$OUT"/pokchunks/*.js 2>/dev/null); do
  log "--- $(basename "$f") math context:"
  grep -oaE ".{80}(4503599627370496|2\*\*52|pow\(2,52\)).{150}" "$f" | head -4 | tee -a "$LOG"
done


log ""
log "=== phase 8: betconstruct crash game 1633 (asbet CloudFront) ==="
mkdir -p "$OUT/bc1633"
B="https://d19dem2arvuavf.cloudfront.net/1633/1.35.0"
for u in "$B/index.html" "$B/config.json" "$B/manifest.json" "$B/game.json" "https://d19dem2arvuavf.cloudfront.net/1633/"; do
  code=$(curl -m 15 -sS -A "$UA" -o /tmp/bc.bin -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  log "--- GET $u -> $code ($(stat -c%s /tmp/bc.bin 2>/dev/null || echo 0) B)"
  case "$u" in */index.html) [ "$code" = 200 ] && cp /tmp/bc.bin "$OUT/bc1633/index.html" ;; esac
done
if [ -s "$OUT/bc1633/index.html" ]; then
  log "--- index head:"
  head -c 700 "$OUT/bc1633/index.html" | tr -d '\0' | tee -a "$LOG" | head -8
  log "--- asset refs:"
  grep -oaE '(src|href)="[^"]+"' "$OUT/bc1633/index.html" | head -16 | tee -a "$LOG"
  i=0
  for j in $(grep -oaE '(src|href)="[^"]+\.(js|json)[^"]*"' "$OUT/bc1633/index.html" | sed -E 's/(src|href)="//; s/"$//' | head -8); do
    case "$j" in
      http*) JU="$j" ;;
      /*)    JU="https://d19dem2arvuavf.cloudfront.net$j" ;;
      *)     JU="$B/$j" ;;
    esac
    i=$((i+1))
    code=$(curl -m 25 -sS -A "$UA" -o "$OUT/bc1633/asset_$i.js" -w "%{http_code}" "$JU" 2>>"$LOG" || echo err)
    log "--- asset $i: $JU -> $code ($(stat -c%s "$OUT/bc1633/asset_$i.js" 2>/dev/null || echo 0) B)"
  done
fi
log "--- vendor + fairness sweep over assets:"
for f in "$OUT"/bc1633/asset_*.js; do
  [ -f "$f" ] || continue
  log "  [$(basename "$f")] size=$(stat -c%s "$f")"
  for pat in "provably" "serverSeed" "server_seed" "clientSeed" "client_seed" "combination" "sha512" "sha256" "hmac" "4503599627370496" "betconstruct" "BetConstruct" "crash" "Crash" "gameid" "play/bet" "history" "roundId" "sessionUuid" "multiplier"; do
    hits=$(grep -oaE ".{45}${pat}.{95}" "$f" 2>/dev/null | head -2)
    [ -n "$hits" ] && { log "  [$pat]"; echo "$hits" | tee -a "$LOG"; }
  done
done
log "--- API surface (read-only, unauthenticated):"
for e in "/api/config" "/api/game/config" "/api/play/config" "/api/history" "/api/round/history" "/api/play/history" "/api/info" "/api/settings" "/api/state"; do
  code=$(curl -m 12 -sS -A "$UA" -o /tmp/bcapi.bin -w "%{http_code}" "https://d19dem2arvuavf.cloudfront.net$e" 2>>"$LOG" || echo err)
  log "GET $e -> $code : $(head -c 200 /tmp/bcapi.bin 2>/dev/null | tr -d '\0' | head -2)"
done


log ""
log "=== phase 9: luckycdn math-model fetch + rounds-statistics surface ==="
MP="math/balloonodysseycrash/json/balloonodysseycrash_math_94.json"
for b in \
  "https://kl.luckycdn.net" \
  "https://static.kl.luckycdn.net" \
  "https://static.luckycdn.net" \
  "https://cdn.luckycdn.net" \
  "https://games.luckycdn.net" \
  "https://v.promo-panel.kl.luckycdn.net"; do
  code=$(curl -m 12 -sS -A "$UA" -o /tmp/lm.bin -w "%{http_code}" "$b/$MP" 2>>"$LOG" || echo err)
  log "--- $b/$MP -> $code ($(stat -c%s /tmp/lm.bin 2>/dev/null || echo 0) B)"
  [ "$code" = "200" ] && { cp /tmp/lm.bin "$OUT/lucky_math_94.json"; log "MATH MODEL SAVED:"; head -c 900 /tmp/lm.bin | tr -d '\0' | tee -a "$LOG" | head -10; break; }
done
log ""
log "--- rounds-statistics API surface (no token / other gameCode):"
for u in \
  "https://rounds-statistics.wt2ft14w.click/topx-rounds?gameCode=balloonodyssey-crash" \
  "https://rounds-statistics.wt2ft14w.click/topx-rounds?gameCode=fortune-crash" \
  "https://rounds-statistics.wt2ft14w.click/topx-rounds?gameCode=crashinfinity-crash" \
  "https://rounds-statistics.wt2ft14w.click/topx-rounds?gameCode=avion-crash" \
  "https://rounds-statistics.wt2ft14w.click/rounds?gameCode=balloonodyssey-crash" \
  "https://rounds-statistics.wt2ft14w.click/"; do
  code=$(curl -m 12 -sS -A "$UA" -o /tmp/rs.bin -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  log "GET $u -> $code : $(head -c 260 /tmp/rs.bin 2>/dev/null | tr -d '\0' | head -3)"
done


log ""
log "=== phase 10: kalamba math JSONs (games.kl.luckycdn.net) ==="
for u in \
  "https://games.kl.luckycdn.net/games/balloonodyssey-crash/math/balloonodysseycrash/json/balloonodysseycrash_math_93.json" \
  "https://games.kl.luckycdn.net/games/balloonodyssey-crash/math/balloonodysseycrash/json/balloonodysseycrash_math_91.json" \
  "https://games.kl.luckycdn.net/balloonodyssey-crash/math/balloonodysseycrash/json/balloonodysseycrash_math_93.json" \
  "https://games.kl.luckycdn.net/games/balloonodyssey-crash/index.html" \
  "https://games.kl.luckycdn.net/games/balloonodyssey-crash/" \
  "https://v.wrapper.kl.luckycdn.net/games/balloonodyssey-crash/math/balloonodysseycrash/json/balloonodysseycrash_math_93.json" \
  "https://games.kl.luckycdn.net/games/metadata/games.json" ; do
  code=$(curl -m 15 -sS -A "$UA" -o /tmp/km.bin -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  log "--- GET $u -> $code ($(stat -c%s /tmp/km.bin 2>/dev/null || echo 0) B)"
  case "$u" in
    *math*91.json) [ "$code" = 200 ] && cp /tmp/km.bin "$OUT/kalamba_math_91.json" ;;
    *math*93.json) [ "$code" = 200 ] && { cp /tmp/km.bin "$OUT/kalamba_math_93.json"; log "MATH-93 SAVED:"; head -c 700 /tmp/km.bin | tr -d '\0' | tee -a "$LOG" | head -8; } ;;
    *games.json)   [ "$code" = 200 ] && cp /tmp/km.bin "$OUT/kalamba_games.json" ;;
  esac
done
if [ -s "$OUT/kalamba_math_93.json" ]; then
  log "--- math_93 structure scan:"
  python3 - <<'PY' >> "$LOG" 2>&1
import json
d = json.load(open("/tmp/pgray/kalamba_math_93.json"))
def walk(o, p="", depth=0):
    if depth > 3: return
    if isinstance(o, dict):
        for k, v in list(o.items())[:20]:
            if isinstance(v, (dict, list)): walk(v, f"{p}.{k}", depth+1)
            elif k.lower().find("rtp") >= 0 or k.lower().find("crash") >= 0 or k.lower().find("multiplier") >= 0 or k.lower().find("prob") >= 0:
                print(f"  {p}.{k} = {str(v)[:80]}")
    elif isinstance(o, list) and o:
        walk(o[0], f"{p}[0]", depth+1)
        print(f"  {p}: list[{len(o)}]")
print("top keys:", list(d.keys())[:15])
walk(d)
PY
fi


log ""
log "=== phase 10b: kalamba CDN redirect chain (follow + reveal target) ==="
for u in \
  "https://games.kl.luckycdn.net/games/balloonodyssey-crash/math/balloonodysseycrash/json/balloonodysseycrash_math_93.json" \
  "https://games.kl.luckycdn.net/games/metadata/games.json" ; do
  log "--- $u"
  log "Location: $(curl -m 15 -sSI -A "$UA" "$u" 2>>"$LOG" | grep -i "^location" | head -1)"
  code=$(curl -m 25 -sSL -A "$UA" -H "Referer: https://v.wrapper.kl.luckycdn.net/" -o /tmp/kf.bin -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  log "followed -> $code ($(stat -c%s /tmp/kf.bin 2>/dev/null || echo 0) B)"
  case "$u" in
    *math_93.json) [ "$code" = 200 ] && { cp /tmp/kf.bin "$OUT/kalamba_math_93.json"; head -c 600 /tmp/kf.bin | tr -d '\0' | tee -a "$LOG" | head -6; } ;;
    *games.json)   [ "$code" = 200 ] && { cp /tmp/kf.bin "$OUT/kalamba_games.json"; log "catalog bytes: $(stat -c%s "$OUT/kalamba_games.json")"; } ;;
  esac
done
[ -s "$OUT/kalamba_math_93.json" ] && { log "--- math_93 keys:"; head -c 2000 "$OUT/kalamba_math_93.json" | tr -d '\0' | tee -a "$LOG" | head -20; }
[ -s "$OUT/kalamba_games.json" ] && { log "--- catalog RTP census:"; grep -o '"rtpValue":"[0-9]*"' "$OUT/kalamba_games.json" | sort | uniq -c | sort -rn | tee -a "$LOG"; }


log ""
log "=== phase 11: xtreme.bet X-fighter platform ==="
mkdir -p "$OUT/xtreme"
B="https://x-fighter-game.xtreme.bet"
for u in "$B/" "$B/index.html" "$B/config.json" "$B/games.json" "$B/manifest.json" "$B/assets/config.json"; do
  code=$(curl -m 15 -sS -A "$UA" -o /tmp/xt.bin -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  log "--- GET $u -> $code ($(stat -c%s /tmp/xt.bin 2>/dev/null || echo 0) B)"
  case "$u" in "$B/"|"$B/index.html") [ "$code" = 200 ] && [ -s /tmp/xt.bin ] && cp /tmp/xt.bin "$OUT/xtreme/index.html" ;; esac
done
if [ -s "$OUT/xtreme/index.html" ]; then
  log "--- index head:"
  head -c 600 "$OUT/xtreme/index.html" | tr -d '\0' | tee -a "$LOG" | head -6
  log "--- asset refs:"
  grep -oaE '(src|href)="[^"]+"' "$OUT/xtreme/index.html" | head -14 | tee -a "$LOG"
  i=0
  for j in $(grep -oaE '(src|href)="[^"]+\.(js|json)[^"]*"' "$OUT/xtreme/index.html" | sed -E 's/(src|href)="//; s/"$//' | head -6); do
    case "$j" in http*) JU="$j" ;; /*) JU="https://x-fighter-game.xtreme.bet$j" ;; *) JU="$B/$j" ;; esac
    i=$((i+1))
    code=$(curl -m 25 -sS -A "$UA" -o "$OUT/xtreme/asset_$i.js" -w "%{http_code}" "$JU" 2>>"$LOG" || echo err)
    log "--- asset $i: $JU -> $code ($(stat -c%s "$OUT/xtreme/asset_$i.js" 2>/dev/null || echo 0) B)"
  done
fi
log "--- vendor/fairness sweep:"
for f in "$OUT"/xtreme/asset_*.js; do
  [ -f "$f" ] || continue
  log "  [$(basename "$f")] $(stat -c%s "$f") B"
  for pat in "smartsoft" "SmartSoft" "turbo" "Turbo" "galaxsys" "Galaxsys" "spribe" "provider" "rtp" "RTP" "serverSeed" "clientSeed" "combination" "hmac" "sha512" "provably" "crashPoint" "coefficient" "history" "bet" "websocket" "wss"; do
    hits=$(grep -oaE ".{45}${pat}.{95}" "$f" 2>/dev/null | head -2)
    [ -n "$hits" ] && { log "  [$pat]"; echo "$hits" | tee -a "$LOG"; }
  done
done


log ""
log "=== phase 12: spribe single-connector operator config (public) ==="
for op in betconstruct asbet forzza forzza1 udwz84qia 6ecx86d1g motd3333 blastoff xtreme; do
  code=$(curl -m 12 -sS -A "$UA" -o /tmp/sc.bin -w "%{http_code}" "https://app-config.spribegaming.com/single-connector/$op" 2>>"$LOG" || echo err)
  log "--- operator $op -> $code : $(head -c 200 /tmp/sc.bin 2>/dev/null | tr -d '\0' | head -2)"
done
log ""
log "--- aviator-next client shell (public static):"
code=$(curl -m 15 -sS -A "$UA" -o /tmp/an.bin -w "%{http_code}" "https://aviator-next.spribegaming.com/" 2>>"$LOG" || echo err)
log "GET aviator-next/ -> $code ($(stat -c%s /tmp/an.bin 2>/dev/null || echo 0) B)"
head -c 300 /tmp/an.bin 2>/dev/null | tr -d '\0' | tee -a "$LOG" | head -3
log ""
log "=== phase 13: aviator-next bundle -> operator plumbing ==="
mkdir -p /tmp/anb && cp /tmp/an.bin /tmp/anb/index.html 2>/dev/null
grep -oaE '(src|href)="[^"]+\.(js|css)"' /tmp/anb/index.html 2>/dev/null | sed 's/.*="//;s/"$//' | sort -u > /tmp/anb/assets.txt
log "--- assets: $(paste -sd, /tmp/anb/assets.txt 2>/dev/null)"
i=0
while read -r p; do
  case "$p" in /*) u="https://aviator-next.spribegaming.com$p";; *) u="https://aviator-next.spribegaming.com/$p";; esac
  i=$((i+1)); [ $i -gt 8 ] && break
  code=$(curl -m 25 -sS -A "$UA" -o "/tmp/anb/b$i.js" -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  log "--- bundle $i: $u -> $code ($(stat -c%s "/tmp/anb/b$i.js" 2>/dev/null || echo 0) B)"
done < /tmp/anb/assets.txt
for f in /tmp/anb/b*.js; do
  [ -f "$f" ] || continue
  log "  [$(basename "$f")] $(stat -c%s "$f") B"
  for pat in "single-connector" "app-config" "operator" "Operator" "OPERATOR" "spribegaming.com" "gameId" "game_id" "aviator-next" "launchURL" "baseUrl" "BASE_URL" "getGameLink" "gameLink" "token" "token_payload" "history" "roundNumber" "fairness"; do
    hits=$(grep -oaE ".{40}${pat}.{80}" "$f" 2>/dev/null | head -2)
    [ -n "$hits" ] && { log "  [$pat]"; echo "$hits" | tee -a "$LOG"; }
  done
done
log ""
log "--- single-connector endpoint variants:"
for v in "" "aviator" "test" "demo"; do
  code=$(curl -m 12 -sS -A "$UA" -o /tmp/sc2.bin -w "%{http_code}" "https://app-config.spribegaming.com/single-connector/$v" 2>>"$LOG" || echo err)
  log "--- '/single-connector/$v' -> $code : $(head -c 150 /tmp/sc2.bin 2>/dev/null | tr -d '\0')"
done

log ""
log "=== phase 14: gx-games turbo mines client sweep (user Reqable capture 2026-12-04) ==="
mkdir -p "$OUT/gx"
GXB="https://gx-games-54rg78cw-tralt75.click"
CDB="https://cdn.gx-games-54rg78cw-tralt75.click/fg-client/prd/fg-turbomines-v1-client/v2"
for u in \
  "$GXB/gx-launcher-v1-client/remoteEntry.js" \
  "$GXB/gx-engine-v1-client/remoteEntry.js" \
  "$CDB/209.js" "$CDB/137.js" "$CDB/879.js" "$CDB/961.js" "$CDB/965.js" "$CDB/540.js" \
  "$CDB/index.html" "$GXB/" ; do
  f="$OUT/gx/$(echo "$u" | md5sum | cut -c1-8).bin"
  code=$(curl -m 20 -sS -A "$UA" -o "$f" -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  log "--- $u -> $code ($(stat -c%s "$f" 2>/dev/null || echo 0) B)"
done
for f in "$OUT"/gx/*.bin; do
  [ -f "$f" ] || continue
  log "  [$(basename "$f")] $(stat -c%s "$f") B"
  for pat in "serverSeed" "server_seed" "clientSeed" "client_seed" "provably" "fairness" "Fairness" "nonce" "hmac" "sha256" "sha512" "rtp" "RTP" "houseEdge" "house_edge" "turbogames" "turbogames.com" "websocket" "wss:" "minesAmount" "minePositions" "multiplier" "config" "gx-games" "tralt75" "launchdigi" "betclic" "hoco2v" "spribegaming"; do
    hits=$(grep -oaE ".{40}${pat}.{80}" "$f" 2>/dev/null | head -2)
    [ -n "$hits" ] && { log "  [$pat]"; echo "$hits" | tee -a "$LOG"; }
  done
done

log ""
log "=== phase 15: starspinzone evoplay penalty wrapper (user capture 2026-12-05) ==="
SSB="https://run.starspinzone.games"
API="https://api-kube.starspinzone.games"
mkdir -p "$OUT/ss"
for slug in penalty-shoot-out-street penalty-shootout-street penalty-shoot-out penalty; do
  f="$OUT/ss/shell_$slug.html"
  code=$(curl -m 20 -sS -A "$UA" -o "$f" -w "%{http_code}" "$SSB/instant/evoplay/$slug/" 2>>"$LOG" || echo err)
  log "--- /instant/evoplay/$slug/ -> $code ($(stat -c%s "$f" 2>/dev/null || echo 0) B)"
  [ -s "$f" ] && grep -oaE '(src|href)="[^"]+\.(js|json)[^"]*"' "$f" | sed 's/.*="//;s/"$//' | sort -u | head -12 >> "$LOG" && grep -oaE '(src|href)="[^"]+\.(js|json)[^"]*"' "$f" | sed 's/.*="//;s/"$//' | sort -u | head -12 | while read -r p; do log "    asset: $p"; done
done
for v in "v5/penalty-shoot-out-street" "v7/penalty-shoot-out-street" "v5/penalty" "v7/penalty"; do
  f="$OUT/ss/api_$(echo $v | tr '/' '_').bin"
  code=$(curl -m 15 -sS -A "$UA" -o "$f" -w "%{http_code}" "$API/tournament-service/game-client/$v" 2>>"$LOG" || echo err)
  log "--- api/tournament-service/game-client/$v -> $code ($(stat -c%s "$f" 2>/dev/null || echo 0) B) $(head -c 120 "$f" 2>/dev/null | tr -d '\0')"
done
code=$(curl -m 15 -sS -A "$UA" -o "$OUT/ss/api_root.bin" -w "%{http_code}" "$API/tournament-service/" 2>>"$LOG" || echo err)
log "--- api/tournament-service/ -> $code ($(stat -c%s "$OUT/ss/api_root.bin" 2>/dev/null || echo 0) B) $(head -c 120 "$OUT/ss/api_root.bin" 2>/dev/null | tr -d '\0')"
code=$(curl -m 15 -sS -A "$UA" -o "$OUT/ss/run_root.html" -w "%{http_code}" "$SSB/" 2>>"$LOG" || echo err)
log "--- run./ -> $code ($(stat -c%s "$OUT/ss/run_root.html" 2>/dev/null || echo 0) B)"
for f in "$OUT"/ss/*.bin "$OUT"/ss/*.html; do
  [ -f "$f" ] || continue
  for pat in "evoplay" "evoapi" "game-client" "tournament-service" "serverSeed" "clientSeed" "fairness" "provably" "rtp" "odds" "keeper" "direction" "settle" "balance" "signature" "hmac" "sessionKey" "gameHash" "demo" "minBet" "maxBet"; do
    hits=$(grep -oaE ".{40}${pat}.{70}" "$f" 2>/dev/null | head -2)
    [ -n "$hits" ] && { log "  [$(basename "$f"):$pat]"; echo "$hits" | tee -a "$LOG"; }
  done
done

cd /tmp && zip -qr pgray.zip pgray 2>/dev/null
log ""
log "=== summary: site_index=$([ -s "$OUT/ft_index.html" ] && echo yes || echo no) gray126=$(wc -l < "$OUT/gray126.txt" 2>/dev/null) ==="
