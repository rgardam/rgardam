"""Searches every stage: is it solvable, and does it truly need both cameras and every Chet?
Run: python3 tools/solve.py [--write]   (--write saves the solutions the in-game test plays back)"""
import json, os, sys, time
from collections import deque
from functools import lru_cache
HERE = os.path.dirname(os.path.abspath(__file__))
CELL, UNIT, HEAD, WALK, JUMP, GRAV, COYOTE = 20, 16, 19, 74/60, 156/60, 480/3600, 2     # as in stage_sim.gd

@lru_cache(None)
def air_ticks(dz):                                   # ticks from jumping until feet drop past dz; 0 = never that high
    z, v, n, best = 0., JUMP, 0, 0
    while n < 400:
        v -= GRAV; z += v; n += 1
        if z >= dz: best = n
        elif v < 0: break
    return best
def reaches(dz, gap, generous, bonus=0):
    n = air_ticks(dz)
    if not n: return False
    need, span = max(0, gap*CELL-6), n*WALK
    return need <= span+COYOTE*WALK+1+bonus if generous else need+5 <= span

class Stage:
    def __init__(s, d):
        s.d = d; m = d["map"]; s.W, s.D = len(m[0]), len(m)
        assert all(len(r) == s.W for r in m), d["name"]
        s.cells = [(x, y) for y in range(s.D) for x in range(s.W) if m[y][x] != "."]; s.ix = {c: i for i, c in enumerate(s.cells)}; s.n = len(s.cells)
        s.ch = [m[y][x] for x, y in s.cells]; s.h = [int(c) if c.isdigit() else d["pieces"][c]["h"] for c in s.ch]
        s.cols = [[i for i, c in enumerate(s.cells) if c[0] == x] for x in range(s.W)]
        s.near = [[s.ix[q] for q in ((x+1, y), (x-1, y), (x, y+1), (x, y-1)) if q in s.ix] for x, y in s.cells]
        s.marks = {k["id"]: (s.ix[tuple(k["at"])], k["need"]) for k in d["marks"]}; s.goal = {s.ix[tuple(g)] for g in d["goal"]}
    def root(s, st, i):
        while st[i] >= s.n: i = st[i]-s.n
        return st[i]
    def z(s, st, i):
        k = 0
        while st[i] >= s.n: i = st[i]-s.n; k += HEAD
        return s.h[st[i]]*UNIT+k
    def up(s, st):
        roots = [s.root(st, i) for i in range(len(st))]; on = {s.ch[r] for r in roots}
        return {p for p, v in s.d["pieces"].items() if p in on or roots.count(s.marks[v["mark"]][0]) >= s.marks[v["mark"]][1]}
    def moves(s, st, i, crane, dolly, heads, generous):
        if any(st[j] == s.n+i for j in range(len(st))): return           # someone is standing on him
        up = s.up(st); here = lambda c: s.ch[c].isdigit() or s.ch[c] in up
        r = s.root(st, i); x, y = s.cells[r]; stacked = st[i] >= s.n
        if stacked: yield "crane", r
        elif crane:
            for c in s.near[r]:
                if here(c): yield "crane", c
        if not dolly: return
        z = s.z(st, i); extra = 11 if stacked else 0
        near = {c for c in s.cols[x-1] + (s.cols[x+1] if x+1 < s.W else []) if here(c) and s.h[c] == s.h[r]} if x and not stacked else set()
        # a mark lets go the moment he leaves the ground
        roots = [s.root(st, j) for j in range(len(st)) if j != i]; on = {s.ch[q] for q in roots}
        left = {p for p, v in s.d["pieces"].items() if p in on or roots.count(s.marks[v["mark"]][0]) >= s.marks[v["mark"]][1]}
        stays = lambda c: s.ch[c].isdigit() or s.ch[c] in left or (c in near)
        for tx in range(max(0, x-6), min(s.W, x+7)):
            tops = {}
            for c in s.cols[tx]:
                if here(c) and stays(c): tops.setdefault(s.h[c], []).append(c)
            for h, cs in tops.items():
                dz = h*UNIT-z; dx = abs(tx-x)
                if dx == 0 and dz <= 0: continue
                if any(dz < q*UNIT-z <= 0 for q in tops): continue        # a higher platform catches him first
                if reaches(dz, max(0, dx-1), generous, extra): yield "dolly", min(cs, key=lambda c: (abs(s.cells[c][1]-y), -s.cells[c][1]))
        if heads:
            for j in range(len(st)):
                if j == i or st[i] == s.n+j: continue
                dz = s.z(st, j)+HEAD-z; dx = abs(s.cells[s.root(st, j)][0]-x)
                if reaches(dz, max(0, dx-1), generous, 11+extra): yield "head", s.n+j
    def solve(s, n=None, crane=True, dolly=True, heads=True, generous=False, any_goal=False, cap=1500000):
        n = n or s.d["chets"]; a = s.ix[tuple(s.d["start"])]; st = (a,)*n; back = {st: None}; q = deque([st])
        done = (lambda t: any(c in s.goal for c in t)) if any_goal else (lambda t: all(c in s.goal for c in t))
        while q:
            st = q.popleft()
            if done(st):
                path = []
                while back[st]: p, i, k = back[st]; path.append([i, k, st[i]]); st = p
                return path[::-1]
            for i in range(n):
                for k, c in s.moves(st, i, crane, dolly, heads, generous):
                    t = st[:i]+(c,)+st[i+1:]
                    if t not in back: back[t] = (st, i, k); q.append(t)
            if len(back) > cap: return "too big"
        return None

def knowledge(d):
    """For every arrangement of Chets: moves left to the goal (-1 if none) and each Chet's best next move."""
    from itertools import product
    s = Stage(d); k = d["chets"]; size = s.n+k; total = size**k
    ix = lambda st: sum(c*size**(k-1-i) for i, c in enumerate(st))
    def fine(st):
        for i in range(k):
            j, n = i, 0
            while st[j] >= s.n:
                j = st[j]-s.n; n += 1
                if j == i or n > k: return False
        return True
    back, out, left, q = [[] for _ in range(total)], {}, [-1]*total, deque()
    for st in product(range(size), repeat=k):
        if not fine(st): continue
        a = ix(st); out[a] = []
        for i in range(k):
            for kind, c in s.moves(st, i, True, True, True, False):
                b = ix(st[:i]+(c,)+st[i+1:])
                if b != a: out[a].append((i, {"crane": 0, "dolly": 1, "head": 2}[kind]*1000+c, b)); back[b].append(a)
        if all(c in s.goal for c in st): left[a] = 0; q.append(a)
    while q:
        b = q.popleft()
        for a in back[b]:
            if left[a] < 0: left[a] = left[b]+1; q.append(a)
    go = [-1]*(total*k)
    for a, ms in out.items():
        for i, code, b in ms:
            if left[a] > 0 and left[b] == left[a]-1 and go[a*k+i] < 0: go[a*k+i] = code
    return {"left": left, "go": go}

def report(d):
    s = Stage(d); t = time.time(); p = s.solve(); N = d["chets"]; g = dict(generous=True)
    say = lambda r: "impossible" if r is None else r if isinstance(r, str) else f"POSSIBLE in {len(r)}"
    out = [f"{d['name']}: {N} Chet(s), {s.n} cells: " + (f"solved in {len(p)} moves, {sum(a[0]!=b[0] for a,b in zip(p,p[1:]))} hand-overs, {sum((a[1]=='crane')!=(b[1]=='crane') for a,b in zip(p,p[1:]))} swaps" if isinstance(p, list) else say(p))]
    out.append(f"   crane only: {say(s.solve(dolly=False, **g))}; dolly only: {say(s.solve(crane=False, **g))}")
    if N > 1: out.append(f"   anyone home with {N-1}: {say(s.solve(n=N-1, any_goal=True, **g))}; no standing on heads: {say(s.solve(heads=False, **g))}")
    if isinstance(p, list): out.append("   "+" ".join(f"{i+1}{k[0]}{'^%d'%(c-s.n+1) if c>=s.n else '%d,%d'%s.cells[c]}" for i, k, c in p))
    sol = [[i, k, c-s.n if c >= s.n else list(s.cells[c])] for i, k, c in p] if isinstance(p, list) else []
    return "\n".join(out)+f"\n   {time.time()-t:.1f}s", sol
if __name__ == "__main__":
    from multiprocessing import Pool
    st = json.load(open(os.path.join(HERE, "../levels/stages.json")))
    with Pool(4) as p: r = p.map(report, st, chunksize=1)
    print("\n".join(x[0] for x in r))
    if "--write" in sys.argv:
        with Pool(4) as p: json.dump(p.map(knowledge, st, chunksize=1), open(os.path.join(HERE, "../levels/hints.json"), "w"), separators=(",", ":"))
    if "--write" in sys.argv: json.dump([x[1] for x in r], open(os.path.join(HERE, "../tests/solutions.json"), "w"))
