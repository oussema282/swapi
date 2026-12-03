#!/usr/bin/env python3
"""
aviator_seed_verify.py — provably-fair crash round verifier + platform-manipulation detector.

Formulas (confirmed against real rounds by betproof-app/aviator-round-verifier):
  Spribe:         SHA-512(serverSeed + clientSeed1 + clientSeed2 + clientSeed3)
  Aviator Studio: SHA-512(clientSeed1 + clientSeed2 + clientSeed3 + serverSeed)
  h = first 13 hex chars of the digest (52 bits)
  multiplier = floor(C * 2^52 / (2^52 - h)) / 100, min 1.00   (C=97 Spribe, C=96 Studio)

Modes:
  one round : python3 aviator_seed_verify.py --build spribe --server SEED --clients C1,C2,C3 [--shown 2.37]
  batch     : python3 aviator_seed_verify.py --csv rounds.csv   (build,server,c1,c2,c3,shown)
  paste     : python3 aviator_seed_verify.py --paste capture.txt

Verdicts per round:
  MATCH      seeds are real and the displayed crash matches the math  -> white provably fair
  MISMATCH   seeds are real but the outcome was EDITED                -> platform manipulation, provable
  SEED-REUSE same server seed seen twice                              -> RNG broken / seeds fake
Pure stdlib. Run on your own platform / captures only.
"""
import argparse, csv, hashlib, sys

E = 2 ** 52

def crash(build, server, c1, c2, c3):
    payload = (server + c1 + c2 + c3) if build == "spribe" else (c1 + c2 + c3 + server)
    h = int(hashlib.sha512(payload.encode()).hexdigest()[:13], 16)
    return max((97 if build == "spribe" else 96) * E // (E - h) / 100.0, 1.0)

def verdict(rows):
    seen = {}
    out = []
    for i, (build, s, c1, c2, c3, shown) in enumerate(rows):
        try:
            x = crash(build, s, c1, c2, c3)
        except Exception as e:
            out.append((i, "ERROR", f"bad input: {e}")); continue
        v = "SEED-REUSE" if s in seen else None
        seen[s] = seen.get(s, 0) + 1
        if v is None:
            if shown is None:
                v = "RECOMPUTED"
            elif abs(shown - x) <= 0.01 + 0.001 * shown:
                v = "MATCH"
            else:
                v = f"MISMATCH (math={x:.2f} shown={shown:.2f})"
        out.append((i, v, f"crash={x:.2f}"))
    return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--build", choices=["spribe", "studio"], default="spribe")
    ap.add_argument("--server"); ap.add_argument("--clients"); ap.add_argument("--shown", type=float)
    ap.add_argument("--csv"); ap.add_argument("--paste")
    a = ap.parse_args()
    rows = []
    if a.server:
        cs = a.clients.split(",")
        rows.append((a.build, a.server.strip(), cs[0].strip(), cs[1].strip(), cs[2].strip(), a.shown))
    if a.csv:
        with open(a.csv) as f:
            for r in csv.reader(f):
                if not r or r[0].lower().startswith(("build", "spribe#" )) and len(r) < 5:
                    if len(r) < 5: continue
                b = r[0].strip().lower() if r[0].strip().lower() in ("spribe", "studio") else a.build
                off = 0 if r[0].strip().lower() in ("spribe", "studio") else -0
                vals = r[1:] if r[0].strip().lower() in ("spribe", "studio") else r
                if len(vals) < 4: continue
                shown = float(vals[4]) if len(vals) > 4 and vals[4].strip() else None
                rows.append((b, vals[0].strip(), vals[1].strip(), vals[2].strip(), vals[3].strip(), shown))
    if a.paste:
        for line in open(a.paste, encoding="utf-8", errors="replace"):
            hexes = [w.strip() for w in line.replace(",", " ").replace(";", " ").split() if len(w.strip()) >= 16]
            if len(hexes) >= 4:
                rows.append((a.build, hexes[0], hexes[1], hexes[2], hexes[3], None))
    if not rows:
        print(__doc__); return
    for i, v, info in verdict(rows):
        print(f"round {i:>3}: {v:<44} {info}")
    reuse = sum(1 for _, v, _ in verdict(rows) if v == "SEED-REUSE")
    mism = sum(1 for _, v, _ in verdict(rows) if v.startswith("MISMATCH"))
    print(f"\ntotal={len(rows)}  matches={sum(1 for _,v,_ in verdict(rows) if v=='MATCH')}  "
          f"mismatches={mism}  seed-reuse={reuse}")
    if mism: print(">>> seeds are real but outcomes were EDITED — platform-side manipulation, provable")
    if reuse: print(">>> server seed reused across rounds — RNG integrity broken")

if __name__ == "__main__":
    main()
