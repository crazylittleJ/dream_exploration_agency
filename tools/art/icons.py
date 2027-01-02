"""招式圖像：全部用程式畫成 SVG，不使用外部素材。  python icons.py OUT_DIR
畫布 128×128。每張圖是深色底、屬性色的光暈、粗墨線與兩階明暗，和遊戲的賽璐璐畫風一致。"""
import math, os, sys
INK = '#150f2b'
# 屬性 → 亮、主、暗、底（外）、底（內）
P = {'melee': ('#f3f8ff', '#a9c0e8', '#5f78ad', '#191a3c', '#3c4a80'), 'range': ('#fff3c4', '#ffc94f', '#c07a22', '#2a1a2c', '#6e4a2c'), 'frost': ('#f2fdff', '#8fe0ff', '#3f8fd0', '#10204a', '#245c94'),
     'flame': ('#fff2b0', '#ff9a3d', '#d8382c', '#2b1028', '#7c2a34'), 'holy': ('#fffdf0', '#ffe28a', '#d79a3a', '#2a2038', '#7d6638'), 'nature': ('#effff0', '#86e08c', '#2f9a62', '#0e2a34', '#256a58'), 'dark': ('#f3e6ff', '#b48cff', '#6a3fc4', '#150c30', '#45287e')}
f = lambda v: ('%.2f' % v).rstrip('0').rstrip('.')
def pt(r, a, cx=64, cy=64): a = math.radians(a); return cx + r * math.sin(a), cy - r * math.cos(a)        # a：從正上方順時針的角度
def poly(pts, close=True): return 'M' + 'L'.join(f'{f(x)} {f(y)}' for x, y in pts) + ('Z' if close else '')
def smooth(pts, close=True):
    """通過各點的平滑曲線（Catmull-Rom）"""
    n = len(pts); g = (lambda i: pts[i % n]) if close else (lambda i: pts[min(max(i, 0), n - 1)]); d = f'M{f(pts[0][0])} {f(pts[0][1])}'
    for i in range(n if close else n - 1):
        a, b, c, e = g(i - 1), g(i), g(i + 1), g(i + 2); d += 'C' + ' '.join(f(v) for v in (b[0] + (c[0] - a[0]) / 6, b[1] + (c[1] - a[1]) / 6, c[0] - (e[0] - b[0]) / 6, c[1] - (e[1] - b[1]) / 6, c[0], c[1]))
    return d + ('Z' if close else '')
def taper(pts, w0, w1, wm=None):
    """沿曲線由粗到細的帶狀形"""
    n = len(pts); L, R = [], []
    for i, (x, y) in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]; dx, dy = b[0] - a[0], b[1] - a[1]; l = math.hypot(dx, dy) or 1; t = i / (n - 1); w = (w0 + (w1 - w0) * t if wm is None else (w0 * (1 - t) ** 2 + 2 * wm * t * (1 - t) * 1.0 + w1 * t * t)) / 2; L.append((x - dy / l * w, y + dx / l * w)); R.append((x + dy / l * w, y - dx / l * w))
    return smooth(L + R[::-1])
def arc(r, a0, a1, n=14, cx=64, cy=64, r1=None): return [pt(r + ((r1 or r) - r) * i / (n - 1), a0 + (a1 - a0) * i / (n - 1), cx, cy) for i in range(n)]
class Icon:
    def __init__(s, kind): s.hi, s.mid, s.lo, s.b0, s.b1 = P[kind]; s.o = []; s.defs = ''; s.n = 0
    def grad(s, a, b, x=0., y=1.): s.n += 1; s.defs += f'<linearGradient id="g{s.n}" x1="{.5 - x / 2}" y1="{.5 - y / 2}" x2="{.5 + x / 2}" y2="{.5 + y / 2}"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'; return f'url(#g{s.n})'
    def glow(s, x=64, y=64, r=46, c=None, a=.75): s.n += 1; c = c or s.mid; s.defs += f'<radialGradient id="g{s.n}"><stop offset="0" stop-color="{c}" stop-opacity="{a}"/><stop offset="1" stop-color="{c}" stop-opacity="0"/></radialGradient>'; s.o.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="url(#g{s.n})"/>'); return s
    def path(s, d, fill='none', ink=5., line=INK, a=1., rot=None):
        t = f' transform="rotate({rot[0]} {rot[1]} {rot[2]})"' if rot else ''
        s.o.append(f'<path d="{d}" fill="{fill}" stroke="{line}" stroke-width="{ink}" stroke-linejoin="round" stroke-linecap="round" opacity="{a}"{t}/>' if ink else f'<path d="{d}" fill="{fill}" opacity="{a}"{t}/>'); return s
    def line(s, d, c, w=4., a=1.): return s.path(d, 'none', w, c, a)
    def dot(s, x, y, r, c, ink=0., a=1.): s.o.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{c}" opacity="{a}"' + (f' stroke="{INK}" stroke-width="{ink}"' if ink else '') + '/>'); return s
    def spark(s, x, y, r, c=None, k=.22): return s.path(poly([pt(r if i % 2 == 0 else r * k, 45 * i, x, y) for i in range(8)]), c or s.hi, 0)
    def svg(s): return f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><defs><radialGradient id="bg" cx=".5" cy=".45" r=".75"><stop offset="0" stop-color="{s.b1}"/><stop offset="1" stop-color="{s.b0}"/></radialGradient>{s.defs}</defs><rect width="128" height="128" fill="url(#bg)"/>' + ''.join(s.o) + '</svg>\n'
def flame(i, cx, by, h, w, seed=0., ink=5.):
    """一朵火焰：底部中心 (cx, by)"""
    def shape(k, lift): H, W = h * k, w * k; b = by - lift; return smooth([(cx, b), (cx - W * .46, b - H * .16), (cx - W * .44, b - H * .42), (cx - W * (.22 + seed), b - H * .66), (cx - W * .20, b - H * .84), (cx + W * (.06 + seed), b - H), (cx + W * .10, b - H * .72), (cx + W * .30, b - H * .60), (cx + W * .48, b - H * .34), (cx + W * .38, b - H * .10)])
    i.path(shape(1, 0), i.grad(i.mid, i.lo), ink); i.path(shape(.66, h * .05), i.grad('#ffd75e', i.mid), 0); i.path(shape(.34, h * .08), i.hi, 0)
def crystal(i, x0, y0, x1, y1, w, ink=5.):
    """細長的冰晶，從 0 指向尖端 1"""
    dx, dy = x1 - x0, y1 - y0; l = math.hypot(dx, dy); u, v = (dx / l, dy / l), (-dy / l, dx / l); q = lambda t, s_: (x0 + dx * t + v[0] * w * s_, y0 + dy * t + v[1] * w * s_)
    a, b, c, d, e = q(0, 0), q(.16, .5), q(.66, .42), q(1, 0), q(.66, -.42); g = q(.16, -.5); i.path(poly([a, b, c, d, e, g]), i.mid, ink); i.path(poly([a, b, c, d, q(.5, .04)]), i.lo, 0); i.path(poly([q(.14, -.12), q(.18, -.42), q(.62, -.34), q(.84, -.08)]), i.hi, 0); i.path(poly([a, b, c, d, e, g]), 'none', ink)
def bolt(i, pts, w=13.):
    i.line(poly(pts, False), INK, w + 9); i.line(poly(pts, False), i.mid, w); i.line(poly(pts, False), i.hi, w * .42)
def swirl(cx, cy, r, a0, turns, tail): n = 22; return [pt(r * (1 - .86 * (t / (n - 1)) ** .9), a0 + 360 * turns * t / (n - 1), cx, cy) for t in range(n)]
def sword(i, rot):
    r = (rot, 64, 64); i.path('M64 8L73 22L71 84L57 84L55 22Z', i.mid, 5, rot=r); i.path('M64 8L64 84L57 84L55 22Z', i.hi, 0, rot=r); i.path('M64 8L73 22L71 84L57 84L55 22Z', 'none', 5, rot=r); i.path('M44 83Q64 90 84 83L84 91Q64 98 44 91Z', '#ffd27a', 4.5, rot=r); i.path('M59.500 93H68.500V112H59.500Z', '#7a4a3a', 4.5, rot=r); i.path('M64 110m-6.500 0a6.500 6.500 0 1 0 13 0a6.500 6.500 0 1 0 -13 0', '#ffd27a', 4, rot=r)
def rivet(i, x, y, rot, k=1.):
    r = (rot, x, y); i.path(f'M{f(x - 9 * k)} {f(y + 20 * k)}V{f(y - 8 * k)}Q{f(x)} {f(y - 30 * k)} {f(x + 9 * k)} {f(y - 8 * k)}V{f(y + 20 * k)}Z', i.mid, 4.5, rot=r); i.path(f'M{f(x - 6 * k)} {f(y + 12 * k)}V{f(y - 7 * k)}Q{f(x - 2 * k)} {f(y - 18 * k)} {f(x - .5 * k)} {f(y - 20 * k)}V{f(y + 12 * k)}Z', i.hi, 0, rot=r); i.path(f'M{f(x - 10.5 * k)} {f(y + 13 * k)}H{f(x + 10.5 * k)}V{f(y + 21 * k)}H{f(x - 10.5 * k)}Z', i.lo, 4, rot=r)

D = {}
def icon(name, kind):
    def deco(fn): D[name] = (kind, fn); return fn
    return deco
@icon('slash', 'melee')
def _(i):
    i.glow(74, 54, 58); i.path(taper(arc(53, -4, 158, 20, 50, 70), 1, 1, 46), i.grad('#ffffff', i.mid, .4, 1), 5); i.path(taper(arc(57, 22, 126, 16, 50, 70), .5, .5, 20), '#ffffff', 0); i.path(taper(arc(74, 22, 96, 12, 46, 74), .5, .5, 15), i.hi, 0, a=.55)
    r = (38, 50, 74); i.path('M50 14L58 27L57 86H43L42 27Z', i.mid, 5, rot=r); i.path('M50 14V86H43L42 27Z', i.hi, 0, rot=r); i.path('M50 14L58 27L57 86H43L42 27Z', 'none', 5, rot=r); i.path('M32 85Q50 92 68 85V93Q50 100 32 93Z', '#ffd27a', 4.5, rot=r); i.path('M46 95H54V112H46Z', '#7a4a3a', 4.5, rot=r); i.path('M44 114a6 6 0 1 0 12 0a6 6 0 1 0 -12 0', '#ffd27a', 4, rot=r); i.spark(106, 30, 12, '#fff')
@icon('shot', 'range')
def _(i):
    i.glow(74, 54, 52)
    for x, y, k in ((84, 38, 1.08), (50, 52, .88), (80, 86, .88)): i.line(f'M{f(x - 22 * k)} {f(y + 22 * k)}L{f(x - 44 * k)} {f(y + 44 * k)}', i.mid, 5, .55); i.line(f'M{f(x - 15 * k)} {f(y + 27 * k)}L{f(x - 29 * k)} {f(y + 41 * k)}', i.hi, 3, .6); rivet(i, x, y, 45, k)
@icon('icicle', 'frost')
def _(i): i.glow(78, 50, 54); [i.line(f'M{x} {y}L{x - 20} {y + 20}', i.hi, 4, .6) for x, y in ((40, 62), (66, 88), (34, 84))]; crystal(i, 32, 96, 110, 18, 34); crystal(i, 22, 74, 52, 44, 13, 4); crystal(i, 54, 106, 84, 76, 13, 4); i.spark(98, 62, 10)
@icon('fireball', 'flame')
def _(i):
    i.glow(74, 54, 60); i.path(smooth([(14, 112), (30, 84), (28, 66), (46, 58), (52, 34), (80, 20), (106, 32), (110, 60), (96, 82), (72, 88), (62, 100), (46, 98), (34, 110)]), i.grad(i.mid, i.lo, -1, 1), 5); i.path(smooth([(34, 94), (44, 76), (50, 60), (60, 42), (82, 30), (100, 42), (100, 62), (86, 76), (66, 78), (52, 90)]), '#ffc24a', 0); i.dot(80, 52, 19, i.hi); i.dot(86, 47, 9, '#ffffff'); i.dot(24, 74, 4, i.mid); i.dot(58, 112, 4.500, i.mid); i.dot(104, 96, 3.500, '#ffc24a')
@icon('guard', 'melee')
def _(i): i.glow(64, 60, 58); s = 'M64 14Q84 26 106 26Q110 78 64 116Q18 78 22 26Q44 26 64 14Z'; i.path(s, i.mid, 6); i.path('M64 14V116Q18 78 22 26Q44 26 64 14Z', i.hi, 0); i.path(s, 'none', 6); i.path('M64 28Q78 36 93 37Q95 73 64 100Q33 73 35 37Q50 36 64 28Z', i.lo, 4); i.path('M52 50H76L80 76H48Z', '#ffd98a', 4); i.path('M46 50Q64 36 82 50Z', i.b0, 4); i.path('M46 76H82V83H46Z', i.b0, 4); i.dot(64, 64, 8, '#fff8dc')
@icon('charge', 'melee')
def _(i):
    i.glow(78, 58, 56); [i.line(f'M{a} {y}H{b}', i.hi, w, .7) for a, b, y, w in ((8, 36, 40, 5), (4, 28, 64, 6), (10, 38, 88, 5))]
    for x, c in ((32, i.lo), (54, i.mid)): i.path(f'M{x} 26H{x + 20}L{x + 44} 64L{x + 20} 102H{x}L{x + 22} 64Z', c, 5)
    i.path(poly([pt(r, a, 104, 64) for a, r in zip(range(0, 360, 30), (30, 11, 21, 11) * 3)]), '#ffe08a', 4.5); i.dot(104, 64, 7.500, '#fff')
@icon('pierce', 'range')
def _(i):
    i.glow(70, 58, 58); r = (45, 64, 64); E = [(38, 90, 25), (64, 64, 22), (88, 40, 18)]; ring = lambda x, y, q, c, w, half: i.path(f'M{f(x - q)} {y}a{q} {f(q * .42)} 0 0 {half} {2 * q} 0', 'none', w, c, rot=(45, x, y))
    for x, y, q in E: ring(x, y, q, INK, 11, 1); ring(x, y, q, i.lo, 5.5, 1)
    d = 'M64 -4L79 25L69.500 23V118L64 128L58.500 118V23L49 25Z'; i.path(d, i.mid, 5, rot=r); i.path('M64 -4L64 126L58.500 118V23L49 25Z', i.hi, 0, rot=r); i.path(d, 'none', 5, rot=r)
    for x, y, q in E: ring(x, y, q, INK, 11, 0); ring(x, y, q, i.hi, 5.5, 0)
    i.spark(108, 62, 10); i.spark(58, 22, 9)
@icon('roll', 'range')
def _(i):
    i.glow(64, 62, 58); T = [(6, 100), (22, 101), (40, 99)] + arc(31, 165, -158, 17, 64, 58) + [(88, 99), (98, 100)]; i.path(taper(T, 4, 17), i.grad(i.mid, i.hi, 1, 0), 5); i.path(poly([(94, 80), (122, 100), (94, 119)]), i.hi, 5)
    i.dot(64, 58, 14, i.lo, 4.5); i.path(smooth([(54, 54), (60, 47), (70, 49), (74, 57), (68, 60), (60, 59)]), i.mid, 0); i.line('M54 62Q64 70 75 62', i.hi, 3); [i.line(f'M{a} {y}H{b}', i.hi, 4, .6) for a, b, y in ((10, 26, 82), (4, 18, 68), (52, 78, 114))]; i.spark(106, 32, 10); i.spark(24, 30, 8)
def flake(i, cx, cy, r, w):
    for k in range(6):
        a = 60 * k; d = poly([(cx, cy), pt(r, a, cx, cy)], False)
        for t, l in ((.52, .30), (.78, .20)): x, y = pt(r * t, a, cx, cy); d += poly([pt(r * l, a - 52, x, y), (x, y), pt(r * l, a + 52, x, y)], False)
        yield d
@icon('frostfield', 'frost')
def _(i): i.glow(64, 52, 54); i.path('M8 100a56 19 0 1 0 112 0a56 19 0 1 0 -112 0', i.lo, 5); i.path('M20 98a44 13 0 1 0 88 0a44 13 0 1 0 -88 0', i.mid, 0); i.path('M34 97a30 7.500 0 1 0 60 0a30 7.500 0 1 0 -60 0', i.hi, 0, a=.8); F = list(flake(i, 64, 50, 39, 1)); [i.line(d, INK, 13) for d in F]; [i.line(d, i.hi, 5.500) for d in F]; i.dot(64, 50, 6, i.mid); [crystal(i, x, y, x + dx, y - h, 11, 4) for x, y, dx, h in ((20, 104, -4, 24), (108, 104, 4, 24), (36, 112, -2, 17), (92, 112, 2, 17))]
@icon('stabilize', 'holy')
def _(i):
    i.glow(64, 66, 56); r = (22, 64, 64); i.path('M47 32H81V92Q81 112 64 112Q47 112 47 92Z', '#eaf7ff', 5, rot=r); i.path('M50 60Q57 54 64 60T78 60V92Q78 108 64 108Q50 108 50 92Z', i.grad('#9df0b8', '#3fbf86'), 0, rot=r); i.path('M47 32H81V92Q81 112 64 112Q47 112 47 92Z', 'none', 5, rot=r); i.path('M42 20H86V34H42Z', i.lo, 5, rot=r); i.path('M54 8H74V20H54Z', i.mid, 5, rot=r); i.line('M54 42V84', '#ffffff', 5, .85) if 0 else i.path('M53.500 42V86', 'none', 4.500, '#ffffff', .85, rot=r); i.path('M58 66H70V75H79V87H70V96H58V87H49V75H58Z', '#ffffff', 4, rot=r); i.spark(102, 34, 12); i.spark(22, 92, 9)
@icon('firewall', 'flame')
def _(i): i.glow(64, 76, 60); flame(i, 30, 104, 62, 42, .02); flame(i, 98, 104, 66, 42, -.04); flame(i, 64, 110, 92, 52); i.path('M8 104Q64 94 120 104L116 118Q64 108 12 118Z', '#4a1a2c', 5); [i.dot(x, y, r, '#ffc24a') for x, y, r in ((46, 24, 3), (88, 22, 3.500), (18, 34, 2.500), (110, 28, 2.500))]
@icon('detonate', 'flame')
def _(i): i.glow(64, 64, 62); R = (60, 30, 48, 27, 56, 29, 46, 28, 59, 30, 47, 27, 55, 29, 49, 28); i.path(poly([pt(r, 22.5 * k + 8) for k, r in enumerate(R)]), i.grad(i.mid, i.lo), 5); i.path(poly([pt(r * .70, 22.5 * k + 8) for k, r in enumerate(R)]), '#ffc24a', 0); i.path(poly([pt(r * .44, 22.5 * k + 8) for k, r in enumerate(R)]), i.hi, 0); i.dot(64, 64, 11, '#ffffff')
@icon('chain', 'nature')
def _(i):
    i.glow(64, 64, 58); bolt(i, [(18, 30), (46, 42), (38, 62), (66, 64)], 9); bolt(i, [(66, 64), (92, 50), (84, 34), (110, 20)], 9); bolt(i, [(66, 64), (80, 82), (68, 92), (98, 110)], 9)
    for x, y, r in ((18, 30, 9), (66, 64, 13), (110, 20, 9), (98, 110, 10)): i.dot(x, y, r, i.mid, 5); i.dot(x - r * .2, y - r * .2, r * .5, '#ffffff')
    i.spark(32, 94, 9); i.spark(112, 76, 7)
@icon('gust', 'nature')
def _(i):
    i.glow(64, 60, 56)
    for y, x0, x1, r, d, w in ((44, 12, 76, 17, 1, 11), (68, 6, 92, 16, -1, 13), (90, 22, 66, 13, -1, 10)): n = 12; T = [(x0 + (x1 - x0) * k / 7, y + 2.5 * math.sin(k * .9)) for k in range(8)] + [(x1 + r * math.sin(math.radians(a)), y - d * r + d * r * math.cos(math.radians(a))) for a in range(28, 290, 24)]; i.path(taper(T, 3, w * .55, w * 1.5), i.grad(i.mid, i.hi, 1, 0), 4.5)
    i.path(smooth([(98, 92), (112, 86), (116, 98), (106, 106)]), i.mid, 4); i.line('M100 102L113 90', i.lo, 2.500)
@icon('thorns', 'nature')
def _(i):
    i.glow(64, 64, 58)
    def vine(T, w0, w1, side, step=3):
        i.path(taper(T, w0, w1), i.grad(i.mid, i.lo), 5)
        for k in range(2, len(T) - 2, step): (x0, y0), (x, y), (x2, y2) = T[k - 1], T[k], T[k + 1]; l = math.hypot(x2 - x0, y2 - y0) or 1; ux, uy = (x2 - x0) / l, (y2 - y0) / l; nx, ny = -uy * side, ux * side; w = (w0 + (w1 - w0) * k / len(T)) * .30; i.path(poly([(x - ux * 7 + nx * w, y - uy * 7 + ny * w), (x + nx * (w + 17) + ux * 7, y + ny * (w + 17) + uy * 7), (x + ux * 7 + nx * w, y + uy * 7 + ny * w)]), i.hi, 4); side = -side
    vine([(34 - 14 * math.sin(k * .42), 122 - 6.2 * k) for k in range(17)], 17, 5, 1); vine([(94 + 14 * math.sin(k * .42), 122 - 6.2 * k) for k in range(17)], 17, 5, -1); vine([(64 + 9 * math.sin(k * .60), 128 - 6.4 * k) for k in range(18)], 21, 5, 1)
@icon('steam', 'nature')
def _(i):
    i.glow(64, 64, 60, '#ffffff', .5); C = [(64, 26, 17), (94, 38, 16), (104, 66, 16), (92, 94, 17), (64, 104, 17), (36, 94, 17), (24, 66, 16), (34, 38, 16)]
    [i.dot(x, y, r, i.hi, 9) for x, y, r in C]; [i.dot(x, y, r, '#dff3ee') for x, y, r in C]; [i.dot(x + (64 - x) * .18, y + (64 - y) * .18, r * .80, '#ffffff') for x, y, r in C]; i.dot(64, 65, 25, '#f2fffb'); i.path(poly([pt(r, a, 64, 65) for a, r in zip(range(0, 360, 30), (30, 15) * 6)]), i.mid, 4.5); i.dot(64, 65, 11, '#ffffff'); [i.line(poly([pt(51, a, 64, 65), pt(61, a, 64, 65)], False), i.hi, 5) for a in range(22, 360, 45)]
@icon('miasma', 'nature')
def _(i): i.glow(64, 70, 58, '#9be86a'); i.path(smooth([(16, 90), (12, 70), (28, 58), (32, 38), (56, 30), (74, 38), (94, 34), (106, 52), (118, 68), (112, 90), (92, 102), (64, 98), (38, 104)]), i.grad('#a8e86a', '#2f8a4a'), 5); i.path(smooth([(30, 78), (38, 58), (54, 46), (74, 52), (92, 50), (100, 66), (88, 76), (62, 70), (44, 84)]), '#d6f59a', 0, a=.75); i.path('M46 62Q46 42 65 42Q84 42 84 62Q84 72 77 76V86H53V76Q46 72 46 62Z', '#f2ffe0', 4.500); i.dot(57, 63, 6.500, INK); i.dot(73, 63, 6.500, INK); i.path('M65 69L61 75H69Z', INK, 0); i.line('M61 80V86M69 80V86', INK, 3); [(i.dot(x, y, r, '#c6f27a', 4), i.dot(x - r * .3, y - r * .3, r * .3, '#fff')) for x, y, r in ((28, 28, 8), (102, 20, 6), (48, 16, 5), (116, 112, 5))]
@icon('lance', 'dark')
def _(i): i.glow(72, 56, 58); [i.path(taper(T, 2, 3, 15), i.lo, 0, a=.85) for T in ([(8, 96), (30, 78), (46, 82), (70, 56)], [(30, 122), (44, 98), (62, 94), (84, 66)])]; r = (45, 64, 64); i.path('M64 -8Q72 20 84 38L71 46L69 122Q64 132 59 122L57 46L44 38Q56 20 64 -8Z', i.mid, 5, rot=r); i.path('M64 -8V126Q61 127 59 122L57 46L44 38Q56 20 64 -8Z', i.hi, 0, rot=r); i.path('M64 -8Q72 20 84 38L71 46L69 122Q64 132 59 122L57 46L44 38Q56 20 64 -8Z', 'none', 5, rot=r); i.path('M64 14L70 32L64 40L58 32Z', '#ff5c8a', 3.5, rot=r); i.spark(36, 36, 9); i.spark(104, 88, 8)
@icon('collapse', 'dark')
def _(i):
    i.glow(64, 64, 62)
    for a in (0, 120, 240): i.path(taper([pt(58 - 2.1 * k, a + 11 * k) for k in range(18)], 2, 4, 21), i.grad(i.hi, i.lo, 1, 1), 4)
    i.dot(64, 64, 25, i.hi, 5); i.dot(64, 64, 20, '#07030f'); i.path(smooth(arc(17, 200, 330, 8) + arc(12, 325, 205, 8)), i.mid, 0, a=.8)
    for a in (55, 175, 295): x, y = pt(53, a); i.path(poly([pt(9, a + 180, x, y), pt(8, a + 52, x, y), pt(8, a - 52, x, y)]), '#ff8fc0', 3.5)
@icon('ray', 'holy')
def _(i): i.glow(64, 82, 66); [i.path(poly([pt(36, a - 5.5, 64, 88), pt(r, a, 64, 88), pt(36, a + 5.5, 64, 88)]), i.mid, 4) for a, r in zip(range(-84, 85, 24), (52, 62, 74, 0, 0, 74, 62, 52)) if r]; i.path('M50 84L44 2H84L78 84Z', i.grad('#ffffff', i.mid), 5); i.path('M58 84L56 2H72L70 84Z', '#ffffff', 0); i.path('M30 92a34 34 0 0 1 68 0Z', i.mid, 5); i.path('M40 92a24 24 0 0 1 48 0Z', i.hi, 0); i.path('M10 92H118V102H10Z', i.lo, 5); [i.line(f'M{a} {y}H{b}', i.mid, 4, .8) for a, b, y in ((26, 102, 112), (42, 86, 121))]
@icon('sanctuary', 'holy')
def _(i): i.glow(64, 58, 60); i.path('M10 102a54 17 0 1 0 108 0a54 17 0 1 0 -108 0', 'none', 11, INK); i.path('M10 102a54 17 0 1 0 108 0a54 17 0 1 0 -108 0', 'none', 5, i.mid); i.path('M28 102a36 10.500 0 1 0 72 0a36 10.500 0 1 0 -72 0', i.hi, 0, a=.45); i.path('M60 70H68V104H60Z', '#4b4470', 5); i.path('M50 102H78V110H50Z', '#4b4470', 5); i.path('M46 34H82L76 72H52Z', i.hi, 5); i.path('M64 34H82L76 72H64Z', i.mid, 0); i.path('M46 34H82L76 72H52Z', 'none', 5); i.path('M40 35Q64 10 88 35Z', '#4b4470', 5); i.dot(64, 54, 8.500, '#ffffff'); i.path('M44 9a20 6 0 1 0 40 0a20 6 0 1 0 -40 0', 'none', 4.500, i.mid); [i.spark(x, y, r) for x, y, r in ((22, 44, 11), (106, 44, 11), (30, 76, 7), (98, 76, 7))]
@icon('meteor', 'flame')
def _(i): i.glow(54, 76, 62); i.path(smooth([(112, 4), (98, 30), (106, 38), (90, 60), (94, 74), (76, 98), (44, 112), (18, 92), (20, 62), (42, 42), (58, 40), (70, 22), (82, 26)]), i.grad(i.mid, i.lo, -1, 1), 5); i.path(smooth([(96, 22), (86, 42), (80, 62), (72, 86), (44, 100), (28, 86), (32, 64), (54, 52), (70, 40)]), '#ffc24a', 0); i.path(poly([(28, 72), (42, 58), (60, 58), (72, 72), (70, 90), (56, 102), (38, 100), (26, 88)]), '#6b4a58', 5); i.path(poly([(34, 74), (44, 64), (56, 64), (50, 76), (38, 84)]), '#a27a80', 0); i.dot(58, 84, 5, '#3f2a3c'); i.dot(44, 90, 3.500, '#3f2a3c'); i.line('M52 70L60 76L58 82', '#ffb03d', 3)
@icon('frostnova', 'frost')
def _(i): i.glow(64, 64, 60); i.path('M24 64a40 40 0 1 0 80 0a40 40 0 1 0 -80 0', 'none', 10, INK); i.path('M24 64a40 40 0 1 0 80 0a40 40 0 1 0 -80 0', 'none', 4.500, i.lo); [crystal(i, *pt(15, a), *pt(r, a), w, 4.5) for a, r, w in [(45 * k, 60 if k % 2 == 0 else 50, 19 if k % 2 == 0 else 15) for k in (1, 3, 5, 7, 0, 2, 4, 6)]]; i.dot(64, 64, 14, i.hi, 5); i.dot(60, 60, 5, '#fff')
@icon('whirl', 'melee')
def _(i):
    i.glow(64, 64, 58)
    for a in (0, 120, 240): i.path(smooth(arc(55, a + 2, a + 70, 8) + arc(40, a + 62, a + 8, 8)), i.hi, 0, a=.35)
    for a in (0, 120, 240): q = lambda r, b: pt(r, a + b); i.path('M%s %sQ%s %s %s %sQ%s %s %s %sQ%s %s %s %sZ' % tuple(f(v) for v in (*q(13, -50), *q(44, -34), *q(60, 24), *q(40, 2), *q(25, 32), *q(17, 20), *q(13, -50))), i.mid, 5); i.path('M%s %sQ%s %s %s %sQ%s %s %s %sZ' % tuple(f(v) for v in (*q(17, -44), *q(42, -30), *q(56, 20), *q(38, -8), *q(17, -44))), i.hi, 0)
    i.dot(64, 64, 12, '#ffd27a', 5); i.dot(61, 61, 4.500, '#fff')
@icon('volley', 'range')
def _(i): i.glow(64, 60, 58); i.path('M14 106a50 14 0 1 0 100 0a50 14 0 1 0 -100 0', i.lo, 5); i.path('M30 105a34 8 0 1 0 68 0a34 8 0 1 0 -68 0', i.mid, 0); [(i.line(f'M{x + 7} {y - 50 * k}V{y - 30 * k}', i.hi, 3.5, .6), rivet(i, x, y, 188, k)) for x, y, k in ((34, 50, .78), (94, 46, .78), (64, 76, 1.05))]; [i.line(poly([pt(13, a, 64, 104), pt(23, a, 64, 104)], False), i.hi, 4) for a in (-64, -32, 32, 64)]
@icon('jump', 'range')
def _(i):
    i.mid, i.lo, i.hi = '#8fe6c8', '#3f9c8a', '#f2fff6'; i.b0, i.b1 = '#16203c', '#2f5c6c'; i.glow(66, 54, 56); i.path(taper(arc(50, -74, 52, 16, 58, 86), 4, 13), i.mid, 4.5); x, y = pt(50, 63, 58, 86); i.path(poly([pt(19, 155, x, y), pt(17, 32, x, y), pt(17, 272, x, y)]), i.mid, 4.5)
    i.path('M42 44H66L68 70Q86 74 94 84Q98 90 94 96H42Q36 70 42 44Z', '#a4623f', 5); i.path('M46 48H54L54 84H44Q42 66 46 48Z', '#d08a58', 0); i.path('M38 40H70V52H38Z', '#ffe0a8', 5); i.path('M36 94H97V104H36Z', '#4a3040', 5); [i.path(smooth([(40, 62 + 9 * k), (24, 52 + 10 * k), (6 + 5 * k, 50 + 12 * k), (16 + 4 * k, 62 + 10 * k), (30, 72 + 8 * k)]), i.hi, 4) for k in (0, 1, 2)]; [i.line(f'M{a} {h}H{b}', i.hi, 4, .7) for a, b, h in ((44, 62, 116), (70, 98, 116))]
if __name__ == '__main__':
    out = os.path.abspath(sys.argv[1]); os.makedirs(out, exist_ok=True)
    for n, (k, fn) in D.items(): i = Icon(k); fn(i); open(f'{out}/{n}.svg', 'w', encoding='utf-8').write(i.svg())
    h = smooth([(64, 112), (22, 72), (14, 44), (32, 22), (54, 26), (64, 42), (74, 26), (96, 22), (114, 44), (106, 72)]); open(f'{out}/heart.svg', 'w', encoding='utf-8').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><path d="{h}" fill="#ff6f93" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/><path d="{smooth([(30, 52), (34, 36), (46, 36), (42, 50)])}" fill="#ffd6e2"/></svg>\n')      # 摸貓時飄出的愛心
    print(len(D), 'icons')
