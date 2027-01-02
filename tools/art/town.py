"""場景套件：街燈小鎮與事務所。每個物件是 Town.glb / Agency.glb 裡的一個節點，單位公尺。  python town.py OUT_DIR"""
import sys
from gamekit import *
from hair import sheet
sin, cos = np.sin, np.cos; out = os.path.abspath(sys.argv[1]); X, Y, Z = np.eye(3)
def colours():
    for n, *c in [('Wall', 'D9C7B0', '9C8796'), ('WallB', 'B9A9B4', '7A6D8C'), ('WallC', 'A58C7C', '6E5A68'), ('Wood', '8A6250', '553B42'), ('WoodD', '5C4244', '3A2A36'), ('WoodL', 'B98A62', '7E5C56'), ('Roof', '5B6A92', '363F68'), ('RoofB', '8C5563', '57344C'), ('RoofC', '54807F', '335157'),
                  ('Stone', '9DA0B8', '666A8C'), ('StoneD', '767A98', '4B4F72'), ('Iron', '4A5068', '2C3048'), ('Red', 'D8433F', '8C2638'), ('Cream', 'F3E8CF', 'B5A6A6'), ('Navy', '3F5A94', '27386A'), ('Green', '4E8A5C', '2E5A4C'), ('Leaf', '6FA368', '3C6A5C'), ('Sakura', 'F7B9CE', 'C07BA6'), ('SakuraD', 'E596B6', 'A06192'), ('Bark', '6E5048', '453238'), ('Paper', 'FBE9C4', 'C9AE9A'),
                  ('Metal', 'B8C0D4', '78809C'), ('Blue', '5FA0D8', '37679C'), ('Yellow', 'F0C04E', 'B07F3C'), ('Dark', '2C2E44', '1B1C30'), ('Pink', 'E08AA0', '9C5878'), ('Orange', 'E88A4A', 'A4563A'), ('Rug', 'A8404A', '6E2A3E'), ('Brass', 'E2B65A', '9C7440'), ('Screen', '2E6E78', '1F4C5A'), ('White', 'F6F4F2', 'B8B4C6')]: paint(n, *c)
    paint('WinOff', '35406A', '2A3256'); paint('Glow', 'FFD58A', thr=1.); paint('GlowC', '8FF2E6', thr=1.); paint('Sky', 'A9C8FF', thr=1.); paint('Ink', '241C2A')
B = lambda m, mat, c, h, r=.02, o=.5: m.add(rbox(c, h, r, seg=1), mat, 'x', o * .01)
def cyl(m, mat, a, b, r, r2=None, n=12, o=.5): a, b = A(*a), A(*b); m.add(lathe([(r * .92, 0), (r, .01), (r if r2 is None else r2, np.linalg.norm(b - a) - .01), ((r if r2 is None else r2) * .92, np.linalg.norm(b - a))], a, b - a, n), mat, 'x', o * .01)
def roof(m, mat, w, d, h, rise, over=.55, ribs=None, c=(0, 0), ridge='Dark', axis=0):
    """tiled gable; ridge runs along x (axis 0) or y (axis 1)"""
    L, D = (w, d) if axis == 0 else (d, w); ribs = ribs or int(L * 3.2); xs = np.linspace(-L / 2 - over * .7, L / 2 + over * .7, ribs * 4 + 1); t = np.linspace(0, 1, 7)
    def put(P): Q = P if axis == 0 else np.stack([-P[..., 1], P[..., 0], P[..., 2]], -1); return Q + A(c[0], c[1], h)
    for s in (1, -1):
        y = s * (D / 2 + over) * t; z = rise * (1 - t) ** 1.18 - .16 * t ** 2 * 1.0; G = np.stack([np.stack([xs, np.full_like(xs, y[i]), z[i] + .055 * np.abs(np.sin(np.linspace(0, ribs * np.pi, len(xs)))) ** .6], -1) for i in range(7)]); m.add(sheet(put(G), .07, (0., -.5)), mat, 'x', .005)
    for x in np.linspace(-L / 2 - over * .5, L / 2 + over * .5, 2): pass
    a, b = put(A(-L / 2 - over * .8, 0, rise + .07)), put(A(L / 2 + over * .8, 0, rise + .07)); m.add(tube([a, (a + b) / 2, b], .12, 6, 8), ridge, 'x', .006)
    for s in (-1, 1):                                                                       # gable walls
        x = s * (L / 2 - .02); q = [A(x, -D / 2, -.05), A(x, D / 2, -.05), A(x, .0, rise - .10)]; V = [put(A(*p)) for p in q]; k = put(A(x - s * .15, 0, 0)) - put(A(x, 0, 0)); p = Piece(np.array(V + [v + k for v in V]), [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], None, 0, sh=-.1); p = orient(p); fl(p); m.add(p, 'Wall', 'x', 0)
def fl(p):
    """split vertices so the piece shades flat"""
    V, F = [], []
    for q in p.f: F.append(tuple(range(len(V), len(V) + len(q)))); V += [p.v[i] for i in q]
    sh = p.at.get('sh', np.zeros(len(p.v)))[[i for q in p.f for i in q]]; p.v, p.f, p.n = np.array(V), F, None; p.at = {'sh': sh}; p.n = p.auto_normals(); return p
def window(m, x, y, z, w, h, lit, frame='WoodD', bars=3):
    B(m, 'Glow' if lit else 'WinOff', (x, y, z), (w / 2, .03, h / 2), .01, 0); B(m, frame, (x, y - .03, z + h / 2 + .04), (w / 2 + .07, .07, .05), .015, .3); B(m, frame, (x, y - .04, z - h / 2 - .04), (w / 2 + .09, .09, .05), .015, .3)
    for i in range(bars + 1): B(m, frame, (x - w / 2 + w * i / bars, y - .035, z), (.026, .03, h / 2), .008, 0)
    B(m, frame, (x, y - .035, z + h * .12), (w / 2, .025, .018), .006, 0)
def house(w, d, h, wall, rf, lit=(1, 1), low='Wood', storey=True, seed=0):
    """front faces -y"""
    m = Model('h', {}); y = -d / 2; B(m, 'StoneD', (0, 0, .12), (w / 2 + .10, d / 2 + .10, .14), .03); B(m, wall, (0, 0, h / 2 + .1), (w / 2, d / 2, h / 2), .03); B(m, low, (0, 0, .68), (w / 2 + .03, d / 2 + .03, .46), .02, .4)
    for x in (-w / 2, w / 2, -w * .16): B(m, 'WoodD', (x, y - .02, h / 2 + .1), (.07, .07, h / 2), .02, .4)
    B(m, 'WoodD', (0, y - .02, h * .52), (w / 2, .07, .07), .02, .4); window(m, w * .20, y - .04, 1.45, w * .42, 1.0, lit[0], bars=5)
    B(m, 'WoodD', (-w * .33, y - .03, 1.05), (w * .15, .05, 1.0), .02, .4); B(m, 'Paper' if lit[0] else 'WallC', (-w * .33, y - .07, 1.20), (w * .125, .03, .72), .01, 0)
    for i in range(4): B(m, 'WoodD', (-w * .33 - w * .125 + w * .25 * i / 3, y - .09, 1.20), (.018, .02, .72), .005, 0)
    if storey:
        for x in (-w * .24, w * .24): window(m, x, y - .04, h * .76, w * .30, .85, lit[1])
        G = []
        for t in np.linspace(0, 1, 4): xs = np.linspace(-w / 2 - .25, w / 2 + .25, int(w * 3.2) * 4 + 1); G.append(np.stack([xs, np.full_like(xs, y + .05 - 1.05 * t), h * .56 - .34 * t + .045 * np.abs(np.sin(np.linspace(0, int(w * 3.2) * np.pi, len(xs)))) ** .6], -1))
        m.add(sheet(np.array(G), .06, (0., -.5)), rf, 'x', .005)
    roof(m, rf, w, d, h + .10, d * .34); return m
def shop(w, d, h, wall, rf, cloth, awning, goods, lit=True):
    m = house(w, d, h, wall, rf, (lit, lit), storey=False); y = -d / 2; B(m, 'WoodD', (0, y - .08, 1.15), (w * .46, .05, 1.1), .02); B(m, 'Glow' if lit else 'WinOff', (0, y - .12, 1.30), (w * .42, .03, .88), .01, 0); G = []
    for t in np.linspace(0, 1, 5): xs = np.linspace(-w * .50, w * .50, 25); G.append(np.stack([xs, np.full_like(xs, y - .1 - 1.25 * t), 0 * xs + 2.62 - .55 * t - .10 * sin(t * np.pi)], -1))
    G = np.array(G); p = sheet(G, .05, (0., -.55)); c = p.v[:, 0]; p.m = [int(np.floor((p.v[list(q)].mean(0)[0] + w) / (w / 8))) % 2 for q in p.f]; m.add(p, [awning, 'Cream'], 'x', .005)
    for i in range(5): x = -w * .40 + w * .80 * i / 4; B(m, cloth, (x, y - .16, 1.95), (w * .088, .014, .24), .008, .3)
    B(m, 'WoodL', (0, y - .05, h * .86), (w * .36, .07, .34), .03); window(m, w * .0, y - .03, h * .86, .01, .01, 0) if 0 else None
    B(m, 'WoodL', (0, y - .72, .42), (w * .40, .34, .05), .02); [B(m, 'Wood', (s * w * .37, y - .72, .20), (.04, .30, .20), .01) for s in (1, -1)]; r = np.random.default_rng(len(goods) + int(w * 10))
    for i in range(int(w * 2.2)): x = -w * .36 + w * .72 * i / (int(w * 2.2) - 1); g = goods[i % len(goods)]; m.add(solid(lambda q: ell(q, (x, y - .72 + .10 * (-1) ** i, .54), (.11, .11, .10)), (x - .16, y - 1.0, .40), (x + .16, y - .4, .70), .05), g, 'x', .004)
    return m
def lamp():
    m = Model('l', {}); m.add(lathe([(.20, 0), (.21, .04), (.16, .10), (.13, .34), (.085, .40), (.060, .48), (.050, 2.55), (.075, 2.60), (.05, 2.66), (.045, 2.80)], A(0, 0, 0), Z, 14), 'Iron', 'x', .006); [m.add(tube([A(s * .04, 0, 2.48), A(s * .22, 0, 2.60), A(s * .30, 0, 2.50)], .020, 8, 6), 'Iron', 'x', .004) for s in (1, -1)]
    m.add(loft([2.78, 2.82, 2.84], [.10, .18, .17], [.10, .18, .17], 0, 0, n=16, k=6), 'Iron', 'x', .005); m.add(loft([3.28, 3.30, 3.40, 3.52, 3.60], [.27, .29, .20, .07, .03], [.27, .29, .20, .07, .03], 0, 0, n=20, k=4), 'Iron', 'x', .006); [cyl(m, 'Iron', (.155 * a, .155 * b, 2.82), (.21 * a, .21 * b, 3.30), .016, n=6, o=.3) for a in (1, -1) for b in (1, -1)]; m.add(solid(lambda q: ell(q, (0, 0, 3.66), (.05, .05, .06)), (-.1, -.1, 3.55), (.1, .1, 3.78), .035), 'Brass', 'x', .004); return m
def lamp_glass(mat): m = Model('g', {}); m.add(loft([2.85, 3.06, 3.28], [.145, .175, .20], [.145, .175, .20], 0, 0, n=16, k=6), mat, 'x', 0); return m
def tree(leaf, leafd, seed, s=1.):
    r = np.random.default_rng(seed); m = Model('t', {}); m.add(tube([A(0, 0, -.1), A(.06, .02, .9), A(-.06, 0, 1.7), A(.05, 0, 2.5)], [(0, .24), (.3, .15), (1, .10)], 14, 9), 'Bark', 'x', .006); m.add(tube([A(-.02, 0, 1.5), A(.5, .1, 2.1), A(.9, .15, 2.5)], [(0, .09), (1, .05)], 8, 7), 'Bark', 'x', .005); m.add(tube([A(-.02, 0, 1.6), A(-.5, -.1, 2.2), A(-.9, -.1, 2.5)], [(0, .09), (1, .05)], 8, 7), 'Bark', 'x', .005)
    C = [(A(0, 0, 3.15), 1.05), (A(.95, .1, 2.75), .78), (A(-.95, -.1, 2.80), .80), (A(.25, -.75, 2.70), .70), (A(-.2, .75, 2.85), .75)]
    for i, (c, q) in enumerate(C): f = lambda p: np.min([ell(p, c + o * q, (q * .62, q * .62, q * .5)) for o in D], 0); D = norm(r.normal(size=(9, 3))) * .5; m.add(solid(f, c - q * 1.3, c + q * 1.3, q * .17, sh=-.05), leaf if i % 2 == 0 else leafd, 'x', .006)
    return m
def tower():
    m = Model('T', {}); B(m, 'StoneD', (0, 0, .4), (3.0, 3.0, .45), .06, .8); B(m, 'Stone', (0, 0, 3.2), (2.5, 2.5, 2.9), .06, .8); B(m, 'StoneD', (0, 0, 6.1), (2.7, 2.7, .18), .05, .7); B(m, 'WallB', (0, 0, 9.0), (2.15, 2.15, 2.9), .05, .8); B(m, 'StoneD', (0, 0, 12.0), (2.5, 2.5, .2), .05, .7)
    for x in (-2.15, 2.15): [B(m, 'Stone', (x, y, 9.0), (.18, .18, 2.9), .04) for y in (-2.15, 2.15)]
    for x in (-2.5, 2.5): [B(m, 'StoneD', (x, y, 3.2), (.22, .22, 2.9), .04) for y in (-2.5, 2.5)]
    z = np.array([12.2, 12.25, 12.6, 14.0, 15.6, 16.4]); m.add(loft(z, [2.9, 2.95, 2.3, 1.15, .35, .05], [2.9, 2.95, 2.3, 1.15, .35, .05], 0, 0, n=40, k=7), 'Roof', 'x', .012); cyl(m, 'Brass', (0, 0, 16.3), (0, 0, 17.6), .05, .02); m.add(solid(lambda q: ell(q, (0, 0, 16.9), (.16, .16, .16)), (-.3, -.3, 16.6), (.3, .3, 17.2), .08), 'Brass', 'x', .006)
    f = A(0, -1, 0); c = A(0, -2.15, 9.5); m.add(lathe([(1.60, 0), (1.62, .10), (1.50, .18), (1.42, .18), (1.42, .05)], c, f, 48), 'Brass', 'x', .010); m.add(lathe([(1.44, .0), (1.44, .11), (.02, .12)], c, f, 48), 'Paper', 'x', 0)
    for i in range(12): a = 2 * np.pi * i / 12; d = A(sin(a), 0, cos(a)); m.add(rbox(c + d * 1.22 + f * .13, (.035 if i % 3 else .055, .02, .13), .008, [A(cos(a), 0, -sin(a)), Y, d], seg=1), 'Ink', 'x', 0)
    for a, l, w in ((rad_(165), .78, .07), (rad_(20), 1.10, .05)): d = A(sin(a), 0, cos(a)); m.add(rbox(c + d * l * .42 + f * .17, (w, .02, l * .56), .01, [A(cos(a), 0, -sin(a)), Y, d], seg=1), 'Ink', 'x', 0)
    m.add(lathe([(.09, .14), (.09, .2), (.02, .22)], c, f, 16), 'Ink', 'x', 0); B(m, 'WoodD', (0, -2.52, 1.7), (1.05, .12, 1.55), .05, .7); [B(m, 'Wood', (s * .5, -2.62, 1.6), (.44, .08, 1.38), .03) for s in (1, -1)]; [m.add(solid(lambda q: ell(q, (s * .12, -2.72, 1.6), (.05, .05, .05)), (s * .12 - .1, -2.85, 1.5), (s * .12 + .1, -2.6, 1.7), .03), 'Brass', 'x', .003) for s in (1, -1)]
    for s in (1, -1): window(m, s * 1.35, -2.16, 7.3, .5, 1.0, 0, 'StoneD', 2); window(m, s * 1.75, -2.52, 4.2, .5, 1.1, 0, 'StoneD', 2)
    return m
rad_ = lambda a: a * np.pi / 180
def station():
    m = house(11, 4.2, 3.6, 'Wall', 'RoofB', (1, 1), storey=False); y = -2.1; B(m, 'WoodD', (0, y - .06, 1.25), (1.7, .08, 1.2), .03); B(m, 'Glow', (0, y - .12, 1.25), (1.5, .03, 1.05), .01, 0); [B(m, 'WoodD', (x, y - .15, 1.25), (.05, .04, 1.1), .01, .3) for x in (-1.5, -.5, .5, 1.5)]; B(m, 'Cream', (0, y - .34, 2.95), (1.9, .08, .36), .04, .6); B(m, 'WoodD', (0, y - .30, 2.95), (2.0, .07, .44), .04, .6); p = m.parts.pop(-2); m.parts.append(p); G = []
    for t in np.linspace(0, 1, 4): xs = np.linspace(-3.0, 3.0, 61); G.append(np.stack([xs, np.full_like(xs, y + .1 - 1.9 * t), 2.55 - .30 * t + .045 * np.abs(np.sin(np.linspace(0, 20 * np.pi, 61))) ** .6], -1))
    m.add(sheet(np.array(G), .07, (0., -.5)), 'RoofB', 'x', .006); [cyl(m, 'WoodD', (s * 2.7, y - 1.6, 0), (s * 2.7, y - 1.6, 2.3), .09) for s in (1, -1)]; return m
def train():
    m = Model('tr', {}); B(m, 'Dark', (0, 0, .45), (6.6, 1.15, .25), .05); m.add(rbox((0, 0, 1.95), (6.9, 1.3, 1.25), .28, seg=3), 'Cream', 'x', .010); B(m, 'Red', (0, 0, 1.25), (6.93, 1.33, .34), .10, .6); B(m, 'StoneD', (0, 0, 3.28), (6.3, .95, .12), .06, .6)
    for x in np.linspace(-5.4, 5.4, 7): B(m, 'Glow', (x, -1.31, 2.25), (.62, .03, .42), .03, 0)
    for x in (-4.5, 0, 4.5): B(m, 'Metal', (x + .9, -1.32, 1.85), (.03, .03, .95), .01, 0)
    for x in (-5, -3.8, 3.8, 5): [m.add(lathe([(.34, 0), (.36, .05), (.36, .12), (.30, .14)], A(x, s * .95, .36), A(0, s, 0), 18), 'Iron', 'x', .005) for s in (1, -1)]
    return m
def simple(f): m = Model('s', {}); f(m); return m
def vending(m): B(m, 'Red', (0, 0, .95), (.48, .36, .95), .04, .6); B(m, 'Sky', (0, -.37, 1.28), (.40, .02, .46), .02, 0); [B(m, k, (-.30 + .15 * i, -.40, 1.10 + .34 * j), (.045, .03, .11), .015, 0) for j in range(2) for i, k in enumerate(('Green', 'Orange', 'Blue', 'Yellow', 'Pink'))]; B(m, 'Dark', (0, -.37, .36), (.34, .02, .12), .02, 0); B(m, 'Metal', (.32, -.38, .70), (.08, .02, .08), .01, 0)
def mailbox(m): m.add(lathe([(.24, 0), (.24, .16), (.20, .18), (.20, 1.05), (.25, 1.08), (.25, 1.14), (.16, 1.28), (.03, 1.34)], A(0, 0, 0), Z, 20), 'Red', 'x', .006); B(m, 'Dark', (0, -.20, .90), (.11, .02, .025), .008, 0); B(m, 'Cream', (0, -.205, .62), (.09, .012, .12), .008, 0)
def bench(m): [B(m, 'WoodL', (0, -.16 + .16 * i, .45), (.85, .065, .03), .015) for i in range(3)]; [B(m, 'WoodL', (0, .28 + .03 * i, .66 + .16 * i), (.85, .025, .06), .015) for i in range(2)]; [B(m, 'Iron', (s * .68, .04, .23), (.035, .26, .22), .015) for s in (1, -1)]
def pole(m): cyl(m, 'WoodD', (0, 0, 0), (0, 0, 6.8), .15, .11); B(m, 'WoodD', (0, 0, 6.2), (.95, .06, .07), .02); B(m, 'WoodD', (0, 0, 5.7), (.75, .06, .07), .02); [cyl(m, 'White', (x, 0, 6.26), (x, 0, 6.42), .05) for x in (-.8, -.4, .4, .8)]; cyl(m, 'Metal', (.34, 0, 4.7), (.34, 0, 5.45), .21); B(m, 'Yellow', (0, -.15, 1.5), (.10, .02, .45), .01, .3)
def crates(m): B(m, 'WoodL', (0, 0, .26), (.36, .30, .26), .02); B(m, 'Wood', (.62, .05, .22), (.26, .26, .22), .02); m.add(rbox((.08, 0, .74), (.28, .25, .21), .02, [A(1, .2, 0), A(-.2, 1, 0), Z], seg=1), 'WoodL', 'x', .005); [B(m, 'WoodD', (0, -.30, z), (.37, .02, .03), .008, 0) for z in (.12, .40)]
def pots(m): r = np.random.default_rng(2); D = norm(r.normal(size=(5, 3))); [(m.add(lathe([(.10, 0), (.15, .24), (.17, .25), (.15, .28)], A(x, y, 0), Z, 14), 'Orange' if i % 2 else 'Navy', 'x', .004), m.add(solid(lambda q: np.min([ell(q, A(x, y, .45) + o * A(.06, .06, .05), (.17, .17, .16)) for o in D], 0), A(x - .3, y - .3, .2), A(x + .3, y + .3, .75), .05), 'Leaf', 'x', .004)) for i, (x, y) in enumerate(((-.38, 0), (0, .08), (.38, -.02)))]
def lantern(m): m.add(lathe([(.07, .16), (.15, .12), (.17, .0), (.15, -.12), (.07, -.16)], A(0, 0, 0), Z, 16), 'Glow', 'x', 0); [cyl(m, 'Ink', (0, 0, z), (0, 0, z + .04), .085, n=12, o=.3) for z in (.15, -.19)]
def toro(m): cyl(m, 'StoneD', (0, 0, 0), (0, 0, .16), .30, n=8); cyl(m, 'Stone', (0, 0, .14), (0, 0, .78), .12, .10, n=8); cyl(m, 'StoneD', (0, 0, .76), (0, 0, .90), .24, .27, n=6); cyl(m, 'Stone', (0, 0, .88), (0, 0, 1.20), .18, n=6); m.add(lathe([(.36, 0), (.38, .05), (.20, .17), (.06, .24), (.07, .32), (.02, .38)], A(0, 0, 1.18), Z, 6), 'StoneD', 'x', .005); B(m, 'WinOff', (0, -.155, 1.04), (.07, .03, .08), .01, 0)
def fence(m): [B(m, 'WoodD', (x, 0, .48), (.05, .05, .50), .015) for x in (-.95, 0, .95)]; [B(m, 'Wood', (0, -.03, z), (1.0, .025, .05), .012) for z in (.32, .74)]; [B(m, 'Wood', (-.85 + .17 * i, -.06, .50), (.05, .02, .44), .012, .3) for i in range(11)]
def wall_(m): B(m, 'Wall', (0, 0, .85), (1.0, .11, .75), .02); B(m, 'StoneD', (0, 0, .12), (1.0, .15, .14), .02); G = np.stack([np.stack([np.linspace(-1, 1, 33), np.full(33, y), 1.66 + z + .03 * np.abs(sin(np.linspace(0, 8 * np.pi, 33)))], -1) for y, z in ((-.28, 0), (-.12, .11), (0, .17), (.12, .11), (.28, 0))]); m.add(sheet(G, .05, (0., -.4)), 'Roof', 'x', .005)
def rail(m): [B(m, 'Red', (x, 0, .45), (.06, .06, .48), .02) for x in (-.96, .96)]; B(m, 'Red', (0, 0, .88), (1.02, .055, .05), .02); B(m, 'Red', (0, 0, .48), (1.0, .035, .035), .012); [B(m, 'Brass', (x, 0, .97), (.075, .075, .04), .02) for x in (-.96, .96)]
def gate(m): [B(m, 'WoodD', (s * 1.45, 0, 1.35), (.14, .14, 1.35), .03) for s in (1, -1)]; B(m, 'WoodD', (0, 0, 2.35), (1.75, .12, .12), .03); roof(m, 'Roof', 3.6, 1.1, 2.62, .5, .35)
def gate_door(m): [B(m, 'Wood', (-.65 + .26 * i, 0, 1.12), (.12, .04, 1.08), .015) for i in range(6)]; [B(m, 'WoodD', (0, -.05, z), (.68, .03, .05), .01) for z in (.4, 1.8)]; B(m, 'Brass', (.55, -.08, 1.1), (.04, .03, .10), .01, .3)
def torii(m): [cyl(m, 'Red', (s * 1.5, 0, 0), (s * 1.38, 0, 3.0), .15, .13) for s in (1, -1)]; B(m, 'Red', (0, 0, 2.45), (1.72, .09, .11), .03); m.add(tube([A(-2.15, 0, 3.22), A(0, 0, 3.06), A(2.15, 0, 3.22)], .15, 12, 8), 'Dark', 'x', .006); B(m, 'Dark', (0, 0, 2.75), (.16, .07, .22), .02)
def bush(m): r = np.random.default_rng(5); D = norm(r.normal(size=(9, 3))) * A(.45, .3, .15); m.add(solid(lambda p: np.min([ell(p, A(0, 0, .30) + o, (.34, .30, .28)) for o in D], 0), A(-1, -.8, 0), A(1, .8, .9), .11), 'Leaf', 'x', .005)
def rock(m): r = np.random.default_rng(8); D = r.normal(size=(5, 3)) * .14; m.add(solid(lambda p: np.min([ell(p, A(0, 0, .15) + o * A(1, 1, .5), (.34, .28, .24)) for o in D], 0), A(-.9, -.8, -.1), A(.9, .8, .7), .12), 'StoneD', 'x', .005)
def speaker(m): cyl(m, 'Iron', (0, 0, 0), (0, 0, 3.6), .07); [m.add(lathe([(.04, 0), (.06, .1), (.15, .24), (.24, .32), (.24, .34)], A(0, 0, 3.5), A(s * .8, -.5, -.05), 18), 'Metal', 'x', .005) for s in (1, -1)]
def frame(m): B(m, 'Brass', (0, 0, .75), (.62, .05, .50), .04, .6); B(m, 'Cream', (0, -.05, .75), (.53, .02, .41), .01, 0); B(m, 'Wood', (0, .1, .15), (.5, .18, .15), .02)
def kiosk(m): B(m, 'WoodL', (0, 0, 1.25), (.95, .05, .55), .02); [B(m, 'WoodD', (s * .9, .02, .9), (.05, .06, .9), .02) for s in (1, -1)]; [B(m, k, (x, -.06, z), (.17, .012, .20), .006, 0) for x, z, k in ((-.6, 1.38, 'Cream'), (-.15, 1.30, 'Pink'), (.32, 1.42, 'White'), (.65, 1.18, 'Yellow'), (-.45, .95, 'Blue'))]; B(m, 'Roof', (0, 0, 1.88), (1.1, .22, .05), .02)
# ------------------------------------------------ agency
def desk(m): B(m, 'WoodL', (0, 0, .74), (1.15, .46, .04), .02, .6); [B(m, 'Wood', (s * .78, 0, .36), (.30, .40, .35), .02) for s in (1, -1)]; [B(m, 'Brass', (s * .78, -.42, z), (.08, .02, .015), .006, 0) for s in (1, -1) for z in (.55, .32)]; B(m, 'Cream', (-.75, -.10, .80), (.16, .22, .015), .006, .3); B(m, 'Rug', (-.72, .02, .84), (.13, .18, .025), .008, .3); m.add(lathe([(.045, 0), (.05, .09), (.04, .09)], A(.72, -.22, .78), Z, 12), 'White', 'x', .003)
def crt(m): m.add(rbox((0, .06, .34), (.30, .24, .26), .05, seg=3), 'Cream', 'x', .006); B(m, 'GlowC', (0, -.185, .37), (.215, .02, .165), .02, 0); B(m, 'Cream', (0, 0, .05), (.26, .22, .05), .03, .5); m.add(rbox((0, -.42, .03), (.27, .10, .022), .01, [X, norm(A(0, 1, .12)), norm(A(0, -.12, 1))], seg=1), 'Cream', 'x', .005); [B(m, 'StoneD', (-.21 + .07 * i, -.47 + .05 * j, .057 + .006 * j), (.025, .018, .008), .004, 0) for i in range(7) for j in range(3)]; B(m, 'Red', (.20, -.185, .13), (.02, .012, .01), .004, 0)
def shelf(m):
    B(m, 'Wood', (0, .0, 1.15), (.85, .20, 1.15), .02, .6); B(m, 'WoodD', (0, -.10, 1.15), (.78, .12, 1.08), .01, 0); r = np.random.default_rng(3)
    for j in range(5):
        z = .14 + .43 * j; B(m, 'Wood', (0, -.10, z - .03), (.80, .13, .02), .008, 0); x = -.74
        while x < .70: w = r.uniform(.022, .045); h = r.uniform(.12, .18); B(m, ['Rug', 'Navy', 'Green', 'Cream', 'Brass', 'Pink', 'WoodL'][r.integers(7)], (x + w, -.14, z + h), (w * .92, .09, h), .006, 0); x += 2 * w + (.12 if r.random() < .12 else .003)
def sofa(m): m.add(rbox((0, .0, .28), (1.0, .42, .18), .07, seg=3), 'Green', 'x', .006); m.add(rbox((0, .36, .62), (1.0, .14, .34), .09, seg=3), 'Green', 'x', .006); [m.add(rbox((s * .95, -.02, .46), (.14, .42, .22), .08, seg=3), 'Green', 'x', .006) for s in (1, -1)]; [m.add(rbox((s * .42, -.06, .47), (.38, .32, .07), .05, seg=3), 'Leaf', 'x', .005) for s in (1, -1)]; m.add(rbox((-.6, .12, .68), (.19, .07, .17), .05, [X, norm(A(0, 1, .4)), norm(A(0, -.4, 1))], seg=3), 'Yellow', 'x', .005)
def pod(m):
    m.add(lathe([(.62, 0), (.64, .06), (.55, .10)], A(0, 0, 0), Z, 28), 'Iron', 'x', .006); B(m, 'Iron', (0, .05, .22), (.16, .22, .14), .04); ax = [X, norm(A(0, .92, .38)), norm(A(0, -.38, .92))]; m.add(rbox((0, .30, .62), (.33, .52, .07), .06, ax, seg=3), 'White', 'x', .006); m.add(rbox((0, .28, .69), (.27, .46, .04), .035, ax, seg=3), 'Navy', 'x', .004); m.add(rbox((0, -.42, .38), (.31, .34, .07), .06, [X, norm(A(0, 1, -.1)), norm(A(0, .1, 1))], seg=3), 'White', 'x', .006); m.add(rbox((0, -.42, .45), (.25, .29, .035), .03, seg=3), 'Navy', 'x', .004)
    th = np.linspace(-.35 * np.pi, 1.35 * np.pi, 24); m.add(tube(np.stack([.40 * cos(th), .72 + 0 * th, 1.02 + .40 * sin(th)], -1), .035, 26, 8), 'Metal', 'x', .005); m.add(tube(np.stack([.335 * cos(th), .71 + 0 * th, 1.02 + .335 * sin(th)], -1), .014, 26, 6), 'GlowC', 'x', 0); [B(m, 'Metal', (s * .42, .0, .60), (.05, .30, .03), .02) for s in (1, -1)]
def floorlamp(m): cyl(m, 'Brass', (0, 0, 0), (0, 0, .04), .18); cyl(m, 'Brass', (0, 0, .03), (0, 0, 1.45), .022); m.add(lathe([(.26, 0), (.27, .02), (.15, .34), (.13, .34)], A(0, 0, 1.38), Z, 20, caps=(0, 1)), 'Glow', 'x', 0)
def globe(m): cyl(m, 'WoodD', (0, 0, 0), (0, 0, .05), .16); cyl(m, 'Brass', (0, 0, .04), (0, 0, .22), .03); m.add(solid(lambda q: ell(q, (0, 0, .42), (.20, .20, .20)), A(-.3, -.3, .1), A(.3, .3, .7), .06), 'Blue', 'x', .004); th = np.linspace(0, 2 * np.pi, 25); m.add(tube(np.stack([.235 * cos(th), .06 * sin(th), .42 + .235 * sin(th)], -1), .012, 26, 6, caps=False), 'Brass', 'x', .003)
def board(m): B(m, 'WoodD', (0, 0, 1.45), (1.05, .05, .68), .02, .6); B(m, 'WoodL', (0, -.04, 1.45), (.97, .02, .60), .01, 0); [B(m, k, (x, -.07, z), (w, .01, h), .004, .2) for x, z, w, h, k in ((-.62, 1.62, .22, .17, 'Cream'), (-.10, 1.55, .17, .24, 'White'), (.38, 1.70, .20, .14, 'Yellow'), (.66, 1.30, .18, .22, 'Cream'), (-.55, 1.18, .20, .13, 'Pink'), (.12, 1.12, .22, .12, 'Blue'))]; [m.add(tube([A(*a, 0) * A(1, 0, 1) + A(0, -.09, 0) + Z * a[1], A(0, -.10, 0) + X * (a[0] + b[0]) / 2 + Z * ((a[1] + b[1]) / 2 - .02), A(0, -.09, 0) + X * b[0] + Z * b[1]], .006, 8, 5), 'Red', 'x', 0) for a, b in (((-.62, 1.70), (.38, 1.78)), ((.38, 1.78), (.66, 1.42)), ((-.10, 1.70), (.66, 1.42)))]
def wardrobe(m): B(m, 'Wood', (0, 0, 1.05), (.62, .30, 1.05), .03, .6); [B(m, 'WoodL', (s * .30, -.31, 1.08), (.27, .02, .92), .015, .3) for s in (1, -1)]; [B(m, 'Brass', (s * .07, -.345, 1.05), (.015, .02, .09), .006, 0) for s in (1, -1)]; B(m, 'Metal', (.30, -.335, 1.25), (.18, .01, .55), .01, 0)
def plant(m): m.add(lathe([(.16, 0), (.22, .34), (.25, .35), (.22, .40)], A(0, 0, 0), Z, 18), 'White', 'x', .005); [m.add(sheet(np.array([[A(0, 0, .36) + (A(sin(a), cos(a), 0) * (.55 * t ** 1.2) + Z * (1.0 * t - .45 * t ** 2.4)) * l + A(cos(a), -sin(a), 0) * q * .075 * sin(np.pi * min(t * .93 + .05, 1)) for q in (-1, 0, 1)] for t in np.linspace(0, 1, 7)]), .010, (0., -.4)), 'Green' if i % 2 else 'Leaf', 'x', .004) for i, (a, l) in enumerate(zip(np.linspace(0, 11, 9), (1, .8, 1.1, .7, .95, 1.15, .85, 1.0, .75)))]
def cushion(m): m.add(rbox((0, 0, .07), (.34, .26, .07), .06, seg=3), 'Rug', 'x', .005)
TOWN = {'house_a': lambda: house(5.2, 4.2, 4.6, 'Wall', 'Roof', (1, 1)), 'house_b': lambda: house(4.6, 4.0, 4.3, 'WallB', 'RoofB', (0, 0), 'WoodD'), 'house_c': lambda: house(4.2, 3.8, 2.9, 'WallC', 'RoofC', (1, 0), storey=False), 'home': lambda: house(8.4, 5.0, 4.9, 'Wall', 'RoofC', (1, 0), 'WoodD'),
        'shop_a': lambda: shop(5.0, 4.0, 3.5, 'Wall', 'Roof', 'Navy', 'Red', ('Orange', 'Green', 'Red')), 'shop_b': lambda: shop(4.6, 4.0, 3.4, 'WallB', 'RoofC', 'Rug', 'Navy', ('Cream', 'Brass')), 'shop_c': lambda: shop(5.4, 4.0, 3.6, 'WallC', 'RoofB', 'Green', 'Green', ('Yellow', 'Pink', 'Sakura'), False),
        'lamp': lamp, 'lamp_on': lambda: lamp_glass('Glow'), 'lamp_off': lambda: lamp_glass('WinOff'), 'sakura': lambda: tree('Sakura', 'SakuraD', 1), 'tree': lambda: tree('Leaf', 'Green', 4), 'tower': tower, 'station': station, 'train': train,
        **{k: (lambda f: lambda: simple(f))(f) for k, f in dict(vending=vending, mailbox=mailbox, bench=bench, pole=pole, crates=crates, pots=pots, lantern=lantern, toro=toro, fence=fence, wall=wall_, rail=rail, gate=gate, gate_door=gate_door, torii=torii, bush=bush, rock=rock, speaker=speaker, frame=frame, kiosk=kiosk).items()}}
AGENCY = {k: (lambda f: lambda: simple(f))(f) for k, f in dict(desk=desk, crt=crt, shelf=shelf, sofa=sofa, pod=pod, floorlamp=floorlamp, globe=globe, board=board, wardrobe=wardrobe, plant=plant, cushion=cushion, lantern=lantern, crates=crates).items()}
def build_kit(name, K, extra=None):
    begin(grid=1.); colours(); extra and extra(); items = {k: f() for k, f in K.items()}; [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; save_kit(name, items, out)
if __name__ == '__main__':
    build_kit('Town', TOWN); build_kit('Agency', AGENCY); sys.stdout.flush(); os._exit(0)
