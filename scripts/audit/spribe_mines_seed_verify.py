#!/usr/bin/env python3
"""
Spribe Mines seed verifier — identifies the (serverSeed, clientSeed) -> mine-layout
derivation by testing a battery of standard provably-fair constructions.

Modes:
  identify : given seeds + mines count + revealed mine positions -> name the formula
  candidates : given seeds + mines count -> print layouts from the standard battery
  commit  : print commitment hashes (compare with the modal's pre-shown "server seed hash")

Inputs accept 1-based cell numbers (row*5+col, Spribe wire format) or row/col pairs.

Usage:
  python3 spribe_mines_seed_verify.py candidates --server HEX --client HEX --mines 3
  python3 spribe_mines_seed_verify.py identify --server HEX --client HEX --mines 3 --revealed 22,25,10
  python3 spribe_mines_seed_verify.py commit --server HEX
"""
import argparse
import hashlib
import hmac
import struct
import sys

N = 25  # Spribe Mines grid 5x5


# ---------- byte streams ----------

def stream_hmac_ctr(key, msg, n, ctr_mode="colon"):
    out = b""
    i = 0
    while len(out) < n:
        if i == 0:
            data = msg
        elif ctr_mode == "colon":
            data = msg + f":{i}".encode()
        else:
            data = msg + struct.pack(">I", i)
        out += hmac.new(key, data, hashlib.sha256).digest()
        i += 1
    return out


def stream_sha_ctr(seed, n):
    out = b""
    i = 0
    while len(out) < n:
        out += hashlib.sha256(seed + struct.pack(">I", i)).digest()
        i += 1
    return out


# ---------- draws ----------

def draw_u32_rejection(buf, idx, k):
    lim = (2**32 // k) * k
    while True:
        if idx + 4 > len(buf):
            buf = buf + buf
        v = struct.unpack(">I", buf[idx:idx + 4])[0]
        idx += 4
        if v < lim:
            return v % k, idx


def draw_u32_modulo(buf, idx, k):
    if idx + 4 > len(buf):
        buf = buf + buf
    v = struct.unpack(">I", buf[idx:idx + 4])[0]
    return v % k, idx + 4


def draw_f64(buf, idx, k):
    if idx + 8 > len(buf):
        buf = buf + buf
    v = struct.unpack(">d", buf[idx:idx + 8])[0]
    v = abs(v)
    if v >= 1.0:
        v = v - int(v)
    return int(v * k) % k, idx + 8


def draw_f32(buf, idx, k):
    if idx + 4 > len(buf):
        buf = buf + buf
    v = struct.unpack(">f", buf[idx:idx + 4])[0]
    if v < 0 or v >= 1.0:
        v = (v % 1.0) if v == v else 0.0
    return int(v * k) % k, idx + 4


DRAWS = {"u32rej": draw_u32_rejection, "u32mod": draw_u32_modulo,
         "f64": draw_f64, "f32": draw_f32}


# ---------- shuffles ----------

def fy_backward(draw, buf, n, m):
    deck = list(range(n))
    idx = 0
    for i in range(n - 1, 0, -1):
        j, idx = draw(buf, idx, i + 1)
        deck[i], deck[j] = deck[j], deck[i]
    return deck[:m]


def fy_forward(draw, buf, n, m):
    deck = list(range(n))
    idx = 0
    for i in range(n):
        j, idx = draw(buf, idx, n - i)
        deck[i], deck[i + j] = deck[i + j], deck[i]
    return deck[:m]


def selection(draw, buf, n, m):
    pool = list(range(n))
    idx = 0
    picked = []
    for _ in range(m):
        j, idx = draw(buf, idx, len(pool))
        picked.append(pool.pop(j))
    return picked


def sortkeys_u64(buf, n, m):
    keys = [struct.unpack(">Q", buf[i * 8:i * 8 + 8])[0] for i in range(n)]
    return [i for i, _ in sorted(enumerate(keys), key=lambda t: t[1])][:m]


SHUFFLES = {"fy_back": fy_backward, "fy_fwd": fy_forward,
            "select": selection, "sortkey": sortkeys_u64}


# ---------- seed encodings ----------

def encodings(server, client):
    """(key, msg) byte-encoding candidates."""
    s = server.encode()
    c = client.encode()
    out = [("ascii", s, c)]
    try:
        sb = bytes.fromhex(server)
        cb = bytes.fromhex(client)
        out.append(("bytes", sb, cb))
    except ValueError:
        pass
    return out


def messages(server_b, client_b):
    return [
        ("H(S,C)", server_b, client_b),
        ("H(C,S)", client_b, server_b),
        ("H(S,C:0:0)", server_b, client_b + b":0:0"),
        ("H(S,C:1:0)", server_b, client_b + b":1:0"),
        ("H(S,C|S)", server_b, client_b + b"|" + server_b),
    ]


def layouts(server, client, m):
    """Yield (name, mines_0b) over the standard battery."""
    seen = {}
    for ename, sb, cb in encodings(server, client):
        for mname, key, msg in messages(sb, cb):
            for mode, get in (("hmac-colon", lambda k, m_, n: stream_hmac_ctr(k, m_, n, "colon")),
                              ("hmac-be32", lambda k, m_, n: stream_hmac_ctr(k, m_, n, "be32"))):
                for dname, dfn in DRAWS.items():
                    for sname, sfn in SHUFFLES.items():
                        if sname == "sortkey" and dname not in ("u32rej",):
                            continue
                        try:
                            buf = get(key, msg, 512 if sname != "sortkey" else 200)
                            pos = sfn(dfn, buf, N, m)
                        except Exception:
                            continue
                        name = f"{mname}/{mode}/{dname}/{sname}/{ename}"
                        t = tuple(sorted(pos))
                        if t not in seen:
                            seen[t] = name
                        yield name, sorted(pos)


def cell1b(p):
    return p + 1  # row-major 0-based -> 1-based cell number


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("mode", choices=["identify", "candidates", "commit"])
    ap.add_argument("--server", required=True)
    ap.add_argument("--client")
    ap.add_argument("--mines", type=int, default=3)
    ap.add_argument("--revealed", help="1-based cells '22,25,10' or row/col 'r5c3,r4c4'")
    a = ap.parse_args()

    if a.mode == "commit":
        s = a.server
        print("server seed           :", s)
        print("sha256(ascii)         :", hashlib.sha256(s.encode()).hexdigest())
        try:
            print("sha256(bytes)         :", hashlib.sha256(bytes.fromhex(s)).hexdigest())
        except ValueError:
            pass
        return

    if not a.client:
        sys.exit("--client required")
    mines = None
    if a.mode == "identify":
        if not a.revealed:
            sys.exit("--revealed required")
        rx = a.revealed.replace(" ", "")
        if "c" in rx.lower():
            mines = set()
            for part in rx.lower().split(","):
                r, c = part.split("c")
                mines.add((int(r) - 1) * 5 + int(c) - 1)
        else:
            mines = {int(x) - 1 for x in rx.split(",")}
        if len(mines) != a.mines:
            print(f"warning: {len(mines)} positions != mines {a.mines}")

    if a.mode == "identify":
        found = []
        for name, pos in layouts(a.server, a.client, a.mines):
            if set(pos) == mines:
                found.append(name)
        if found:
            print("MATCH — derivation identified:")
            for f in found:
                print("  ", f)
        else:
            print("no match in battery — capture the modal's stated formula")
        return

    print(f"candidate layouts for mines={a.mines} (0-based idx | 1-based cell | row/col):")
    shown = set()
    n_shown = 0
    for name, pos in layouts(a.server, a.client, a.mines):
        t = tuple(pos)
        if t in shown:
            continue
        shown.add(t)
        n_shown += 1
        if n_shown > 12:
            break
        cells = [cell1b(p) for p in pos]
        rc = [(p // 5 + 1, p % 5 + 1) for p in pos]
        print(f"  {name}\n     cells {cells}  rows/cols {rc}")


if __name__ == "__main__":
    main()
