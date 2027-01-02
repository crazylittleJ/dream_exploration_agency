"""四位 DreamLinker：與小潔同一套臉型與筆觸。  python agents.py OUT_DIR [Vanguard Ranger Cryomancer Pyromancer]"""
import sys
from gamekit import *
from hair import clump, surf, z2e, CR, cap_piece, bangs, sidelocks, halfup, sheet, TIP, BOTH
from head import on_face
pi, sin = np.pi, np.sin
out = os.path.abspath(sys.argv[1]); os.makedirs(out, exist_ok=True)
HS, H0 = .92, A(0, .014, .930)
def hm(v): return (np.asarray(v, float) - H0) * HS + H0
def hp(p): return Piece(hm(p.v), p.f, p.n, p.m, **p.at)
SH, EL, WR, HD = A(.105, .010, .835), A(.190, .010, .705), A(.255, -.020, .600), A(.285, -.036, .545)
HIP, KN, AN = A(.058, .012, .44), A(.064, .004, .25), A(.066, .016, .075)
M_ = A(-1, 1, 1)
BONES = {'root': ((0, 0, 0), (0, .1, 0), None), 'hips': ((0, .012, .46), (0, .012, .54), 'root'), 'spine': ((0, .012, .54), (0, .012, .66), 'hips'), 'chest': ((0, .012, .66), (0, .012, .88), 'spine'),
         'neck': ((0, .014, .88), (0, .014, .93), 'chest'), 'head': ((0, .014, .93), (0, .014, 1.45), 'neck'), 'hair_sway': (hm((0, .16, 1.20)), hm((0, .22, .90)), 'head')}
for s, n in ((1, 'L'), (-1, 'R')):
    k = A(s, 1, 1)
    BONES |= {f'upper_arm.{n}': (SH * k, EL * k, 'chest'), f'forearm.{n}': (EL * k, WR * k, f'upper_arm.{n}'), f'hand.{n}': (WR * k, HD * k, f'forearm.{n}'),
              f'thigh.{n}': (HIP * k, KN * k, 'hips'), f'shin.{n}': (KN * k, AN * k, f'thigh.{n}'), f'foot.{n}': (AN * k, A(.068, -.09, .02) * k, f'shin.{n}'),
              f'tail.{n}': (A(.055, .09, .46) * k, A(.075, .13, .16) * k, 'hips')}
GRIP = (WR + HD) / 2 * M_ + A(0, -.012, -.012)
BONES['weapon'] = (GRIP, GRIP + A(0, -.1, 0), 'hand.R')

# ------------------------------------------------------------------ body
def TX(z): return prof(z, [(.46, .104), (.54, .100), (.60, .098), (.68, .106), (.77, .118), (.83, .114), (.865, .088), (.890, .060), (.92, .050)])
def TY(z): return prof(z, [(.46, .082), (.54, .079), (.60, .078), (.68, .083), (.77, .088), (.83, .080), (.865, .064), (.890, .052), (.92, .047)])
def column(z): h = sstep(.56, .48, z); c = sstep(.60, .70, z); return {'hips': h, 'spine': np.maximum(1 - h - c, 0), 'chest': c}
def along(v, pts):
    """0..1 position of every vertex along a polyline"""
    P = np.asarray(pts, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; best = np.full(len(v), 1e9); t = np.zeros(len(v))
    for i in range(len(P) - 1):
        d = P[i + 1] - P[i]; u = np.clip(((v - P[i]) @ d) / (d @ d), 0, 1); e = np.linalg.norm(v - P[i] - u[:, None] * d, axis=1); m = e < best; best[m] = e[m]; t[m] = (L[i] + u[m] * (L[i + 1] - L[i])) / L[-1]
    return t
def torso(m, mat, z0=.50, z1=.905, off=0., outline=.004):
    z = np.linspace(z0, z1, 12); p = loft(z, TX(z) + off, TY(z) + off, n=44, mat=0); m.add(p, mat, column(p.v[:, 2]), outline)
def panel(z0, z1, a0, a1, off, th=.004, R=12, C=9, sh=0., taper=None):
    """curved sheet lying on the chest between two angles; taper(r) scales the angles"""
    G = []
    for r in np.linspace(0, 1, R):
        z = lerp(z1, z0, r); a = np.radians(np.linspace(a0, a1, C) * (taper(r) if taper else 1)); s, c = np.sin(a), np.cos(a); k = (np.abs(s) ** 2.3 + np.abs(c) ** 2.3) ** (-1 / 2.3)
        G.append(np.stack([(TX(z) + off) * s * k, .012 - (TY(z) + off) * c * k, np.full(C, z)], -1))
    return sheet(np.array(G), th, (sh, -.6))
def legs(m, mat, r=1.):
    def f(p):
        q = np.abs(p[..., :1]); p = np.concatenate([q, p[..., 1:]], -1); return smin(ell(p, (0, .012, .475), (.100, .079, .070)), smin(cap(p, HIP + A(0, 0, -.01), KN, .056 * r, .048 * r), cap(p, KN, AN + A(0, 0, .02), .048 * r, .043 * r), .02), .035)
    p = solid(f, (-.15, -.10, .05), (.15, .12, .56), .013); z = p.v[:, 2]; L = sstep(-.02, .02, p.v[:, 0]); h = sstep(.38, .47, z); s = sstep(.285, .215, z); t = np.maximum(1 - h - s, 0)
    m.add(p, mat, {'hips': h, 'thigh.L': t * L, 'thigh.R': t * (1 - L), 'shin.L': s * L, 'shin.R': s * (1 - L)}, .004)
def boots(m, mat, sole, top=.19, r=.050):
    def f(p): return smax(smin(cap(p, (.066, .018, top), (.067, .016, .05), r, .046), ell(p, (.069, -.036, .040), (.046, .084, .042)), .03), .012 - p[..., 2], .008)
    for n, k in (('L', A(1, 1, 1)), ('R', M_)):
        p = solid(f, (0, -.14, 0), (.14, .09, top + .07), .011); z = p.v[:, 2]; q = p if n == 'L' else p.mirrored(); w = sstep(.10, .06, z); m.add(q, mat, {f'foot.{n}': w, f'shin.{n}': 1 - w}, .0038)
        z = np.array([0., .004, .018, .022]); b = loft(z, [.046, .049, .049, .046], [.082, .086, .086, .082], .069, -.028, n=24, k=2.2); b = b if n == 'L' else b.mirrored(); m.add(b, sole, f'foot.{n}', .0035)
def sleeves(m, mat, r0=.050, r1=.046, r2=.046, end=1., cuff=None):
    C = [A(.070, .012, .838), A(.108, .011, .828), EL, lerp(EL, WR, end)]
    for n, k in (('L', A(1, 1, 1)), ('R', M_)):
        p = tube(C, [(0, r0 * .86), (.22, r0), (.55, r1), (1, r2)], 26, 16); t = along(p.v, [C[0], C[1], EL, WR]); q = p if n == 'L' else p.mirrored(); c = sstep(.24, .06, t); f = sstep(.50, .66, t); m.add(q, mat, {'chest': c, f'upper_arm.{n}': np.maximum(1 - c - f, 0), f'forearm.{n}': f}, .004)
        if cuff: a, b = lerp(EL, WR, end - .22), lerp(EL, WR, end + .02); p = tube([a, (a + b) / 2, b], r2 * 1.13, 8, 16); m.add(p if n == 'L' else p.mirrored(), cuff, f'forearm.{n}', .0035)
def hands(m, mat='Skin'):
    d = norm(HD - WR)
    def f(p): return smin(smin(cap(p, WR - d * .02, WR + d * .02, .024, .027), ell(p, WR + d * .045 + A(0, -.006, 0), (.030, .036, .032)), .02), cap(p, WR + A(-.008, -.022, -.012), WR + d * .05 + A(-.014, -.036, .0), .013, .011), .012)
    for n in 'LR': p = solid(f, WR - .075, WR + A(.08, .05, .05), .008); m.add(p if n == 'L' else p.mirrored(), mat, f'hand.{n}', .0032)
def coat_skirt(m, mat, hem=.15, top=.62, open_=16., flare=.055, lining=None, off=.010):
    R, C = 16, 46; G = []
    for r in np.linspace(0, 1, R):
        z = lerp(top, hem, r); a = np.radians(np.linspace(open_ + 7 * r, 360 - open_ - 7 * r, C)); s, c = np.sin(a), np.cos(a); k = (np.abs(s) ** 2.2 + np.abs(c) ** 2.2) ** (-1 / 2.2); w = off + flare * r ** 1.2 + .010 * r * np.sin(a * 7); zz = max(z, .47)
        G.append(np.stack([(TX(zz) + w) * s * k, .012 - (TY(zz) + w * .95) * c * k, np.full(C, z)], -1))
    G = np.array(G); p = sheet(G, .006, (0., -.9)); v = p.v; z = v[:, 2]; w = sstep(.50, .22, z); L = sstep(-.03, .03, v[:, 0]); b = sstep(-.02, .07, v[:, 1]); h = 1 - w * .9; f = w * .9 * (1 - b) * .8; t = w * .9 * b; h = h + w * .9 * (1 - b) * .2
    if lining: half = len(p.f) // 2; p.m = [0 if (A(0, .012, 0) - v[list(q)].mean(0))[:2] @ np.cross(v[q[1]] - v[q[0]], v[q[2]] - v[q[0]])[:2] < 0 else 1 for q in p.f]
    m.add(p, [mat] + ([lining] if lining else []), {'hips': h, 'thigh.L': f * L, 'thigh.R': f * (1 - L), 'tail.L': t * L, 'tail.R': t * (1 - L)}, .004)
def collar(m, mat, z0=.865, z1=.985, r0=.088, r1=.112, gap=34, lean=.01):
    G = []
    for r in np.linspace(0, 1, 7):
        a = np.radians(np.linspace(gap + 10 * r, 360 - gap - 10 * r, 30)); rr = lerp(r0, r1, r ** .8); dip = .030 * r * np.cos(a) ; G.append(np.stack([rr * np.sin(a), .014 + lean * r - rr * .86 * np.cos(a), lerp(z0, z1, r) - np.maximum(dip, 0)], -1))
    m.add(sheet(np.array(G), .008, (0., -.5)), mat, 'chest', .0038)
def belt(m, mat, z=.560, h=.022, off=.012, buckle=None):
    z_ = np.array([z - h, z - h * .9, z + h * .9, z + h]); p = loft(z_, TX(z_) + off - A(.004, 0, 0, .004), TY(z_) + off - A(.004, 0, 0, .004), n=44); m.add(p, mat, column(p.v[:, 2]), .0035)
    if buckle: m.add(rbox((0, .012 - TY(z) - off - .003, z), (.022, .006, .019), .004), buckle, column(np.full(26 * 4, z)) if 0 else 'hips', .003)
# ------------------------------------------------------------------ head
def build_face(m, hue, sat=1., val=1., eye=(.0455, .0490), iris=(.0346, .0455), brow=0., worry=0.):
    head.EB, head.EC = eye; head.IRX, head.IRZ = iris; head.build(); img = next(n.image for n in bpy.data.materials['Iris'].node_tree.nodes if n.type == 'TEX_IMAGE'); tint_iris(img, hue, sat, val)
    b = REC['Brows']; d = brow * (b['keys']['BrowSerious'] - b['p'].v) + worry * (b['keys']['BrowWorry'] - b['p'].v); b['p'].v = b['p'].v + d; b['keys'] = {k: v + d for k, v in b['keys'].items()}
    for n in list(REC):
        if n == 'Neck': z = REC[n]['p'].v[:, 2]; w = sstep(.90, .955, z); m.add_rec(n, {'chest': 1 - w, 'head': w}, lambda v: v * A(1, 1, 1))
        else: m.add_rec(n, 'head', hm)
    return [img, None]
def hair_parts(m, L, outline=.0038, sway=None):
    outline *= .38                                          # every lock has its own hull; full ink would turn the hair black at game distance
    p = hp(join(L)); z = (p.v[:, 2] - H0[2]) / HS + H0[2]; w = np.zeros(len(z)) if sway is None else sway(p.v, z)
    for lo, hi, mats, o in ((0, 0, ['Hair'], outline), (1, 2, ['HairGloss', 'HairLine'], 0)):
        if max(p.m) < lo: continue
        from hair import split
        q = split(p, lambda i: lo <= i <= hi); q.m = [i - lo for i in q.m]; ids = sorted({v for i, f in enumerate(p.f) if lo <= p.m[i] <= hi for v in f}); m.add(q, mats, {'head': 1 - w[ids], 'hair_sway': w[ids]}, o)
def scalp(m): hair_parts(m, [cap_piece()], .0042)
def nape(tip, kick, w=.046, lo=100, hi=260, n=11, seed=3, gloss=True):
    r = np.random.default_rng(seed); L = []
    for a in np.linspace(lo, hi, n):
        j = r.uniform(-1, 1); k = kick * r.uniform(.3, 1); L.append(clump([(lerp(a, 180, .3), 52, .002), (a, 22, .012), (a + j * 2, 0, .016), (a + j * 4, z2e(lerp(1.245, tip, .55)), .014 + .010 * k), (a + j * 7, z2e(tip + .016 * j), .004 + .036 * k)], w, .016, n=34, hl=33 + 2 * j if gloss else None, lines=[(.2, .7, -.3, -.2), (.45, .95, .3, .1)]))
    return L
def glasses(m, mat, r=(.058, .050)):
    for s in (1, -1):
        th = np.linspace(0, 2 * pi, 27); x = s * (head.EX + .002) + r[0] * np.cos(th); z = head.EZ - .002 + r[1] * np.sin(th); P = on_face(x, z, .018); P[:, 1] = lerp(P[:, 1], P[:, 1].mean(), .65) - .004; m.add(hp(tube(P, .0042, 30, 6, caps=False)), mat, 'head', .0022)
        a = on_face(np.array([s * (head.EX + .002 + r[0])]), np.array([head.EZ + .006]), .016)[0]; m.add(hp(tube([a, a + A(s * .012, .06, .002), A(s * .222, .02, 1.125)], .0038, 10, 6)), mat, 'head', .002)
    a, b = on_face(np.array([-.045, .045]), np.array([head.EZ + .004] * 2), .020); m.add(hp(tube([a, (a + b) / 2 + A(0, -.006, .008), b], .0038, 10, 6)), mat, 'head', .002)

# ------------------------------------------------------------------ actions (24 fps)
def actions(r, S):
    """S: weapon angles per situation"""
    W = lambda k: {'weapon': S.get(k, S['carry'])}; s = sin
    stance = {'upper_arm.L': (-4, 19, 0), 'forearm.L': (-28, 0, -8), 'upper_arm.R': (-6, -17, 0), 'forearm.R': (-34, 0, 8), 'thigh.L': (-5, 3, 0), 'thigh.R': (5, -3, 0), 'shin.L': (8, 0, 0), 'shin.R': (6, 0, 0), 'chest': (2, 0, 0), **W('carry')}
    stance = add_pose(stance, S.get('stance', {}))
    def idle(t): a = 2 * pi * t; return add_pose(stance, {'chest': (1.2 * s(a), 0, 0), 'head': (-.8 * s(a - .5), 0, 1.5 * s(a)), 'upper_arm.L': (1.5 * s(a), 1.5 * s(a), 0), 'upper_arm.R': (1.5 * s(a), -1.5 * s(a), 0), 'hips@': (0, 0, .004 * s(a)), 'hair_sway': (2 * s(a - 1), 0, 0), 'tail.L': (2 * s(a), 0, 0), 'tail.R': (2 * s(a + .4), 0, 0)})
    def run(t):
        a = 2 * pi * t; L = lambda q: {'t': (-40 * s(q) - 6, 0, 0), 'k': (14 + 62 * max(0, math.cos(q)) ** 1.2, 0, 0), 'f': (-10 + 18 * s(q + 2.6), 0, 0)}; l, q = L(a), L(a + pi)
        return add_pose(stance, {'thigh.L': l['t'], 'shin.L': l['k'], 'foot.L': l['f'], 'thigh.R': q['t'], 'shin.R': q['k'], 'foot.R': q['f'], 'hips@': (0, 0, .020 * math.cos(2 * a) - .012), 'hips': (4, 0, 7 * s(a)), 'spine': (8, 0, -5 * s(a)), 'chest': (3, 0, -7 * s(a)), 'head': (-10, 0, 5 * s(a)),
                                 'upper_arm.L': (34 * s(a), 0, 0), 'forearm.L': (-30, 0, 0), 'upper_arm.R': (-24 * s(a), 0, 0), 'forearm.R': (-16, 0, 0), 'hair_sway': (16 + 7 * math.cos(2 * a), 0, 5 * s(a)), 'tail.L': (20 + 9 * math.cos(2 * a), 0, 4 * s(a)), 'tail.R': (20 - 9 * math.cos(2 * a), 0, 4 * s(a))})
    def swing(t, d=1):
        wind = {**stance, 'chest': (0, 0, -42 * d), 'spine': (0, 0, -14 * d), 'head': (0, 0, 44 * d), 'upper_arm.R': (0, 52, -28 if d > 0 else 120), 'forearm.R': (0, 0, 22), 'weapon': (0, 0, -62), 'thigh.R': (16, 0, 0), 'thigh.L': (-16, 0, 0)}
        end = {**stance, 'chest': (8, 0, 40 * d), 'spine': (5, 0, 12 * d), 'head': (-4, 0, -42 * d), 'upper_arm.R': (0, 44, 128 if d > 0 else -18), 'forearm.R': (0, 0, 10), 'weapon': (0, 0, -80), 'thigh.R': (-20, 0, 0), 'thigh.L': (18, 0, 0), 'hips@': (0, -.05, -.03)}
        return keyed(t, (0, stance), (.22, wind), (.50, end), (.68, end), (1, stance))
    def shoot(t):
        aim = {**stance, 'upper_arm.R': (-74, 0, 27), 'forearm.R': (-4, 0, 0), 'upper_arm.L': (-64, 0, -34), 'forearm.L': (-26, 0, -14), 'chest': (0, 0, -6), **W('aim')}; rec = add_pose(aim, {'upper_arm.R': (-9, 0, 0), 'chest': (-7, 0, -4), 'spine': (-3, 0, 0), 'head': (4, 0, 0)}); return keyed(t, (0, aim), (.16, rec), (.5, aim), (.8, aim), (1, stance))
    def cast(t):
        up = {**stance, 'upper_arm.R': (-30, 30, -14), 'forearm.R': (-62, 0, 0), 'chest': (-7, 0, -22), 'head': (4, 0, 20), **W('wind'), 'upper_arm.L': (-34, 0, -10)}; go = {**stance, 'upper_arm.R': (-80, 0, 30), 'forearm.R': (4, 0, 0), 'chest': (8, 0, 16), 'spine': (5, 0, 6), 'head': (-6, 0, -18), 'upper_arm.L': (24, 10, 0), 'hips@': (0, -.03, -.02), 'thigh.L': (-18, 0, 0), 'thigh.R': (16, 0, 0), **W('aim')}; return keyed(t, (0, stance), (.26, up), (.46, go), (.70, go), (1, stance))
    def raise_(t):
        lo = {**stance, 'spine': (10, 0, 0), 'chest': (8, 0, 0), 'hips@': (0, 0, -.07), 'thigh.L': (-26, 0, 0), 'thigh.R': (-26, 0, 0), 'shin.L': (48, 0, 0), 'shin.R': (48, 0, 0), 'foot.L': (-22, 0, 0), 'foot.R': (-22, 0, 0)}; hi = {**stance, 'upper_arm.R': (-158, 0, 12), 'forearm.R': (-8, 0, 0), 'upper_arm.L': (-142, 0, -14), 'forearm.L': (-10, 0, 0), 'chest': (-9, 0, 0), 'head': (-12, 0, 0), 'hips@': (0, 0, .03), 'foot.L': (20, 0, 0), 'foot.R': (20, 0, 0), **W('up')}; return keyed(t, (0, stance), (.24, lo), (.50, hi), (.76, hi), (1, stance))
    def dash(t):
        p = {**stance, 'spine': (24, 0, 0), 'chest': (16, 0, 0), 'head': (-30, 0, 0), 'hips@': (0, 0, -.10), 'hips': (16, 0, 0), 'thigh.L': (-72, 0, 0), 'shin.L': (70, 0, 0), 'thigh.R': (28, 0, 0), 'shin.R': (26, 0, 0), 'upper_arm.L': (52, 14, 0), 'upper_arm.R': (52, -14, 0), 'hair_sway': (44, 0, 0), 'tail.L': (46, 0, 0), 'tail.R': (46, 0, 0)}; return keyed(t, (0, p), (.65, p), (1, stance))
    def jump(t):
        arms = {'upper_arm.L': (-34, 46, 0), 'forearm.L': (-34, 0, 0), 'upper_arm.R': (-20, -46, 0), 'forearm.R': (-34, 0, 0)}; crouch = {**stance, 'hips@': (0, 0, -.09), 'spine': (14, 0, 0), 'chest': (8, 0, 0), 'head': (-16, 0, 0), 'thigh.L': (-46, 0, 0), 'shin.L': (78, 0, 0), 'thigh.R': (-46, 0, 0), 'shin.R': (78, 0, 0), 'foot.L': (-28, 0, 0), 'foot.R': (-28, 0, 0), 'upper_arm.L': (38, 12, 0), 'upper_arm.R': (38, -12, 0)}
        off = {**stance, **arms, 'spine': (10, 0, 0), 'head': (-10, 0, 0), 'thigh.L': (-62, 0, 0), 'shin.L': (64, 0, 0), 'thigh.R': (24, 0, 0), 'shin.R': (18, 0, 0), 'foot.R': (34, 0, 0), 'hair_sway': (26, 0, 0), 'tail.L': (30, 0, 0), 'tail.R': (30, 0, 0)}; tuck = {**stance, **arms, 'spine': (12, 0, 0), 'chest': (6, 0, 0), 'head': (-14, 0, 0), 'thigh.L': (-70, 3, 0), 'shin.L': (86, 0, 0), 'thigh.R': (-38, -3, 0), 'shin.R': (80, 0, 0), 'foot.L': (16, 0, 0), 'foot.R': (20, 0, 0), 'hair_sway': (-14, 0, 0), 'tail.L': (-16, 0, 0), 'tail.R': (-16, 0, 0)}
        reach = {**stance, **arms, 'head': (4, 0, 0), 'thigh.L': (-30, 0, 0), 'shin.L': (16, 0, 0), 'thigh.R': (-4, 0, 0), 'shin.R': (14, 0, 0), 'foot.L': (12, 0, 0), 'foot.R': (16, 0, 0), 'hair_sway': (-30, 0, 0), 'tail.L': (-26, 0, 0), 'tail.R': (-26, 0, 0)}; return keyed(t, (0, crouch), (.16, off), (.48, tuck), (.80, reach), (.94, crouch), (1, stance))
    lie = {**stance, 'root': (0, 84, 0), 'root@': (0, 0, .115), 'hips': (8, 0, 0), 'spine': (16, 0, 0), 'chest': (10, 0, 0), 'head': (14, 0, 0), 'thigh.L': (-46, 0, 0), 'shin.L': (62, 0, 0), 'thigh.R': (-22, 0, 0), 'shin.R': (36, 0, 0), 'upper_arm.L': (-50, 0, 0), 'upper_arm.R': (-70, 0, 0)}
    kneel = {**stance, 'hips@': (0, .02, -.20), 'thigh.L': (-58, 0, 0), 'shin.L': (112, 0, 0), 'thigh.R': (-20, 0, 0), 'shin.R': (100, 0, 0), 'spine': (20, 0, 0), 'chest': (12, 0, 0), 'head': (18, 0, 0)}
    def down(t): return keyed(t, (0, stance), (.45, kneel), (1, lie))
    def help_(t): a = 2 * pi * t; return add_pose({**kneel, 'head': (-4, 0, 0), 'upper_arm.L': (-58, 0, -12), 'forearm.L': (-18, 0, 0), 'upper_arm.R': (-54, 0, 12), 'forearm.R': (-18, 0, 0)}, {'upper_arm.L': (7 * s(a), 0, 0), 'upper_arm.R': (7 * s(a + 1.6), 0, 0), 'chest': (2 * s(a), 0, 0)})
    def guard(t): a = 2 * pi * t; return add_pose({**stance, 'hips@': (0, 0, -.05), 'thigh.L': (-34, 4, 0), 'shin.L': (42, 0, 0), 'thigh.R': (16, -4, 0), 'shin.R': (32, 0, 0), 'spine': (10, 0, 10), 'upper_arm.L': (-72, 0, -24), 'forearm.L': (-46, 0, -38), 'head': (-6, 0, -8)}, {'chest': (1.5 * s(a), 0, 0)})
    def cheer(t): a = 2 * pi * t; return add_pose({**stance, 'upper_arm.R': (-150, 0, 8), 'forearm.R': (-14, 0, 0), 'upper_arm.L': (-8, 34, 0), 'forearm.L': (-70, 0, -30), 'head': (-8, 0, 0), **W('up')}, {'hips@': (0, 0, .022 * abs(s(a))), 'upper_arm.R': (8 * s(2 * a), 0, 0), 'shin.L': (10 * abs(s(a)), 0, 0)})
    for n, N, f in (('Idle', 48, idle), ('Run', 15, run), ('Swing', 13, swing), ('SwingBack', 13, lambda t: swing(t, -1)), ('Shoot', 9, shoot), ('Cast', 13, cast), ('Raise', 18, raise_), ('Dash', 8, dash), ('Jump', 11, jump), ('Down', 14, down), ('Help', 24, help_), ('Guard', 24, guard), ('Cheer', 24, cheer)): action(r, n, N, f)
    r.animation_data.action = bpy.data.actions['Idle']

# ------------------------------------------------------------------ the four
SKIN = [('Skin', 'FFEDE0', 'F6CDBB', .30), ('SkinFace', 'FFEDE0', 'F6CDBB', .30)]
def hair_tone(l, s, gl, gs, line, brow): paint('Hair', l, s); paint('HairGloss', gl, gs, .44); paint('HairLine', line); paint('Brow', brow)
def vanguard(m):
    eyes = build_face(m, .58, .55, .9, eye=(.0330, .0360), iris=(.0320, .0390), brow=.75); hair_tone('2C2F3B', '1B1D27', '4C5266', '343849', '0F1016', '1E2029')
    paint('Skin', 'F7DCC6', 'E2B49A', .30); paint('SkinFace', 'F7DCC6', 'E2B49A', .30)
    paint('Coat', '3D4964', '27304A'); paint('Lining', '8A3B3F', '5E2530'); paint('Knit', '6F7688', '4F5568'); paint('Pants', '33363F', '23252D'); paint('Leather', '5B4036', '3E2A26'); paint('Brass', 'E2B65A', 'A87B34'); paint('Steel', 'DCE6F4', '8EA2C4', .55); paint('Edge', '9FE0FF', thr=1.); paint('Stubble', 'DDBDA8', 'C79C86', .30)
    scalp(m); L = []; r = np.random.default_rng(5)
    for a in (-58, -42, -27, -12, 3, 18, 33, 47, 60): j = r.uniform(-1, 1); L.append(clump([(a, 30 + 5 * (abs(a) < 20), .003), (a * .96, 52, .034 + .006 * j), (a * .72 + 2, 82, .036), (180 - a * .62, 66, .026), (180 - a * .8, 38, .016)], .037, .014, prof=[(0, .55), (.2, 1), (.6, .95), (1, .3)], n=34, hl=70 + 3 * j, lines=[(.05, .7, -.3, -.3), (.2, .9, .3, .2)]))
    for s in (-1, 1):
        for e0, w in ((30, .046), (15, .046), (0, .040)): L.append(clump([(s * 60, e0, .002), (s * 84, e0 + 2, .006), (s * 118, e0 - 5, .008), (s * 150, e0 - 12, .006)], w, .007, prof=BOTH, n=30, lines=[(.1, .9, .2, .1)]))
        L.append(clump([(s * 72, 14, .004), (s * 71, -4, .008), (s * 71, z2e(1.13), .003), (s * 70, z2e(1.085), -.004)], .018, .008, n=22))
    L += nape(1.085, .25, .044, 112, 248, 9); L.append(clump([(10, 48, .010), (4, 34, .034), (-5, 14, .030), (-9, 0, .016)], .016, .008, n=24)); hair_parts(m, L)
    K = 11; U, V = np.meshgrid(np.linspace(-1, 1, K), np.linspace(-1, 1, 7)); q = np.sqrt(np.maximum(1 - V ** 2, 0)); P = on_face((U * .040 * (.35 + .65 * q)).ravel(), (.974 + V * .016).ravel(), .0012); m.add(hp(Piece(P, grid_faces(7, K), np.tile(A(0, -1, -.3), (len(P), 1)))), 'Stubble', 'head', 0)
    torso(m, 'Knit'); legs(m, 'Pants', 1.05); boots(m, 'Leather', 'Pants', .20, .054); hands(m)
    z = np.linspace(.56, .90, 12)
    G = loft(z, TX(z) + .016, TY(z) + .016, a0=26, a1=334, n=56); m.add(sheet(G, .008, (0., -.5)), 'Coat', column(np.tile(np.repeat(z, G.shape[1]), 2)) if 0 else column(sheet(G, .008, (0., -.5)).v[:, 2]), .0042)
    coat_skirt(m, 'Coat', .15, .60, 20, .058, 'Lining', .016); sleeves(m, 'Coat', .060, .054, .054, .96, 'Coat'); collar(m, 'Coat', .862, 1.000, .092, .128, 38); belt(m, 'Leather', .572, .020, .022, 'Brass')
    for s in (1, -1): m.add(rbox((s * .118, .008, .868), (.040, .046, .012), .008, [A(1, 0, -.35 * s), A(0, 1, 0), A(.35 * s, 0, 1)]), 'Brass', {'chest': .6, f'upper_arm.{"L" if s > 0 else "R"}': .4}, .0035)
    g = GRIP; f = A(0, -1, 0); up = A(0, 0, 1)
    m.add(prism([(.10, -.040), (.66, -.036), (.80, 0), (.66, .036), (.10, .040)], .012, g, (f, up, A(1, 0, 0))), 'Steel', 'weapon', .0042); m.add(prism([(.13, -.010), (.64, -.009), (.70, 0), (.64, .009), (.13, .010)], .0145, g, (f, up, A(1, 0, 0))), 'Edge', 'weapon', 0)
    m.add(rbox(g + f * .088, (.018, .016, .078), .008), 'Brass', 'weapon', .0035); m.add(tube([g - f * .07, g, g + f * .08], .014, 8, 10), 'Leather', 'weapon', .003); m.add(solid(lambda p: ell(p, g - f * .085, (.022, .022, .022)), g - .12, g + .12, .012), 'Brass', 'weapon', .003)
    return eyes, {'carry': (38, 0, -18), 'aim': (70, 0, -25), 'wind': (40, 0, 0), 'up': (60, 0, 0), 'stance': {'upper_arm.R': (0, 8, 0), 'thigh.L': (-4, 4, 0), 'thigh.R': (4, -4, 0)}}
def ranger(m):
    eyes = build_face(m, .36, .8, 1.15, eye=(.0430, .0460), iris=(.0340, .0440), brow=.25); hair_tone('9A5B36', '6E3B26', 'C98A55', '9A6038', '3C1E14', '6B3A24')
    paint('Jacket', 'E0A03C', 'B06F28'); paint('Shirt', 'F4F1EA', 'C9C4CC'); paint('Pants', '5A6350', '3F4740'); paint('Boot', '6A4630', '472E24'); paint('Strap', '43352F', '2C2322'); paint('Metal', 'B9C0CC', '7C8596', .55); paint('Dark', '3A3F4D', '262A36'); paint('Lens', '8FF0E0', '3FA9A8', .6); paint('Coil', 'FFE06A', thr=1.); paint('Glove', '4C3A34', '32262A')
    scalp(m); hair_parts(m, bangs() + sidelocks() + halfup()); tl = []
    for a, w, k in ((180, .050, 0), (168, .040, .5), (192, .040, .4), (174, .034, 1), (186, .034, .9)): tl.append(clump([(a, 14, .012), (a, 15, .072), (a + (a - 180) * .3, -6, .116), (a + (a - 180) * .8, z2e(1.09), .112), (a + (a - 180), z2e(.97 - .03 * k), .086 - .03 * k)], w, .030, prof=[(0, .35), (.18, .8), (.5, 1), (.8, .7), (1, .02)], n=40, hl=None, lines=[(.15, .9, -.3, -.1), (.2, .85, .3, .2)]))
    hair_parts(m, tl, .0042, lambda v, z: sstep(1.28, 1.05, z)); c = surf(np.array([180.]), np.array([14.]), np.array([.022]))[0][0]; m.add(hp(solid(lambda p: ell(p, c, (.040, .030, .034)), c - .07, c + .07, .012)), 'Jacket', 'head', .0035)
    a = np.linspace(-180, 180, 49); P, _ = surf(a, 47 - 32 * (1 - np.cos(np.radians(a))) / 2, np.full(49, .030)); m.add(hp(tube(P, .010, 60, 8, caps=False)), 'Strap', 'head', .003)
    for s in (1, -1): c, n = surf(np.array([s * 19.]), np.array([47.]), np.array([.030])); c, n = c[0], n[0]; m.add(hp(lathe([(.020, -.01), (.048, -.008), (.050, .012), (.046, .020), (.040, .021)], c, n, 24)), 'Metal', 'head', .0035); m.add(hp(lathe([(.020, .016), (.039, .018), (.030, .026), (.012, .029)], c, n, 20)), 'Lens', 'head', 0)
    torso(m, 'Shirt'); legs(m, 'Pants', 1.06); boots(m, 'Boot', 'Strap', .17, .053); hands(m, 'Glove'); z = np.linspace(.545, .895, 12); G = loft(z, TX(z) + .016 + .010 * sstep(.62, .55, z), TY(z) + .016 + .010 * sstep(.62, .55, z), a0=24, a1=336, n=56); p = sheet(G, .009, (0., -.5)); m.add(p, 'Jacket', column(p.v[:, 2]), .0042)
    sleeves(m, 'Jacket', .056, .050, .052, .90, 'Strap'); collar(m, 'Strap', .868, .945, .086, .108, 36); belt(m, 'Strap', .530, .018, .014, 'Metal'); m.add(tube([A(.10, -.085, .86), A(.0, -.108, .74), A(-.10, -.095, .60)], .011, 16, 8), 'Strap', column(tube([A(.10, -.085, .86), A(.0, -.108, .74), A(-.10, -.095, .60)], .011, 16, 8).v[:, 2]), .003)
    for s in (1, -1): m.add(rbox((s * .118, .01, .40), (.022, .040, .042), .008), 'Pants', {'hips': .4, f'thigh.{"L" if s > 0 else "R"}': .6}, .0035)
    m.add(rbox((-.125, .0, .50), (.020, .036, .040), .008), 'Strap', 'hips', .0035); g = GRIP; f = A(0, -1, 0)
    m.add(rbox(g + f * .07 + A(0, 0, .045), (.026, .13, .034), .010), 'Dark', 'weapon', .004); m.add(tube([g + f * .18 + A(0, 0, .050), g + f * .27 + A(0, 0, .050), g + f * .36 + A(0, 0, .050)], [(0, .020), (.7, .020), (.72, .027), (1, .027)], 12, 12), 'Metal', 'weapon', .0038); m.add(rbox(g + A(0, 0, -.006), (.014, .020, .040), .007), 'Strap', 'weapon', .003)
    for k in (.10, .135, .17): m.add(lathe([(.020, -.006), (.034, -.005), (.034, .005), (.020, .006)], g + f * (k + .10) + A(0, 0, .050), f, 16), 'Coil', 'weapon', 0)
    m.add(tube([g + f * .00 + A(0, 0, .092), g + f * .11 + A(0, 0, .092)], .013, 8, 10), 'Jacket', 'weapon', .003)
    return eyes, {'carry': (30, 0, -6), 'aim': (78, 0, -24), 'wind': (60, 0, 0), 'up': (70, 0, 0)}
def cryomancer(m):
    eyes = build_face(m, .54, .75, 1.35, eye=(.0400, .0430), iris=(.0335, .0420), brow=-.1, worry=.15); hair_tone('DDE3EE', 'A9B4CC', 'FFFFFF', 'CDD6E8', '707C98', '8D98B2')
    paint('Coat', 'F7F8FC', 'BFC8DE', .5); paint('Shirt', '8FB6DC', '628AB8'); paint('Tie', '2F4A7C', '1F3156'); paint('Pants', '4A556E', '333C52'); paint('Shoe', '3A3A48', '26262F'); paint('Frame', '2E3A58'); paint('Rod', 'C9CFDC', '8791A8', .55); paint('Ice', 'D2F6FF', '6CC6EE', .58); paint('IceCore', 'BDF4FF', thr=1.); paint('Blue', '4F8FD0', '33659C')
    scalp(m); L = []
    for c in bangs(): L.append(c.mirrored())
    L += nape(1.045, 1., .046, 96, 264, 12, 8) + nape(1.02, .5, .036, 104, 256, 10, 21, False); r = np.random.default_rng(4)
    for s in (-1, 1): L.append(clump([CR, (s * 76, 58, .010), (s * 68, 26, .020), (s * 65, 0, .020), (s * 66, z2e(1.12), .016), (s * 72, z2e(1.050), .022)], .034, .013, n=36, hl=33, lines=[(.2, .8, -.2, 0)])); L.append(clump([(s * 92, 40, .006), (s * 92, 12, .020), (s * 94, -8, .024), (s * 100, z2e(1.10), .040)], .034, .013, n=30))
    for a, e, t in ((20, 66, 62), (-30, 70, 40), (150, 60, 78), (200, 66, 60)): L.append(clump([(a, e, .004), (a + 18, e - 4, .030), (a + 34, e - 14, .046)], .016, .008, n=18))
    hair_parts(m, [Piece(q.v, q.f, q.n, q.m, **q.at) for q in L]); glasses(m, 'Frame'); torso(m, 'Shirt'); legs(m, 'Pants'); boots(m, 'Shoe', 'Shoe', .10, .047); hands(m)
    m.add(panel(.60, .875, -13, 13, .004, taper=lambda r: .35 + .75 * r), 'Tie', column(panel(.60, .875, -13, 13, .004).v[:, 2]), .0032); z = np.linspace(.56, .895, 12); G = loft(z, TX(z) + .015, TY(z) + .015, a0=30, a1=330, n=56); p = sheet(G, .007, (0., -.5)); m.add(p, 'Coat', column(p.v[:, 2]), .0042)
    coat_skirt(m, 'Coat', .22, .60, 24, .050, None, .015); sleeves(m, 'Coat', .056, .051, .054, .97, None); collar(m, 'Coat', .868, .930, .084, .104, 40)
    m.add(tube([A(.055, -.082, .875), A(.070, -.118, .80), A(.045, -.124, .72), A(.0, -.126, .69)], .0062, 20, 8), 'Shoe', column(np.full(len(tube([A(.055, -.082, .875), A(.070, -.118, .80), A(.045, -.124, .72), A(.0, -.126, .69)], .0062, 20, 8).v), .75)), .0025); m.add(tube([A(-.055, -.082, .875), A(-.068, -.116, .81), A(-.040, -.124, .73), A(.0, -.126, .69)], .0062, 20, 8), 'Shoe', 'chest', .0025); m.add(lathe([(.006, -.006), (.019, -.005), (.019, .006), (.006, .007)], A(0, -.130, .684), A(0, -1, 0), 16), 'Rod', 'chest', .003)
    m.add(rbox((.078, -.083, .505), (.034, .010, .030), .006), 'Coat', 'hips', .003); m.add(tube([A(.070, -.098, .51), A(.070, -.098, .555)], .006, 6, 6), 'Blue', 'hips', .002); g = GRIP; f = A(0, -1, 0)
    m.add(tube([g - f * .30, g, g + f * .40], .0125, 12, 10), 'Rod', 'weapon', .0035); m.add(lathe([(.014, 0), (.030, .01), (.022, .03)], g + f * .38, f, 16), 'Blue', 'weapon', .003)
    for d, l, w in ((A(0, 0, 0), .24, .050), (A(0, 0, .55), .15, .032), (A(.48, 0, -.28), .14, .030), (A(-.48, 0, -.28), .14, .030)): ax = norm(f + d); m.add(lathe([(.004, 0), (w * .8, l * .30), (w, l * .42), (.002, l)], g + f * .39 + d * .03, ax, 6) if 0 else prism([(0, -.006), (l * .35, -w), (l, 0), (l * .35, w), (0, .006)], w * .62, g + f * .39 + d * .03, (ax, norm(np.cross(ax, A(.2, .3, 1))), np.cross(ax, norm(np.cross(ax, A(.2, .3, 1)))))), 'Ice', 'weapon', .0036)
    m.add(solid(lambda p: ell(p, g + f * .46, (.020, .05, .020)), g + f * .46 - .07, g + f * .46 + .07, .012), 'IceCore', 'weapon', 0)
    return eyes, {'carry': (-38, 0, -8), 'aim': (40, 0, -24), 'wind': (10, 0, 0), 'up': (60, 0, 0), 'stance': {'forearm.R': (-14, 0, 0)}}
def pyromancer(m):
    eyes = build_face(m, .06, 1.2, 1.2, eye=(.0420, .0455), iris=(.0340, .0440), brow=.35); hair_tone('4B3454', '33223C', '7A5688', '573D63', '1C1022', '3A2743')
    paint('Robe', '513A68', '37264B'); paint('Trim', 'F08A3C', 'B9582A'); paint('Under', '2E2436', '1F1826'); paint('Cloth', 'EFE3D2', 'C2AFA8'); paint('Hat', '473260', '2F2145'); paint('Wood', '8A5A3A', '5E3A2A'); paint('Brass', 'E8BC62', 'AC7E38'); paint('Bristle', 'FFB04A', 'F0662C', .55); paint('Flame', 'FFD27A', thr=1.); paint('Boot', '5A3A34', '3C2628')
    scalp(m); hair_parts(m, bangs() + sidelocks()); L = []; r = np.random.default_rng(9)
    for a in np.linspace(98, 262, 13): j = r.uniform(-1, 1); L.append(clump([(lerp(a, 180, .3), 50, .002), (a, 20, .014), (a + j, z2e(1.16), .022), (a + 4 * j, z2e(1.00), .034), (lerp(a, 180, .10) + 6 * j, z2e(.84), .038 + .012 * j), (lerp(a, 180, .18) + 8 * j, z2e(.66 + .03 * j), .022 + .020 * r.uniform(-1, 1))], .050, .020, prof=[(0, .5), (.2, .95), (.6, 1), (.85, .7), (1, .02)], n=46, hl=33 + j, lines=[(.15, .9, -.35, -.1), (.3, .85, .3, .2)]))
    hair_parts(m, L, .0042, lambda v, z: .95 * sstep(1.12, .86, z))
    T = Euler((math.radians(-15), 0, math.radians(0))).to_matrix(); T = np.array(T); c0 = A(0, .020, 1.345); put = lambda p: Piece(hm((p.v - c0) @ T.T + c0), p.f, None if p.n is None else p.n @ T.T, p.m, **p.at); th = np.linspace(0, 2 * pi, 49)[:-1]; G = []
    for q in np.linspace(0, 1, 8): rr = lerp(.235, .455, q); G.append(np.stack([rr * np.sin(th), .03 - rr * np.cos(th) * 1.0, 1.345 + .030 * q * np.cos(2 * th) - .050 * q ** 2 + .012 * q * np.sin(3 * th)], -1))
    G = np.array(G); G = np.concatenate([G, G[:, :1]], 1); m.add(put(sheet(G, .010, (0., -.7))), 'Hat', 'head', .0045); z = np.linspace(0, 1, 16); rr = interp(z, [(0, .262), (.12, .250), (.35, .180), (.62, .105), (.85, .050), (1, .012)]); m.add(put(loft(1.340 + .50 * z - .05 * z ** 3, rr, rr, .05 * z ** 2 + .07 * sstep(.6, 1, z), .03 + .10 * z ** 2, n=30, k=2)), 'Hat', 'head', .0045)
    zb = np.array([1.352, 1.356, 1.412, 1.416]); m.add(put(loft(zb, [.262, .268, .242, .236], [.262, .268, .242, .236], 0, .032, n=36, k=2)), 'Trim', 'head', .0035); m.add(put(rbox((0, -.232, 1.385), (.034, .012, .030), .006)), 'Brass', 'head', .003)
    torso(m, 'Robe', off=.010); legs(m, 'Under'); boots(m, 'Boot', 'Under', .17, .050); hands(m); coat_skirt(m, 'Robe', .17, .61, 30, .075, 'Trim', .014); coat_skirt(m, 'Under', .30, .60, 1, .030, None, .004)
    sleeves(m, 'Robe', .054, .050, .070, .92, 'Trim'); belt(m, 'Trim', .588, .024, .018, 'Brass'); z = np.linspace(.800, .915, 7); p = loft(z, [.142, .140, .134, .122, .104, .084, .066], [.112, .110, .104, .094, .082, .068, .058], n=44); w = sstep(.06, .13, np.abs(p.v[:, 0])) * sstep(.88, .80, p.v[:, 2]) * .35; m.add(p, 'Under', {'chest': 1 - w, 'upper_arm.L': w * (p.v[:, 0] > 0), 'upper_arm.R': w * (p.v[:, 0] < 0)}, .004); m.add(tube([A(-.05, -.082, .885), A(0, -.100, .862), A(.05, -.082, .885)], .012, 12, 8), 'Trim', 'chest', .003)
    m.add(rbox((.12, .0, .50), (.022, .042, .046), .009), 'Wood', 'hips', .0035); g = GRIP; f = A(0, -1, 0)
    m.add(tube([g - f * .46, g, g + f * .34], [(0, .010), (.5, .016), (1, .018)], 16, 10), 'Wood', 'weapon', .0036); m.add(lathe([(.018, 0), (.032, .01), (.034, .07), (.028, .085)], g + f * .32, f, 18), 'Brass', 'weapon', .0036); m.add(lathe([(.030, 0), (.050, .05), (.052, .10), (.030, .17), (.004, .24)], g + f * .395, f, 20), 'Bristle', 'weapon', .0040); m.add(lathe([(.020, 0), (.038, .03), (.026, .09), (.003, .15)], g + f * .50, f, 16), 'Flame', 'weapon', 0) if 0 else None
    return eyes, {'carry': (-52, 0, -10), 'aim': (34, 0, -24), 'wind': (0, 0, 0), 'up': (56, 0, 0), 'stance': {'forearm.R': (-16, 0, 0)}}
ALL = {'Vanguard': vanguard, 'Ranger': ranger, 'Cryomancer': cryomancer, 'Pyromancer': pyromancer}
for who in sys.argv[2:] or ALL:
    begin(grid=.42, quads=.26); hair.rng = np.random.default_rng(11); hair.materials(); m = Model(who, BONES); eyes, S = ALL[who](m)
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    arm = m.armature(); actions(arm, S); m.save(out, arm, ('blink', 'mouth_open', 'mouth_smile'), eyes)
sys.stdout.flush(); os._exit(0)
