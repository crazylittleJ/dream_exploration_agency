"""影子居民、熄燈人、迴聲、守燈人。  python enemies.py OUT_DIR [名稱...]"""
import sys
from gamekit import *
from scipy.interpolate import PchipInterpolator
pi, sin, cos = np.pi, np.sin, np.cos; out = os.path.abspath(sys.argv[1])
def shades():
    paint('Shadow', '5A4392', '2C1C54', .52); paint('Deep', '3A2868', '1D1140', .52); paint('Claw', 'B9A4F0', '7C63C0', .5); paint('EyeRed', 'FF5A6E', thr=1.); paint('EyePale', 'D9F4FF', thr=1.); paint('Metal', '9AA2BC', '59607E', .55); paint('Rust', 'B0705A', '6E4040'); paint('Cloth', '8A3D5A', '55233F'); paint('Straw', 'C9A86A', '8C6C46'); paint('Wood', '7A5B4C', '4C3530'); paint('Mouth', '150B26'); paint('Paper', '6B6A86', '45435F'); paint('Blue', '6F8FE0', '4560A8')
def hem(rings, k=9, amp=.03, seed=0, mat=0, n=40):
    """robe of shadow: lofted rings whose lowest ones are ragged; rings = (z, rx, ry, cy)"""
    R = np.array(rings, float); z = np.linspace(0, 1, 22); P = PchipInterpolator(np.linspace(0, 1, len(R)), R, axis=0)(z); th = np.linspace(0, 2 * pi, n, endpoint=False); G = []
    for i, (h, rx, ry, cy) in enumerate(P):
        w = sstep(.45, 0, z[i]); r = 1 + w * .10 * sin(th * k + seed) + w * .05 * sin(th * (k * 2 + 1)); G.append(np.stack([rx * r * sin(th), cy - ry * r * cos(th), h + w ** 2 * amp * (1 + sin(th * k + seed + 1.2))], -1))
    G = np.array(G); p = orient(Piece(G.reshape(-1, 3), grid_faces(len(G), n, wrap=True) + [tuple(range(n))[::-1], tuple(range((len(G) - 1) * n, len(G) * n))], None, mat, sh=0.)); p.at['sh'] = np.repeat(-.35 * sstep(.35, 0, z), n); p.n = p.auto_normals(); return p
def arm_(pts, r, side, n=18): p = tube(pts, r, n, 9); return p if side > 0 else p.mirrored()
def bones(h, sh, el, wr, head_, extra=()):
    B = {'root': ((0, 0, 0), (0, .1, 0), None), 'hips': ((0, 0, h * .30), (0, 0, h * .5), 'root'), 'chest': ((0, 0, h * .5), (0, 0, h * .74), 'hips'), 'head': (head_[0], head_[1], 'chest')}
    for s, n in ((1, 'L'), (-1, 'R')): k = A(s, 1, 1); B |= {f'upper_arm.{n}': (A(*sh) * k, A(*el) * k, 'chest'), f'forearm.{n}': (A(*el) * k, A(*wr) * k, f'upper_arm.{n}'), f'hand.{n}': (A(*wr) * k, (A(*wr) + (A(*wr) - A(*el)) * .4) * k, f'forearm.{n}')}
    for n, a, b, p in extra: B[n] = (a, b, p)
    return B
def bodyw(p, h): z = p.v[:, 2] / h; r = sstep(.26, .04, z); c = sstep(.38, .60, z); return {'root': r, 'hips': np.maximum(1 - r - c, 0), 'chest': c}
def armw(p, sh, el, wr, n):
    P = np.array([sh, el, wr], float); q = p.v * A(1 if n == 'L' else -1, 1, 1); d1 = np.linalg.norm(q - P[0], axis=1); L1, L2 = np.linalg.norm(P[1] - P[0]), np.linalg.norm(P[2] - P[1]); t = np.zeros(len(q))
    u1 = np.clip((q - P[0]) @ (P[1] - P[0]) / L1 ** 2, 0, 1); u2 = np.clip((q - P[1]) @ (P[2] - P[1]) / L2 ** 2, 0, 1.4); e1 = np.linalg.norm(q - P[0] - u1[:, None] * (P[1] - P[0]), axis=1); e2 = np.linalg.norm(q - P[1] - u2[:, None] * (P[2] - P[1]), axis=1); f = np.where(e2 < e1, .5 + .5 * np.minimum(u2, 1), .5 * u1)
    a = sstep(.16, .02, f); w = sstep(.44, .58, f); h = sstep(.93, 1., f) * .8; return {'chest': a, f'upper_arm.{n}': np.maximum(1 - a - w, 0), f'forearm.{n}': w * (1 - h), f'hand.{n}': w * h}
def claws(m, wr, d, n, l=.13, r=.016, mat='Claw', k=3):
    for i in range(k):
        q = (i - (k - 1) / 2) * .030; a = A(*wr) + A(q * .6, q, 0); b = a + norm(A(*d)) * l + A(q * .8, 0, 0); p = tube([a, (a + b) / 2 + A(0, .012, 0), b], [(0, r), (.6, r * .8), (1, .002)], 8, 6); m.add(p if n == 'L' else p.mirrored(), mat, f'hand.{n}', .003)
def dweller():
    sh, el, wr = (.17, -.02, .86), (.33, -.04, .62), (.34, -.20, .40); m = Model('Dweller', bones(1.3, sh, el, wr, ((0, -.04, .95), (0, -.08, 1.35)))); p = hem([(.0, .34, .30, .03), (.18, .30, .27, .03), (.45, .23, .21, .02), (.72, .215, .19, 0), (.90, .17, .15, -.02), (1.0, .08, .08, -.03)], 8, .035); m.add(p, 'Shadow', bodyw(p, 1.3), .005)
    f = lambda q: smin(ell(q, (0, -.07, 1.13), (.205, .195, .20)), ell(q, (.06, .04, 1.30), (.05, .05, .09)), .09); m.add(solid(f, (-.26, -.30, .88), (.26, .18, 1.46), .022), 'Shadow', 'head', .005)
    for s in (1, -1): x = s * .075; y = -.235; m.add(solid(lambda q: ell(q, (x, -.235, 1.15 - .012 * (s > 0)), (.034, .030, .046)), (x - .05, y - .05, 1.08), (x + .05, y + .05, 1.22), .012), 'EyeRed', 'head', 0)
    a = np.linspace(-1, 1, 11); m.add(tube(np.stack([a * .07, -.262 + .03 * a * a, 1.055 - .016 * np.cos(a * 9)], -1), .0075, 18, 5), 'Mouth', 'head', 0)
    for s, n in ((1, 'L'), (-1, 'R')): p = arm_([A(.10, -.01, .88), sh, el, wr], [(0, .055), (.35, .055), (.7, .050), (1, .062)], s); m.add(p, 'Shadow', armw(p, sh, el, wr, n), .0045); claws(m, wr, (.02, -.30, -.85), n)
    p = loft([.70, .72, .80, .82], [.222, .232, .214, .20], [.198, .206, .190, .18], n=32); m.add(p, 'Cloth', 'chest', .004); return m
def snuffer():
    sh, el, wr = (.15, 0, 1.34), (.28, -.03, 1.06), (.24, -.24, .92); g = A(-.24, -.26, .90); m = Model('Snuffer', bones(1.9, sh, el, wr, ((0, -.02, 1.46), (0, -.03, 1.9)), [('weapon', g, g + A(0, -.1, 0), 'hand.R')])); p = hem([(.0, .30, .27, .03), (.25, .25, .22, .03), (.7, .16, .15, .02), (1.1, .165, .14, 0), (1.36, .17, .13, 0), (1.46, .07, .07, -.01)], 7, .05); m.add(p, 'Deep', bodyw(p, 1.9), .005)
    m.add(solid(lambda q: ell(q, (0, -.03, 1.60), (.145, .145, .175)), (-.2, -.22, 1.38), (.2, .16, 1.82), .020), 'Deep', 'head', .005); m.add(solid(lambda q: ell(q, (0, -.172, 1.60), (.058, .022, .058)), (-.08, -.22, 1.5), (.08, -.12, 1.7), .012), 'EyePale', 'head', 0)
    m.add(lathe([(.10, 0), (.24, .004), (.245, .022), (.155, .030), (.140, .06), (.150, .26), (.145, .275), (.05, .28)], A(0, -.01, 1.72), A(0, .10, 1), 26), 'Shadow', 'head', .005); m.add(lathe([(.150, .035), (.152, .075), (.140, .078)], A(0, -.01, 1.72), A(0, .10, 1), 26), 'Cloth', 'head', .003); m.add(lathe([(.16, 0), (.19, .05), (.14, .09)], A(0, 0, 1.36), A(0, 0, 1), 22), 'Cloth', 'chest', .004)
    for s, n in ((1, 'L'), (-1, 'R')): p = arm_([A(.08, 0, 1.36), sh, el, wr], [(0, .05), (.4, .046), (.8, .040), (1, .048)], s); m.add(p, 'Deep', armw(p, sh, el, wr, n), .0045); claws(m, wr, (.0, -.6, -.6), n, .09, .014)
    f = A(0, -1, 0); m.add(tube([g - f * .55, g, g + f * .95], .019, 14, 8), 'Wood', 'weapon', .004); m.add(tube([g + f * .95, g + f * 1.10 + A(0, 0, .0), g + f * 1.16 + A(0, 0, -.05)], .016, 10, 8), 'Metal', 'weapon', .004); m.add(lathe([(.012, .12), (.05, .11), (.085, .03), (.11, -.03), (.10, -.03)], g + f * 1.16 + A(0, 0, -.16), A(0, 0, 1), 20), 'Metal', 'weapon', .0045); return m
def echo():
    sh, el, wr = (.17, 0, 1.10), (.30, .0, .95), (.36, -.06, .78); m = Model('Echo', bones(1.5, sh, el, wr, ((0, 0, 1.16), (0, 0, 1.5)))); p = hem([(.30, .05, .05, .10), (.45, .13, .12, .08), (.70, .20, .18, .03), (.95, .19, .16, 0), (1.10, .12, .10, 0), (1.18, .05, .05, 0)], 6, .03); m.add(p, 'Blue', bodyw(p, 1.5), .005); c = A(0, .03, 1.34); f = norm(A(0, -1, .05))
    m.add(lathe([(.03, -.16), (.085, -.14), (.09, -.02), (.06, .0), (.075, .05), (.13, .12), (.20, .17), (.265, .20), (.27, .215), (.255, .215)], c, f, 30, caps=(1, 0)), 'Metal', 'head', .005); m.add(lathe([(.252, .214), (.18, .165), (.10, .10), (.03, .08)], c, f, 30, caps=(0, 1), flip=True), 'Mouth', 'head', 0); m.add(lathe([(.02, .085), (.055, .095), (.045, .13), (.01, .14)], c, f, 18), 'EyeRed', 'head', 0); m.add(rbox(c + A(0, .13, -.08), (.035, .035, .10), .01), 'Rust', 'head', .004); m.add(lathe([(.262, .20), (.282, .205), (.282, .222), (.262, .226)], c, f, 30, caps=(0, 0)), 'Rust', 'head', .003)
    for s, n in ((1, 'L'), (-1, 'R')): p = arm_([A(.09, 0, 1.08), sh, el, wr], [(0, .045), (.5, .036), (1, .020)], s); m.add(p, 'Blue', armw(p, sh, el, wr, n), .004)
    return m
def keeper():
    sh, el, wr = (.46, 0, 2.55), (.78, -.06, 1.92), (.66, -.52, 1.55); g = A(-.66, -.56, 1.50); L = A(-.66, -1.72, 1.62); m = Model('Keeper', bones(3.5, sh, el, wr, ((0, -.10, 2.72), (0, -.18, 3.4)), [('weapon', g, g + A(0, -.3, 0), 'hand.R'), ('lamp', L, L + A(0, 0, -.3), 'weapon')]))
    p = hem([(.0, .86, .78, .06), (.4, .74, .66, .06), (1.1, .56, .48, .05), (1.8, .54, .42, .02), (2.4, .56, .40, 0), (2.68, .34, .28, -.04), (2.80, .17, .16, -.06)], 11, .09, n=60); m.add(p, 'Deep', bodyw(p, 3.5), .010)
    p = hem([(1.50, .74, .60, .05), (1.75, .72, .58, .04), (2.2, .68, .52, .02), (2.55, .58, .44, 0), (2.76, .30, .26, -.05)], 9, .10, 2., n=56); w = .45 * sstep(.35, .60, np.abs(p.v[:, 0])); m.add(p, 'Shadow', {'chest': 1 - w, 'upper_arm.L': w * (p.v[:, 0] > 0), 'upper_arm.R': w * (p.v[:, 0] < 0)}, .010)
    m.add(solid(lambda q: ell(q, (0, -.16, 2.98), (.30, .29, .33)), (-.4, -.55, 2.6), (.4, .2, 3.4), .04), 'Mouth', 'head', .008)
    for s in (1, -1): m.add(solid(lambda q: ell(q, (s * .115, -.43, 2.97), (.050, .035, .030)), (s * .115 - .08, -.5, 2.9), (s * .115 + .08, -.36, 3.04), .015), 'EyePale', 'head', 0)
    th = 48; pr = [(.02, .50), (.10, .46), (.32, .30), (.56, .13), (.80, .0), (.81, -.025), (.55, .08), (.30, .24)]; m.add(lathe(pr, A(0, -.10, 3.08), norm(A(0, -.10, 1)), 40), 'Straw', 'head', .010)
    for k in range(18):
        a = 2 * pi * k / 18; P = [A(0, -.10, 3.08) + A(r * sin(a), -r * cos(a) - .10 * h, h + .012) for r, h in ((.10, .46), (.32, .30), (.56, .13), (.79, .005))]; m.add(tube(P, .010, 8, 5), 'Wood', 'head', 0)
    m.add(tube([A(-.30, -.20, 2.66), A(0, -.36, 2.60), A(.30, -.20, 2.66), A(.30, .16, 2.70), A(0, .26, 2.72), A(-.30, .16, 2.70), A(-.30, -.20, 2.66)], .085, 40, 10), 'Cloth', 'chest', .008); p = sheet_(A(.20, .22, 2.66), A(.34, .62, 1.55), .16); m.add(p, 'Cloth', {'chest': sstep(1.6, 2.6, p.v[:, 2]), 'hips': sstep(2.6, 1.6, p.v[:, 2])}, .008)
    for s, n in ((1, 'L'), (-1, 'R')): p = arm_([A(.25, 0, 2.58), sh, el, wr], [(0, .13), (.35, .135), (.7, .12), (1, .15)], s, 26); m.add(p, 'Deep', armw(p, sh, el, wr, n), .009); claws(m, wr, (-.05, -.8, -.5), n, .26, .042, 'Claw', 4)
    f = norm(A(0, -1, .10)); m.add(tube([g - f * 1.1, g, g + f * 1.0, L + A(0, .06, .20), L + A(0, -.02, .26)], .040, 26, 10), 'Wood', 'weapon', .008); m.add(tube([L + A(0, -.02, .24), L + A(0, -.02, .10)], .014, 6, 6), 'Metal', 'lamp', .004); c = L + A(0, -.02, -.16)
    m.add(loft([.30, .27, .24], [.03, .21, .19], [.03, .21, .19], 0, 0, n=24, k=4).__class__(loft([.30, .27, .22], [.03, .21, .19], [.03, .21, .19], 0, 0, n=24, k=4).v + c, loft([.30, .27, .22], [.03, .21, .19], [.03, .21, .19], 0, 0, n=24, k=4).f, loft([.30, .27, .22], [.03, .21, .19], [.03, .21, .19], 0, 0, n=24, k=4).n, 0, sh=0.), 'Metal', 'lamp', .006)
    m.add(rbox(c, (.145, .145, .20), .03), 'Paper', 'lamp', .006); m.add(rbox(c - A(0, 0, .22), (.18, .18, .03), .012), 'Metal', 'lamp', .006)
    for sx in (1, -1):
        for sy in (1, -1): m.add(tube([c + A(.15 * sx, .15 * sy, -.2), c + A(.15 * sx, .15 * sy, .22)], .016, 4, 6), 'Metal', 'lamp', .004)
    return m
def sheet_(a, b, w):
    from hair import sheet
    G = []
    for t in np.linspace(0, 1, 14): c = lerp(a, b, t) + A(.04 * sin(t * 7), .10 * sin(t * 3), 0); G.append(np.stack([c + A(q * w * (1 + .25 * t), 0, .02 * abs(q)) for q in np.linspace(-1, 1, 7)]))
    return sheet(np.array(G), .012, (0., -.4))
def act_small(r, kind):
    S = {'dweller': {'upper_arm.L': (-14, 8, 0), 'upper_arm.R': (-14, -8, 0), 'chest': (10, 0, 0)}, 'snuffer': {'weapon': (52, 0, -8), 'upper_arm.L': (0, 14, 0), 'upper_arm.R': (-6, 0, 0)}, 'echo': {'upper_arm.L': (0, 10, 0), 'upper_arm.R': (0, -10, 0)}, 'keeper': {'chest': (8, 0, 0), 'weapon': (-18, 0, -4), 'upper_arm.L': (6, 10, 0)}}[kind]; W = 2 * pi
    def sway(a, k=1.): return {'chest': (2 * sin(a) * k, 0, 3 * sin(a) * k), 'head': (-2 * sin(a - .6) * k, 0, 4 * sin(a + .5) * k), 'upper_arm.L': (5 * sin(a) * k, 3 * sin(a) * k, 0), 'upper_arm.R': (-5 * sin(a) * k, -3 * sin(a) * k, 0), 'hips@': (0, 0, .02 * sin(a) * k), 'lamp': (8 * sin(a - 1), 6 * sin(a), 0)}
    idle = lambda t: add_pose(S, sway(W * t)); action(r, 'Idle', 48, idle)
    def move(t): a = W * t; return add_pose(S, sway(a, 1.6), {'hips': (10, 7 * sin(a), 0), 'chest': (8, -4 * sin(a), 8 * sin(a)), 'head': (-14, 0, -6 * sin(a)), 'upper_arm.L': (-34 + 22 * sin(a), 0, 0), 'upper_arm.R': ((-34 if kind != 'snuffer' else -10) - 22 * sin(a) * (kind != 'snuffer'), 0, 0), 'hips@': (0, 0, .03 * abs(sin(a)))})
    action(r, 'Move', 20 if kind != 'keeper' else 32, move)
    if kind == 'dweller':
        wind = add_pose(S, {'chest': (-22, 0, -18), 'upper_arm.R': (-120, -20, 0), 'upper_arm.L': (-100, 20, 0), 'head': (16, 0, 0), 'hips@': (0, .08, .06)}); hit = add_pose(S, {'chest': (30, 0, 14), 'upper_arm.R': (-36, 0, 34), 'upper_arm.L': (-30, 0, -34), 'head': (-26, 0, 0), 'hips@': (0, -.22, -.04)}); action(r, 'Attack', 20, lambda t: keyed(t, (0, S), (.45, wind), (.60, hit), (.76, hit), (1, S)))
    if kind == 'snuffer':
        up = add_pose(S, {'upper_arm.R': (-58, 0, 16), 'upper_arm.L': (-60, 0, -20), 'weapon': (-36, 0, 0), 'chest': (-8, 0, 0)}); action(r, 'Attack', 30, lambda t: add_pose(keyed(t, (0, S), (.25, up), (.85, up), (1, S)), {'weapon': (4 * sin(W * t * 3), 0, 0)})); jab = add_pose(S, {'weapon': (-50, 0, 0), 'upper_arm.R': (-50, 0, 10), 'chest': (16, 0, 24), 'hips@': (0, -.25, 0)}); wind = add_pose(S, {'weapon': (-50, 0, 0), 'upper_arm.R': (34, 0, 0), 'chest': (0, 0, -26)}); action(r, 'Jab', 20, lambda t: keyed(t, (0, S), (.45, wind), (.58, jab), (.72, jab), (1, S)))
    if kind == 'echo':
        wind = add_pose(S, {'head': (-26, 0, 0), 'chest': (-14, 0, 0), 'hips@': (0, .12, .06)}); hit = add_pose(S, {'head': (10, 0, 0), 'chest': (20, 0, 0), 'hips@': (0, -.10, 0), 'upper_arm.L': (30, 30, 0), 'upper_arm.R': (30, -30, 0)}); action(r, 'Attack', 20, lambda t: keyed(t, (0, S), (.50, wind), (.60, hit), (.75, hit), (1, S)))
    if kind == 'keeper':
        w = add_pose(S, {'chest': (-6, 0, -50), 'upper_arm.R': (20, 20, -50), 'weapon': (18, 0, -50), 'head': (0, 0, 40)}); h = add_pose(S, {'chest': (16, 0, 52), 'upper_arm.R': (-30, 10, 74), 'weapon': (14, 0, -34), 'head': (0, 0, -40), 'upper_arm.L': (20, 30, 0)}); action(r, 'Sweep', 36, lambda t: keyed(t, (0, S), (.45, w), (.62, h), (.80, h), (1, S)))
        u = add_pose(S, {'chest': (-22, 0, 0), 'upper_arm.R': (-130, 0, 10), 'upper_arm.L': (-130, 0, -10), 'weapon': (-10, 0, 0), 'head': (-10, 0, 0), 'hips@': (0, 0, .18)}); d = add_pose(S, {'chest': (36, 0, 0), 'upper_arm.R': (-40, 0, 12), 'upper_arm.L': (-50, 0, -14), 'weapon': (30, 0, 0), 'head': (-30, 0, 0), 'hips@': (0, -.1, -.22)}); action(r, 'Slam', 40, lambda t: keyed(t, (0, S), (.50, u), (.62, d), (.82, d), (1, S)))
        c = add_pose(S, {'chest': (-14, 0, 0), 'upper_arm.L': (-110, 30, 0), 'upper_arm.R': (-60, -20, 0), 'head': (-16, 0, 0), 'hips@': (0, 0, .10)}); action(r, 'Summon', 48, lambda t: add_pose(keyed(t, (0, S), (.3, c), (.8, c), (1, S)), {'forearm.L': (0, 0, 10 * sin(W * 3 * t))}))
        k = add_pose(S, {'hips@': (0, 0, -.42), 'chest': (34, 0, 0), 'head': (16, 0, 0), 'upper_arm.R': (-46, 0, 18), 'weapon': (10, 0, 0), 'upper_arm.L': (-20, 0, -10)}); action(r, 'Kneel', 40, lambda t: keyed(t, (0, S), (.6, k), (1, k))); g = add_pose(S, {'upper_arm.L': (-76, 30, -10), 'upper_arm.R': (-50, -14, 0), 'weapon': (0, 0, 60), 'chest': (4, 0, 0)}); action(r, 'Guard', 48, lambda t: add_pose(g, sway(W * t)))
    r.animation_data.action = bpy.data.actions['Idle']
ALL = {'Dweller': (dweller, 'dweller', .55), 'Snuffer': (snuffer, 'snuffer', .5), 'Echo': (echo, 'echo', .55), 'Keeper': (keeper, 'keeper', .6)}
def main(ALL, names):
    for who in names or ALL:
        f, k, g = ALL[who]; begin(grid=g, quads=.3); shades(); m = f(); [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; r = m.armature(); act_small(r, k); m.save(out, r)
    sys.stdout.flush(); os._exit(0)
if __name__ == '__main__': main(ALL, sys.argv[2:])
