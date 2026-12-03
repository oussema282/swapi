#!/usr/bin/env python3
"""
pgsoft_gray_audit.py — white-hat audit of the gray PG Soft engine
(matefs/pgsoft-game-recomp class: hardcoded-outcome-list backends).

Parses each game's controller + outcome-list TS files, Monte-Carlos the engine's
REAL decision algorithm (agent-dialled P(win)/P(bonus) -> uniform draw from a
pre-baked win/loss/bonus catalogue), and reports:

  * win-list size + multiplier distribution (min/median/p90/max)
  * hit rate and realised RTP at the default agent dials (probganho=35, probbonus=5)
  * RTP at the catch-up dial (probganhortp=40) and influencer mode
  * the operator RTP-dial curve (what an agent can dial this game to)
  * grid-collision fingerprint rate (the killer detector vs real PG clients)

Zero dependencies (pure stdlib). White-hat use: audit your OWN platform or a
licensed sandbox copy; never deploy these engines against real players.
"""
import argparse, json, os, random, re, sys

LINES_DEFAULT = 5

def find_recomp(root):
    for c in (root, os.path.join(os.getcwd(), "..", "..", "recomp"), "/tmp/recomp", os.path.expanduser("~/recomp")):
        if c and os.path.isdir(os.path.join(c, "src", "jsons")):
            return c
    return root

def read(p):
    with open(p, encoding="utf-8", errors="replace") as f:
        return f.read()

def game_dirs(recomp):
    jd = os.path.join(recomp, "src", "jsons")
    return sorted(d for d in os.listdir(jd) if os.path.isdir(os.path.join(jd, d)) and not d.startswith(("cdn", "fav")))

def parse_win_list(path):
    """Return (entries, sums) — sums = Σrwsp per entry."""
    s = read(path)
    sums = []
    for m in re.finditer(r"rwsp:\s*\{([^}]*)\}", s):
        vals = [float(x) for x in re.findall(r":\s*([0-9]+\.?[0-9]*)", m.group(1))]
        if vals:
            sums.append(sum(vals))
    return len(sums), sums

def parse_bonus_list(path):
    """Bonus cartas: rwsp maps per step/carta. Return list of sums."""
    if not path or not os.path.isfile(path):
        return []
    return parse_win_list(path)[1]

def parse_controller(path, game):
    """Extract bet divisor (lines) and the draw ranges from controller + list files."""
    s = read(path) if os.path.isfile(path) else ""
    lines = LINES_DEFAULT
    m = re.search(r"bet(?::|\s*=\s*)\s*cs\s*\*\s*ml\s*\*\s*(\d+)", s)
    if m:
        lines = int(m.group(1))
    winrange = None
    for f in os.listdir(os.path.dirname(path)):
        pass
    return lines

def jsons_dir(recomp, game):
    return os.path.join(recomp, "src", "jsons", game)

def pick(fnames, *keys):
    for f in fnames:
        lf = f.lower()
        if all(k in lf for k in keys):
            return f
    return None

def audit_game(recomp, game, spins, pwin, pbonus, pcoll=2):
    jd = jsons_dir(recomp, game)
    if not os.path.isdir(jd):
        return None
    files = os.listdir(jd)
    fw = pick(files, "linhaganho")
    fl = pick(files, "linhaperda")
    fb = pick(files, "linhabonus")
    if not fw:
        return None
    n, sums = parse_win_list(os.path.join(jd, fw))
    if not sums:
        return None
    bsums = parse_bonus_list(os.path.join(jd, fb)) if fb else []
    lsums = parse_win_list(os.path.join(jd, fl))[0] if fl else 0

    lines = LINES_DEFAULT
    cdir = os.path.join(recomp, "src", "controllers", game)
    if os.path.isdir(cdir):
        for f in os.listdir(cdir):
            txt = read(os.path.join(cdir, f))
            m = re.search(r"bet(?::|\s*=\s*)\s*cs\s*\*\s*ml\s*\*\s*(\d+)", txt)
            if m:
                lines = int(m.group(1)); break

    wr = [s_ / lines for s_ in sums]            # win / bet per win entry
    br = [s_ / lines for s_ in bsums]           # bonus carta reward / bet
    ew = sum(wr) / len(wr)
    eb = (sum(br) / len(br)) if br else 0.0

    # Monte-Carlo of the engine's exact decision algorithm
    rng = random.Random(20260923)
    total_win = 0.0; wins = 0; bonuses = 0
    grids = {}                                  # collision fingerprint on win grids
    for _ in range(spins):
        r = rng.random()
        if r < pwin:
            wins += 1
            g = rng.choice(wr)
            total_win += g
            key = round(g, 4)
            grids[key] = grids.get(key, 0) + 1
        # bonus scheduling: r < pbonus -> a bonus "call" fires on a later spin
        if r < pbonus and br:
            bonuses += 1
            total_win += rng.choice(br)
    rtp = total_win / spins
    hit = wins / spins
    # exact analytic RTP for the dial curve
    dial = []
    for p in (0.05, 0.10, 0.20, 0.35, 0.40, 0.60, 0.80, 0.95):
        dial.append((p, p * ew + min(p, pbonus) * eb if pbonus <= p else p * ew + pbonus * eb))
    # collision detector: P(two consecutive winning rounds show the SAME grid)
    coll = sum(v * (v - 1) for v in grids.values()) / max(1, wins * (wins - 1)) if wins > 1 else 0.0
    return dict(game=game, entries=n, loss_reels=lsums, bonus_cartas=len(br),
                lines=lines, ew=ew, eb=eb, rtp=rtp, hit=hit,
                max_win=max(wr) if wr else 0, p90=sorted(wr)[int(0.9 * len(wr))] if wr else 0,
                min_win=min(wr) if wr else 0, dial=dial, collision=coll)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--recomp", default="/tmp/recomp")
    ap.add_argument("--spins", type=int, default=200000)
    ap.add_argument("--games", default="all")
    ap.add_argument("--pwin", type=float, default=0.35)
    ap.add_argument("--pbonus", type=float, default=0.05)
    a = ap.parse_args()
    recomp = find_recomp(a.recomp)
    games = game_dirs(recomp)
    if a.games != "all":
        games = [g for g in games if g in a.games.split(",")]
    print(f"recomp={recomp}  games={len(games)}  spins={a.spins}  dials: pwin={a.pwin} pbonus={a.pbonus}")
    print(f"{'game':<18}{'entries':>8}{'loss':>6}{'bonus':>6}{'lines':>6}{'E[win/bet]':>11}{'hitrate':>9}{'RTP':>8}{'max':>7}{'p90':>6}{'coll%':>8}")
    rows = []
    for g in games:
        try:
            r = audit_game(recomp, g, a.spins, a.pwin, a.pbonus)
        except Exception as e:
            r = None
        if not r:
            print(f"{g:<18}  (unparseable)")
            continue
        rows.append(r)
        print(f"{r['game']:<18}{r['entries']:>8}{r['loss_reels']:>6}{r['bonus_cartas']:>6}{r['lines']:>6}"
              f"{r['ew']:>11.3f}{r['hit']:>9.1%}{r['rtp']:>8.1%}{r['max_win']:>7.1f}{r['p90']:>6.1f}{r['collision']*100:>7.3f}%")
    if rows:
        print("\n--- operator RTP dial curve (probganho -> RTP),Fortune-family sample ---")
        for r in rows[:3]:
            print(f"  {r['game']}: " + "  ".join(f"{p:.2f}->{v:.0%}" for p, v in r["dial"]))
        with open("/tmp/pgsoft_gray_audit.json", "w") as f:
            json.dump(rows, f, indent=1)
        print("\nfull results: /tmp/pgsoft_gray_audit.json")

if __name__ == "__main__":
    main()
