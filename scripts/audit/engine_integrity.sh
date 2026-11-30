#!/usr/bin/env bash
# engine_integrity.sh — host-tampering watch for your game math files.
# The Amatic breach was a corrupted GAME SERVER: the equivalent attack on your 8.5 is someone
# editing app/Games/<Name>/** on your box. This catches it within minutes (cron every 5-15 min).
#
# First run builds the baseline manifest; later runs compare and alarm on any drift.
#   bash scripts/audit/engine_integrity.sh init     # build baseline (run ONCE after a clean deploy)
#   bash scripts/audit/engine_integrity.sh check    # cron this
set -u
ROOT="${GAME_ROOT:-/var/www/html}"          # your Laravel root (adjust)
MAN="${MANIFEST:-/var/lib/engine-integrity/manifest.sha256}"
LOG="${LOG:-/var/log/engine-integrity.log}"

TARGETS=(
  "$ROOT/app/Games/*/Server.php"
  "$ROOT/app/Games/*/init.php"
  "$ROOT/app/Games/*/PragmaticLib/*.php"
  "$ROOT/app/Games/*/SlotSettings.php"
)
mkdir -p "$(dirname "$MAN")" "$(dirname "$LOG")"

files=$(find "${TARGETS[@]}" -type f 2>/dev/null)

case "${1:-check}" in
  init)
    echo "$files" | xargs sha256sum | sort -k2 > "$MAN"
    echo "baseline written: $(wc -l < "$MAN") files -> $MAN"
    ;;
  check)
    tmp=$(mktemp)
    echo "$files" | xargs sha256sum | sort -k2 > "$tmp"
    changed=$(comm -13 "$MAN" "$tmp" | awk '{print $2}')
    missing=$(comm -23 "$MAN" "$tmp" | awk '{print $2}')
    new=$(comm -13 "$MAN" "$tmp" | awk '{print $2}')
    # changed = in both but hash differs: intersect on filename
    mod=$(join -j2 <(sort -k2 "$MAN" | awk '{print $2, $1}') <(sort -k2 "$tmp" | awk '{print $2, $1}') \
          | awk '$2 != $3 {print $1}')
    alarm=0
    while IFS= read -r f; do [ -n "$f" ] || continue
        echo "$(date -Is) MODIFIED-MATH-FILE: $f" >> "$LOG"; alarm=1
    done <<< "$mod"
    while IFS= read -r f; do [ -n "$f" ] || continue
        echo "$(date -Is) DELETED-MATH-FILE: $f" >> "$LOG"; alarm=1
    done <<< "$missing"
    while IFS= read -r f; do [ -n "$f" ] || continue
        echo "$(date -Is) NEW-MATH-FILE: $f" >> "$LOG"; alarm=1
    done <<< "$new"
    if [ "$alarm" = 1 ]; then
        echo "ENGINE INTEGRITY ALARM — see $LOG"
        # optional immediate hook: notify Telegram/email here
        exit 2
    fi
    echo "clean: $(wc -l < "$tmp") math files unchanged"
    rm -f "$tmp"
    ;;
  update)
    echo "$files" | xargs sha256sum | sort -k2 > "$MAN"
    echo "baseline refreshed (run ONLY after a verified clean deploy)"
    ;;
  *) echo "usage: $0 init|check|update"; exit 1 ;;
esac
