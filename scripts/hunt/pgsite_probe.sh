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

cd /tmp && zip -qr pgray.zip pgray 2>/dev/null
log ""
log "=== summary: site_index=$([ -s "$OUT/ft_index.html" ] && echo yes || echo no) gray126=$(wc -l < "$OUT/gray126.txt" 2>/dev/null) ==="
