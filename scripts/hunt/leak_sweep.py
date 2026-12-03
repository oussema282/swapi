#!/usr/bin/env python3
"""leak_sweep.py — CI-side per-title code search for leaked math (fresh token quota)."""
import json, os, subprocess, time, urllib.parse
titles = [l.strip() for l in open('scripts/hunt/titles2.txt', encoding='utf-8')]
log = open('/tmp/leak.log', 'w')
n = 0
for t in titles:
    if not t: continue
    q = f'"{t}" casino OR slot OR game'
    url = 'search/code?q=' + urllib.parse.quote(q) + '&per_page=5'
    r = subprocess.run(['gh', 'api', url], capture_output=True, text=True,
                       env={**os.environ, 'GH_TOKEN': os.environ.get('GITHUB_TOKEN', '')})
    n += 1
    if n % 40 == 0:
        log.write(f'# progress {n}/{len(titles)}\n'); log.flush()
    if 'rate limit' in r.stdout.lower():
        log.write(f'RATELIMIT at {t} ({n})\n'); log.flush(); time.sleep(65); continue
    try:
        items = json.loads(r.stdout).get('items', [])
    except Exception:
        continue
    keep = []
    for i in items:
        p = i['path']; rn = i['repository']['full_name']; pl = p.lower()
        if any(ext in pl for ext in ('.php', '.ts', '.js', '.py', '.sql', '.cs', '.java', '.go', '.lua')) \
           and not any(x in pl for x in ('node_modules', '.min.', 'license', 'package-lock')):
            keep.append(f'{rn}|{p}')
    if keep:
        log.write(f'HIT [{t}]\n')
        for k in keep[:3]:
            log.write(f'   {k}\n')
        log.flush()
    time.sleep(2.0)
log.write(f'# done {n} queries\n')
log.close()
