"""Hair (half-up bob) and the big red bow."""
from kit import *
from math import pi, radians as rad
C0 = A(0, .035, 1.245); RX, RYF, RYB, RZ = .247, .241, .256, .259; DROP = .004
rng = np.random.default_rng(11)

def surf(az, e, off=0.):
    """az: degrees from the front towards her left (+X). e: elevation, below 0 hair hangs straight down (4 mm per unit)"""
    a = np.radians(np.asarray(az, float)); e = np.asarray(e, float); ep = np.radians(np.maximum(e, 0))
    ry = np.where(np.cos(a) > 0, RYF, RYB)
    d = np.stack([np.sin(a) * np.cos(ep), -np.cos(a) * np.cos(ep), np.sin(ep)], -1)
    R = np.stack([np.full_like(a + e, RX), ry + 0 * e, np.full_like(a + e, RZ)], -1)
    p = C0 + d * R; p[..., 2] += np.minimum(e, 0) * DROP
    n = norm(d / R)
    return p + n * np.asarray(off, float)[..., None], n
def unsurf(p):
    q = p - C0; ry = np.where(q[..., 1] < 0, RYF, RYB); az = np.degrees(np.arctan2(q[..., 0] / RX, -q[..., 1] / ry))
    k = np.stack([q[..., 0] / RX, q[..., 1] / ry, q[..., 2] / RZ], -1); up = np.degrees(np.arcsin(np.clip(k[..., 2] / np.maximum(np.linalg.norm(k, axis=-1), 1e-9), -1, 1)))
    return az, np.where(q[..., 2] >= 0, up, q[..., 2] / DROP)

TIP = [(0, .45), (.12, .80), (.35, 1), (.62, .94), (.80, .68), (.92, .33), (1, .015)]
BOTH = [(0, .25), (.12, .72), (.4, 1), (.75, .85), (1, .30)]
def clump(ctrl, w, th=.011, prof=TIP, n=34, m=14, mat=0, hl=None, lean=0., sh=0., lines=(), twist=0., blend=.42):
    """ctrl = [(az, e, off), ...]; lofted lock with a lens-shaped section, tapering to a point"""
    n, m = lod(n, 9), lod(m, 6); c = np.array(ctrl, float); P, _ = surf(c[:, 0], c[:, 1], 0.)
    t = np.linspace(0, 1, n) ** .92; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; d /= d[-1]
    S = spline(P, t); az, e = unsurf(S); off = interp(t, list(zip(d, c[:, 2])))
    S, N = surf(az, e, off)
    T = norm(np.gradient(S, axis=0)); B = norm(np.cross(T, N)); N2 = norm(np.cross(B, T))
    if twist:
        a = np.radians(twist) * t[:, None]; B, N2 = B * np.cos(a) + N2 * np.sin(a), N2 * np.cos(a) - B * np.sin(a)
    wd = w * interp(t, prof); tk = th * interp(t, [(0, .35), (.2, .9), (.6, 1), (.9, .6), (1, .05)])
    ph = np.linspace(0, 2 * pi, m, endpoint=False); cx = np.cos(ph); sy = np.sin(ph)
    V, NN, H, Q = [], [], [], []
    for i in range(n):
        x = wd[i] * cx; y = np.where(sy > 0, tk[i] * np.abs(sy) ** .75, -tk[i] * .35 * np.abs(sy)) - x * x / (2 * .24)
        V.append(S[i] + np.outer(x + lean * wd[i] * np.maximum(sy, 0) * .3, B[i]) + np.outer(y, N2[i]))
        g = norm(np.outer(cx * .9, B[i]) + np.outer(sy, N2[i])); NN.append(norm(g * (1 - blend) + N[i] * blend * np.where(sy > -.2, 1, -.3)[:, None]))
        Q.append(sh - .10 * sstep(.82, 1., np.abs(cx)) + .05 * np.maximum(sy, 0) - .10 * sstep(.45, 1, t[i]))
    F = grid_faces(n, m, wrap=True); F += [tuple(range(m))[::-1], tuple(range((n - 1) * m, n * m))]
    p = Piece(np.concatenate(V), F, np.concatenate(NN), mat, sh=np.concatenate(Q))
    f = F[len(F) // 3 * 1]; a = p.v[list(f)]; g = np.cross(a[1] - a[0], a[2] - a[0])
    k = (len(F) // 3) // m
    if g @ (a.mean(0) - p.v[k * m:k * m + m].mean(0)) < 0: p.f = [q[::-1] for q in p.f]
    out = [p]
    def decal(t0, t1, c0, c1, hw, mt, lift=.0009, k=13):
        """thin painted stroke lying on the lock; c = position across (-1..1)"""
        k = lod(k, 5); q = np.linspace(0, 1, k); tt = lerp(t0, t1, q); cc = lerp(c0, c1, q)
        g = lambda M: np.stack([np.interp(tt, t, M[:, j]) for j in range(M.shape[1])], 1)
        s_, b_, n_, nn_ = g(S), g(B), g(N2), g(N); w_ = np.interp(tt, t, wd); k_ = np.interp(tt, t, tk); h_ = hw * np.sin(np.pi * np.clip(q, .004, .996)) ** .7
        R = []
        for side in (-1, 0, 1):
            x = cc * w_ + side * h_; cq = np.clip(x / np.maximum(w_, 1e-5), -.985, .985)
            y = k_ * np.maximum(1 - cq ** 2, 0) ** .375 - x * x / .48 + lift; R.append(s_ + b_ * x[:, None] + n_ * y[:, None])
        v = np.concatenate(R); f = grid_faces(3, k); a = v[list(f[len(f) // 4])]
        if np.cross(a[1] - a[0], a[2] - a[0]) @ n_[k // 2] < 0: f = [z[::-1] for z in f]
        out.append(Piece(v, f, np.tile(nn_, (3, 1)), mt))
    if hl is not None:                                        # a row of slim dabs at elevation hl
        cs = np.linspace(-.66, .66, max(3, int(round(w / .0085)))); order = np.argsort(e);
        for j, c_ in enumerate(cs):
            if rng.random() < .28: continue
            e0 = hl + rng.uniform(-1.2, 1.2) + 1.6 * (j % 2); half = rng.uniform(1.6, 3.0) * (1.9 - abs(c_)) * (1.35 if j % 2 else .8)
            ta, tb = np.interp([e0 + half, e0 - half], e[order], t[order]); decal(ta, tb, c_, c_, .0026 + .0016 * (j % 2), 1)
    for (ta, tb, ca, cb) in lines: decal(ta, tb, ca, cb, .00115, 2, .0007, 20)
    return join(out)

def cap_piece():
    """smooth scalp cover below the locks"""
    az = np.linspace(-180, 180, lod(96, 40) + 1)[:-1]; rows = lod(22, 10); V, N = [], []
    a = np.abs(az); cut = interp(a, [(0, 50), (24, 46), (38, 24), (62, -2), (78, -8), (98, -10), (112, -42), (180, -48)])
    for r in np.linspace(0, 1, rows):
        e = lerp(89.5, cut, r); p, n = surf(az, e, -.004 - .014 * (r > .97)); V.append(p); N.append(n)
    F = grid_faces(rows, len(az), wrap=True); V = np.concatenate(V); p = Piece(V, F, np.concatenate(N), 0, sh=-.08)
    q = V[list(F[len(F) // 10])]
    if np.cross(q[1] - q[0], q[2] - q[0]) @ (q.mean(0) - C0) < 0: p.f = [f[::-1] for f in F]
    return p

def under_piece():
    """dark inner volume behind the neck so the bob never looks hollow"""
    az = np.linspace(91, 269, lod(49, 20)); rows = lod(12, 6); V, N = [], []
    for r in np.linspace(0, 1, rows):
        e = lerp(5, -60, r); p, n = surf(az, np.full_like(az, e), -.026 - .010 * r); V.append(p); N.append(n)
    F = grid_faces(rows, len(az)); V = np.concatenate(V); p = Piece(V, F, np.concatenate(N), 0, sh=-1.)
    q = V[list(F[len(F) // 5])]
    if np.cross(q[1] - q[0], q[2] - q[0]) @ (q.mean(0) - C0) < 0: p.f = [f[::-1] for f in F]
    return p

def z2e(z): return (z - C0[2]) / DROP
CR = (180, 79, .002)                     # whorl
def bangs():
    L = []
    #      root az, mid az, low az, tip az, tip z, width, lift
    for ra, ma, la, ta, tz, w, o in [
        (-58, -60, -55, -41, 1.158, .038, .016), (-36, -41, -38, -28, 1.170, .037, .019), (-20, -26, -24, -15, 1.180, .035, .021),
        (-4, -11, -12, -3, 1.172, .034, .023), (10, 1, 1, 8, 1.196, .024, .020),
        (14, 17, 20, 24, 1.178, .035, .022), (28, 32, 35, 36, 1.168, .036, .019), (46, 50, 50, 47, 1.156, .037, .016)]:
        L.append(clump([CR, (ra, 70, .006), (ma, 42, o), (la, 12, o + .002), (lerp(la, ta, .5), z2e(tz + .032), o), (ta, z2e(tz), o - .008)], w, .012,
                       prof=[(0, .10), (.10, .55), (.3, .95), (.6, 1), (.8, .74), (.92, .36), (1, .01)], hl=34 + rng.uniform(-1.5, 1.5), lines=[(.16, rng.uniform(.5, .62), rng.uniform(-.45, .1), rng.uniform(-.25, .0)), (rng.uniform(.45, .55), .93, rng.uniform(.1, .45), .15)]))
    # thin secondary tips that break up the fringe
    for la, ta, tz, w in [(-33, -35, 1.188, .013), (-18, -21, 1.200, .012), (-7, -9, 1.190, .012), (29, 31, 1.186, .013), (40, 42, 1.178, .013)]:
        L.append(clump([(la, 50, .004), (la, 25, .014), (la, 6, .014), (ta, z2e(tz), .008)], w, .008, n=24, m=8))
    return L
def sidelocks():
    L = []
    for s in (-1, 1):
        L.append(clump([CR, (s * 74, 62, .008), (s * 65, 30, .014), (s * 59, 0, .012), (s * 58, z2e(1.10), .006), (s * 56, z2e(1.02), -.002), (s * 52, z2e(.955), -.014)], .034, .013,
                       prof=[(0, .15), (.12, .7), (.3, 1), (.7, .95), (.85, .68), (.95, .28), (1, .01)], n=44, hl=33, lines=[(.12, .55, -.35, -.25), (.35, .93, .30, .1)]))
        L.append(clump([(s * 64, 34, .004), (s * 63, 2, .006), (s * 62, z2e(1.10), .000), (s * 62, z2e(1.04), -.004), (s * 65, z2e(.998), -.002)], .021, .009, n=34, m=10))
        L.append(clump([(s * 52, 20, .010), (s * 52, -4, .012), (s * 51, z2e(1.14), .006), (s * 49, z2e(1.075), -.006)], .012, .007, n=26, m=8))
    # layered flicks on her right at eye level: the locks that break the outline in the drawing
    L.append(clump([(-64, 44, .004), (-67, 20, .016), (-69, 0, .022), (-70, z2e(1.190), .028), (-72, z2e(1.145), .044), (-76, z2e(1.118), .068)], .027, .012, n=34, m=10, lines=[(.3, .9, .1, 0), (.5, .95, -.4, -.2)]))
    return L
def halfup():
    L = []; K = 179
    for s in (-1, 1):
        for k, (e0, e1, w, o) in enumerate([(-10, -1, .028, .007), (3, 5, .034, .010), (17, 10, .036, .013), (32, 15, .038, .015), (48, 20, .040, .016)]):
            L.append(clump([(s * 52, e0 + 7, -.004), (s * 66, e0 + 5, o - .002), (s * 84, e0 + 1 - 2.5 * (k == 0), o + .002), (s * 110, lerp(e0, e1, .30) - 2.5 - 4.5 * (k == 0), o + .004), (s * 140, lerp(e0, e1, .7) - 2, o + .003), (s * 164, e1, o - .001), (s * K, e1 + 1, .004)], w, .012,
                           prof=[(0, .9), (.15, 1), (.45, 1), (.8, .72), (1, .35)], n=44, lines=[(.14, .97, -.40, -.3), (.22, .80, .30, .25), (.50, .98, .02, .0)]))
        for a, w in [(100, .046), (130, .048), (158, .046)]:
            L.append(clump([CR, (s * a, 68, .008), (s * lerp(a, 170, .40), 46, .015), (s * lerp(a, 176, .78), 27, .014), (s * K, 14, .005)], w, .013, prof=BOTH, n=32, hl=50 + rng.uniform(-1.5, 1.5), lines=[(.12, .97, -.3, -.2), (.40, .97, .35, .3)]))
    L.append(clump([CR, (180, 62, .010), (180, 40, .018), (180, 22, .016), (180, 12, .006)], .044, .014, prof=BOTH, n=30, hl=50, lines=[(.15, .9, .25, .2)]))
    return L
def bob():
    L = []
    az = np.array([109, 118, 129, 143, 157, 173, 189, 204, 219, 231, 242, 251.]); wd = [.040, .048, .044, .054, .046, .054, .050, .052, .044, .052, .048, .040]
    kick = [1, .2, 1, .1, .8, .3, 1, .0, .7, .3, .2, 1]; ln = [.968, .944, .958, .936, .950, .934, .948, .932, .954, .938, .946, .966]
    for a, w, q, tip in zip(az, wd, kick, ln):                  # outer layer: tucks in at the neck, ends flick out or curl under
        s = np.sign(a - 180) or 1; f = (abs(a - 180) / 83) ** 2; j = rng.uniform(-1, 1)
        g = -s * 7 * sstep(60, 78, abs(a - 180))                # the front-most lock opens around the ear
        L.append(clump([(a + g, 12, -.002), (a + g, -9, .004), (a + g * .8 + 1.5 * s * f, z2e(1.13), .016), (a + 5 * s * f, z2e(1.055), .025), (a + 9 * s * f + j * 2, z2e(1.0), .018 + .008 * q + .006 * f), (a + 12 * s * f + j * 5 + 4 * q * s, z2e(tip), .002 + .038 * q + .010 * f)], w, .019,
                       prof=[(0, .6), (.2, .95), (.5, 1.06), (.74, .92), (.90, .50), (1, .01)], n=40, hl=z2e(1.125) + j if q > .15 else None, lines=[(.10, rng.uniform(.6, .75), -.3 + .2 * j, -.2), (rng.uniform(.3, .45), .94, .35, .12)]))
    for a, tip, q in zip(az[:-1] + 7.5, [.975, .962, .968, .950, .965, .952, .962, .955, .966, .952, .972], [.9, .3, .7, .9, .2, .8, .4, .9, .3, .9, .8]):   # slim flicks between them
        s = np.sign(a - 180) or 1; f = (abs(a - 180) / 83) ** 2; j = rng.uniform(-1, 1)
        L.append(clump([(a, -6, .004), (a, z2e(1.10), .022), (a + 4 * s * f, z2e(1.03), .030), (a + j * 4 + 5 * s * q, z2e(tip), .030 + .026 * q)], .020, .010, n=28, m=8, lines=[(.35, .9, .1, 0)]))
    for i, a in enumerate(np.linspace(104, 256, 12)):          # inner layer, offset tips
        j = rng.uniform(-1, 1)
        L.append(clump([(a, 0, -.010), (a, z2e(1.12), -.004), (a + j * 2, z2e(1.02), .000), (a + j * 6, z2e(.930 + .008 * j), -.008)], .034, .012, n=26, sh=-.16))
    return L
def flyaway():
    return [clump([(150, 76, .004), (120, 74, .020), (70, 66, .036), (50, 56, .034)], .0045, .004, n=22, m=6),
            clump([(-120, 74, .004), (-95, 68, .018), (-80, 58, .026)], .0040, .004, n=18, m=6)]

# ------------------------------------------------------------------ bow
def sheet(P, thick, sh, mat=0):
    """rows x cols x 3 surface -> thin closed solid"""
    full = P.shape[:2]; P, ri, ci = thin(P); sh = [np.broadcast_to(x, full)[ri][:, ci] if np.ndim(x) else x for x in sh]
    r, c = P.shape[:2]; du = np.gradient(P, axis=0); dv = np.gradient(P, axis=1); n = norm(np.cross(du, dv))
    a = P + n * thick / 2; b = P - n * thick / 2; V = np.concatenate([a.reshape(-1, 3), b.reshape(-1, 3)]); off = r * c
    F = grid_faces(r, c) + [tuple(i + off for i in q[::-1]) for q in grid_faces(r, c)]
    B = [j for j in range(c)] + [i * c + c - 1 for i in range(1, r)] + [(r - 1) * c + j for j in range(c - 2, -1, -1)] + [i * c for i in range(r - 2, 0, -1)]
    F += [(B[i], B[i] + off, B[(i + 1) % len(B)] + off, B[(i + 1) % len(B)]) for i in range(len(B))]
    p = Piece(V, F, np.concatenate([n.reshape(-1, 3), -n.reshape(-1, 3)]), mat, sh=np.r_[np.broadcast_to(sh[0], (r, c)).ravel(), np.broadcast_to(sh[1], (r, c)).ravel()])
    q = V[list(F[0])]
    if np.cross(q[1] - q[0], q[2] - q[0]) @ p.n[F[0][0]] < 0: p.f = [f[::-1] for f in F]
    return p
def rot(v, ax, deg):
    a = rad(deg); c, s = math.cos(a), math.sin(a); i, j = {'x': (1, 2), 'y': (2, 0), 'z': (0, 1)}[ax]; o = v.copy()
    o[..., i] = v[..., i] * c - v[..., j] * s; o[..., j] = v[..., i] * s + v[..., j] * c; return o
def bow_pieces(L=.318, H=.118, D=.080, raise_=19, back=10, tail=.275, wr=.0090, tailw=1.18, tw=12, spread=1.55, ink=1):
    out = []; ST = []
    NP, NW = 66, 25; fp, fw = (NP - 1) / 45, (NW - 1) / 14; ph = np.linspace(.04, 2 * pi - .04, NP); w = np.linspace(-1, 1, NW); PH, WW = np.meshgrid(ph, w, indexing='ij')
    X = (1 - np.cos(PH)) / 2; h = .021 + (H - .021) * X ** .80
    dep = D * np.sin(PH) * np.sin(PH / 2) ** .55
    fold = wr * np.cos(WW * pi * 2.5) * (1 - X) ** .8 * np.sign(np.sin(PH)) * np.minimum(X * 6, 1)
    dep = dep * (1 - .28 * WW ** 2) + fold
    P = np.stack([X * L * (1 - .15 * np.abs(WW) ** 2.6) + .012, dep, WW * h * (1 - .05 * X * WW ** 2)], -1)
    P[..., 2] += .012 * X ** 2
    P = rot(rot(P, 'y', -raise_), 'z', back)
    dark = -.16 * (np.cos(WW * pi * 2.5) < -.1) * (X < .55) * (1 - X)
    lp = sheet(P, .006, (dark, -.9));
    # which side is outside?
    mid = P[NP // 4, NW // 2]; ctr = P[:, NW // 2].mean(0); i_ = np.argmin(np.linalg.norm(lp.v[:len(lp.v) // 2] - mid, axis=1))
    if lp.n[i_] @ (mid - ctr) < 0: lp = sheet(P, .006, (-.9, dark))
    out += [lp, lp.mirrored()]; up_ = mid - ctr; cen = P.mean((0, 1))
    for pth in ([(4.5, 4.2), (8, 4.0), (12.5, 3.2)], [(4.5, 7.6), (7, 7.4), (10, 7.8)], [(4.5, 10.3), (9, 10.6), (14, 11.6)], [(5, 6.2), (6.5, 6.0), (8, 5.9)], [(41, 4.4), (35, 3.9), (28.5, 2.9)], [(41, 9.6), (36, 10.0), (30, 10.9)], [(41, 7.2), (38, 7.0), (34, 6.8)]):
        k_ = stroke_grid(P, [(a * fp, b * fw) for a, b in pth], .0016, .0042, 18, mat=ink, out=cen - up_ * (3 if pth[0][0] < 22 else -3)); ST += [k_, k_.mirrored()]
    q = np.linspace(0, 1, 26); w = np.linspace(-1, 1, 11); Q, WW = np.meshgrid(q, w, indexing='ij')
    k = tail / .26; cl = spline([(.006, .012 * k, -.006), (.040 * spread, .044 * k, -.075 * k), (.082 * spread, .046 * k, -.160 * k), (.120 * spread, .046 * k, -tail)], 26); T = norm(np.gradient(cl, axis=0)); S = norm(np.cross(A(0, 1, .10), T)); tw = np.radians(interp(q, [(0, 0), (.4, tw * .7), (1, tw)]))[:, None]; S = norm(S * np.cos(tw) - np.cross(T, S) * np.sin(tw))
    hw = interp(q, [(0, .018), (.25, .030), (1, .056)]) * tailw
    notch = (.034 * (np.abs(WW)) * sstep(.55, 1, Q) - .012) * k
    P = cl[:, None] + S[:, None] * (WW * hw[:, None])[..., None] + T[:, None] * notch[..., None] * sstep(.5, 1, Q)[..., None]
    P[..., 1] += k * (.010 * np.cos(WW * pi * 1.5) * (1 - .5 * Q) * np.minimum(Q * 5, 1) + .010 * np.sin(Q * 5))
    sh = -.16 * (np.cos(WW * pi * 1.5) < -.2) * (Q < .75)
    tl = sheet(P, .005, (sh, sh)); out += [tl, tl.mirrored()]
    for pth in ([(1.5, 4.2), (7, 3.8), (13, 3.2)], [(1.5, 6.6), (5, 6.8), (9, 7.4)]):
        k_ = stroke_grid(P, pth, .0015, .0036, 18, mat=ink, out=P.mean((0, 1)) - A(0, .5, 0)); ST += [k_, k_.mirrored()]
    # knot
    u = np.linspace(-pi / 2 + .05, pi / 2 - .05, 12); v = np.linspace(0, 2 * pi, 28, endpoint=False); U, VV = np.meshgrid(u, v, indexing='ij')
    f = lambda a, p: np.sign(a) * np.abs(a) ** p; k = 1 + .05 * np.cos(VV * 6)
    P = np.stack([.030 * f(np.cos(U), .6) * f(np.cos(VV), .8) * k, .030 * f(np.cos(U), .6) * f(np.sin(VV), .8) * k + .012, .038 * f(np.sin(U), .8)], -1); F = grid_faces(12, 28, wrap=True) + [tuple(range(28))[::-1], tuple(range(11 * 28, 12 * 28))]
    out.append(Piece(P.reshape(-1, 3), F, None, 0, sh=0.)); return out, ST

def split(p, keep):
    f = [i for i, m in enumerate(p.m) if keep(m)]; ids = sorted({v for i in f for v in p.f[i]}); mp = {v: k for k, v in enumerate(ids)}
    return Piece(p.v[ids], [tuple(mp[v] for v in p.f[i]) for i in f], p.n[ids], [p.m[i] for i in f], **{k: x[ids] for k, x in p.at.items()})
def hair_obj(name, pieces, outline):
    """locks (with ink outline) and the painted strokes on them as two objects"""
    p = join(pieces); R = [make(name, split(p, lambda m: m == 0), ['Hair'], 'Head', outline=outline)]
    if max(p.m) > 0:
        q = split(p, lambda m: m > 0); q.m = [m - 1 for m in q.m]; R.append(make(name + ' strokes', q, ['HairGloss', 'HairLine'], 'Head', outline=0))
    return R
BOW_AT = A(0, .306, 1.268)
def materials():
    toon('Hair', '3B3130', '271E1F', thr=.50, soft=.02, rim='1A1311', rimw=.30)
    toon('HairGloss', '5D4D4A', '413534', thr=.44, soft=.03); flat('HairLine', '17100F')
    toon('Ribbon', 'DE2A2E', 'A51520', thr=.47, soft=.02, rim='3A0B06', rimw=.25)
    flat('OutlineRibbon', '4A070E', outline=True); flat('InkRibbon', '7A0D18')
def build():
    materials(); R = []
    R += hair_obj('Hair cap', [cap_piece()], .0045)
    R += hair_obj('Hair inner', [under_piece()], 0)
    R += hair_obj('Hair bangs', bangs(), .0036)
    R += hair_obj('Hair side locks', sidelocks(), .0038)
    R += hair_obj('Hair half-up', halfup(), .0032)
    R += hair_obj('Hair bob', bob(), .0040)
    R += hair_obj('Hair flyaway', flyaway(), .0020)
    b, st = bow_pieces(ink=0); b, st = join(b), join(st); b.v = b.v + BOW_AT; st.v = st.v + BOW_AT
    R.append(make('Red bow', b, ['Ribbon'], 'Head', outline=.0042, omat='OutlineRibbon')); R.append(make('Red bow strokes', st, ['InkRibbon'], 'Head', outline=0))
    return R
