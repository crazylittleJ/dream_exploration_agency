"""用程式合成所有音效與音樂（不使用任何外部素材）。  python make_audio.py OUT_DIR    需要 numpy、scipy、ffmpeg"""
import sys, os, wave, subprocess, numpy as np
from scipy.signal import butter, sosfilt
SR = 44100; out = sys.argv[1]; os.makedirs(out, exist_ok=True); rng = np.random.default_rng(7)
t_ = lambda d: np.arange(int(SR * d)) / SR
def env(n, a=.005, r=.1, p=2.): t = np.arange(n) / SR; d = n / SR; return np.minimum(t / max(a, 1e-4), 1) * np.clip((d - t) / max(d - a, 1e-4), 0, 1) ** p
def sweep(f0, f1, d, k=1., shape='sin'):
    t = np.linspace(0, 1, int(SR * d)); f = f0 * (f1 / f0) ** (t ** k); ph = 2 * np.pi * np.cumsum(f) / SR; return np.sin(ph) if shape == 'sin' else np.sign(np.sin(ph)) * .5 if shape == 'sq' else 2 / np.pi * np.arcsin(np.sin(ph))
noise = lambda d: rng.normal(size=int(SR * d)) * .35
def filt(x, lo=None, hi=None): sos = butter(2, [lo, hi], 'band', fs=SR, output='sos') if lo and hi else butter(2, hi or lo, 'low' if hi else 'high', fs=SR, output='sos'); return sosfilt(sos, x)
def bell(f, d, parts=((1, 1), (2.01, .5), (2.76, .35), (4.1, .2), (5.4, .12))): t = t_(d); return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * (2.2 + m * 1.3) / d * 1.6) for m, a in parts)
def mix(*xs): n = max(len(x) for x in xs); o = np.zeros(n); [o.__setitem__(slice(0, len(x)), o[:len(x)] + x) for x in xs]; return o
def late(x, s): return np.r_[np.zeros(int(SR * s)), x]
def save(n, x, g=.8): x = x / max(np.abs(x).max(), 1e-6) * g; x[-200:] *= np.linspace(1, 0, 200); w = wave.open(f'{out}/{n}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32000).astype('<i2').tobytes()); w.close()
E_ = lambda x, a=.004, p=2.: x * env(len(x), a, p=p)
save('slash', E_(filt(noise(.20), 900, 6500), .02, 1.6) + .2 * E_(sweep(900, 260, .20)), .7); save('shot', mix(E_(sweep(1300, 260, .09, .6, 'tri'), .001, 2.5), .5 * E_(filt(noise(.05), 2000), .001)), .55)
save('fire', mix(E_(filt(noise(.42), 120, 1600), .03, 1.6), .6 * E_(sweep(240, 90, .35))), .8); save('ice', mix(*[late(bell(f, .35), i * .018) * .5 for i, f in enumerate((1560, 2090, 2640))], .4 * E_(filt(noise(.10), 3000), .002)), .6); save('dark', mix(E_(sweep(190, 62, .5, .7, 'tri')), .5 * E_(filt(noise(.5), 80, 700), .05), .3 * E_(sweep(420, 150, .4))), .8)
save('holy', mix(bell(1046, .7) * .6, late(bell(1318, .7), .05) * .5, late(bell(1568, .8), .10) * .5), .6); save('nature', mix(E_(filt(noise(.4), 400, 2600), .06, 1.6), .6 * E_(sweep(300, 640, .30))), .7); save('wind', E_(filt(noise(.55), 300, 2400) * (1 + .6 * np.sin(2 * np.pi * 7 * t_(.55))), .10, 1.5), .75); save('zap', E_(np.sign(np.sin(2 * np.pi * 90 * t_(.28))) * filt(noise(.28), 1200) * 2 + .3 * sweep(2200, 300, .28), .001, 1.7), .6)
save('boom', mix(E_(sweep(150, 34, .7, .5)), .8 * E_(filt(noise(.6), hi=900), .002, 2.6), .3 * E_(filt(noise(.14), 1500), .001)), .95); save('nova', mix(E_(sweep(520, 130, .4)), .6 * E_(filt(noise(.35), 500, 4000), .01)), .7); save('dash', E_(filt(noise(.24), 700, 5000), .06, 1.5), .6); save('guard', mix(bell(520, .4, ((1, 1), (1.5, .7), (2.7, .5), (3.9, .3))), .5 * E_(filt(noise(.05), 1800), .001)), .65)
save('hit', mix(E_(sweep(330, 90, .11, .6, 'tri'), .001), .8 * E_(filt(noise(.08), 500, 5000), .001)), .7); save('ouch', mix(E_(sweep(260, 110, .22, .7, 'tri'), .002), .5 * E_(filt(noise(.10), hi=1500), .001)), .8); save('die', mix(E_(sweep(520, 70, .5, .7)), .6 * E_(filt(noise(.5), 300, 3000), .02, 1.6)), .7); save('warn', mix(E_(sweep(480, 560, .14, 1, 'tri')), late(E_(sweep(480, 560, .16, 1, 'tri')), .16)), .5)
save('down', mix(E_(sweep(440, 110, .8, .8, 'tri')), .5 * late(E_(sweep(330, 82, .7)), .1)), .75); save('revive', mix(*[late(bell(f, .6), i * .08) for i, f in enumerate((523, 659, 784, 1046))]), .6); save('lamp_on', mix(E_(filt(noise(.15), 1500, 6000), .005) * .4, *[late(bell(f, .9), .03 + i * .09) for i, f in enumerate((659, 880, 1318))]), .65); save('lamp_off', mix(E_(filt(noise(.3), 300, 2500), .01), .7 * E_(sweep(700, 140, .5))), .65)
save('ui', mix(bell(880, .16), .5 * late(bell(1320, .16), .03)), .5); save('tick', E_(sweep(1500, 1300, .03), .001), .4); save('comm', mix(bell(1174, .14), late(bell(1568, .2), .08)), .45); save('talk', E_(sweep(760, 700, .035, 1, 'tri'), .004, 1.2), .35); save('learn', mix(*[late(bell(f, .9), i * .06) for i, f in enumerate((587, 740, 880, 1174, 1480))]), .6); save('clear', mix(*[late(bell(f, 1.2), i * .12) for i, f in enumerate((523, 659, 784, 1046, 1318))]), .65); save('memory', mix(*[late(bell(f, 2.2), i * .22) for i, f in enumerate((784, 659, 987, 880, 1318))]), .6)
save('bell', mix(bell(98, 3.5, ((1, 1), (2.0, .7), (2.4, .6), (3.0, .4), (4.2, .3), (5.4, .2))), late(bell(98, 3.2, ((1, 1), (2.0, .7), (2.4, .6), (3.0, .4))), 1.3) * .8), .9); save('gate', mix(E_(filt(noise(.9), 90, 700) * (1 + .7 * np.sign(np.sin(2 * np.pi * 9 * t_(.9)))), .05, 1.4), late(E_(sweep(120, 50, .3)), .75)), .8); save('link', mix(E_(sweep(110, 1760, 1.3, 1.8), .3, 1.), .4 * E_(filt(noise(1.3), 500, 6000), .6, 1.)), .6); save('step', E_(filt(noise(.06), 200, 1400), .002, 2.5), .5)
m = t_(.55); save('meow', E_(np.sin(2 * np.pi * np.cumsum(620 + 260 * np.sin(np.pi * m / .55) ** 1.5) / SR) + .5 * np.sin(4 * np.pi * np.cumsum(620 + 260 * np.sin(np.pi * m / .55) ** 1.5) / SR), .05, 1.1), .5)

# ------------------------------------------------ 音樂
N = {k: i for i, k in enumerate('C C# D D# E F F# G G# A A# B'.split())}
hz = lambda s: 440 * 2 ** ((N[s[:-1]] + 12 * (int(s[-1]) + 1) - 69) / 12)
def pluck(f, d, b=.5): t = t_(d); return (np.sin(2 * np.pi * f * t) + .45 * np.sin(4 * np.pi * f * t) * np.exp(-3 * t) + .22 * np.sin(6 * np.pi * f * t) * np.exp(-5 * t)) * np.exp(-t * (3.2 - 2 * b)) * np.minimum(t / .004, 1)
def pad(f, d, br=1.): t = t_(d); x = sum(np.sin(2 * np.pi * f * q * t + i) / (i + 1.5) for i, q in enumerate((1, 1.003, 2.001, .998, 3.0))); return x * np.minimum(t / (d * .3), 1) * np.minimum((d - t) / (d * .3), 1) * (1 + .12 * np.sin(2 * np.pi * .23 * t)) * br
class Song:
    def __init__(s, bars, bpm, beats=4): s.b = 60 / bpm; s.n = int(SR * s.b * beats * bars); s.x = np.zeros((s.n, 2)); s.beats = beats
    def add(s, x, beat, g=1., pan=0.):
        i = int(beat * s.b * SR); idx = (i + np.arange(len(x))) % s.n; s.x[:, 0] += np.bincount(idx, x * g * (1 - max(pan, 0)), s.n); s.x[:, 1] += np.bincount(idx, x * g * (1 + min(pan, 0)), s.n)
    def echo(s, d, g, k=4):
        y = s.x.copy()
        for i in range(1, k): y += np.roll(s.x[:, ::-1] if i % 2 else s.x, int(d * s.b * SR * i), 0) * g ** i
        s.x = y
    def save(s, n, g=.75):
        x = np.tanh(s.x / np.abs(s.x).max() * 1.3); x = x / np.abs(x).max() * g; p = f'{out}/_{n}.wav'; w = wave.open(p, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32000).astype('<i2').tobytes()); w.close(); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', p, '-c:a', 'libvorbis', '-q:a', '4', f'{out}/bgm_{n}.ogg'], check=True); os.remove(p)
# 事務所：溫暖、緩慢的三拍
s = Song(16, 84, 3); P = [('F2', 'A3 C4 E4'), ('E2', 'G3 B3 D4'), ('D2', 'F3 A3 C4'), ('C2', 'E3 G3 B3'), ('A#1', 'D3 F3 A3'), ('A1', 'C3 E3 G3'), ('G2', 'A#3 D4 F4'), ('C2', 'A#3 E4 G4')] * 2; M = 'A4 . C5 E5 . D5 C5 . A4 G4 . . F4 A4 C5 A4 . G4 E4 . G4 C5 . . A4 . C5 F5 . E5 D5 . A#4 E5 . .  A4 C5 E5 G5 . E5 F5 . C5 B4 . G4 A#4 D5 F5 E5 . C5 D5 . . C5 . .'.split()
for i, (b, c) in enumerate(P):
    s.add(pluck(hz(b), 2.6, .9), i * 3, .55); [s.add(pad(hz(n), s.b * 3.6), i * 3, .055, (-.4, 0, .4)[k]) for k, n in enumerate(c.split())]; [s.add(pluck(hz(n), 1.2, .6), i * 3 + 1 + k * .5, .13, .3 - .3 * k) for k, n in enumerate(c.split())]
for i, n in enumerate(M[:48]): n != '.' and s.add(pluck(hz(n), 1.9, .75), i, .30, .15 * (-1) ** i)
s.echo(.75, .32); s.save('agency', .62)
# 小鎮：低音持續、音樂盒旋律、遠處的拍子
s = Song(16, 92); R = ['D2', 'D2', 'A#1', 'A#1', 'G1', 'G1', 'A1', 'A1'] * 2; C = ['D3 F3 A3', 'D3 F3 C4', 'D3 F3 A#3', 'C3 F3 A#3', 'D3 G3 A#3', 'D3 G3 C4', 'C#3 E3 A3', 'E3 G3 A3'] * 2; M = ['D5 . . F5 . . A5 .', '. . G5 . F5 . . .', 'D5 . . F5 . . A#5 .', '. . A5 . F5 . . .', 'G5 . . A#5 . . D6 .', '. . C6 . A#5 . . .', 'A5 . . G5 . . E5 .', 'C#5 . . . . . . .']
for i in range(16):
    s.add(pad(hz(R[i]), s.b * 4.4), i * 4, .24); [s.add(pad(hz(n), s.b * 4.6), i * 4, .06, (-.5, 0, .5)[k]) for k, n in enumerate(C[i].split())]
    for k in (0, 1.5, 2.5): s.add(pluck(hz(R[i]) * 2, .5, .2), i * 4 + k, .30)
    for k in range(8): s.add(filt(noise(.05), 5000) * env(int(SR * .05), .001), i * 4 + k * .5, .09 if k % 2 else .05, .3)
    for k in (0, 2.5): s.add(sweep(95, 42, .25, .6) * env(int(SR * .25), .002), i * 4 + k, .50)
    for k, n in enumerate(M[i % 8].split()): n != '.' and s.add(bell(hz(n), 1.3) * .5, i * 4 + k * .5, .20 if i < 8 else .26, -.2 + .05 * k)
s.echo(.75, .38); s.save('town', .62)
# Boss：快、厚重的低音與鐘聲
s = Song(16, 132); R = ['D2', 'D2', 'F2', 'E2', 'D2', 'D2', 'A#1', 'A1'] * 2; L = 'D4 . F4 . A4 . G#4 . A4 . . F4 . E4 . . F4 . A4 . C5 . B4 . A#4 . . A4 . G4 . .'.split()
for i in range(16):
    for k in range(8): f = hz(R[i]) * (2 if k in (3, 6) else 1); x = filt(np.sign(np.sin(2 * np.pi * f * t_(s.b * .48))) * .5, hi=900) * env(int(SR * s.b * .48), .004, p=1.2); s.add(x, i * 4 + k * .5, .42)
    for k in (0, 1.5, 2, 3.25): s.add(sweep(130, 40, .28, .5) * env(int(SR * .28), .001), i * 4 + k, .75)
    for k in (1, 3): s.add(filt(noise(.18), 900, 6000) * env(int(SR * .18), .001), i * 4 + k, .55, .1)
    for k in range(8): s.add(filt(noise(.04), 7000) * env(int(SR * .04), .001), i * 4 + k * .5, .15, -.3)
    [s.add(pad(hz(n), s.b * 4.3), i * 4, .075, p) for n, p in ((R[i][:-1] + '3', -.4), (R[i][:-1] + '4', .4))]; i % 4 == 0 and s.add(bell(hz('D3'), 3.) * .6, i * 4, .40)
for r in range(2):
    for i, n in enumerate(L): n != '.' and s.add(filt(np.sign(np.sin(2 * np.pi * hz(n) * (1 + r) * t_(.34))) * .4, hi=2600) * env(int(SR * .34), .004, p=1.4), r * 32 + i, .30, .15)
s.echo(.75, .25, 3); s.save('boss', .66)
print('ok', len(os.listdir(out)))
