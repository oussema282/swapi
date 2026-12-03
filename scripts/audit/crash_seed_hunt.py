#!/usr/bin/env python3
"""
crash_seed_hunt.py — test a captured hash/seed from a crash game against every REVEALED
(public) provably-fair scheme, to identify which engine family the platform uses and
whether the displayed outcome is mathematically consistent.

Revealed schemes covered (all public knowledge, verified implementations):
  * Spribe Aviator        : SHA-512(server + c1 + c2 + c3) -> floor(97*2^52/(2^52-h))/100
  * Aviator Studio clone  : SHA-512(c1 + c2 + c3 + server) -> floor(96*2^52/(2^52-h))/100
  * Stake/SoftSwiss crash : HMAC-SHA256(server, "client:nonce") -> floor((100*E-h)/(E-h))/100,
                            instant bust P=1/101 (E=2^52, h=first 52 bits)
  * Stake limbo variant   : floor(E*M/(h+1))/100 (M=1e6 max prof factor), result>=1.00
  * Bustabit chain        : game hash = sha256(prev game hash) (optionally reversed bytes)
  * Fake-commitment probe : is the shown "hash" just sha*/md5 of roundId / timestamp /
                            userId / roundId+timestamp (fairness theater)?

Subcommands:
  hash    --hash HEX [--shown X] [--clients a,b,c] [--nonce N] [--round-id R]
            [--timestamp T] [--user U] [--prev-hash HEX]   (test one round)
  chain   --hashes H1,H2,H3...                              (commitment-chain linkage)
  history --file vals.txt [thresholds]                      (distribution vs revealed curves)

Examples:
  python3 crash_seed_hunt.py hash --hash $(cat serverseed.txt) --clients c1,c2,c3 --shown 2.42
  python3 crash_seed_hunt.py hash --hash HEX --shown 2.42 --round-id 278958224 --timestamp 1796287405418
  python3 crash_seed_hunt.py chain --hashes aaa...,bbb...,ccc...
  python3 crash_seed_hunt.py history --file history.txt --min-rounds 100
"""
import argparse, hashlib, hmac, math, sys

E = 2 ** 52

def h52(digest_bytes):
    return int.from_bytes(digest_bytes[:7], "big") >> 4  # first 52 bits

def sha512_crash(payload, C):
    d = hashlib.sha512(payload.encode()).hexdigest()
    h = int(d[:13], 16)
    return max(C * E // (E - h) / 100.0, 1.0), d

def stake_crash(server, client, nonce):
    d = hmac.new(str(server).encode(), f"{client}:{nonce}".encode(), hashlib.sha256).digest()
    h = h52(d)
    return max((100 * E - h) / (E - h) / 100.0, 1.0)

def stake_limbo(server, client, nonce, M=1_000_000):
    d = hmac.new(str(server).encode(), f"{client}:{nonce}".encode(), hashlib.sha256).digest()
    h = h52(d)
    return max(math.floor((E * M) / (h + 1)) / 100.0, 1.0)

def close(a, b, tol=0.011):
    return abs(a - b) <= tol + 0.001 * b

def hash_mode(a):
    H = a.hash.strip().lower()
    shown = a.shown
    tests = []
    c1, c2, c3 = (a.clients.split(",") + ["", "", ""])[:3] if a.clients else ("", "", "")

    def rec(name, crash):
        tests.append((name, crash, (close(crash, shown) if shown is not None else None)))

    # 1. Spribe family (server seed string given directly)
    for sep, label in ((("", ""), "concat"), ((" ", " "), "space")):
        c, d = sha512_crash(H + sep[0] + c1 + sep[0] + c2 + sep[0] + c3, 97); rec(f"spribe({label})", c)
    # 2. Aviator Studio family
    c, d = sha512_crash(c1 + c2 + c3 + H, 96); rec("aviator-studio", c)
    # 3. Stake-style HMAC crash / limbo (hash acts as server seed)
    nonce_range = [a.nonce] if a.nonce is not None else range(0, 51)
    best = None
    for n in nonce_range:
        v = stake_crash(H, a.client or "", n)
        if shown is None or best is None or abs(v - shown) < abs(best - shown): best = v
        if shown is not None and close(v, shown): best = v; break
    rec("stake-crash(hmac,nonce-scan:CANDIDATE)", best)
    if a.client is not None:
        best_l = None
        for n in nonce_range:
            v = stake_limbo(H, a.client, n)
            if shown is None or best_l is None or abs(v - shown) < abs(best_l - shown): best_l = v
        rec("stake-limbo(hmac,nonce-scan:CANDIDATE)", best_l)
    # 4. Plain-hash -> crash extractors (if the "hash" itself encodes the outcome)
    try:
        hb = bytes.fromhex(H)
        for cname, C in (("stake(100)", 100), ("spribe(97)", 97), ("bustabit(101)", 101), ("studio(96)", 96)):
            h = h52(hashlib.sha256(hb).digest())
            rec(f"plain-sha256->{cname}", max((C * E - h) / (E - h) / 100.0, 1.0))
        h = int(hashlib.sha512(hb).hexdigest()[:13], 16)
        rec("plain-sha512->97", max(97 * E // (E - h) / 100.0, 1.0))
    except ValueError:
        pass
    # 5. Fake-commitment probe: hash of derivable strings
    if a.round_id or a.timestamp or a.user:
        mats = []
        for tag, val in (("round", a.round_id), ("ts", a.timestamp), ("user", a.user)):
            if val:
                mats += [(f"{tag}", str(val)), (f"{tag}+ts", str(val) + str(a.timestamp or "")),
                         (f"ts+{tag}", str(a.timestamp or "") + str(val))]
        if a.round_id and a.timestamp:
            mats.append(("round|ts", f"{a.round_id}|{a.timestamp}"))
        for tag, m in mats:
            for algo in ("md5", "sha1", "sha256", "sha512"):
                hx = hashlib.new(algo, m.encode()).hexdigest()
                if hx == H or hx[:len(H)] == H:
                    rec(f"FAKE-COMMITMENT {algo}({tag})", -1)
    # 6. Chain linkage against prev hash
    if a.prev_hash:
        pb = bytes.fromhex(a.prev_hash.strip().lower())
        for label, cand in (("sha256(prev)", hashlib.sha256(pb).hexdigest()),
                            ("sha256(rev(prev))", hashlib.sha256(pb[::-1]).hexdigest()),
                            ("sha512(prev)[:64]", hashlib.sha512(pb).hexdigest()[:64])):
            if cand == H or cand.startswith(H[:32]):
                rec(f"BUSTABIT-CHAIN {label}", -1)

    print(f"target hash : {H[:32]}{'…' if len(H) > 32 else ''}")
    print(f"shown crash : {shown}")
    print(f"{'algorithm':<34}{'computed':>12}  match")
    for name, v, m in tests:
        mm = "  —" if m is None else ("  << MATCH" if m else "")
        print(f"{name:<34}{v:>12.2f}{mm}" if v >= 0 else f"{name:<34}{'—':>12}{mm}")
    hits = [t for t in tests if t[2]]
    if shown is None:
        print("\n(no --shown given: values are recomputations, feed one round's displayed crash to test consistency)")
    if hits:
        print("\n>>> REVEALED ALGORITHM IDENTIFIED:", ", ".join(t[0] for t in hits))
        print(">>> platform outcome is reproducible from public math — verifiable (or fake-commitment if flagged)")
    elif shown is not None:
        print("\n>>> NO revealed algorithm reproduces the shown outcome with these inputs.")
        print(">>> try: real server seed + real client seeds (--clients), --prev-hash for chain check,")
        print(">>>     or --round-id/--timestamp/--user for the fake-commitment probe.")

def chain_mode(a):
    hs = [h.strip().lower() for h in a.hashes.split(",")]
    print("commitment-chain linkage (newest first as given):")
    found = 0
    for i in range(len(hs) - 1):
        newer, older = hs[i], hs[i + 1]
        ob = bytes.fromhex(older)
        for label, cand in (("sha256(older)", hashlib.sha256(ob).hexdigest()),
                            ("sha256(older-reversed)", hashlib.sha256(ob[::-1]).hexdigest()),
                            ("sha512(older)[:64]", hashlib.sha512(ob).hexdigest()[:64])):
            if cand == newer or cand.startswith(newer[:32]) or newer.startswith(cand[:32]):
                print(f"  link {i}: {label}  << MATCH"); found += 1
    if not found:
        print("  no bustabit-style linkage between consecutive hashes")
        print("  -> commitments are NOT a published pre-computed chain (independent per round,")
        print("     or generated after the fact — combine with 'hash' mode to test derivation)")
    else:
        print(">>> PUBLIC PRE-COMPUTED CHAIN DETECTED — outcomes were committed before play (white flag)")

def history_mode(a):
    vals = []
    for line in open(a.file):
        for w in line.replace(",", " ").replace('"', "").split():
            try:
                v = float(w)
                if 0 < v < 1e7: vals.append(v)
            except ValueError:
                pass
    n = len(vals)
    if n < a.min_rounds:
        print(f"need >= {a.min_rounds} rounds (got {n})"); return
    bust = sum(1 for v in vals if v <= 1.0)
    print(f"rounds: {n}   instant bust: {bust} ({bust/n:.1%})")
    print(f"{'curve':<26}{'fair bust':>10}{'z(bust)':>9}   per-target implied RTP (fair=curve RTP)")
    for label, fair_bust, rtp in (("stake-crash (1/101)", 1/101, 0.99), ("spribe (1/51ish)", 3/97*1.5/2 + 0.039 - 0.0154, 0.97), ("fair-97 crash", 0.039, 0.97)):
        z = (bust/n - fair_bust) / math.sqrt(fair_bust * (1 - fair_bust) / n)
        rtps = []
        for x in (1.5, 2, 3, 5, 10):
            cnt = sum(1 for v in vals if v >= x)
            rtps.append(f"{x}x:{cnt/n*x:.0%}")
        print(f"{label:<26}{fair_bust:>10.1%}{z:>+9.2f}   " + "  ".join(rtps))
    dialed = sum(1 for v in vals if v >= 2) / n * 2
    print(f"\nimplied RTP @2x = {dialed:.0%} — {'WHITE (>=95%)' if dialed >= 0.95 else 'DIALED DOWN — platform suppresses wins' if dialed < 0.90 else 'borderline (collect more rounds)'}")

def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    h = sub.add_parser("hash")
    h.add_argument("--hash", required=True)
    h.add_argument("--shown", type=float)
    h.add_argument("--clients"); h.add_argument("--client"); h.add_argument("--nonce", type=int)
    h.add_argument("--round-id"); h.add_argument("--timestamp"); h.add_argument("--user")
    h.add_argument("--prev-hash")
    c = sub.add_parser("chain"); c.add_argument("--hashes", required=True)
    s = sub.add_parser("history"); s.add_argument("--file", required=True); s.add_argument("--min-rounds", type=int, default=100)
    a = ap.parse_args()
    {"hash": hash_mode, "chain": chain_mode, "history": history_mode}[a.cmd](a)

if __name__ == "__main__":
    main()
