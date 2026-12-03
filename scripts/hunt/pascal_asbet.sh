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

log "=== phase 1: host probes ==="
probe "https://pg.asbet.org/"
probe "https://pg.asbet.org/robots.txt"
probe "https://pg.asbet.org/api/"
probe "https://pg.asbet.org/casino/"
probe "https://pg.asbet.org/launch?gameId=30&mode=real&partnerKey=probe&culture=en&token=token_155"
probe "https://pg.asbet.org/launcher/launch?gameId=30&mode=real&culture=en"
probe "https://pg.asbet.org/index.php"
probe "https://pg.asbet.org/games/"
probe "https://pg.asbet.org/games/GoldenTree/"
probe "https://pg.asbet.org/game/GoldenTree/server"
probe "https://pg.asbet.org/html5Game.php?gameName=GoldenTree"
probe "https://asbet.org/"
probe "https://www.asbet.org/"

log ""
log "=== phase 2: main-site bundle signature sweep ==="
HTML="$OUT/www_asbet_org.bin"
if [ -s "$HTML" ]; then
  grep -oaE '(src|href)="[^"]*\.(js|css)[^"]*"' "$HTML" | head -8 | tee -a "$LOG"
  B=$(grep -oaE '(src|href)="[^"]*/assets/[^"]*\.js[^"]*"' "$HTML" | head -1 | sed -E 's/^(src|href)="//; s/"$//')
  log "bundle ref: $B"
  if [ -n "$B" ]; then
    case "$B" in
      http*) BU="$B" ;;
      /*)    BU="https://www.asbet.org$B" ;;
      *)     BU="https://www.asbet.org/$B" ;;
    esac
    log "--- bundle: $BU"
    curl -m 25 -sS -A "$UA" -o "$OUT/bundle.js" "$BU" 2>>"$LOG" || true
    if [ -s "$OUT/bundle.js" ]; then
      log "bundle size: $(stat -c%s "$OUT/bundle.js")"
      for pat in "pascal" "Pascal" "pg\\." "pgasbet" "partnerKey" "launchToken" "gameService" \
                 "gameConfig" "html5Game" "server\\.php" "gs2c" "PragmaticLib" "GoldenTree" \
                 "mines" "Mines" "casinoAPI" "game-launch" "/launch\\?" "betconstruct" "BetConstruct"; do
        hits=$(grep -oaE ".{50}${pat}.{90}" "$OUT/bundle.js" | head -3)
        if [ -n "$hits" ]; then
          log "--- signature [$pat]:"
          echo "$hits" | tee -a "$LOG"
        fi
      done
    fi
  fi
fi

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
