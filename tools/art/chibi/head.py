"""Face, eyes, lashes, brows, mouth, ears, neck."""
from kit import *
from mathutils.geometry import delaunay_2d_cdt

HC = A(0, .02, 1.16)                       # star centre of the head
EX, EZ = .101, 1.120                       # eye centre (x mirrored)
MZ = 1.014                                 # mouth height
CHIN = .952

def head(p):
    d = ell(p, (0, .035, 1.245), (.203, .215, .215))                    # skull
    d = smin(d, ell(p, (0, -.030, 1.100), (.182, .158, .132)), .10)     # face mass
    for s in (-1, 1):
        d = smin(d, ell(p, (s * .080, -.080, 1.066), (.082, .078, .068)), .07)   # soft cheeks
    d = smin(d, ell(p, (0, -.100, .990), (.062, .058, .032)), .085)     # small chin
    d = smin(d, ell(p, (0, -.1835, 1.060), (.0080, .0125, .0075)), .018)  # button nose
    return d

def face_y(x, z):
    """front surface depth of the head along the view axis"""
    x = np.asarray(x, float); z = np.asarray(z, float); lo = np.full(x.shape, -.40); hi = np.full(x.shape, .03)
    for _ in range(34):
        m = (lo + hi) / 2; ins = head(np.stack([x, m, z], -1)) < 0
        hi = np.where(ins, m, hi); lo = np.where(ins, lo, m)
    return hi
def on_face(x, z, off=0.):
    """(x, z) drawn on the front view  ->  3-D point floating `off` above the skin"""
    p = np.stack([x, face_y(x, z), z], -1)
    n = grad(head, p, 2e-3)
    off = np.asarray(off, float)
    return p + n * (off[..., None] if off.ndim else off)

# ------------------------------------------------ eye outline (local u: inner -> outer, v: up)
EA, EB, EC = .0470, .0455, .0490
def lid(th):
    c, s = np.cos(th), np.sin(th)
    u = EA * np.sign(c) * np.abs(c) ** .86
    v = np.where(s > 0, EB, EC) * np.sign(s) * np.abs(s) ** np.where(s > 0, .80, .92)
    u = u - .004 * np.where(s < 0, np.abs(s), 0) * 1.0          # lower lid leans inwards
    return u, v - .05 * u
def upper(u):   # upper lid height at u
    u = np.clip(u, -EA, EA)
    c = np.clip(np.abs(u) / EA, 0, 1) ** (1 / .86); return EB * np.maximum(1 - c * c, 0) ** .40 - .05 * u
def closed(u, kind):
    q = u / .05
    return (-.030 + .013 * q * q - .003 * q) if kind == 'Blink' else (-.001 - .022 * q * q - .001 * q)
def W(u, v, side): return side * (EX + u), EZ + v

def normals_face(p):
    n = grad(head, p, 3e-3)
    e = norm((p - A(0, .05, 1.13)) / A(.20, .24, .22) ** 2)
    w = (sstep(.06, -.06, p[:, 1]) * .72)[:, None]
    return norm(n * (1 - w) + e * w)

def build_face():
    NR, K = lod(9, 5), lod(72, 32)
    th = np.linspace(0, 2 * pi, K, endpoint=False)
    u, v = lid(th)
    t = np.stack([np.roll(u, -1) - np.roll(u, 1), np.roll(v, -1) - np.roll(v, 1)], -1); t /= np.linalg.norm(t, axis=1, keepdims=True)
    nx, nz = t[:, 1], -t[:, 0]
    dd = .030 * (np.arange(NR) / (NR - 1)) ** 1.25
    rings = {}
    for side in (1, -1):
        rings[side] = [W(u + nx * d, v + nz * d, side) for d in dd]
    # azimuthal map of the whole head; eye rings are embedded in it
    def to_q(p):
        d = norm(p - HC); rho = np.arccos(np.clip(-d[:, 1], -1, 1)); a = np.arctan2(d[:, 2], d[:, 0]); return np.stack([rho * np.cos(a), rho * np.sin(a)], -1)
    def from_q(q):
        rho = np.linalg.norm(q, axis=1); a = np.arctan2(q[:, 1], q[:, 0])
        d = np.stack([np.sin(rho) * np.cos(a), -np.cos(rho), np.sin(rho) * np.sin(a)], -1)
        lo = np.full(len(q), .02); hi = np.full(len(q), .6)
        for _ in range(36):
            m = (lo + hi) / 2; ins = head(HC + d * m[:, None]) < 0; lo = np.where(ins, m, lo); hi = np.where(ins, hi, m)
        return HC + d * lo[:, None]
    pts = []
    def lattice(h, r0, r1):
        R = int(r1 / h) + 2; L = []
        for i in range(-R, R + 1):
            for j in range(-R, R + 1):
                x = (j + .5 * (i % 2)) * h; y = i * h * .866
                if r0 <= math.hypot(x, y) < r1: L.append((x, y))
        return L
    k_ = LEVEL['grid'] ** -.75
    pts = np.array(lattice(.024 * k_, 0, 1.18) + lattice(.040 * k_, 1.20, 1.95) + lattice(.085 * k_, 1.98, 2.75))
    from matplotlib.path import Path as MP
    outer, rim3, allring = {}, {}, {}
    for s in (1, -1):
        P = [on_face(x, z) for x, z in rings[s]]; allring[s] = P
        outer[s] = to_q(P[-1])
        c = outer[s].mean(0); grown = c + (outer[s] - c) * 1.10
        pts = pts[~MP(grown).contains_points(pts)]
    n0 = len(pts)
    V2 = np.concatenate([pts, outer[1], outer[-1]])
    edges = [(n0 + o + i, n0 + o + (i + 1) % K) for o in (0, K) for i in range(K)]
    vo, eo, fo, *_ = delaunay_2d_cdt([Vector(p) for p in V2], edges, [], 0, 1e-7)
    vo = np.array([p[:] for p in vo]); assert len(vo) == len(V2), (len(vo), len(V2))
    F = []
    hull = {s: MP(outer[s]) for s in outer}
    for f in fo:
        c = vo[list(f)].mean(0)
        if any(h.contains_point(c) for h in hull.values()): continue
        F.append(tuple(f))
    V3 = from_q(vo)
    for k, s in enumerate((1, -1)): V3[n0 + k * K:n0 + (k + 1) * K] = allring[s][-1]
    V3 = list(V3); disp = {k: [np.zeros(3)] * len(V3) for k in ('Blink', 'SmileEyes')}
    ringid = [(0, 0)] * len(V3)
    for k, s in enumerate((1, -1)):
        prev = np.arange(n0 + k * K, n0 + (k + 1) * K)
        for r in range(NR - 2, -2, -1):                         # r = -1 : rolled-in lid edge
            q = max(r, 0); x, z = rings[s][q]; base = allring[s][q]
            off = -.019 if r < 0 else 0.
            P = on_face(x, z, off) if off else base
            idx = np.arange(len(V3), len(V3) + K); V3 += list(P)
            for key in disp:
                f = (1 - dd[q] / dd[-1]) ** 1.6
                zc = EZ + closed(u, key); x2 = x; z2 = z + (zc - (EZ + v)) * f
                disp[key] += list(on_face(x2, z2, off) - P)
            for i in range(K):
                j = (i + 1) % K; f4 = (prev[i], idx[i], idx[j], prev[j])
                F.append(f4 if s > 0 else f4[::-1])
            ringid += [(s, r)] * K; prev = idx
    V3 = np.array(V3)
    # orientation check
    c = V3[list(F[0])];
    def outward(f):
        p = V3[list(f)]; return np.cross(p[1] - p[0], p[2] - p[0]) @ (p.mean(0) - HC) > 0
    if not outward(F[0]): F = [f if len(f) == 4 else f[::-1] for f in F]
    F = [f if (len(f) == 3 or outward(f)) else f[::-1] for f in F]
    n = normals_face(V3)
    x, z = V3[:, 0], V3[:, 2]
    bl = .68 * np.exp(-(((np.abs(x) - .118) / .036) ** 2 + ((z - 1.045) / .019) ** 2)) * (V3[:, 1] < 0)
    sh = -.9 * sstep(.62, .80, -n[:, 2]) * sstep(1.02, .985, z)        # underside of the jaw
    ow = sstep(-.17, -.08, V3[:, 1]) * (np.array([r[0] for r in ringid]) == 0)
    ow = np.maximum(np.where(z < 1.0, 1, ow), .12)
    p = Piece(V3, F, n, 0, blush=bl, sh=sh)
    keys = {k: V3 + np.array(d) for k, d in disp.items()}
    uv = np.stack([(x - SHU[0]) / SHU[2], (z - SHU[1]) / SHU[2]], -1); uv[V3[:, 1] > .03] = (.5, .02)
    return make('Face', p, ['SkinFace'], 'Head', owidth=ow, keys=keys, uv=uv, outline=.0040, omat='OutlineSkin')

# ------------------------------------------------ painted iris
def iris_image(n=1024):
    ss = np.linspace(-1, 1, n); X, Y = np.meshgrid(ss, ss)            # Y up (row 0 = bottom, Blender order)
    R = np.hypot(X, Y)
    def C(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
    def put(img, col, m): return img * (1 - m[..., None]) + C(col) * m[..., None]
    px = 2.5 / n
    img = np.ones((n, n, 3)) * C('33211d')
    t = sstep(.35, -.95, Y); img = img * (1 - t[..., None]) + C('6e4230') * t[..., None]      # warm glow pooling low
    glow = np.exp(-((X / .62) ** 2 + ((Y + .62) / .30) ** 2)); img = put(img, 'b07645', glow * .70)
    ang = np.arctan2(Y, X)
    ray = (.5 + .5 * np.cos(ang * 46 + 3 * np.sin(ang * 7))) ** 3 * sstep(.38, .60, R) * sstep(.93, .75, R) * sstep(.15, -.5, Y)
    img = put(img, 'd09a60', ray * .22)
    img = put(img, '1b1011', sstep(-.15, .55, Y) * .95)                                        # lash shadow on the iris
    img = put(img, '140c0d', sstep(.43 + 3 * px, .43 - 3 * px, np.hypot(X / .92, (Y - .03) / 1.0)))     # pupil
    img = put(img, '1a0f10', sstep(.86, .94, R))                                              # limbal ring
    def blob(cx, cy, a, b, rot=0.):
        c, s = math.cos(rot), math.sin(rot); x, y = X - cx, Y - cy; return np.hypot((x * c + y * s) / a, (-x * s + y * c) / b)
    e = .02
    img = put(img, 'fffdf8', sstep(1 + e * 2, 1 - e * 2, blob(-.33, .44, .235, .215, -.35)))   # main catch-light
    img = put(img, 'fff3e2', sstep(1.1, .9, blob(.34, -.38, .115, .10)) * .92)                 # small bounce light
    img = put(img, 'f6d9b4', sstep(1.15, .85, blob(.16, -.60, .055, .05)) * .7)
    a = np.ones((n, n, 4), np.float32); a[..., :3] = img
    im = bpy.data.images.new('Kiyone iris', n, n); im.pixels.foreach_set(a.ravel()); im.pack(); return im

IRX, IRZ = .0346, .0455
def build_eyes():
    obs = []
    # whites: a little larger than the opening, sunk behind the lids
    K, R = lod(48, 24), lod(8, 3)
    def white(side):
        th = np.linspace(0, 2 * pi, K, endpoint=False); u, v = lid(th); P, sh = [], []
        for r in range(R + 1):
            f = 1.22 * r / R; x, z = W(u * f, v * f, side)
            P.append(on_face(x, z, -.0155 - .004 * (1 - (r / R) ** 2))); sh.append(1.0 - (upper(np.clip(u * f, -EA, EA)) - v * f < .0155) * 0 - sstep(.030, .004, upper(np.clip(u * f, -.049, .049)) - v * f) * 1.0)
        V = np.concatenate(P); f = grid_faces(R + 1, K, wrap=True, flip=side > 0)
        return Piece(V, f, np.tile(A(0, -1, 0), (len(V), 1)), 0, sh=np.concatenate(sh) - .5)
    obs.append(make('Eye whites', join([white(1), white(-1)]), ['EyeWhite'], 'Head', outline=0))
    # iris discs
    def iris(side, dx=0., dz=0., sx=1., sz=1.):
        K, R = lod(48, 28), lod(6, 2); th = np.linspace(0, 2 * pi, K, endpoint=False); P, U = [], []
        for r in range(R + 1):
            f = r / R; a, b = f * np.cos(th), f * np.sin(th)
            x = side * (EX - .0015) + a * IRX * sx + dx; z = EZ - .0015 + b * IRZ * sz + dz
            P.append(on_face(x, z, -.0095 - .002 * (1 - f * f))); U.append(np.stack([a * .5 + .5, b * .5 + .5], -1))
        return np.concatenate(P), np.concatenate(U), grid_faces(R + 1, K, wrap=True, flip=True)
    def both(**k):
        a, b = iris(1, **k), iris(-1, **k); return np.concatenate([a[0], b[0]]), np.concatenate([a[1], b[1]]), a[2] + [tuple(i + len(a[0]) for i in q) for q in b[2]]
    V, U, F = both()
    keys = {'LookLeft': both(dx=.012)[0], 'LookRight': both(dx=-.012)[0], 'LookUp': both(dz=.011)[0], 'LookDown': both(dz=-.012)[0], 'PupilSmall': both(sx=.82, sz=.82)[0]}
    obs.append(make('Iris', Piece(V, F, np.tile(A(0, -1, 0), (len(V), 1))), ['Iris'], 'Head', outline=0, uv=U, keys=keys))
    return obs

def strip(c, wa, wb, rows=3):
    """2-D ribbon: centre polyline c (n,2), widths to either side"""
    t = np.gradient(c, axis=0); t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9); n = np.stack([-t[:, 1], t[:, 0]], -1)
    return np.stack([c + n * (wa * (1 - q) + wb * q)[:, None] for q in np.linspace(0, 1, rows)])

def build_lashes():
    N = lod(40, 20); t = np.linspace(0, 1, N)
    def lash(kind, side):
        if kind == 'open':
            th = np.linspace(rad(176), rad(-24), N); u, v = lid(th); c = np.stack([u, v], -1)
            th_ = interp(t, [(0, .0004), (.10, .0036), (.40, .0082), (.72, .0112), (.86, .0084), (1, .0002)])
            lo = -.0034 * np.sin(pi * np.clip(t, 0, 1)) ** .6
        else:
            u = np.linspace(-.049, .056, N); c = np.stack([u, closed(u, kind)], -1)
            th_ = interp(t, [(0, .0008), (.15, .0034), (.55, .0058), (.85, .0052), (1, .0006)]); lo = -th_ * .55
            th_ = th_ * .75
        s = strip(c, lo, th_, 4)                                        # rows x N x 2
        # outward normal check: for left-to-right curve normal points up
        x, z = W(s[..., 0], s[..., 1], side)
        up = np.linspace(0, 1, 4)[:, None] * .45 * (th_ - lo)[None] + .0016
        return on_face(x.ravel(), z.ravel(), np.broadcast_to(up, x.shape).ravel())
    def flick(kind, side, k):
        # three small outer lashes
        a0 = [(.0400, .0295, 26, .020), (.0470, .0155, 9, .022), (.0484, .0005, -8, .016)][k]
        if kind == 'Blink': a0 = [(.036, closed(.036, kind) + .001, -12, .014), (.047, closed(.047, kind), -6, .016), (.054, closed(.054, kind), 6, .012)][k]
        if kind == 'SmileEyes': a0 = [(.034, closed(.034, kind), 10, .012), (.045, closed(.045, kind), -4, .015), (.053, closed(.053, kind), -22, .012)][k]
        x0, z0, ang, L = a0; n = 7; q = np.linspace(0, 1, n); d = A(math.cos(rad(ang)), math.sin(rad(ang))); w = A(-d[1], d[0])
        c = A(x0, z0) - d * .004 + np.outer(q * (L + .004) * .62, d) + np.outer(.0032 * q * q, w)
        wid = .0042 * (1 - q) ** .8 + .0001
        pts = np.stack([c - w * wid[:, None], c + w * wid[:, None]]); x, z = W(pts[..., 0], pts[..., 1], side)
        return on_face(x.ravel(), z.ravel(), np.tile(.0045 + .005 * q, 2))
    def fold(kind, side):
        u = np.linspace(-.026, .040, 20); q = np.linspace(0, 1, 20)
        v = upper(np.clip(u, -.049, .049)) + .0175 - .004 * q if kind == 'open' else closed(u, kind) + (.040 if kind == 'Blink' else .034)
        s = strip(np.stack([u, v], -1), -.0011 * np.sin(pi * q) ** .6, .0011 * np.sin(pi * q) ** .6, 2); x, z = W(s[..., 0], s[..., 1], side)
        return on_face(x.ravel(), z.ravel(), .0012)
    def low(kind, side):
        th = np.linspace(rad(-34), rad(-104), 20); q = np.linspace(0, 1, 20); u, v = lid(th)
        if kind != 'open': v = closed(u, kind) - .001
        s = strip(np.stack([u, v], -1), -.0009 * np.sin(pi * q) ** .5, .0014 * np.sin(pi * q) ** .5, 2); x, z = W(s[..., 0], s[..., 1], side)
        return on_face(x.ravel(), z.ravel(), .0014)
    def assemble(kind):
        V, F, M, off = [], [], [], 0
        for side in (1, -1):
            for p, shape, mt in [(lash(kind, side), (4, N), 0)] + [(flick(kind, side, k), (2, 7), 0) for k in range(3)] + [(fold(kind, side), (2, 20), 1), (low(kind, side), (2, 20), 1)]:
                V.append(p); f = grid_faces(*shape, flip=True); F += [tuple(i + off for i in q) for q in f]; M += [mt] * len(f); off += len(p)
        return np.concatenate(V), F, M
    V, F, M = assemble('open')
    p = Piece(V, F, np.tile(A(0, -1, 0), (len(V), 1)), M)
    return make('Lashes', p, ['Lash', 'LashSoft'], 'Head', outline=0, keys={k: assemble(k)[0] for k in ('Blink', 'SmileEyes')})

def build_brows():
    N = lod(18, 10); q = np.linspace(0, 1, N)
    def brow(din=0., dout=0., lift=0., pinch=0.):
        V = []
        for side in (1, -1):
            u = lerp(-.036 - pinch, .034, q); v = .0820 + lift + .0085 * np.sin(pi * (q * .85 + .1)) + din * (1 - q) ** 1.3 + dout * q ** 1.3
            w = .0034 * interp(q, [(0, .25), (.08, .75), (.25, 1), (.6, .8), (1, .08)])
            s = strip(np.stack([u, v], -1), -w, w, 3); x, z = W(s[..., 0], s[..., 1], side); V.append(on_face(x.ravel(), z.ravel(), .0020))
        return np.concatenate(V)
    f = grid_faces(3, N, flip=True); F = f + [tuple(i + 3 * N for i in t) for t in f]; V = brow()
    return make('Brows', Piece(V, F, np.tile(A(0, -1, 0), (len(V), 1))), ['Brow'], 'Head', outline=0,
                keys={'BrowWorry': brow(.011, -.010, .001), 'BrowSerious': brow(-.0125, .004, -.006, .003), 'BrowUp': brow(.006, .004, .010)})

def build_mouth():
    N = lod(33, 17); u = np.linspace(-1, 1, N)
    def m(wd, up, lo, tongue=.5, lw=.0017, dz=0.):
        zu, zl = up(u) + dz, lo(u) + dz; zl = np.minimum(zl, zu); x = wd * u; V = []
        rows = 7; inner = np.stack([lerp(zu, zl, r) for r in np.linspace(0, 1, rows)])
        V.append(on_face(np.tile(x, rows), MZ + inner.ravel(), .0010))
        depth = (zu - zl).max(); ut = u * .74; zlt = np.interp(ut * wd, x, zl); zut = np.interp(ut * wd, x, zu)
        top = np.minimum(zl.min() + depth * tongue * np.sqrt(np.maximum(1 - u * u, 0)) + 1e-5, zut); top = np.maximum(top, zlt)
        ton = np.stack([lerp(top, zlt, r) for r in np.linspace(0, 1, 4)]); V.append(on_face(np.tile(ut * wd, 4), MZ + ton.ravel(), .0017))
        tp = lw * (1 - np.abs(u) ** 3.5) ** .6 + .00015
        for z_, k in ((zu, 1.), (zl, .8)):
            s = strip(np.stack([x, z_], -1), -tp * k, tp * k, 3); V.append(on_face(s[..., 0].ravel(), MZ + s[..., 1].ravel(), .0024))
        return np.concatenate(V)
    smile = lambda a, b=0.: (lambda q: a * (q * q - .5) + b)
    V = m(.0205, smile(.0060), smile(.0060))
    F, M, off = [], [], 0
    for r, mt in ((7, 0), (4, 1), (3, 2), (3, 2)):
        f = grid_faces(r, N, flip=r < 7 and r == 3); f = [q if r == 3 else q for q in f]; F += [tuple(i + off for i in q) for q in f]; M += [mt] * len(f); off += r * N
    dome = lambda h, p=.5: (lambda q: h * np.maximum(1 - q * q, 0) ** p)
    keys = {'MouthOpenSmile': m(.0330, lambda q: .0050 * q * q + .003, lambda q: .008 - .0385 * np.maximum(1 - q * q, 0) ** .55, .52),
            'MouthSmallO': m(.0110, dome(.0070), dome(-.0100), .25), 'MouthWorry': m(.0150, smile(-.0050), smile(-.0050)),
            'MouthSerious': m(.0150, smile(-.0012), smile(-.0012)), 'MouthSmile': m(.0270, smile(.0125), smile(.0125))}
    return make('Mouth', Piece(V, F, np.tile(A(0, -1, 0), (len(V), 1)), M), ['MouthIn', 'Tongue', 'LashSoft'], 'Head', outline=0, keys=keys)

def build_nose():
    K = 16; th = np.linspace(0, 2 * pi, K, endpoint=False); V = [on_face(np.array([0.]), np.array([1.0555]), .0008)[0]]
    V += list(on_face(.0042 * np.cos(th), 1.0555 + .0019 * np.sin(th), .0008))
    return make('Nose shade', Piece(V, [(0, 1 + (i + 1) % K, 1 + i) for i in range(K)][::1], np.tile(A(0, -1, 0), (K + 1, 1))), ['NoseShade'], 'Head', outline=0)

def build_ears():
    K = lod(40, 18); prof = [(0, -.0035), (.30, -.0030), (.52, -.0005), (.66, .0075), (.80, .0115), (.92, .0105), (1, .0055), (1.0, -.006), (.86, -.020)]
    th = np.linspace(0, 2 * pi, K, endpoint=False)
    c0 = A(.2120, .018, 1.102); n = norm(A(.92, -.40, .05)); up = norm(A(-.02, .10, 1)); f = norm(np.cross(up, n)); up = np.cross(n, f)
    V, sh = [], []
    for r, h in prof:
        a = np.cos(th) * (1 + .10 * np.sin(th)); b = np.sin(th)
        V.append(c0 + np.outer(a * r * .0265, f) + np.outer(b * r * .0440 - .0015 * (r < .5), up) + n * h); sh.append(np.full(K, -.8 if r < .60 else 0.))
    V = np.concatenate(V); V = np.r_[V, [c0 + n * -.0035]]; sh = np.r_[np.concatenate(sh), -.8]
    F = grid_faces(len(prof), K, wrap=True); F += [(len(V) - 1, (i + 1) % K, i) for i in range(K)]
    p = Piece(V, F, None, 0, sh=sh)
    i = F[5 * K]; a = V[list(i)]                      # a face on the outer rim must look away from the ear centre
    if np.cross(a[1] - a[0], a[2] - a[0]) @ (a.mean(0) - c0 + n * .02) < 0: p.f = [q[::-1] for q in p.f]
    p.n = p.auto_normals(); return make('Ears', join([p, p.mirrored()]), ['Skin'], 'Head', outline=.0036, omat='OutlineSkin')

def build_neck():
    zs = np.linspace(1.0, .78, lod(18, 8)); K = lod(40, 16); th = np.linspace(0, 2 * pi, K, endpoint=False); V, sh = [], []
    for z in zs:
        rx = interp(z, [(.78, .100), (.86, .088), (.895, .060), (.925, .0475), (1.0, .046)]); ry = interp(z, [(.78, .070), (.86, .060), (.895, .049), (.925, .044), (1.0, .043)])
        V.append(np.stack([rx * np.sin(th), .014 - ry * np.cos(th), np.full(K, z)], -1)); sh.append(-.9 * sstep(.895, .905, z + .010 * np.cos(th)))
    F = grid_faces(len(zs), K, wrap=True, flip=True); p = Piece(np.concatenate(V), F, None, 0, sh=np.concatenate(sh))
    return make('Neck', p, ['Skin'], 'Body', outline=.003, omat='OutlineSkin')

def materials():
    toon('Skin', 'FFEDE0', 'F6CDBB', thr=.30, soft=.02, extra=('F59A8E', 'blush', .05, 1.9), rim='120A06', rimw=.22)
    im = bpy.data.images.new('Face hair shadow', 1024, 1024, float_buffer=False); im.colorspace_settings.name = 'Non-Color'
    toon('SkinFace', 'FFEDE0', 'F6CDBB', thr=.30, soft=.02, extra=('F59A8E', 'blush', .05, 1.9), rim='120A06', rimw=.22, shadow=im)
    toon('EyeWhite', 'FFFBF6', 'D5C3C4', thr=.5, soft=.18, w=0.)
    flat('OutlineSkin', '4A2622', outline=True); flat('Lash', '1C1213'); flat('LashSoft', '6B3F38'); flat('Brow', '3A2826'); flat('NoseShade', 'E9A593'); flat('MouthIn', '9C3A3E'); flat('Tongue', 'EF8D86')
    flat('Iris', '3A2520', tex=iris_image())

def build():
    from math import pi
    materials()
    return [build_face(), *build_eyes(), build_lashes(), build_brows(), build_mouth(), build_nose(), build_ears(), build_neck()]
from math import pi, radians as rad

SHU = (-.20, .93, .40)                     # front projection of the shadow map: x0, z0, size
def hair_shadow(hair, light=(-.20, -.60, .80), spread=.045, reach=.15, n=300):
    """drop shadow of the fringe and side locks, traced per texel into a small map that the skin shader thresholds"""
    from mathutils.bvhtree import BVHTree
    from scipy.ndimage import gaussian_filter, zoom
    V, F, off = [], [], 0
    for o in hair:
        V += [v.co[:] for v in o.data.vertices]; F += [tuple(i + off for i in p.vertices) for p in o.data.polygons]; off += len(o.data.vertices)
    T = BVHTree.FromPolygons(V, F); L = norm(A(*light)); a = norm(np.cross(L, A(0, 0, 1))); b = np.cross(L, a)
    dirs = [Vector(L)] + [Vector(norm(L + spread * (a * np.cos(t) + b * np.sin(t)))) for t in np.linspace(0, 2 * np.pi, 4, endpoint=False)]
    g = (np.arange(n) + .5) / n * SHU[2]; X, Z = np.meshgrid(SHU[0] + g, SHU[1] + g); ok = (np.abs(X) < .190) & (Z > .955); S = np.zeros((n, n))
    P = on_face(X[ok], Z[ok], .003); hit = np.zeros(len(P)); good = np.abs(P[:, 1] - .03) > .004
    for i in np.nonzero(good)[0]:
        o = Vector(P[i]); hit[i] = sum(T.ray_cast(o, d, reach)[0] is not None for d in dirs) / len(dirs)
    S[ok] = hit; S = gaussian_filter(S, 1.1); S = np.clip(zoom(S, 1024 / n, order=3), 0, 1); S = sstep(.38, .62, S)
    xs = np.linspace(SHU[0], SHU[0] + SHU[2], 1024); S = S * sstep(.186, .170, np.abs(xs))[None]
    img = bpy.data.images['Face hair shadow']; px = np.ones((1024, 1024, 4), np.float32); px[..., :3] = (S * .9)[..., None]; img.pixels.foreach_set(px.ravel()); img.update(); img.pack()
