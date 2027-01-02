"""The pure black cat with amber eyes, sitting at her right side."""
from kit import *
pi = np.pi
AT = A(-.262, -.055, 0); TURN = 10.          # where it sits, and a slight turn towards the viewer's right
HEADC = A(0, -.052, .318); HS = 1.07            # head centre and overall head scale
def body(p):
    d = ell(p, (0, -.018, .175), (.064, .060, .105)); d = smin(d, ell(p, (0, .040, .098), (.084, .088, .094)), .05)
    for s in (-1, 1):
        d = smin(d, ell(p, (s * .064, .004, .066), (.036, .062, .062)), .030)
        d = smin(d, cap(p, A(s * .030, -.060, .175), A(s * .029, -.074, .026), .0240, .0185), .022)
        d = smin(d, ell(p, (s * .030, -.088, .0150), (.0210, .0270, .0150)), .012)
        d = smin(d, ell(p, (s * .073, -.060, .0140), (.0215, .0330, .0140)), .012)
    return smax(d, -p[..., 2], .006)
def skull(p):
    q = (p - HEADC) / HS; d = ell(q, (0, 0, .008), (.118, .098, .090))
    for s in (-1, 1): d = smin(d, ell(q, (s * .046, -.030, -.026), (.060, .060, .050)), .05)
    d = smin(d, ell(q, (0, -.088, -.026), (.030, .020, .019)), .030); return HS * smin(d, ell(q, (0, -.108, -.0165), (.0070, .0060, .0048)), .008)
def full(p): return smin(body(p), skull(p), .020)
def front(f, x, z, off=0., yl=-.30, yh=-.04):
    x = np.asarray(x, float); z = np.asarray(z, float); lo = np.full(x.shape, yl); hi = np.full(x.shape, yh)
    for _ in range(32):
        m = (lo + hi) / 2; i = f(np.stack([x, m, z], -1)) < 0; hi = np.where(i, m, hi); lo = np.where(i, lo, m)
    p = np.stack([x, hi, z], -1); return p + grad(f, p, 2e-3) * np.asarray(off, float)[..., None] if np.ndim(off) else p + grad(f, p, 2e-3) * off

def eye_image(n=768):
    s = np.linspace(-1, 1, n); X, Y = np.meshgrid(s, s); R = np.hypot(X, Y); C = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
    put = lambda im, c, m: im * (1 - m[..., None]) + C(c) * m[..., None]; im = np.ones((n, n, 3)) * C('F0BE62')
    im = put(im, 'FFE3A0', sstep(.3, -1, Y) * .75); im = put(im, 'C07F35', sstep(.1, 1, Y) * .65); im = put(im, '7A4A1E', sstep(.80, .99, R) * .8)
    im = put(im, '130D0D', sstep(1.03, .97, np.hypot((X - .03) / .44, (Y - .02) / .66))); im = put(im, 'FFFDF6', sstep(1.06, .94, np.hypot((X + .24) / .20, (Y - .36) / .20)))
    im = put(im, 'FFF0CF', sstep(1.1, .9, np.hypot((X - .28) / .09, (Y + .42) / .09)) * .9); im = put(im, '2A1A10', sstep(.72, 1., Y) * .35)
    a = np.ones((n, n, 4), np.float32); a[..., :3] = im; i = bpy.data.images.new('Cat eye', n, n); i.pixels.foreach_set(a.ravel()); i.pack(); return i
EXC, EZC, ER = .0530, .3230, (.0285, .0298)
def eyes():
    K, R = 40, 5; th = np.linspace(0, 2 * pi, K, endpoint=False)
    def disc(s, k, off, close):
        P, U = [], []
        for r in range(R + 1):
            f = r / R; a, b = f * np.cos(th), f * np.sin(th); x = s * EXC + a * ER[0] * k; z = EZC + b * ER[1] * k
            if close: z = EZC - .004 + (.0035 - .010 * (a * k) ** 2 * 1.) * 1. + b * .0016 * (k > 1.05) + (0 if k > 1.05 else 0)
            P.append(front(skull, x, z, off)); U.append(np.stack([a * .5 + .5, b * .5 + .5], -1))
        return np.concatenate(P), np.concatenate(U), grid_faces(R + 1, K, wrap=True, flip=True)
    def both(k, off, c):
        a, b = disc(1, k, off, c), disc(-1, k, off, c); return np.concatenate([a[0], b[0]]), np.concatenate([a[1], b[1]]), a[2] + [tuple(i + len(a[0]) for i in q) for q in b[2]]
    f = A(0, -1, 0); v, u, F = both(1.15, .0012, 0); rim = make('Cat eye rims', Piece(v, F, np.tile(f, (len(v), 1))), ['CatInk'], 'Cat', outline=0, keys={'Blink': both(1.15, .0022, 1)[0]})
    v, u, F = both(1.0, .0024, 0); e = make('Cat eyes', Piece(v, F, np.tile(f, (len(v), 1))), ['CatEye'], 'Cat', outline=0, uv=u, keys={'Blink': both(1.0, .0004, 1)[0]}); return [rim, e]

def ears():
    """hollow triangular ears"""
    base = HEADC + A(.070, .004, .075); tip = HEADC + A(.106, .006, .174); R, K = 12, 28; th = np.linspace(0, 2 * pi, K, endpoint=False)
    up = norm(tip - base); sx = norm(A(.84, .18, -.20) - up * (A(.84, .18, -.20) @ up)); fy = np.cross(up, sx); fy = fy if fy[1] < 0 else -fy; L = np.linalg.norm(tip - base); V, sh = [], []
    for r in range(R + 1):
        t = r / R; w = .0440 * (1 - t) ** .78 * (1 + .25 * t) + .0012; d = .0210 * (1 - t) ** .8 + .0010; c = base - up * .012 + up * (L + .012) * t
        V.append(c + np.outer(np.cos(th) * w, sx) + np.outer(np.sin(th) * d, fy))
    V = np.concatenate(V); F = grid_faces(R + 1, K, wrap=True) + [tuple(range(K))[::-1], tuple(range(R * K, R * K + K))]; outer = orient(Piece(V, F, None, 0, sh=0.)); outer.n = outer.auto_normals()
    G = []                                            # inner-ear patch on the front side
    for r in np.linspace(.13, .84, 10):
        w = (.0440 * (1 - r) ** .78 * (1 + .25 * r)) * .66 * (1 - .15 * r); d = .0210 * (1 - r) ** .8 + .0010; c = base - up * .012 + up * (L + .012) * r; x = np.linspace(-1, 1, 9) * w; W_ = .0440 * (1 - r) ** .78 * (1 + .25 * r)
        G.append(c + np.outer(x, sx) + np.outer(d * np.sqrt(np.maximum(1 - (x / W_) ** 2, 0)) + .0013, fy))
    G = np.array(G); f = grid_faces(10, 9); a = G.reshape(-1, 3)[list(f[0])]
    if np.cross(a[1] - a[0], a[2] - a[0]) @ fy < 0: f = [q[::-1] for q in f]
    shp = np.tile(np.linspace(-.25, .25, 9), (10, 1)) + np.linspace(-.25, .25, 10)[:, None]; inner = Piece(G.reshape(-1, 3), f, np.tile(fy, (90, 1)), 0, sh=shp.ravel())
    return outer, inner

def place(p):
    a = np.radians(TURN); R = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]); p.v = p.v @ R.T + AT
    if p.n is not None: p.n = p.n @ R.T
    return p
def materials():
    toon('CatFur', '322B2A', '1D1717', thr=.50, soft=.02, rim='2B2423', rimw=.30); toon('CatEarIn', '9A6A66', '6E4744', thr=.5, soft=.02, w=0.); flat('CatInk', '120C0C'); flat('CatEye', 'F0BE62', tex=eye_image()); flat('CatLine', '0E0909'); flat('CatNose', '6B4A47')
def build():
    materials(); R = []; global make; mk = make
    def put(name, p, *a, keys=None, **k): return mk(name, p, *a, keys=keys, **k)
    bd = sdf_mesh(body, (-.13, -.14, -.01), (.13, .15, .32), .0062, 3200); R.append(('Cat body', Piece(*bd[:2], bd[2], 0, sh=0.), ['CatFur'], .0042))
    hd = sdf_mesh(skull, (-.15, -.19, .20), (.15, .08, .45), .0058, 2600); hn = norm(hd[2] * .25 + .75 * norm((hd[0] - HEADC - A(0, 0, .004)) / A(.118, .102, .086) ** 2) ); R.append(('Cat head', Piece(*hd[:2], hn, 0, sh=0.), ['CatFur'], .0042))
    o, i = ears(); R.append(('Cat ears', join([o, o.mirrored()]), ['CatFur'], .0038)); R.append(('Cat ears inner', join([i, i.mirrored()]), ['CatEarIn'], 0))
    tail = tube([(-.030, .108, .030), (-.085, .110, .026), (-.128, .072, .034), (-.146, .036, .078), (-.140, .026, .130), (-.156, .026, .176), (-.184, .026, .196)], [(0, .0190), (.5, .0180), (.85, .0165), (.95, .0125), (1, .0030)], 48, 14); R.append(('Cat tail', tail, ['CatFur'], .0038))
    L = []
    for s in (-1, 1):
        for k in (-.0065, .0065): L.append(stroke_sdf(body, [(s * .030 + k, -.110, .020), (s * .030 + k, -.113, .012), (s * .030 + k, -.110, .005)], .0010, .0008, 8)); L.append(stroke_sdf(body, [(s * .074 + k, -.090, .019), (s * .074 + k, -.093, .012), (s * .074 + k, -.091, .005)], .0009, .0008, 8))
        L.append(stroke_sdf(body, [(s * .040, -.062, .120), (s * .058, -.055, .104), (s * .078, -.040, .070), (s * .080, -.038, .036)], .0012, .0009, 20))
    L.append(stroke_sdf(body, [(0, -.085, .150), (.001, -.078, .085), (0, -.070, .030)], .0013, .0008, 16)); R.append(('Cat strokes', join(L), ['CatLine'], 0))
    m = [stroke_sdf(skull, [(s * .0005, -.165, .2860), (s * .0085, -.160, .2812), (s * .0180, -.155, .2855)], .0009, .0009, 12) for s in (-1, 1)]; z = .2985; x = np.array([-.0062, 0, .0062, .0030, 0, -.0030]); zz = np.array([z + .0016, z + .0026, z + .0016, z - .0018, z - .0030, z - .0018])
    nose = Piece(front(skull, x, zz, .0012), [(0, 5, 4, 1), (1, 4, 3, 2)], np.tile(A(0, -1, 0), (6, 1)), 1); R.append(('Cat mouth', join([*m, nose]), ['CatLine', 'CatNose'], 0))
    obs = [mk(n, place(p), mt, 'Cat', outline=ol) for n, p, mt, ol in R]
    E = eyes(); a = np.radians(TURN)
    for o_ in E:
        from mathutils import Matrix
        M = Matrix.Translation(AT) @ Matrix.Rotation(a, 4, 'Z'); o_.data.transform(M, shape_keys=True)
    return obs + E
