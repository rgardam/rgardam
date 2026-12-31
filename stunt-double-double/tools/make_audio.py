"""Synthesises every sound in the game. Run: python3 tools/make_audio.py"""
import os, wave
import numpy as np
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio"); os.makedirs(OUT, exist_ok=True)
SR = 22050; rng = np.random.default_rng(4)
def t(s): return np.arange(int(SR*s))/SR
def save(n, x, peak=.8):
    x = x/max(1e-6, np.abs(x).max())*peak
    with wave.open(os.path.join(OUT, n+".wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype("<i2").tobytes())
def lp(x, a):
    y = np.empty_like(x); s = 0.
    for i, v in enumerate(x): s += a*(v-s); y[i] = s
    return y
def sq(f, tt): return np.sign(np.sin(2*np.pi*f*tt))
def saw(f, tt): return 2*((f*tt) % 1)-1
q = t(.16); save("zap", np.sin(2*np.pi*(900*q-2200*q*q))*np.exp(-q*22)+.3*rng.normal(size=q.size)*np.exp(-q*60), .5)
q = t(.9); save("boom", lp(rng.normal(size=q.size), .12)*np.exp(-q*4.5)*3+np.sin(2*np.pi*(70*q-28*q*q))*np.exp(-q*5), .95)
q = t(.25); save("crash", lp(rng.normal(size=q.size), .45)*np.exp(-q*16)+.5*sq(140, q)*np.exp(-q*30), .7)
q = t(.14); save("clap", rng.normal(size=q.size)*np.exp(-q*55)+np.sin(2*np.pi*1100*q)*np.exp(-q*70), .85)
q = t(.3); save("roll", lp(rng.normal(size=q.size), .2)*np.sin(np.pi*q/.3)**2, .35)
q = t(.2); save("hurt", saw(260-500*q, q)*np.exp(-q*12), .5)
q = t(.12); save("door", lp(rng.normal(size=q.size), .3)*np.exp(-q*35)+np.sin(2*np.pi*110*q)*np.exp(-q*30), .6)
save("reel", np.concatenate([sq(f, t(.08))*np.exp(-t(.08)*9) for f in (523.25, 659.25, 880, 1174.7)]), .4)
save("mark", np.concatenate([sq(f, t(.07))*np.exp(-t(.07)*10) for f in (392, 587.3)]), .4)
save("oops", np.concatenate([sq(f, t(.13))*np.exp(-t(.13)*6) for f in (311, 233)]), .35)
save("win", np.concatenate([(sq(f, t(d))+saw(f*1.5, t(d))*.5)*np.exp(-t(d)*3) for f, d in ((440,.15),(554.4,.15),(659.3,.15),(880,.6))]), .5)
q = t(.28); save("swap", lp(rng.normal(size=q.size), .3)*np.sin(np.pi*q/.28)**3+.35*np.sin(2*np.pi*(300*q+1500*q*q))*np.exp(-q*9), .5)
q = t(.16); save("jump", sq(1, 180*q+900*q*q)*np.exp(-q*16), .3)
q = t(.5); save("engine", lp(saw(48, q)+.6*saw(96, q)+.3*sq(24, q), .25), .5)      # whole cycles, so it loops
# music: 8 bars, 112 bpm, original bass line and arpeggio in A minor
B = 60/112; n = int(SR*B/4); L = np.zeros(n*128+SR)
def put(i, x): L[i*n:i*n+x.size] += x
roots = [55., 55., 43.65, 43.65, 65.41, 65.41, 49., 51.91]
arps = [(0,7,12,15),(0,3,7,12),(0,4,7,12),(0,4,11,12),(0,7,4,12),(0,4,7,14),(0,4,7,10),(0,3,6,9)]
for bar in range(8):
    f = roots[bar]
    for s in range(16):
        i = bar*16+s; e = t(B/4*.95)
        if s % 4 != 0: put(i, lp(saw(f*(2 if s % 4 == 2 else 1), e), .16)*np.exp(-e*7)*.9)
        e = t(.28); put(i, .11*sq(f*4*2**(arps[bar][(s*3+s//8) % 4]/12), e)*np.exp(-e*13))
        if s % 8 == 0 or (bar % 4 == 3 and s == 14): e = t(.2); put(i, 1.2*np.sin(2*np.pi*(48*e-9*np.exp(-e*30)))*np.exp(-e*14))
        if s % 8 == 4: e = t(.22); put(i, .5*rng.normal(size=e.size)*np.exp(-e*19))
        e = t(.04); put(i, .1*rng.normal(size=e.size)*np.exp(-e*90))
    e = t(B*4); env = np.minimum(1, e*3)*np.minimum(1, (B*4-e)*4)
    for h in arps[bar][:3]: k = f*4*2**(h/12); put(bar*16, .07*lp(saw(k*1.003, e)+saw(k*.997, e), .12)*env)
m = L[:n*128].copy(); m[:SR] += L[n*128:]; save("music", m, .7)
