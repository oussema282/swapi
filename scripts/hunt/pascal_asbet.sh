#!/usr/bin/env bash
# pascal_asbet.sh — probe asbet.org / pg.asbet.org for Pascal Gaming game delivery:
# client bundles, launcher endpoints, and any exposed gray server-code signatures
# (gs2c / goldsvet / PragmaticLib-style trees). Output: /tmp/pascal.log + /tmp/pfiles(.zip)
set -uo pipefail
LOG=/tmp/pascal.log; : > "$LOG"
OUT=/tmp/pfiles; rm -rf "$OUT"; mkdir -p "$OUT"
log(){ echo "$@" | tee -a "$LOG"; }
UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"

probe(){
  local u="$1"
  log "=================================================================="
  log "--- GET $u"
  local code
  code=$(curl -m 20 -sS -A "$UA" -H "Accept: */*" -H "Accept-Language: en" \
      -D /tmp/hdr.bin -o /tmp/body.bin -w "%{http_code}" "$u" 2>>"$LOG" || echo "curl_err")
  log "HTTP_CODE=$code  SIZE=$(stat -c%s /tmp/body.bin 2>/dev/null || echo 0)"
  head -12 /tmp/hdr.bin 2>/dev/null | tee -a "$LOG"
  if [ -s /tmp/body.bin ]; then
    log "--- body head:"
    head -c 700 /tmp/body.bin | tr -d '\0' | tee -a "$LOG" | head -14
    # keep useful bodies
    case "$code" in
      200|301|302)
        local fn
        fn=$(echo "$u" | sed -E 's#https?://##; s#[^A-Za-z0-9._-]#_#g' | cut -c1-90)
        cp /tmp/body.bin "$OUT/$fn.bin"
        ;;
    esac
  fi
}

log "=== phase 1: live host probes (confirm CF block) ==="
probe "https://pg.asbet.org/"
probe "https://www.asbet.org/"

log ""
log "=== phase 1b: cloudscraper attempt ==="
pip install -q cloudscraper 2>/dev/null || pip install -q --break-system-packages cloudscraper 2>/dev/null
python3 - <<'PY' >> "$LOG" 2>&1
try:
    import cloudscraper
    s = cloudscraper.create_scraper(browser={'browser':'chrome','platform':'windows','desktop':True})
    for u in ("https://pg.asbet.org/", "https://pg.asbet.org/launch?gameId=30&mode=real&culture=en"):
        try:
            r = s.get(u, timeout=30)
            print(f"[cloudscraper] {u} -> {r.status_code} len={len(r.text)}")
            print(r.text[:600])
            if r.status_code == 200 and len(r.text) > 5000:
                open("/tmp/pfiles/scraper_" + u.split('/')[-1][:20].replace('?','_').replace('&','_') + ".html", "w").write(r.text)
        except Exception as e:
            print(f"[cloudscraper] {u} EXC {e}")
except ImportError:
    print("[cloudscraper] not installed")
PY

log ""
log "=== phase 2: archived main-site bundle sweep (Wayback) ==="
for pair in "2024:https://web.archive.org/web/20240717020143id_/https://www.asbet.org/assets/index-5960472b.js" \
            "2025:https://web.archive.org/web/20250823173703id_/https://www.asbet.org/assets/index-L9ORCYYt.js"; do
  tag="${pair%%:*}"; url="${pair#*:}"
  log "--- archived bundle $tag: $url"
  curl -m 60 -sSL -A "$UA" -o "$OUT/bundle_$tag.js" "$url" 2>>"$LOG" || true
  if [ -s "$OUT/bundle_$tag.js" ]; then
    log "size: $(stat -c%s "$OUT/bundle_$tag.js")"
    for pat in "pascal" "Pascal" "pgasbet" "pg\\.asbet" "partnerKey" "launchToken" "gameService" \
               "gameConfig" "html5Game" "server\\.php" "gs2c" "GoldenTree" "Mines" \
               "casinoAPI" "game-launch" "/launch\\?" "betconstruct" "BetConstruct" "casino\\." "games\\."; do
      hits=$(grep -oaE ".{60}${pat}.{100}" "$OUT/bundle_$tag.js" | head -3)
      if [ -n "$hits" ]; then
        log "--- signature [$pat]:"
        echo "$hits" | tee -a "$LOG"
      fi
    done
  else
    log "download failed/empty"
  fi
done

log ""
log "=== phase 3: pg-host collected file signatures ==="
for f in "$OUT"/*.bin; do
  [ -f "$f" ] || continue
  log "--- $(basename "$f") ($(stat -c%s "$f") bytes)"
  for pat in "gs2c" "server\\.php" "html5Game" "PragmaticLib" "gameService" "partnerKey" \
             "launchToken" "gameId" "betconstruct" "pascal" "api" "iframe" "src="; do
    hits=$(grep -oaE ".{40}${pat}.{80}" "$f" 2>/dev/null | head -2)
    [ -n "$hits" ] && { log "  [$pat]"; echo "$hits" | tee -a "$LOG"; }
  done
done


log ""
log "=== phase 4: DNS/SAN comparison (pg.asbet.org vs pg.pascalgaming.com) ==="
for h in pg.asbet.org pg.pascalgaming.com; do
  log "--- dig $h"
  dig +short "$h" A 2>&1 | head -5 | tee -a "$LOG"
  dig +short "$h" CNAME 2>&1 | head -3 | tee -a "$LOG"
  log "--- TLS SAN $h"
  timeout 15 bash -c "echo | openssl s_client -connect $h:443 -servername $h 2>/dev/null | openssl x509 -noout -ext subjectAltName 2>/dev/null" | head -6 | tee -a "$LOG"
done

log ""
log "=== phase 5: OFFICIAL Pascal launcher harvest (pg.pascalgaming.com) ==="
PK="9b0b0a92-f1a0-48e7-8fab-71b243140207"
for u in \
  "https://pg.pascalgaming.com/launch?gameId=30&mode=real&partnerKey=$PK&culture=en&token=token_155" \
  "https://pg.pascalgaming.com/launcher/launch?gameId=30&mode=real&partnerKey=$PK&culture=en&token=token_155" \
  "https://pg.pascalgaming.com/"; do
  probe "$u"
done
HTMLF=""
for f in "$OUT"/pg_pascalgaming_com*.bin; do
  [ -f "$f" ] || continue
  sz=$(stat -c%s "$f")
  [ "$sz" -gt 3000 ] || continue
  HTMLF="$f"; break
done
if [ -n "$HTMLF" ]; then
  log "--- launcher HTML found: $HTMLF ($(stat -c%s "$HTMLF") bytes)"
  grep -oaE '(src|href)="[^"]+"' "$HTMLF" | head -12 | tee -a "$LOG"
  grep -oaE ".{40}(api|server|bet|token|gameId|partnerKey|websocket|wss).{80}" "$HTMLF" | head -8 | tee -a "$LOG"
  i=0
  for j in $(grep -oaE 'src="[^"]+\.js[^"]*"' "$HTMLF" | sed -E 's/src="//; s/"$//' | head -6); do
    case "$j" in
      http*) JU="$j" ;;
      /*)    JU="https://pg.pascalgaming.com$j" ;;
      *)     JU="https://pg.pascalgaming.com/$j" ;;
    esac
    i=$((i+1)); log "--- launcher JS $i: $JU"
    curl -m 25 -sS -A "$UA" -o "$OUT/launcher_js_$i.js" "$JU" 2>>"$LOG" || true
    [ -s "$OUT/launcher_js_$i.js" ] && log "    size $(stat -c%s "$OUT/launcher_js_$i.js")"
  done
  for f in "$OUT"/launcher_js_*.js; do
    [ -f "$f" ] || continue
    log "--- sigs $(basename "$f"):"
    for pat in "api" "server" "bet" "balance" "cashout" "gameId" "partnerKey" "pascal" "wss" "launcher"; do
      hits=$(grep -oaE ".{40}${pat}.{80}" "$f" 2>/dev/null | head -2)
      [ -n "$hits" ] && { log "  [$pat]"; echo "$hits" | tee -a "$LOG"; }
    done
  done
else
  log "no launcher HTML captured"
fi


log ""
log "=== phase 6: launcher bundle + game-client chain ==="
mkdir -p "$OUT/launcher"
curl -m 25 -sS -A "$UA" -o "$OUT/launcher/index.html" \
  "https://pg.pascalgaming.com/launcher/launch?gameId=30&mode=real&partnerKey=9b0b0a92-f1a0-48e7-8fab-71b243140207&culture=en&token=token_155" 2>>"$LOG" || true
log "launcher index: $(stat -c%s "$OUT/launcher/index.html" 2>/dev/null) bytes"
cat "$OUT/launcher/index.html" | head -c 900 | tee -a "$LOG"
JS=$(grep -oaE 'src="\./[^"]+\.js"' "$OUT/launcher/index.html" | sed -E 's/src="\.\///; s/"$//' | head -1)
log "main js: $JS"
for base in "https://pg.pascalgaming.com/launcher" "https://pg.pascalgaming.com"; do
  curl -m 30 -sS -A "$UA" -o "$OUT/launcher/main.js" "$base/$JS" 2>>"$LOG" || true
  sz=$(stat -c%s "$OUT/launcher/main.js" 2>/dev/null || echo 0)
  log "  try $base/$JS -> $sz bytes"
  [ "$sz" -gt 50000 ] && break
done
if [ -s "$OUT/launcher/main.js" ]; then
  log "--- launcher API/signature sweep:"
  for pat in "api/" "Api/" "gameId" "partnerKey" "launchToken" "returnPath" "mode" "wallet" \
             "balance" "bet" "cashout" "config" "games/" "cdn" "static/js" "chunk" "wss" "launch"; do
    hits=$(grep -oaE ".{40}${pat}.{80}" "$OUT/launcher/main.js" | head -3)
    [ -n "$hits" ] && { log "  [$pat]"; echo "$hits" | tee -a "$LOG"; }
  done
  # chunk map: webpack chunk filenames
  grep -oaE '"[0-9]+":"[a-f0-9]{8}"' "$OUT/launcher/main.js" | head -10 | tee -a "$LOG"
  grep -oaE 'static/js/[a-zA-Z0-9._-]+\.js' "$OUT/launcher/main.js" | sort -u | head -12 | tee -a "$LOG"
fi
curl -m 20 -sS -A "$UA" -o "$OUT/launcher/manifest.json" "https://pg.pascalgaming.com/launcher/manifest.json" 2>>"$LOG" || true
log "manifest: $(head -c 400 "$OUT/launcher/manifest.json" 2>/dev/null | tee -a "$LOG")"


log ""
log "=== phase 7: enumerate game-client chunks + math sweep ==="
mkdir -p "$OUT/chunks"
found=0
for n in $(seq 0 150); do
  for base in "https://pg.pascalgaming.com/launcher/static/js" "https://pg.pascalgaming.com/static/js"; do
    u="$base/$n.b5a12170.chunk.js"
    code=$(curl -m 12 -sS -A "$UA" -o /tmp/chk.bin -w "%{http_code}" "$u" 2>/dev/null || echo err)
    if [ "$code" = "200" ] && [ -s /tmp/chk.bin ]; then
      sz=$(stat -c%s /tmp/chk.bin)
      cp /tmp/chk.bin "$OUT/chunk_$n.js"
      log "chunk $n: $sz bytes ($u)"
      found=$((found+1))
      break
    fi
  done
  [ $found -ge 40 ] && break
done
log "chunks found: $found"
log ""
log "--- instant-game math sweep over chunks:"
for pat in "provably" "serverSeed" "clientSeed" "nonce" "sha256" "hmac" "multiplier" "cashout" "minesCount" "minePositions" "crashPoint" "houseEdge" "game-hello" "command-play"; do
  log "  [$pat]"
  for f in "$OUT"/chunk_*.js; do
    hits=$(grep -oaE ".{40}${pat}.{80}" "$f" 2>/dev/null | head -1)
    [ -n "$hits" ] && log "    $(basename "$f"): $(echo "$hits" | cut -c1-150)"
  done
done


log ""
log "=== phase 8: chunk 404 diagnosis (referer/paths) ==="
REF="https://pg.pascalgaming.com/launcher/launch?gameId=30&mode=real&partnerKey=9b0b0a92-f1a0-48e7-8fab-71b243140207&culture=en&token=token_155"
for u in \
  "https://pg.pascalgaming.com/launcher/static/js/0.b5a12170.chunk.js" \
  "https://pg.pascalgaming.com/static/js/0.b5a12170.chunk.js" \
  "https://pg.pascalgaming.com/launcher/static/js/main.6a15aed5.js" \
  "https://pg.pascalgaming.com/launcher/static/css/main.91bec986.css"; do
  log "--- $u"
  code=$(curl -m 15 -sS -A "$UA" -H "Referer: $REF" -H "Accept: */*" -D /tmp/h2.bin -o /tmp/b2.bin -w "%{http_code}" "$u" 2>>"$LOG" || echo err)
  log "HTTP_CODE=$code SIZE=$(stat -c%s /tmp/b2.bin 2>/dev/null || echo 0)"
  grep -iE "^(HTTP|content-type|cf-cache|server|location)" /tmp/h2.bin 2>/dev/null | head -5 | tee -a "$LOG"
done
# enumerate with referer over a small range on both bases
found=0
for n in $(seq 0 60); do
  for base in "https://pg.pascalgaming.com/launcher/static/js" "https://pg.pascalgaming.com/static/js"; do
    code=$(curl -m 10 -sS -A "$UA" -H "Referer: $REF" -o /tmp/chk2.bin -w "%{http_code}" "$base/$n.b5a12170.chunk.js" 2>/dev/null || echo err)
    if [ "$code" = "200" ] && [ -s /tmp/chk2.bin ]; then
      cp /tmp/chk2.bin "$OUT/chunk_$n.js"; log "chunk $n OK: $(stat -c%s /tmp/chk2.bin) bytes"; found=$((found+1)); break
    fi
  done
  [ $found -ge 30 ] && break
done
log "chunks with referer: $found"
for pat in "provably" "serverSeed" "clientSeed" "nonce" "sha256" "multiplier" "cashout" "minesCount" "houseEdge" "game-hello" "command-play"; do
  hits=$(grep -lE "$pat" "$OUT"/chunk_*.js 2>/dev/null | tr '\n' ' ')
  log "  [$pat] -> ${hits:-none}"
done

cd /tmp && zip -qr pfiles.zip pfiles 2>/dev/null
log ""
log "=== summary: $(find "$OUT" -type f | wc -l) files collected; pfiles.zip=$(stat -c%s /tmp/pfiles.zip 2>/dev/null || echo 0) bytes ==="
