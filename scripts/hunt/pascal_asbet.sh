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

cd /tmp && zip -qr pfiles.zip pfiles 2>/dev/null
log ""
log "=== summary: $(find "$OUT" -type f | wc -l) files collected; pfiles.zip=$(stat -c%s /tmp/pfiles.zip 2>/dev/null || echo 0) bytes ==="
