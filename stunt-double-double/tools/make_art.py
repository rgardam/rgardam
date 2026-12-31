"""Draws every sprite in the game. Run: python3 tools/make_art.py"""
import os, random
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")
os.makedirs(OUT, exist_ok=True)
def rgb(h, a=255): h = h.lstrip("#"); return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (a,)
INK, ASPH, ASPH2 = rgb("1d1433"), rgb("40355c"), rgb("3a3054")
PAVE, PAVE2, CURB = rgb("7a6796"), rgb("6f5d8b"), rgb("9d89b5")
LANE, SAND, SAND2 = rgb("f2b880"), rgb("e0a07c"), rgb("d29070")
SEA, SEA2, FOAM = rgb("1f5a80"), rgb("2a7298"), rgb("8fd8d8")
PINK, TEAL, ORANGE, YEL, CREAM = rgb("ff4f8b"), rgb("2de2d0"), rgb("ff9a3c"), rgb("ffd75e"), rgb("ffeed6")
def new(w, h): return Image.new("RGBA", (w, h), (0, 0, 0, 0))
def shade(c, f): return tuple(max(0, min(255, int(v * f))) for v in c[:3]) + (255,)
def save(im, n): im.save(os.path.join(OUT, n + ".png"))

# ---------------------------------------------------------------- font 5x5
G = {
"A":".###./#...#/#####/#...#/#...#","B":"####./#...#/####./#...#/####.","C":".####/#..../#..../#..../.####",
"D":"####./#...#/#...#/#...#/####.","E":"#####/#..../####./#..../#####","F":"#####/#..../####./#..../#....",
"G":".####/#..../#..##/#...#/.####","H":"#...#/#...#/#####/#...#/#...#","I":"#####/..#../..#../..#../#####",
"J":"..###/...#./...#./#..#./.##..","K":"#..#./#.#../##.../#.#../#..#.","L":"#..../#..../#..../#..../#####",
"M":"#...#/##.##/#.#.#/#...#/#...#","N":"#...#/##..#/#.#.#/#..##/#...#","O":".###./#...#/#...#/#...#/.###.",
"P":"####./#...#/####./#..../#....","Q":".###./#...#/#...#/#..##/.####","R":"####./#...#/####./#..#./#...#",
"S":".####/#..../.###./....#/####.","T":"#####/..#../..#../..#../..#..","U":"#...#/#...#/#...#/#...#/.###.",
"V":"#...#/#...#/#...#/.#.#./..#..","W":"#...#/#...#/#.#.#/##.##/#...#","X":"#...#/.#.#./..#../.#.#./#...#",
"Y":"#...#/.#.#./..#../..#../..#..","Z":"#####/...#./..#../.#.../#####",
"0":".###./#..##/#.#.#/##..#/.###.","1":"..#../.##../..#../..#../.###.","2":"####./....#/.###./#..../#####",
"3":"####./....#/.###./....#/####.","4":"#..#./#..#./#####/...#./...#.","5":"#####/#..../####./....#/####.",
"6":".###./#..../####./#...#/.###.","7":"#####/....#/...#./..#../..#..","8":".###./#...#/.###./#...#/.###.",
"9":".###./#...#/.####/....#/.###.",".":"...../...../...../...../..#..",",":"...../...../...../..#../.#...",
"!":"..#../..#../..#../...../..#..","?":"####./....#/..##./...../..#..",":":"...../..#../...../..#../.....",
"-":"...../...../.###./...../.....","'":"..#../..#../...../...../.....","/":"....#/...#./..#../.#.../#....",
"(":"...#./..#../..#../..#../...#.",")":".#.../..#../..#../..#../.#...","+":"...../..#../.###./..#../....."}
CH = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?:-'/()+"
def text(im, x, y, s, c):
    for ch in s:
        for r, row in enumerate(G.get(ch, "...../...../...../...../.....").split("/")):
            for i, p in enumerate(row):
                if p == "#" and 0 <= x+i < im.width and 0 <= y+r < im.height: im.putpixel((x+i, y+r), c)
        x += 6
f = new(6 * len(CH), 6); text(f, 0, 0, CH, (255,)*4); save(f, "font")

# ---------------------------------------------------------------- tiles 16x16
R = random.Random(7)
def speck(d, a, b, n, x0):
    d.rectangle((x0, 0, x0+15, 15), fill=a)
    for _ in range(n): d.point((x0+R.randrange(16), R.randrange(16)), fill=b)
names = ["road","road2","laneh","lanev","pave","lot","sand","sea","sea2","wall","fence_h","fence_v","crate","yard","cross_h","shore"]
t = new(16*len(names), 16); d = ImageDraw.Draw(t); X = {n: i*16 for i, n in enumerate(names)}
speck(d, ASPH, ASPH2, 14, X["road"]); speck(d, ASPH, shade(ASPH, 1.12), 10, X["road2"])
speck(d, ASPH, ASPH2, 14, X["laneh"]); d.rectangle((X["laneh"]+3, 7, X["laneh"]+11, 8), fill=LANE)
speck(d, ASPH, ASPH2, 14, X["lanev"]); d.rectangle((X["lanev"]+7, 3, X["lanev"]+8, 11), fill=LANE)
x = X["pave"]; d.rectangle((x,0,x+15,15), fill=PAVE); d.line((x,15,x+15,15), fill=PAVE2); d.line((x+15,0,x+15,15), fill=PAVE2); d.line((x,0,x+14,0), fill=CURB)
speck(d, rgb("66587c"), rgb("5f5175"), 18, X["lot"]); speck(d, SAND, SAND2, 22, X["sand"])
for n, off in (("sea", 0), ("sea2", 5)):
    x = X[n]; d.rectangle((x,0,x+15,15), fill=SEA)
    for y in (3, 10): d.line((x+(off+y)%9, y, x+(off+y)%9+5, y), fill=SEA2)
x = X["wall"]; d.rectangle((x,0,x+15,15), fill=rgb("8a4a6e")); d.rectangle((x,0,x+15,3), fill=rgb("c96f8b")); d.line((x,4,x+15,4), fill=rgb("5e2f55")); d.line((x+7,5,x+7,15), fill=rgb("6f3b60")); d.line((x+15,5,x+15,15), fill=rgb("6f3b60"))
speck(d, rgb("66587c"), rgb("5f5175"), 18, X["fence_h"]); x = X["fence_h"]
d.rectangle((x,5,x+15,10), fill=rgb("2b2144")); d.line((x,5,x+15,5), fill=rgb("e7d3f0")); [d.rectangle((x+i,5,x+i+3,9), fill=YEL) for i in (0,8)]
speck(d, rgb("66587c"), rgb("5f5175"), 18, X["fence_v"]); x = X["fence_v"]
d.rectangle((x+5,0,x+10,15), fill=rgb("2b2144")); d.line((x+5,0,x+5,15), fill=rgb("e7d3f0")); [d.rectangle((x+6,i,x+9,i+3), fill=YEL) for i in (0,8)]
x = X["crate"]; d.rectangle((x,0,x+15,15), fill=rgb("5a3547")); d.rectangle((x+1,1,x+14,13), fill=rgb("c98350")); d.rectangle((x+3,3,x+12,11), fill=rgb("a9663f")); d.line((x+3,3,x+12,11), fill=rgb("e2a56b")); d.line((x+3,11,x+12,3), fill=rgb("e2a56b"))
speck(d, rgb("554a78"), rgb("4d4370"), 16, X["yard"]); x = X["yard"]; d.line((x,15,x+15,15), fill=rgb("4d4370")); d.line((x+15,0,x+15,15), fill=rgb("4d4370"))
x = X["cross_h"]; speck(d, ASPH, ASPH2, 14, x); [d.rectangle((x+i,1,x+i+3,14), fill=rgb("cbb9dc")) for i in (2,10)]
x = X["shore"]; speck(d, SAND, SAND2, 22, x); d.rectangle((x,0,x+3,15), fill=FOAM); d.rectangle((x,0,x+1,15), fill=SEA2)
save(t, "tiles")

# ------------------------------------------------- buildings: painted film sets
def building(name, w, h, roof, front, sign, neon):
    W, H, F = w*16, h*16, 26
    im = new(W, H); d = ImageDraw.Draw(im); r = H-F
    d.rectangle((0,0,W-1,r-1), fill=shade(roof,.62)); d.rectangle((2,2,W-3,r-3), fill=roof)
    d.rectangle((5,5,W-6,r-6), outline=shade(roof,.85))
    q = random.Random(name)
    for _ in range(max(2, w*h//14)):                       # roof clutter
        a, b = q.randrange(9, W-24), q.randrange(9, max(10, r-20))
        d.rectangle((a+2,b+3,a+13,b+11), fill=shade(roof,.6)); d.rectangle((a,b,a+11,b+8), fill=rgb("b9a9cc")); d.rectangle((a+2,b+2,a+9,b+6), fill=rgb("7f6f97"))
        d.line((a+2,b+4,a+9,b+4), fill=rgb("55466f"))
    d.rectangle((0,r,W-1,H-1), fill=front); d.line((0,r,W-1,r), fill=shade(front,1.35)); d.rectangle((0,H-3,W-1,H-1), fill=shade(front,.55))
    for a in range(6, W-12, 14):                           # windows and door
        lit = q.random() < .6
        d.rectangle((a,r+13,a+8,r+20), fill=INK); d.rectangle((a+1,r+14,a+7,r+19), fill=YEL if lit else rgb("4b6a92"))
        d.line((a+4,r+14,a+4,r+19), fill=INK)
    m = W//2; d.rectangle((m-6,r+12,m+5,H-1), fill=INK); d.rectangle((m-5,r+13,m+4,H-1), fill=shade(neon,.55)); d.line((m,r+13,m,H-1), fill=INK)
    s = len(sign)*6+5; a = (W-s)//2; d.rectangle((a,r+1,a+s,r+10), fill=INK); d.rectangle((a,r+1,a+s,r+10), outline=neon); text(im, a+3, r+4-1, sign, neon)
    save(im, name)
building("bank", 7, 6, rgb("7d86b8"), rgb("5a64a0"), "SAVINGS", YEL)
building("hotel", 6, 7, rgb("b8627e"), rgb("8f3f66"), "HOTEL", TEAL)
building("diner", 7, 6, rgb("4fa39a"), rgb("2f7478"), "EAT PIE", PINK)
building("cinema", 6, 6, rgb("d98457"), rgb("a8543f"), "CINEMA", CREAM)
tr = new(80, 32); d = ImageDraw.Draw(tr)
d.rounded_rectangle((0,2,79,31), 4, fill=rgb("8b7f9c")); d.rounded_rectangle((1,1,78,23), 4, fill=CREAM); d.rectangle((1,10,78,13), fill=ORANGE); d.rectangle((1,14,78,15), fill=PINK)
d.rectangle((1,24,78,29), fill=rgb("cbb9b0")); d.rectangle((60,22,69,30), fill=rgb("5a4a78")); text(tr, 24, 4, "CHET", rgb("5a2f55"))
save(tr, "trailer")

# ---------------------------------------------------------------- Chet, facing right
SUITS = ["2fc4b2","ff6fa3","ffc94d","8f7bff","7edc6a","ff7a45"]
SKIN, HAIR, HAIR2 = rgb("f3b58a"), rgb("ff9430"), rgb("c9601f")
def chet(im, ox, oy, suit, fr):
    d = ImageDraw.Draw(im); S, D = rgb(suit), shade(rgb(suit), .68)
    B = lambda a,b,c,e,col: d.rectangle((ox+a,oy+b,ox+c,oy+e), fill=col)
    if fr == 3:                                            # roll
        d.ellipse((ox+2,oy+2,ox+13,oy+13), fill=INK); d.ellipse((ox+3,oy+3,ox+12,oy+12), fill=S); B(6,3,8,12,D); B(9,6,12,9,HAIR); return
    if fr == 4:                                            # down
        B(1,4,5,5,D); B(1,10,5,11,D); B(5,5,10,10,S); B(6,1,8,4,S); B(6,11,8,14,S); B(6,0,8,0,SKIN); B(6,15,8,15,SKIN); d.ellipse((ox+9,oy+5,ox+15,oy+10), fill=HAIR); B(13,6,14,9,SKIN); return
    st = {0:0, 1:3, 2:-3}[fr]
    B(6+st,4,9+st,6,INK); B(6-st,9,9-st,11,INK)            # boots
    d.rounded_rectangle((ox+4,oy+1,ox+10,oy+14), 2, fill=INK); d.rounded_rectangle((ox+5,oy+2,ox+9,oy+13), 2, fill=S); B(5,2,5,13,D); B(9,6,9,9,CREAM)
    B(7-st//2,1,10-st//2,3,S); B(10-st//2,1,11-st//2,3,SKIN); B(7+st//2,12,10+st//2,14,S); B(10+st//2,12,11+st//2,14,SKIN)
    d.ellipse((ox+4,oy+4,ox+11,oy+11), fill=INK); d.ellipse((ox+5,oy+5,ox+11,oy+10), fill=HAIR); B(2,6,6,9,HAIR2); B(3,6,4,7,HAIR)
    B(11,5,12,10,SKIN); B(11,5,11,7,INK); B(11,8,11,10,INK); B(12,7,12,8,HAIR2)
c = new(80, 96)
for i, s in enumerate(SUITS):
    for fr in range(5): chet(c, fr*16, i*16, s, fr)
save(c, "chet")

# ---------------------------------------------------------------- cars, facing right
def car(im, oy, body, kind):
    d = ImageDraw.Draw(im); B = lambda a,b,c,e,col: d.rectangle((a,oy+b,c,oy+e), fill=col)
    for a in (5, 21): B(a,0,a+4,15,INK)
    d.rounded_rectangle((1,oy+1,30,oy+14), 4, fill=INK); d.rounded_rectangle((2,oy+2,29,oy+13), 3, fill=body)
    B(4,2,26,2,shade(body,1.3)); B(4,13,26,13,shade(body,.7))
    B(28,3,29,5,CREAM); B(28,10,29,12,CREAM); B(2,3,2,5,PINK); B(2,10,2,12,PINK)
    if kind == "open": B(9,4,19,11,rgb("4a2f4a")); B(10,5,12,10,CREAM); B(15,5,17,10,CREAM); B(20,4,21,11,rgb("9fe6ee")); B(24,5,26,10,shade(body,1.15))
    if kind == "taxi": B(8,4,21,11,INK); B(10,4,18,11,body); B(19,4,20,11,rgb("9fe6ee")); [B(10+i*2,6+(i%2),11+i*2,7+(i%2),INK) for i in range(4)]; B(13,9,15,10,CREAM)
    if kind == "van": B(20,3,23,12,rgb("9fe6ee")); B(4,4,18,11,shade(body,1.12)); B(4,7,18,8,TEAL)
    if kind == "wreck": B(8,4,21,11,INK); B(10,5,18,10,rgb("3a2a3a")); B(24,5,26,8,rgb("55304a"))
cs = new(32, 16*6)
for i, (b, k) in enumerate([("ff4f8b","open"),("ffb52e","open"),("35b7e8","open"),("f4d03a","taxi"),("eadff2","van"),("4d3f52","wreck")]): car(cs, i*16, rgb(b), k)
save(cs, "cars")

# ---------------------------------------------------------------- props
u = new(48, 24); d = ImageDraw.Draw(u)                     # lamp-robot: base, head
d.ellipse((1,1,22,22), fill=INK); d.ellipse((3,3,20,20), fill=rgb("8f7ca8")); d.ellipse((6,6,17,17), fill=rgb("5a4a78"))
d.rounded_rectangle((30,5,43,18), 3, fill=INK); d.rounded_rectangle((31,6,42,17), 2, fill=rgb("f05a4a")); d.rectangle((41,7,46,10), fill=INK); d.rectangle((41,13,46,16), fill=INK); d.rectangle((38,8,40,15), fill=YEL); d.rectangle((32,8,34,15), fill=rgb("a8323a"))
save(u, "turret")
r = new(16, 16); d = ImageDraw.Draw(r); d.ellipse((1,1,14,14), fill=INK); d.ellipse((2,2,13,13), fill=YEL); d.ellipse((4,4,11,11), fill=rgb("e09a2c"))
for a, b in ((7,3),(3,7),(11,7),(7,11)): d.rectangle((a,b,a+1,b+1), fill=INK)
d.rectangle((7,7,8,8), fill=CREAM); save(r, "reel")
p = new(48, 48); d = ImageDraw.Draw(p)                     # palm seen from above
import math
for k in range(9):
    a = k*math.tau/9 + .2; L = 21 if k % 2 else 18
    for s in range(3, L):
        x, y = 24+math.cos(a+s*.012)*s, 24+math.sin(a+s*.012)*s; w = 2.6*(1-abs(s/L-.45))
        d.ellipse((x-w,y-w,x+w,y+w), fill=rgb("2f8f7a") if k % 2 else rgb("3fb08a"))
    for s in range(3, L-2): d.point((24+math.cos(a+s*.012)*s, 24+math.sin(a+s*.012)*s), fill=rgb("9be8a8"))
d.ellipse((21,21,27,27), fill=rgb("7a4a3a")); save(p, "palm")
g = new(64, 64)
for y in range(64):
    for x in range(64):
        v = max(0, 1-math.hypot(x-31.5, y-31.5)/31.5); g.putpixel((x, y), (255,255,255,int(round(v*v*8)/8*255)))
save(g, "glow")
b = new(96, 64)
for x in range(96):
    for y in range(64):
        h = 5+x*.27; v = max(0, 1-abs(y-31.5)/h)*(1-x/96)
        b.putpixel((x, y), (255,255,255,int(round(min(1, v*1.3)*6)/6*150)))
save(b, "beam")

# ---------------------------------------------------------------- side camera
def side(im, ox, oy, suit, fr):                            # idle, run, run, jump, down
    d = ImageDraw.Draw(im); S, D = rgb(suit), shade(rgb(suit), .68)
    B = lambda a,b,c,e,col: d.rectangle((ox+a,oy+b,ox+c,oy+e), fill=col)
    if fr == 4:
        B(1,19,8,22,D); B(0,19,1,23,INK); B(8,18,16,23,S); B(9,22,14,23,CREAM); B(16,18,21,23,SKIN); B(16,21,22,23,HAIR); B(18,17,19,20,INK); return
    if fr == 0: B(7,16,9,22,D); B(10,16,12,22,D); B(7,22,10,23,INK); B(10,22,13,23,INK)
    if fr == 1: B(4,16,8,19,D); B(2,18,5,20,INK); B(11,16,15,19,D); B(14,18,16,22,D); B(14,22,18,23,INK)
    if fr == 2: B(8,16,11,22,D); B(8,22,12,23,INK); B(10,16,14,18,D); B(13,17,15,20,INK)
    if fr == 3: B(4,16,9,18,D); B(3,17,5,20,INK); B(11,15,16,17,D); B(15,16,17,20,INK)
    B(6,9,13,16,S); B(6,9,7,16,D); B(12,10,13,16,CREAM); B(6,16,13,16,INK)
    if fr == 0: B(8,10,10,15,D); B(8,15,10,16,SKIN)
    elif fr == 3: B(9,6,11,11,D); B(9,4,11,6,SKIN); B(3,10,7,12,D); B(2,10,3,12,SKIN)
    elif fr == 1: B(9,11,14,13,D); B(14,11,16,13,SKIN); B(4,11,8,13,D)
    else: B(8,11,10,14,D); B(9,14,11,15,SKIN); B(5,11,8,13,D)
    B(6,1,13,8,SKIN); B(5,0,12,2,HAIR); B(4,1,7,6,HAIR); B(2,5,6,10,HAIR2); B(9,3,14,4,INK); B(12,3,12,3,PINK); B(12,6,14,6,HAIR2)
z = new(120, 144)
for i, s_ in enumerate(SUITS):
    for fr in range(5): side(z, fr*24, i*24, s_, fr)
save(z, "chet_side")
def car_side(im, oy, body, kind):
    d = ImageDraw.Draw(im); B = lambda a,b,c,e,col: d.rectangle((a,oy+b,c,oy+e), fill=col)
    GL = rgb("9fe6ee")
    if kind == "taxi": B(8,1,22,7,INK); B(9,2,14,6,GL); B(16,2,21,6,GL); B(13,0,17,1,CREAM)
    if kind == "van": B(1,0,25,8,INK); B(2,1,18,8,body); B(20,2,24,6,GL); B(2,5,18,6,TEAL)
    if kind == "open": B(19,3,20,7,GL); B(9,4,11,7,CREAM)
    if kind == "wreck": B(9,3,20,7,INK)
    B(0,6,31,12,INK); B(1,7,30,11,body); B(1,7,30,7,shade(body,1.3)); B(1,11,30,11,shade(body,.7)); B(29,8,30,9,CREAM); B(1,8,2,9,PINK)
    for a in (4, 21): d.ellipse((a,oy+9,a+6,oy+15), fill=INK); d.rectangle((a+2,oy+11,a+4,oy+13), fill=rgb("cbb9dc"))
cz = new(32, 96)
for i, (b_, k_) in enumerate([("ff4f8b","open"),("ffb52e","open"),("35b7e8","open"),("f4d03a","taxi"),("eadff2","van"),("4d3f52","wreck")]): car_side(cz, i*16, rgb(b_), k_)
save(cz, "cars_side")
ps = new(48, 64); d = ImageDraw.Draw(ps)
for y in range(20, 64): d.line((23+int((y-20)*.05), y, 26+int((y-20)*.09), y), fill=rgb("7a4a3a") if y % 4 else rgb("a0674a"))
for a, L in ((-2.9,20),(-2.4,18),(-1.6,15),(-.8,18),(-.25,20),(.35,17),(2.75,17)):
    for q_ in range(L):
        x, y = 25+math.cos(a)*q_, 20+math.sin(a)*q_*.8+q_*q_*.022; w = 2.4*(1-abs(q_/L-.4))
        d.ellipse((x-w,y-w*.7,x+w,y+w*.7), fill=rgb("2f8f7a") if q_ % 5 else rgb("3fb08a"))
save(ps, "palm_side")
ts = new(24, 24); d = ImageDraw.Draw(ts); d.polygon([(4,23),(10,12),(13,12),(19,23)], fill=INK); d.rounded_rectangle((3,3,17,14), 3, fill=INK); d.rounded_rectangle((4,4,16,13), 2, fill=rgb("f05a4a")); d.rectangle((15,5,20,11), fill=INK); d.rectangle((13,6,15,10), fill=YEL)
save(ts, "turret_side")

# ---------------------------------------------------------------- Dot, the script supervisor
dt = new(80, 40); d = ImageDraw.Draw(dt)
PLUM, PLUM2, DSKIN = rgb("8a3d8f"), rgb("632a6b"), rgb("a8694a")
for f in range(2):
    B = lambda a,b,c,e,col: d.rectangle((f*40+a,b,f*40+c,e), fill=col); E = lambda a,b,c,e,col: d.ellipse((f*40+a,b,f*40+c,e), fill=col)
    E(13,0,26,12,PLUM2); E(14,1,24,10,PLUM); B(27,1,28,9,YEL); B(28,0,30,1,PINK)          # bun, with a pencil through it
    B(6,33,33,39,YEL); B(9,31,30,34,YEL); B(17,30,22,34,DSKIN); B(18,34,21,39,rgb("e09a2c"))
    E(6,7,33,32,PLUM2); E(9,11,30,33,DSKIN); d.pieslice((f*40+7,6,f*40+32,27), 180, 360, fill=PLUM)
    for a in (9, 21): E(a,15,a+10,25,INK); E(a+1,16,a+9,24,rgb("d8f4f2")); B(a+4,18+f,a+6,21,INK)
    B(18,18,21,19,INK); B(5,15,7,24,TEAL); B(6,24,7,28,INK); B(7,28,13,29,INK); B(13,27,15,29,PINK)
    if f: E(17,26,23,31,INK); B(18,29,22,30,PINK)
    else: B(17,28,22,28,INK); B(16,27,16,27,INK); B(23,27,23,27,INK)
save(dt, "dot")

# ---------------------------------------------------------------- the Adjuster
COAT, COAT2, HAT, PAPER = rgb("cdb58a"), rgb("a58c64"), rgb("35304a"), rgb("fff8e6")
ad = new(96, 40); d = ImageDraw.Draw(ad)                    # side: stand, walk, walk, dizzy (24x24); top (16x16) below
for fr in range(4):
    B = lambda a,b,c,e,col: d.rectangle((fr*24+a,b,fr*24+c,e), fill=col)
    s = {0:0,1:3,2:-2,3:0}[fr]
    B(8-s,20,10-s,23,INK); B(12+s,20,15+s,23,INK)
    d.polygon([(fr*24+7,9),(fr*24+15,9),(fr*24+17,21),(fr*24+5,21)], fill=COAT); B(5,19,17,21,COAT2); B(12,10,13,15,rgb("d8344a")); B(6,14,16,14,COAT2)
    B(8,4,15,9,rgb("e8c3a4")); B(6,3,17,4,HAT); B(8,0,15,3,HAT); B(8,3,15,3,rgb("d8344a"))
    if fr == 3: B(11,6,12,7,INK); B(14,6,15,7,INK); B(3,1,4,2,YEL); B(19,0,20,1,YEL)
    else: B(13,6,14,7,INK); B(12,8,15,8,rgb("7a5a4a")); B(15,11,20,17,INK); B(16,12,19,16,PAPER); B(16,13,18,13,INK); B(16,15,18,15,INK)
d.rounded_rectangle((4,25,11,38), 3, fill=INK); d.rounded_rectangle((5,26,10,37), 2, fill=COAT); d.rectangle((11,28,14,34), fill=PAPER); d.rounded_rectangle((3,24,12,39), 3, fill=INK); d.rounded_rectangle((4,25,11,38), 2, fill=COAT); d.rectangle((11,28,15,35), fill=PAPER); d.ellipse((2,26,13,37), fill=rgb("f0e2c0")); d.ellipse((3,27,12,36), fill=rgb("5d567c")); d.ellipse((4,28,11,35), fill=rgb("e8384f")); d.ellipse((5,29,10,34), fill=rgb("5d567c"))
save(ad, "adjuster")

# ---------------------------------------------------------------- title picture
W, H = 480, 270; im = Image.new("RGBA", (W, H)); d = ImageDraw.Draw(im)
sky = ["2a1a4f","46205f","6f2a70","a33a78","d9527a","f77a6c","ffa35f","ffc870"]
for i, s in enumerate(sky): d.rectangle((0,i*21,W,i*21+21), fill=rgb(s))
for i in range(1, len(sky)):
    for x in range(0, W, 2): d.point((x+(i%2), i*21-1), fill=rgb(sky[i])); d.point((x, i*21-3), fill=rgb(sky[i])) if x%4==0 else None
d.ellipse((165,48,315,198), fill=rgb("ffe08a"))
for i in range(6): d.rectangle((160,118+i*10,320,119+i*10+i//2), fill=rgb(sky[min(7,5+i//3)]))
q = random.Random(3); x = 0
while x < W:                                               # skyline
    w = q.randrange(16, 38); h = q.randrange(18, 70); d.rectangle((x,168-h,x+w,170), fill=rgb("5a2560"))
    for a in range(x+3, x+w-3, 5):
        for bb in range(172-h, 164, 7):
            if q.random() < .4: d.rectangle((a,bb,a+1,bb+2), fill=rgb("ffb86b"))
    x += w+q.randrange(0, 5)
d.rectangle((0,168,W,H), fill=rgb("33224f")); d.rectangle((0,168,W,170), fill=rgb("ff8f70"))
for i in range(-14, 15): d.line((240+i*16,171,240+i*90,H), fill=rgb("5b3478"))
for y in (177,187,202,224,254): d.line((0,y,W,y), fill=rgb("5b3478"))
save(im.crop((0, 0, 480, 170)), "sky")
def hero(cx, base, s, suit, dim):                          # same man, again and again
    S = shade(rgb(suit), dim); D = shade(S, .7); K = shade(SKIN, dim); HR = shade(HAIR, dim); H2 = shade(HAIR2, dim)
    B = lambda a,b,c,e,col: d.rectangle((int(cx+a*s),int(base+b*s),int(cx+c*s)-1,int(base+e*s)-1), fill=col)
    B(-6,-14,-1,0,D); B(1,-14,6,0,D); B(-7,-2,-1,0,INK); B(1,-2,7,0,INK)
    B(-8,-32,8,-13,S); B(-1,-32,1,-13,shade(CREAM,dim)); B(-8,-15,8,-13,INK); B(-1,-15,1,-13,YEL)
    B(-12,-32,-8,-20,S); B(8,-32,12,-20,S); B(-12,-20,-4,-17,K); B(4,-20,12,-17,K); B(-10,-24,10,-20,D)
    B(-3,-35,3,-32,shade(K,.8)); B(-7,-46,7,-33,H2); B(-5,-46,5,-34,K); B(-6,-49,6,-44,HR); B(-7,-47,-5,-40,HR); B(5,-47,7,-40,HR); B(-4,-51,5,-48,HR)
    B(-5,-43,-1,-40,INK); B(1,-43,5,-40,INK); B(-1,-43,1,-42,INK); B(-4,-42,-3,-41,shade(PINK,dim)); B(2,-42,3,-41,shade(PINK,dim)); B(-3,-38,3,-36,H2)
for cx, s, su, dm in ((60,2.0,1,.62),(420,2.0,3,.62),(120,2.5,2,.8),(360,2.5,4,.8),(180,2.9,5,.9),(300,2.9,1,.9),(240,3.5,0,1)): hero(cx, 268, s, SUITS[su], dm)
save(im, "title")
img = Image.new("RGB", (128,128), rgb("d9527a")[:3]); im = img; d = ImageDraw.Draw(im); d.ellipse((14,10,114,110), fill=rgb("ffe08a")[:3]); hero(64, 176, 3, SUITS[0], 1); img.save(os.path.join(OUT, "icon.png"))
