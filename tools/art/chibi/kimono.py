"""Black kimono, obi, sleeves, hands, tabi and zori.  Left panel lies over the right (migi-mae), as it must."""
from kit import *
from hair import bow_pieces, sheet
pi = np.pi
YC = .012
def torso(z, a, off=0.):
    """body surface: z height, a = degrees from the front towards her left"""
    z, a = np.broadcast_arrays(np.asarray(z, float), np.radians(np.asarray(a, float)))
    rx = interp(z.ravel(), [(.60, .116), (.68, .108), (.76, .111), (.83, .116), (.868, .108), (.900, .082), (.930, .056), (.95, .052)]).reshape(z.shape)
    ry = interp(z.ravel(), [(.60, .094), (.68, .088), (.76, .089), (.83, .084), (.868, .072), (.900, .058), (.930, .050), (.95, .048)]).reshape(z.shape)
    s, c = np.sin(a), np.cos(a); k = (np.abs(s) ** 2.3 + np.abs(c) ** 2.3) ** (-1 / 2.3)
    return np.stack([(rx + off) * s * k, YC - (ry + off) * c * k, z], -1)
def on_chest(P): return sstep(.940, .895, P[..., 2]) * sstep(-.008, -.055, P[..., 1])
def push_out(P, off):
    """lift points that fell below the body surface"""
    a = np.degrees(np.arctan2(P[..., 0], -(P[..., 1] - YC))); S = torso(np.clip(P[..., 2], .60, .94), a, off)
    w = on_chest(P)[..., None]; return P * (1 - w) + np.concatenate([S[..., :2], P[..., 2:]], -1) * w

def bodice():
    a = np.linspace(-180, 180, lod(72, 28) + 1)[:-1]; R = lod(20, 8)
    zn = interp(np.abs(a), [(0, .838), (20, .868), (45, .905), (80, .928), (180, .935)]); G = np.stack([torso(lerp(.60, zn, r), a) for r in np.linspace(0, 1, R)])
    F = grid_faces(R, len(a), wrap=True); return orient(Piece(G.reshape(-1, 3), F, None, 0, sh=0.))

NECK = [((0, .078, .950), (0, .30, -.95)), ((.040, .060, .945), (.28, .22, -.93)), ((.060, .014, .931), (.58, .04, -.81)), ((.050, -.030, .906), (.76, -.22, -.61)),
        ((.024, -.066, .868), (.80, -.20, -.56)), ((0, -.080, .836), (.78, -.12, -.62)), ((-.036, -.088, .788), (.80, -.05, -.60)), ((-.070, -.090, .716), (.86, 0, -.50))]
def collar(side, c0, c1, lift, cut=(1., 1.), mat=0, n=48):
    """collar band between distances c0..c1 from the neckline; side=+1 her left (upper) panel.
    cut = where the inner / outer edge of the band ends (fraction of the path, V point = .65)"""
    pts = np.array([p for p, _ in NECK]); w = np.array([q for _, q in NECK]); w = norm(w)
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]; d /= d[-1]; fine = np.linspace(0, 1, 300)
    PF = spline(pts, 300); WF = norm(np.stack([interp(fine, list(zip(d, w[:, k]))) for k in range(3)], -1))
    q = np.linspace(0, 1, 7); G = np.zeros((n, 7, 3))
    for j in range(7):
        s = np.linspace(0, lerp(cut[0], cut[1], q[j]), n); pick = lambda M: np.stack([np.interp(s, fine, M[:, k]) for k in range(3)], -1)
        G[:, j] = pick(PF) + pick(WF) * (c0 + (c1 - c0) * q[j])
    thick = .0016 if c0 < 0 else .0035
    N = norm(np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1))); N = N * np.sign((N * (A(0, 0, 1) + norm((G - A(0, YC, 0)) * A(1, 1, 0)))).sum(-1))[..., None]
    G = G + N * (lift * .42 * (1 - on_chest(G)))[..., None]        # the free part behind the neck keeps the same layer order
    G = push_out(G, lift + .0022 * np.sin(pi * q)[None, :])
    for _ in range(14):                                                 # relax the turn over the shoulder, keep the chest and the ends
        k = (1 - sstep(.5, .95, on_chest(G[1:-1])))[..., None] * .5; G[1:-1] += k * ((G[:-2] + G[2:]) / 2 - G[1:-1])
    G = G * A(side, 1, 1)
    p = sheet(G, thick, (0., -.3), mat)
    if c0 >= 0:                                                         # black band: its inner face rests on the chest, so no daylight shows from the side
        m = len(p.v) // 2; r = lambda V: np.hypot(V[:, 0], V[:, 1] - YC).mean(); s = slice(m, None) if r(p.v[m:]) < r(p.v[:m]) else slice(0, m)
        V = p.v[s]; a = np.degrees(np.arctan2(V[:, 0], -(V[:, 1] - YC))); T = torso(np.clip(V[:, 2], .60, .94), a, .0050); w = on_chest(V)[:, None]
        p.v[s] = V * (1 - w) + np.concatenate([T[:, :2], V[:, 2:]], -1) * w
    return p
def collars():
    return {'white': [collar(-1, -.0115, .010, .0020, cut=(.655, .72)), collar(1, -.0115, .010, .0052, cut=(.655, .72))],
            'black': [collar(-1, 0, .034, .0108, cut=(.685, .735)), collar(1, 0, .034, .0178)]}

def skirt():
    a0 = -15.; R, CN = 34, 96; t = np.linspace(0, 1, CN); r = np.linspace(0, 1, R); z = lerp(.640, .106, r)
    rx = interp(r, [(0, .110), (.17, .130), (.45, .141), (.75, .146), (1, .152)]); ry = interp(r, [(0, .091), (.17, .107), (.45, .112), (.75, .111), (1, .114)])
    G = np.zeros((R, CN, 3))
    for i in range(R):
        a = a0 - 5 * r[i] + t * 392; da = a - (a0 - 5 * r[i]); hem = sstep(.25, 1, r[i])
        off = .0095 * (1 - t) + hem * .010 * np.exp(-(da / 16) ** 2) + hem * .0035 * np.sin(np.radians(a * 5 + 40)) * sstep(20, 60, da) - .012 * sstep(355, 392, da)
        s, c = np.sin(np.radians(a)), np.cos(np.radians(a)); k = (np.abs(s) ** 2.25 + np.abs(c) ** 2.25) ** (-1 / 2.25)
        G[i] = np.stack([(rx[i] + off) * s * k, YC - (ry[i] + off) * c * k, np.full(CN, z[i]) + hem * .010 * np.exp(-(da / 22) ** 2)], -1)
    ctr = A(0, YC, .4); col = lambda a: a / 392 * (CN - 1)
    L = [stroke_grid(G, [(6, col(x0)), (14, col(x1)), (e, col(x2))], h, out=ctr, lift=.0030) for x0, x1, x2, e, h in
         [(30, 37, 42, 26, .0015), (64, 76, 84, 31, .0016), (98, 100, 104, 24, .0013), (150, 154, 160, 29, .0014), (196, 195, 196, 32, .0017), (238, 236, 232, 27, .0014), (292, 288, 284, 31, .0015), (325, 322, 318, 24, .0013)]]
    L += [stroke_grid(G, [(31.2, col(1)), (31.4, col(120)), (31.2, col(250)), (31.3, col(350))], .0008, out=ctr, n=90, lift=.0030)]
    p = sheet(G, .004, (0., -.9)); return p, L

def ring_band(z0, z1, off0, off1, bulge, n=72, R=9, sh=0., prof=None):
    """closed belt around the body (obi, fold-over)"""
    n, R = lod(n, 32), lod(R, 5)
    a = np.linspace(0, 360, n, endpoint=False); q = np.linspace(0, 1, R); G = []
    for k in q: G.append(torso(lerp(z0, z1, k), a, lerp(off0, off1, k) + bulge * np.sin(pi * k) ** .7))
    G = np.array(G); inner = np.stack([torso(z1, a, -.004), torso(z0, a, -.004)]); V = np.concatenate([G.reshape(-1, 3), inner.reshape(-1, 3)])
    F = grid_faces(R + 2, n, wrap=True) + [((R + 1) * n + i, (R + 1) * n + (i + 1) % n, (i + 1) % n, i) for i in range(n)]
    N = norm(np.cross(np.gradient(G, axis=0), np.roll(G, -1, 1) - np.roll(G, 1, 1))); N = N * np.sign(((G - A(0, YC, 0)) * A(1, 1, 0) * N).sum(-1))[..., None]
    NN = np.concatenate([N.reshape(-1, 3), np.tile(A(0, 0, 1), (n, 1)), np.tile(A(0, 0, -1), (n, 1))]); return orient(Piece(V, F, NN, 0, sh=sh)), G

# ---------------------------------------------------------------- sleeves
ARM = [(.052, .012, .876), (.085, .012, .842), (.121, .002, .735), (.115, -.076, .650), (.060, -.149, .596)]
def sleeve(arm=ARM, hang=None, drop=1.):
    """arm = path shoulder -> wrist; hang(t) = direction the bag falls; drop = length of the bag"""
    T_ = lod(40, 14); t = np.linspace(0, 1, T_); C = spline(arm, T_); Tn = norm(np.gradient(C, axis=0))
    d = norm(np.stack([interp(t, [(0, .55), (.3, .50), (.55, .34), (.8, .16), (1, .16)]), interp(t, [(0, .10), (.4, .30), (.7, .04), (1, -.10)]), interp(t, [(0, -.8), (.5, -.9), (1, -1)])], -1)) if hang is None else norm(hang(t))
    d = norm(d - Tn * (d * Tn).sum(-1, keepdims=True) * interp(t, [(0, 1), (.5, .75), (1, .35)])[:, None]); sd = norm(np.cross(Tn, d))
    r = interp(t, [(0, .034), (.10, .050), (.25, .054), (.5, .047), (1, .036)]); L = interp(t, [(0, .004), (.25, .030), (.48, .095), (.7, .150), (.9, .172), (1, .172)]) * drop; hb = interp(t, [(0, .034), (.2, .046), (.35, .040), (.6, .030), (1, .020)])
    M = lod(36, 16); ph = np.linspace(0, 2 * pi, M, endpoint=False); G = np.zeros((T_, M, 3)); dr = []
    for i in range(T_):
        u = (1 - np.cos(ph)) / 2; u = lerp(u, sstep(0, 1, u) ** .9, .25); s = -r[i] + u * (2 * r[i] + L[i]); th = lerp(r[i], hb[i], sstep(0, 1, np.clip((s - r[i] * .2) / (L[i] + r[i] * .8), 0, 1)))
        w = np.sign(np.sin(ph)) * np.abs(np.sin(ph)) ** .62 * th
        w = w + .0042 * np.sin(t[i] * 13 + u * 5.) * sstep(.25, .5, t[i]) * np.sin(ph) ** 2 * np.sign(np.sin(ph))
        G[i] = C[i] + np.outer(s, d[i]) + np.outer(w, sd[i]); dr.append(np.clip((s - r[i]) / .172, 0, 1))
    # turn the opening inwards: gives the sleeve an edge and a dark inside
    last = G[-1]; cen = C[-1] + d[-1] * (L[-1] / 2); inn = [cen + (last - cen) * k - Tn[-1] * dd for k, dd in ((.955, .000), (.92, .010), (.86, .022))]
    V = np.concatenate([G.reshape(-1, 3), *inn]); F = grid_faces(T_ + 3, M, wrap=True) + [tuple(range(M)), tuple(range((T_ + 2) * M, (T_ + 3) * M))[::-1]]
    sh = np.r_[np.zeros(T_ * M), np.full(M * 3, -.9)]
    p = Piece(V, F, None, 0, sh=sh, gr=np.r_[np.repeat(t, M), np.ones(M * 3)], dr=np.r_[np.concatenate(dr), np.tile(dr[-1], 3)]); q = F[T_ // 2 * M]; a = V[list(q)]; c = G[T_ // 2].mean(0)
    if np.cross(a[1] - a[0], a[2] - a[0]) @ (a.mean(0) - c) < 0: p.f = [f[::-1] for f in F]
    n = p.auto_normals(); p.n = n
    p.m = [1 if min(f) >= T_ * M - M and max(f) >= T_ * M else 0 for f in p.f]
    X = C.mean(0); S = []
    def st(path, h=.0014):
        path = [(a_ * (T_ - 1) / 39, b_ * M / 36) for a_, b_ in path]
        k = stroke_grid(G, path, h, wrap=True, out=None); m = len(k.v) // 2
        # outward = away from the local section centre
        i = int(round(np.mean([q[0] for q in path]))); o = G[min(max(i, 0), T_ - 1)].mean(0)
        if (k.v.mean(0) - o) @ k.n.mean(0) < 0:
            k = stroke_grid(G, path, h, wrap=True, lift=-.0010); k.n = -k.n; k.f = [z[::-1] for z in k.f]
        S.append(k)
    for pth in ([(17, 5), (22, 9), (27, 13)], [(18, 8), (22, 13), (25, 16.5)], [(20, 3), (27, 6), (34, 8)], [(6, 6), (10, 10), (13, 13)],
                [(17, 31), (22, 27), (27, 23)], [(18, 28), (22, 23), (25, 19.5)], [(20, 33), (27, 30), (34, 28)], [(6, 30), (10, 26), (13, 23)]): st(pth)
    for c_ in (5, 31): st([(37.6, c_), (37.6, 18 + (c_ - 18) * .5), (37.6, 18 + (c_ - 18) * .15)], .0009)
    return p, S

# ---------------------------------------------------------------- hands
def hand_sdf(front):
    """her left hand; `front` slides it over the other one"""
    y0 = -.180 - front; d = A(-.50, 0, -.866); e = A(.866, 0, -.50); pc = A(.030, y0, .556); pe = pc + d * .022
    def f(p):
        q = p.copy(); q[..., 1] = y0 + (p[..., 1] - y0) / .74
        m = cap(q, pc + A(.004, 0, .010), pe, .0215, .0235)
        m = smin(m, cap(p, A(.086, -.112 - front * .3, .619), pc + A(.005, .005, .014), .0140, .0152), .026)
        for k in range(4):
            o = (k - 1.5) * .0112; b = pe + e * o; L = [.030, .035, .033, .026][k]; m = smin(m, cap(q, b, b + d * L + A(0, .003, 0), .0078, .0066), .0045)
        m = smin(m, cap(p, pc + A(-.014, -.004, .004), pc + A(-.030, -.006, -.016), .0085, .0070), .008); return m * .9
    L = []
    for k in range(3):
        o = (k - 1.) * .0112; b = pe + e * o + A(0, -.03, 0); L.append([b + d * .002, b + d * .018, b + d * .036])
    return f, L
def hands():
    out, st = [], []
    for fr, s, q in ((.0125, 1, 1500), (-.004, -1, 1500)):
        f, L = hand_sdf(fr); v, F, n = sdf_mesh(f, (-.05, -.240, .485), (.10, -.096, .645), .0036, q); p = Piece(v, F, n, 0, sh=.04)
        T = [stroke_sdf(f, l, .00095, .0006, 14) for l in L]
        out.append(p if s > 0 else p.mirrored()); st += [x if s > 0 else x.mirrored() for x in T]
    return join(out), join(st)

# ---------------------------------------------------------------- feet
FX = .056
def foot_sdf(p):
    """tabi: split big toe"""
    q = p - A(FX, 0, 0); m = ell(q, (0, -.030, .046), (.0305, .066, .0235)); m = smin(m, ell(q, (.0, .022, .050), (.0265, .032, .028)), .02)
    m = smin(m, cap(q, (0, .020, .060), (0, .020, .150), .0270, .0300), .022)
    m = smin(m, ell(q, (-.0135, -.082, .042), (.0140, .0210, .0165)), .008); m = smin(m, ell(q, (.0125, -.076, .041), (.0190, .0220, .0160)), .006)
    return smax(m, .0255 - p[..., 2], .006)
def sole(z0, z1, grow=0., taper=0.):
    n = 40; th = np.linspace(0, 2 * pi, n, endpoint=False); c, s = np.cos(th), np.sin(th)
    x = (.0365 + grow + .004 * (-s)) * np.sign(c) * np.abs(c) ** .75 + .003 * (-s); y = -.030 + (.0800 + grow) * np.sign(s) * np.abs(s) ** .85; R = []
    for z, k in ((z0, .955), (z0 + .002, .985), ((z0 + z1) / 2, 1 - taper), (z1 - .002, 1.), (z1, .965)): R.append(np.stack([FX + x * k, -.030 + (y + .030) * k, z + .005 * sstep(-.05, -.11, y)], -1))
    nr = np.stack([x / .0365 ** 2, (y + .030) / .08 ** 2, 0 * x], -1); nr = norm(nr)
    V = np.concatenate(R + [R[0], R[4]]); F = grid_faces(5, n, wrap=True) + [tuple(range(5 * n, 6 * n))[::-1], tuple(range(6 * n, 7 * n))]
    N = np.concatenate([np.tile(nr, (5, 1)), np.tile(A(0, 0, -1), (n, 1)), np.tile(A(0, 0, 1), (n, 1))]); return orient(Piece(V, F, N, 0, sh=0.))
def feet():
    v, F, n = sdf_mesh(foot_sdf, (FX - .05, -.12, .018), (FX + .05, .065, .16), .0042, 1600); n[:, 2] = np.where(v[:, 2] < .045, np.maximum(n[:, 2], .15), n[:, 2]); t = Piece(v, F, n, 0, sh=0.)
    split = stroke_sdf(foot_sdf, [(FX - .001, -.104, .045), (FX - .001, -.088, .060), (FX - .001, -.072, .070)], .0011, .0006, 12)
    seam = stroke_sdf(foot_sdf, [(FX - .031, -.02, .05), (FX - .030, .01, .055), (FX - .029, .03, .052)], .0008, .0006, 12)
    S = []
    for sx, yy in ((-1, .012), (1, .012)):
        pts = [A(FX - .001, -.072, .066), A(FX + sx * .014, -.052, .0745), A(FX + sx * .027, -.022, .063), A(FX + sx * .034, yy, .026)]
        c = spline(pts, 18); c[1:-3] = project(foot_sdf, c[1:-3], 6); g = grad(foot_sdf, c); c[1:-3] += g[1:-3] * .0035; S.append(tube(c, [(0, .0052), (.5, .0062), (1, .0050)], 22, 10))
    S.append(tube([A(FX - .001, -.074, .064), A(FX - .001, -.082, .046), A(FX - .001, -.082, .026)], .0045, 10, 8))
    z = [sole(.0, .019), ]; top = sole(.0185, .0245, -.0015)
    both = lambda L: join([p for q in L for p in (q, q.mirrored())])
    return both([t]), both([split, seam]), both(z), both([top]), both(S)

def materials():
    toon('Kimono', '332C2C', '1F1A1A', thr=.50, soft=.018, rim='221D1C', rimw=.26)
    toon('KimonoLining', '4B1A22', '2C0F15', thr=.5, w=0.)
    toon('Obi', '2A2325', '181414', thr=.50, soft=.018, rim='2A2424', rimw=.24)
    toon('Collar', '332C2C', '1F1A1A', thr=.48, soft=.018, rim='1C181A')
    toon('WhiteCollar', 'FFFCF8', 'D9CDD0', thr=.42, soft=.02); toon('Tabi', 'FFFDFA', 'D8CED2', thr=.44, soft=.02)
    toon('Zori', '2A2226', '181215', thr=-1., w=0.); toon('ZoriTop', '5A4540', '3B2B29', thr=.5); toon('Cord', '9A2630', '64141D', thr=.48)
    flat('Ink', '0F0A0A'); flat('InkWine', '5A2026'); flat('InkSkin', 'B9705F'); flat('InkSoft', '8F8288')

def build():
    materials(); R = []
    R.append(make('Kimono bodice', bodice(), ['Kimono'], 'Body', outline=.0042))
    c = collars(); R.append(make('Collar white', join(c['white']), ['WhiteCollar'], 'Body', outline=.0018)); R.append(make('Collar', join(c['black']), ['Collar'], 'Body', outline=.0030))
    s, L = skirt(); R.append(make('Kimono skirt', s, ['Kimono'], 'Body', outline=.0045)); R.append(make('Kimono skirt strokes', join(L), ['Ink'], 'Body', outline=0))
    fold, _ = ring_band(.588, .628, .0210, .017, .005); R.append(make('Kimono fold-over', fold, ['Kimono'], 'Body', outline=.0034))
    o, G = ring_band(.620, .738, .0245, .0235, .003, R=13); Rs = (G.shape[0] - 1) / 12; R.append(make('Obi', o, ['Obi'], 'Body', outline=.0042))
    n = G.shape[1]; ln = []
    for row in (2.2, 9.8):
        k = stroke_grid(np.concatenate([G, G[:, :1]], 1), [(row * Rs, 0), (row * Rs, n * .33), (row * Rs, n * .66), (row * Rs, n)], .0012, n=120, out=A(0, YC, .68), flat_ends=True); k.m = [0] * len(k.f); ln.append(k)
    R.append(make('Obi lines', join(ln), ['InkWine'], 'Body', outline=0))
    a = np.linspace(0, 360, 49); cd = torso(np.full(49, .679), a, .0300); cord = [tube(cd, .0052, 90, 8, caps=False)]
    kn = torso(.679, 0, .0365); cord += [orient(Piece(*(lambda v, F, nn: (v, F, nn))(*sdf_mesh(lambda p: smin(ell(p, kn, (.0125, .0065, .0085)), ell(p, kn + A(0, -.002, 0), (.005, .008, .0095)), .004), kn - .02, kn + .02, .002, 300)), 0, sh=0.))]
    R.append(make('Obi cord', join(cord), ['Cord'], 'Body', outline=.0022, omat='Outline'))
    b, bs = bow_pieces(L=.135, H=.068, D=.046, raise_=10, back=8, tail=.155, wr=.0055, tailw=.85, tw=14, spread=.62, ink=0); b, bs = join(b), join(bs); k = A(0, .012 + .088 + .042, .700); b.v = b.v + k; bs.v = bs.v + k
    R.append(make('Obi bow', b, ['Obi'], 'Body', outline=.0040)); R.append(make('Obi bow strokes', bs, ['Ink'], 'Body', outline=0))
    p, S = sleeve(); R.append(make('Sleeves', join([p, p.mirrored()]), ['Kimono', 'KimonoLining'], 'Body', outline=.0045))
    S = join(S); R.append(make('Sleeve strokes', join([S, S.mirrored()]), ['Ink'], 'Body', outline=0))
    h, hs = hands(); R.append(make('Hands', h, ['Skin'], 'Body', outline=.0030, omat='OutlineSkin')); R.append(make('Hand strokes', hs, ['InkSkin'], 'Body', outline=0))
    t, ts, z, zt, st = feet(); R.append(make('Tabi', t, ['Tabi'], 'Body', outline=.0030)); R.append(make('Tabi strokes', ts, ['InkSoft'], 'Body', outline=0))
    R.append(make('Zori sole', z, ['Zori'], 'Body', outline=.0030)); R.append(make('Zori top', zt, ['ZoriTop'], 'Body', outline=.0015)); R.append(make('Zori straps', st, ['Zori'], 'Body', outline=.0022))
    return R
