#!/usr/bin/env python3
"""
spin_probe.py — operator-side tamper/anomaly battery for YOUR OWN 8.5 spin endpoints.
Run against YOUR deployment with a TEST account only. See docs/amatic-breach-analysis.md §5.1.

Modes:
  gs2c   — your gs2c/PP-style engines: POST {base}/game/<Name>/server (action/c/l/index/counter/bl/pur).
  replay — engine-agnostic: capture ONE spin request in browser DevTools (Network tab -> right-click
           the spin request -> Copy as cURL), save as capture JSON, feed with --capture-file.

Capture file format (spin_capture.json):
  {"url": "https://site/game/SomeGame/server", "headers": {"Cookie": "...", "X-CSRF-TOKEN": "..."},
   "data": {"action": "spin", "c": "0.01", "l": "20", "index": "1", "counter": "1", "bl": "0", "pur": "0"}}

pip install requests
"""
import argparse, json, re, sys, time, math, copy
from concurrent.futures import ThreadPoolExecutor
try:
    import requests
except ImportError:
    sys.exit('pip install requests first')

NOMINAL_RTP = 0.96
VAR_EST = 20.0  # bet units, typical high-vol slot variance estimate

def out(msg): print(msg, flush=True)

class Session:
    def __init__(self, base, user, pw, verify=True):
        self.base = base.rstrip('/')
        self.s = requests.Session()
        self.s.verify = verify
        self.user, self.pw = user, pw
        self.headers = {}
        self.login()

    def login(self):
        r = self.s.get(f'{self.base}/login', timeout=15)
        tok = ''
        m = re.search(r'name="_token" value="([^"]+)"', r.text)
        if m: tok = m.group(1)
        r2 = self.s.post(f'{self.base}/login',
                         data={'_token': tok, 'email': self.user, 'password': self.pw},
                         timeout=15, allow_redirects=True)
        if 'logout' not in r2.text.lower():
            out(f'[!] WARN: login may have failed (status {r2.status_code}). '
                f'If your login uses different fields, adjust login() or use --mode replay with a capture.')
        self.headers = {'X-Requested-With': 'XMLHttpRequest',
                        'X-CSRF-TOKEN': self._csrf(r2.text) or tok}

    def _csrf(self, html):
        m = re.search(r'name="csrf-token" content="([^"]+)"', html)
        return m.group(1) if m else None

    def spin(self, url, data):
        r = self.s.post(url, data=data, headers=self.headers, timeout=20)
        try:
            j = r.json()
        except Exception:
            j = None
        return r.status_code, j, r.text[:500]

    def balance(self, game):
        st, j, txt = self.spin(f'{self.base}/game/{game}/server', {'action': 'RELOAD_BALANCE'})
        if isinstance(j, dict):
            for k in ('balance', 'bal', 'credit'):
                if k in j: return float(j[k])
        out(f'[!] cannot read balance ({st}): {txt[:160]}')
        return None

def win_from(j):
    if not isinstance(j, dict): return 0.0
    for k in ('tw', 'w', 'TotalWin', 'win'):
        if k in j:
            try: return float(j[k])
            except Exception: pass
    return 0.0

def alert_signature(hit, rtp, spins):
    sig = []
    if hit > 0.45: sig.append(f'hit rate {hit:.1%} > 45% (every-3rd-spin ≈ 33% is a subset)')
    three_sigma = NOMINAL_RTP + 3 * math.sqrt(VAR_EST / spins)
    if rtp > three_sigma:
        sig.append(f'realized RTP {rtp:.1%} > 3σ bound {three_sigma:.1%} over {spins} spins')
    return sig

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--base', required=True)
    ap.add_argument('--user', required=True)
    ap.add_argument('--pass', dest='pw', required=True)
    ap.add_argument('--game', default='TheDogHouse')
    ap.add_argument('--mode', choices=['gs2c', 'replay'], default='gs2c')
    ap.add_argument('--spins', type=int, default=200)
    ap.add_argument('--bet', type=float, default=0.2)
    ap.add_argument('--lines', type=int, default=20)
    ap.add_argument('--capture-file')
    ap.add_argument('--no-verify', action='store_true')
    args = ap.parse_args()

    S = Session(args.base, args.user, args.pw, verify=not args.no_verify)
    if args.mode == 'gs2c':
        url = f'{args.base}/game/{args.game}/server'
        tpl = {'action': 'spin', 'c': str(args.bet), 'l': str(args.lines),
               'index': '1', 'counter': '1', 'bl': '0', 'pur': '0'}
    else:
        cap = json.load(open(args.capture_file))
        url, tpl = cap['url'], cap['data']
        S.headers.update(cap.get('headers', {}))
        out(f'[replay] using captured endpoint {url} with fields {list(tpl.keys())}')

    fails = []

    # ---------- T0 baseline + anomaly signature ----------
    out('\n=== T0: baseline spins + Amatic-signature check ===')
    b0 = S.balance(args.game)
    wins = 0.0; hits = 0; ok_spins = 0
    for i in range(1, args.spins + 1):
        d = copy.deepcopy(tpl)
        d.update({'index': str(i % 10), 'counter': str(i)})
        st, j, txt = S.spin(url, d)
        if st == 200 and j is not None:
            ok_spins += 1
            w = win_from(j)
            wins += w
            if w > 0: hits += 1
        else:
            out(f'  spin {i}: HTTP {st} (not JSON) — first 3 failures tolerated, then bailing')
            if i > 3 and ok_spins == 0: break
        time.sleep(0.05)
    hit = hits / ok_spins if ok_spins else 0
    rtp = wins / (ok_spins * float(tpl.get('c', args.bet))) if ok_spins else 0
    out(f'  {ok_spins}/{args.spins} spins OK  hit={hit:.1%}  realized RTP={rtp:.1%}')
    sig = alert_signature(hit, rtp, max(ok_spins, 1))
    if sig:
        fails.append(('T0 ANOMALY', '; '.join(sig)))
        for s in sig: out(f'  *** {s}')
    else:
        out('  no anomaly signature')

    # ---------- T1 bet/param tamper ----------
    out('\n=== T1: bet/param tamper (server must reject or debit exactly) ===')
    tampers = [
        ('bet=0',        {'c': '0'}),
        ('bet negative', {'c': '-0.2'}),
        ('bet float',    {'c': str(args.bet / 100)}),
        ('bet 10x',      {'c': str(float(tpl.get('c', args.bet)) * 10)}),
        ('lines=0',      {'l': '0'}),
        ('lines=-1',     {'l': '-1'}),
        ('lines=500',    {'l': '500'}),
        ('no bet field', {'c': None}),
    ]
    for name, mut in tampers:
        d = copy.deepcopy(tpl); d.update(mut); d = {k: v for k, v in d.items() if v is not None}
        bA = S.balance(args.game)
        st, j, txt = S.spin(url, d)
        bB = S.balance(args.game)
        w = win_from(j)
        verdict = 'PASS(rejected)'
        if st == 200 and j is not None:
            debit = (bA - bB) if (bA is not None and bB is not None) else None
            if debit is not None:
                expected = float(d.get('c', tpl.get('c', 0))) if 'c' in d else 0.0
                if abs(debit - (expected - w)) > 0.011 and w == 0:
                    verdict = f'FAIL: accepted, debit {debit:.2f} but expected {expected:.2f} (no win)'
                    fails.append((f'T1 {name}', verdict))
                elif w > 0 and expected == 0:
                    verdict = f'CRITICAL: zero/negative bet WON {w:.2f}'
                    fails.append((f'T1 {name}', verdict))
        out(f'  {name:14s} -> HTTP {st} win={w:.2f}  {verdict}')

    # ---------- T2 replay idempotency ----------
    out('\n=== T2: identical request x3 (each must debit; never double-credit) ===')
    for i in range(3):
        bA = S.balance(args.game)
        st, j, txt = S.spin(url, copy.deepcopy(tpl))
        bB = S.balance(args.game)
        w = win_from(j)
        debit = (bA - bB) if (bA is not None and bB is not None) else None
        if w > 0 and debit is not None and debit > -0.011:  # win credited but no debit
            msg = f'CRITICAL: replay {i+1} paid {w:.2f} without debit'
            fails.append(('T2 replay', msg)); out(f'  {msg}')
        else:
            out(f'  replay {i+1}: HTTP {st} win={w:.2f} debit={debit} OK')

    # ---------- T3 state/flag tamper ----------
    out('\n=== T3: state fields (index/counter/pur) forced ===')
    for name, mut in [('index=9999', {'index': '9999'}), ('counter=9999', {'counter': '9999'}),
                      ('pur=1 (no purchase)', {'pur': '1'}), ('pur=2', {'pur': '2'})]:
        d = copy.deepcopy(tpl); d.update(mut)
        bA = S.balance(args.game)
        st, j, txt = S.spin(url, d)
        bB = S.balance(args.game)
        w = win_from(j)
        debit = (bA - bB) if (bA is not None and bB is not None) else None
        weird = w > 50 * float(tpl.get('c', args.bet)) or (w > 0 and debit is not None and debit > -0.011)
        msg = f'{"FAIL" if weird else "PASS"}: win={w:.2f} debit={debit}'
        if weird: fails.append((f'T3 {name}', msg))
        out(f'  {name:22s} -> HTTP {st} {msg}')

    # ---------- T4 parallel race ----------
    out('\n=== T4: 8 concurrent identical spins (balance delta must be exact) ===')
    bA = S.balance(args.game)
    with ThreadPoolExecutor(max_workers=8) as ex:
        results = list(ex.map(lambda _: S.spin(url, copy.deepcopy(tpl)), range(8)))
    bB = S.balance(args.game)
    total_wins = sum(win_from(j) for _, j, _ in results)
    n_ok = sum(1 for st, j, _ in results if st == 200 and j is not None)
    delta = (bA - bB) if (bA is not None and bB is not None) else None
    bet = float(tpl.get('c', args.bet))
    if delta is not None:
        expected = n_ok * bet - total_wins
        if abs(delta - expected) > 0.011:
            msg = f'FAIL: balance delta {delta:.2f} != {expected:.2f} ({n_ok} bets, {total_wins:.2f} wins) — race condition!'
            fails.append(('T4 race', msg)); out(f'  {msg}')
        else:
            out(f'  delta={delta:.2f} expected={expected:.2f} — consistent')

    # ---------- summary ----------
    out('\n================ SUMMARY ================')
    if fails:
        for t, m in fails: out(f'  [{t}] {m}')
        out(f'\nRESULT: {len(fails)} finding(s) — review before featuring/promoting these games.')
    else:
        out('  All tests PASS — no tamper susceptibility or anomaly signature detected.')

if __name__ == '__main__':
    main()
