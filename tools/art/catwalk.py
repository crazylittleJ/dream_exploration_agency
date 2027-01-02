"""黑貓的行走版本：頭、眼睛、毛色沿用 chibi/cat.py，身體改成四腳站立。坐著的時候仍然使用原本的 Cat 模型。
python catwalk.py OUT_DIR"""
import sys
from gamekit import *
import gamekit as gk
from kit import stroke_sdf
out = os.path.abspath(sys.argv[1]); os.makedirs(out, exist_ok=True); sin, cos = math.sin, math.cos
HEAD = A(0, -.158, .268); D = HEAD - cat.HEADC
FL, HL = [(.038, -.084, .150), (.038, -.080, .082), (.038, -.088, .016)], [(.045, .092, .150), (.047, .078, .086), (.047, .110, .016)]
TAIL = [(0, .140, .188), (0, .184, .206), (0, .214, .246), (0, .224, .298), (0, .212, .346), (0, .184, .376)]
B = {'root': ((0, 0, 0), (0, .05, 0), None), 'hips': ((0, .095, .165), (0, .035, .170), 'root'), 'spine': ((0, .035, .170), (0, -.035, .170), 'hips'), 'chest': ((0, -.035, .170), (0, -.095, .175), 'spine'), 'neck': ((0, -.095, .180), (0, -.128, .215), 'chest'), 'head': ((0, -.128, .215), (0, -.128, .36), 'neck')}
for s, n in ((1, 'L'), (-1, 'R')):
    k = A(s, 1, 1); B[f'ear.{n}'] = (A(s * .066, -.045, .400) + D, A(s * .106, -.045, .490) + D, 'head')
    for c, J, p in (('front', FL, 'chest'), ('hind', HL, 'hips')): B[f'{c}.{n}'] = (A(*J[0]) * k, A(*J[1]) * k, p); B[f'{c}_low.{n}'] = (A(*J[1]) * k, A(*J[2]) * k, f'{c}.{n}')
for i in range(5): B[f'tail.{i + 1}'] = (TAIL[i], TAIL[i + 1], f'tail.{i}' if i else 'hips')
def torso(p):
    d = smin(ell(p, (0, -.072, .166), (.058, .066, .060)), ell(p, (0, .082, .168), (.060, .070, .062)), .05); d = smin(d, cap(p, A(0, -.06, .168), A(0, .07, .170), .052, .054), .03); d = smin(d, cap(p, A(0, -.085, .185), A(0, -.135, .235), .050, .046), .03)
    for s in (-1, 1): d = smin(d, ell(p, (s * .043, .088, .140), (.030, .046, .048)), .02)
    return d
def leg(J, paw):
    def f(p): return smin(smin(cap(p, A(*J[0]), A(*J[1]), .027, .021), cap(p, A(*J[1]), A(J[2][0], J[2][1], .026), .021, .0180), .014), ell(p, (J[2][0], J[2][1] + paw, .0150), (.0215, .0290, .0150)), .012)
    return f
def build():
    begin(grid=.5, quads=.5); cat.build(); a = np.radians(cat.TURN); R = np.array([[cos(a), -sin(a), 0], [sin(a), cos(a), 0], [0, 0, 1]])
    for n in ('Cat head', 'Cat ears', 'Cat ears inner', 'Cat mouth'): p = REC[n]['p']; p.v = (p.v - cat.AT) @ R; p.n = None if p.n is None else p.n @ R
    m = Model('CatWalk', B); mv = lambda v: v + D
    for n in ('Cat head', 'Cat mouth', 'Cat eyes', 'Cat eye rims'): m.add_rec(n, 'head', mv)
    for n in ('Cat ears', 'Cat ears inner'): v = REC[n]['p'].v; w = sstep(.395, .435, v[:, 2]); m.add_rec(n, {'head': 1 - w, 'ear.L': w * (v[:, 0] > 0), 'ear.R': w * (v[:, 0] < 0)}, mv)
    p = solid(torso, (-.10, -.20, .07), (.10, .18, .30), .0085); y, z = p.v[:, 1], p.v[:, 2]; hp_ = sstep(.02, .08, y); ch = sstep(-.02, -.07, y); nk = sstep(-.095, -.125, y) * sstep(.175, .215, z); m.add(p, 'CatFur', {'hips': hp_, 'chest': ch * (1 - nk), 'neck': nk, 'spine': np.maximum(1 - hp_ - ch, 0)}, .0042)
    for c, J, paw, par in (('front', FL, -.012, 'chest'), ('hind', HL, -.014, 'hips')):
        for s, n in ((1, 'L'), (-1, 'R')):
            f = leg(J, paw); p = solid(f, (-.01, J[1][1] - .09, 0), (.09, J[1][1] + .09, .19), .0075); lo = sstep(.100, .070, p.v[:, 2]); q = p if s > 0 else p.mirrored(); m.add(q, 'CatFur', {f'{c}.{n}': 1 - lo, f'{c}_low.{n}': lo}, .0040)
            L = [stroke_sdf(f, [(J[2][0] + k, J[2][1] - .038, .020), (J[2][0] + k, J[2][1] - .042, .012), (J[2][0] + k, J[2][1] - .039, .005)], .0010, .0008, 8) for k in (-.0065, .0065)]; q = join(L); m.add(q if s > 0 else q.mirrored(), 'CatLine', f'{c}_low.{n}', 0)
    t = tube(TAIL, [(0, .0200), (.4, .0185), (.85, .0165), (.95, .0125), (1, .0030)], 48, 14); P = np.array(TAIL); W = np.stack([np.exp(-(np.linalg.norm(t.v - (P[i] + P[i + 1]) / 2, axis=1) / .024) ** 2) for i in range(5)]) + 1e-9; m.add(t, 'CatFur', {f'tail.{i + 1}': W[i] for i in range(5)}, .0038)
    return m
def actions(r):
    W = 2 * pi; T = lambda a, k=1., up=0.: {f'tail.{i + 1}': (up * (i < 2), 0, k * (3 + 3.2 * i) * sin(a - .8 * i)) for i in range(5)}; LR = ('L', 'R')
    def legs(fu=0, fl=0, hu=0, hl=0, side=0): return {f'{c}{j}.{n}': (v, side * (1 if n == 'L' else -1) * (j == ''), 0) for c, j, v in (('front', '', fu), ('front', '_low', fl), ('hind', '', hu), ('hind', '_low', hl)) for n in LR}
    def gait(t, amp, bend, bob, lag, pitch=0.):
        a = W * t; P = {}
        for c, n, ph in (('hind', 'L', 0.), ('front', 'L', lag), ('hind', 'R', .5), ('front', 'R', .5 + lag)): q = a + W * ph; P[f'{c}.{n}'] = (-amp * sin(q), 0, 0); P[f'{c}_low.{n}'] = ((bend if c == 'hind' else bend * 1.15) * max(0., cos(q)) * (1 if c == 'hind' else -1) * -1 + (amp * .25 * sin(q)), 0, 0)
        return add_pose(P, {'hips@': (0, 0, bob * abs(sin(a))), 'hips': (pitch, 0, 3.5 * sin(a)), 'chest': (0, 0, -5 * sin(a)), 'head': (-2 + 2.2 * cos(2 * a), 0, 2.5 * sin(a))}, T(a, 1.3))
    action(r, 'Stand', 60, lambda t: add_pose({'chest': (1.0 * sin(W * t), 0, 0), 'head': (-1.2 * sin(W * t), 0, 0)}, T(W * t, 1.2)))
    action(r, 'Walk', 22, lambda t: gait(t, 25, 34, .006, .25)); action(r, 'Trot', 12, lambda t: gait(t, 38, 54, .016, .5))
    sit = {'hips@': (0, -.020, -.100), 'hips': (-46, 0, 0), 'spine': (-6, 0, 0), 'chest': (-4, 0, 0), 'neck': (22, 0, 0), 'head': (34, 0, 0), **legs(56, 0, -54, 98), **{'tail.1': (64, 0, 0), 'tail.2': (20, 0, 30), 'tail.3': (0, 0, 40), 'tail.4': (0, 0, 40)}}
    action(r, 'SitDown', 11, lambda t: keyed(t, (0, {}), (1, sit)))
    st = {'hips@': (0, .015, .012), 'hips': (20, 0, 0), 'spine': (12, 0, 0), 'chest': (6, 0, 0), 'neck': (-26, 0, 0), 'head': (-24, 0, 0), **legs(-92, 10, -28, 6), **{'tail.1': (-30, 0, 0), 'tail.2': (-12, 0, 0), 'tail.3': (14, 0, 0)}}
    action(r, 'Stretch', 54, lambda t: add_pose(keyed(t, (0, {}), (.28, st), (.72, st), (1, {})), {'tail.4': (0, 0, 14 * sin(W * 2 * t)), 'tail.5': (0, 0, 18 * sin(W * 2 * t))}))
    loaf = {'hips@': (0, 0, -.090), **legs(-84, 166, -80, 164), **{'tail.1': (-44, 0, 40), 'tail.2': (-34, 0, 46), 'tail.3': (-30, 0, 44), 'tail.4': (-16, 0, 36), 'tail.5': (-10, 0, 24)}}; nap = add_pose(loaf, {'neck': (15, 0, 0), 'head': (6, 0, 12), 'chest': (4, 0, 0)})
    action(r, 'Loaf', 72, lambda t: add_pose(loaf, {'chest': (1.3 * sin(W * t), 0, 0), 'head': (-1.3 * sin(W * t), 0, 2 * sin(W * t)), 'tail.5': (0, 0, 16 * sin(W * 2 * t))})); action(r, 'Sleep', 96, lambda t: add_pose(nap, {'chest': (2.2 * sin(W * t), 0, 0), 'neck': (-1.5 * sin(W * t), 0, 0)}))
    up = {'hips': (-24, 0, 0), 'head': (12, 0, 0), **legs(-58, 34, 66, -20), 'tail.1': (30, 0, 0), 'tail.2': (20, 0, 0)}; dn = {'hips': (26, 0, 0), 'head': (-22, 0, 0), **legs(-44, 4, 30, 10), 'tail.1': (-34, 0, 0), 'tail.2': (-14, 0, 0)}; cr = {'hips@': (0, 0, -.034), 'hips': (-6, 0, 0), **legs(-28, 56, 34, -62), 'neck': (8, 0, 0)}
    action(r, 'Jump', 14, lambda t: keyed(t, (0, cr), (.20, up), (.50, up), (.78, dn), (.92, cr), (1, {})))
    def paw(t): k = .5 - .5 * cos(W * 2 * t); return add_pose({'hips': (-10, 0, 0), 'hips@': (0, 0, -.012), 'chest': (0, 6, 0), 'head': (4, 6, -6), 'front.R': (-78 - 26 * k, 0, 0), 'front_low.R': (52 * (1 - k), 0, 0), 'front.L': (10, 0, 0), 'hind.L': (10, 0, 0), 'hind.R': (10, 0, 0)}, T(W * t, 1.6))
    action(r, 'Paw', 30, lambda t: {k: tuple(np.asarray(v, float) * float(sstep(0, .14, t) * sstep(1, .86, t))) for k, v in paw(t).items()})
    r.animation_data.action = bpy.data.actions['Stand']
if __name__ == '__main__':
    m = build(); eye = next(n.image for n in bpy.data.materials['CatEye'].node_tree.nodes if n.type == 'TEX_IMAGE'); [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; bpy.data.actions and [bpy.data.actions.remove(a) for a in list(bpy.data.actions)]
    r = m.armature(); actions(r); m.save(out, r, ['blink'], [None, eye]); sys.stdout.flush(); os._exit(0)
