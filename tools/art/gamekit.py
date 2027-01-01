"""Turns the chibi modelling kit's parts into one light game mesh per character.

Every part is painted from a small palette texture (row 0 = lit colour, row 1 = shade colour, alpha = threshold / light weight):
  UV0 = (palette column, painted light bias)      UV1 = (outline width in cm, blush)
so a whole character needs two materials: 'Cel' and, for painted irises, 'Eyes'."""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'chibi'))
import numpy as np, bpy
import kit
from mathutils import Vector, Euler

PAL, REC = {}, {}; pi = np.pi
_toon, _flat, _make = kit.toon, kit.flat, kit.make
def toon(name, lit, shade, thr=.5, soft=.015, w=1., **k): PAL[name] = (lit, shade, thr, w); return _toon(name, lit, shade, thr=thr, soft=soft, w=w, **k)
def flat(name, col, **k): PAL[name] = (col, col, .5, 1.); return _flat(name, col, **k)
def make(name, piece, mats, where='Kiyone', outline=.0045, owidth=None, uv=None, keys=None, **k):
    REC[name] = dict(p=piece, mats=list(mats), outline=outline, ow=owidth, uv=uv, keys=keys or {}, where=where); return _make(name, piece, mats, where, outline, owidth, uv, keys, **k)
kit.toon, kit.flat, kit.make = toon, flat, make
import head, hair, kimono, cat, rig
from kit import *
TEXTURED = {'Iris': 0, 'CatEye': 1}                        # columns of the eye atlas
KEYS = {'blink': ['Blink'], 'smile_eyes': ['SmileEyes'], 'mouth_smile': ['MouthSmile'], 'mouth_open': ['MouthOpenSmile'], 'mouth_o': ['MouthSmallO'], 'mouth_worry': ['MouthWorry'],
        'mouth_serious': ['MouthSerious'], 'brow_worry': ['BrowWorry'], 'brow_serious': ['BrowSerious'], 'brow_up': ['BrowUp'], 'look_left': ['LookLeft'], 'look_right': ['LookRight'], 'look_down': ['LookDown']}

def begin(grid=.46, quads=.30):
    kit.LEVEL.update(grid=grid, quads=quads); PAL.clear(); REC.clear(); reset(); flat('Outline', '120B0C', outline=True)
def paint(name, lit, shade=None, thr=.5, w=1.):
    """palette entry for parts that never become Blender objects"""
    PAL[name] = (lit, shade or lit, thr, w if shade else 1.)
def face_out(p):
    return [q if np.cross(p.v[q[1]] - p.v[q[0]], p.v[q[2]] - p.v[q[0]]) @ p.n[list(q)].sum(0) >= 0 else q[::-1] for q in p.f]
def prune(W, n):
    k = list(W); M = np.stack([np.broadcast_to(np.asarray(W[b], float), (n,)) for b in k], 1).copy(); M = np.maximum(M, 0)
    if M.shape[1] > 3: lo = np.sort(M, 1)[:, -3][:, None]; M[M < lo] = 0
    M[M < .01] = 0; M = M / np.maximum(M.sum(1, keepdims=True), 1e-9); return {b: M[:, i] for i, b in enumerate(k) if M[:, i].max() > 0}

class Model:
    def __init__(s, name, bones): s.name, s.bones, s.parts = name, bones, []
    def add(s, p, mats, W, outline=.004, ow=None, uv=None, keys=None):
        """W: bone name or {bone: weight array}"""
        mats = [mats] if isinstance(mats, str) else list(mats); n = len(p.v); W = prune(W if isinstance(W, dict) else {W: np.ones(n)}, n)
        if p.n is None: p.n = p.auto_normals()
        p.f = face_out(p)
        s.parts.append(dict(p=p, mats=mats, W=W, outline=outline, ow=np.ones(n) if ow is None else np.clip(ow, 0, 1), uv=uv, keys=keys or {})); return p
    def add_rec(s, name, W, move=None, rename=None, drop=()):
        r = REC[name]; f = move or (lambda v: v); p = r['p']; q = Piece(f(p.v), p.f, p.n, p.m, **p.at)
        s.add(q, [(rename or {}).get(m, m) for m in r['mats']], W, (r['outline'] or 0) * (.38 if name.startswith('Hair') else 1), r['ow'], r['uv'], {k: f(np.asarray(v, float)) for k, v in r['keys'].items()})
    def mesh(s, keys=()):
        names = []
        for q in s.parts:
            for m in q['mats']:
                if m not in names and m not in TEXTURED: names.append(m)
        col = {m: (i + .5) / 64 for i, m in enumerate(names)}; assert len(names) <= 64
        V, N, F, M, U0, U1, off = [], [], [], [], [], [], 0; K = {k: [] for k in keys}; G = {}
        for q in s.parts:
            p = q['p']; n = len(p.v); sh = np.clip(p.at.get('sh', np.zeros(n)), -1, 1); blush = p.at.get('blush', np.zeros(n)); u = np.zeros((n, 2)); u[:, 1] = sh * .25 + .5; tex = np.zeros(n, bool)
            for i, m in enumerate(q['mats']):
                ids = sorted({k for f, a in zip(p.f, p.m) if a == i for k in f})
                if m in TEXTURED: u[ids] = np.asarray(q['uv'])[ids] * [.5, 1] + [TEXTURED[m] * .5, 0]; tex[ids] = True
                else: u[ids, 0] = col[m]
            V.append(p.v); N.append(p.n); F += [tuple(int(i) + off for i in f) for f in p.f]; M += [int(q['mats'][a] in TEXTURED) for a in p.m]; U0.append(u); U1.append(np.stack([q['ow'] * (q['outline'] or 0) * 100, np.clip(blush, 0, 1)], -1))
            for k in keys:
                hit = [x for x in KEYS[k] if x in q['keys']]; K[k].append(np.asarray(q['keys'][hit[0]], float) if hit else p.v)
            for b, w in q['W'].items(): G.setdefault(b, []).append((off, w))
            off += n
        V = np.concatenate(V); me = bpy.data.meshes.new(s.name); me.from_pydata(V.tolist(), [], F); me.polygons.foreach_set('material_index', M); me.polygons.foreach_set('use_smooth', [True] * len(F))
        idx = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', idx)
        for nm, u in (('UVMap', np.concatenate(U0)), ('UV2', np.concatenate(U1))): l = me.uv_layers.new(name=nm); l.data.foreach_set('uv', u[idx].astype(np.float32).ravel())
        for m in ('Cel', 'Eyes'): me.materials.append(bpy.data.materials.get(m + '!') or bpy.data.materials.new(m + '!'))
        me.normals_split_custom_set_from_vertices(np.concatenate(N).tolist()); ob = bpy.data.objects.new(s.name + 'Mesh', me); bpy.context.scene.collection.objects.link(ob)
        for b, L in G.items():
            g = ob.vertex_groups.new(name=b)
            for o, w in L:
                w = np.round(w, 3)
                for val in np.unique(w[w > 0]): g.add((np.nonzero(w == val)[0] + o).tolist(), float(val), 'REPLACE')
        if keys:
            ob.shape_key_add(name='Basis')
            for k in keys: b = ob.shape_key_add(name=k); b.data.foreach_set('co', np.concatenate(K[k]).astype(np.float32).ravel()); b.value = 0
        s.names = names; return ob
    def armature(s):
        arm = bpy.data.armatures.new(s.name); ob = bpy.data.objects.new(s.name, arm); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; bpy.ops.object.mode_set(mode='EDIT')
        for n, (a, b, p) in s.bones.items():
            e = arm.edit_bones.new(n); e.head, e.tail = Vector(a), Vector(b)
            if p: e.parent = arm.edit_bones[p]
        bpy.ops.object.mode_set(mode='OBJECT')
        for b in ob.pose.bones: b.rotation_mode = 'XYZ'
        return ob
    def save(s, out, arm=None, keys=(), eyes=None):
        me = s.mesh(keys); arm = arm or s.armature(); m = me.modifiers.new('Armature', 'ARMATURE'); m.object = arm; me.parent = arm
        palette(s.names, f'{out}/{s.name}_palette.png')
        if eyes: eye_atlas(eyes, f'{out}/{s.name}_eyes.png')
        for m, q in zip(('Cel', 'Eyes'), me.data.materials): q.name = m
        bpy.ops.object.select_all(action='DESELECT'); me.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active = arm
        bpy.ops.export_scene.gltf(filepath=f'{out}/{s.name}.glb', export_format='GLB', use_selection=True, export_yup=True, export_skins=True, export_morph=True, export_morph_normal=False, export_animations=bool(bpy.data.actions), export_animation_mode='ACTIONS',
                                  export_force_sampling=True, export_frame_range=False, export_texcoords=True, export_normals=True, export_materials='EXPORT', export_cameras=False, export_lights=False)
        print(s.name, 'verts', len(me.data.vertices), 'faces', len(me.data.polygons), 'kB', os.path.getsize(f'{out}/{s.name}.glb') // 1024)

def save_kit(name, items, out):
    """static props: {name: Model}; one GLB, one shared palette"""
    allnames = []
    for m in items.values():
        for q in m.parts:
            for k in q['mats']:
                if k not in allnames: allnames.append(k)
    obs = []
    for n, m in items.items():
        ob = m.mesh(()); u = ob.data.uv_layers['UVMap'].data; a = np.empty(len(u) * 2, np.float32); u.foreach_get('uv', a); a = a.reshape(-1, 2)
        remap = np.array([(allnames.index(k) + .5) / 64 for k in m.names]); a[:, 0] = remap[np.clip((a[:, 0] * 64).astype(int), 0, len(remap) - 1)]; u.foreach_set('uv', a.ravel()); ob.name = n; ob.data.name = n; ob.vertex_groups.clear(); obs.append(ob)
    assert len(allnames) <= 64, len(allnames)
    palette(allnames, f'{out}/{name}_palette.png')
    for k, q in zip(('Cel', 'Eyes'), obs[0].data.materials): q.name = k
    for o in bpy.data.objects: o.select_set(o in obs)
    bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', export_format='GLB', use_selection=True, export_yup=True, export_animations=False, export_texcoords=True, export_normals=True, export_materials='EXPORT', export_cameras=False, export_lights=False)
    print(name, 'verts', sum(len(o.data.vertices) for o in obs), 'items', len(obs), 'kB', os.path.getsize(f'{out}/{name}.glb') // 1024)

def rgb(h): h = h.lstrip('#'); return [int(h[i:i + 2], 16) for i in (0, 2, 4)]
def palette(names, path):
    from PIL import Image
    a = np.zeros((2, 64, 4), np.uint8); a[..., 3] = 255
    for i, m in enumerate(names): l, s, t, w = PAL[m]; a[0, i] = rgb(l) + [int(255 * np.clip(t, .004, 1))]; a[1, i] = rgb(s) + [int(255 * np.clip(w, .004, 1))]
    Image.fromarray(a).save(path)
def pixels(im): a = np.empty(im.size[0] * im.size[1] * 4, np.float32); im.pixels.foreach_get(a); return a.reshape(im.size[1], im.size[0], 4)
def eye_atlas(ims, path):
    from PIL import Image
    A_ = np.zeros((256, 512, 3), np.uint8)
    for i, im in enumerate(ims):
        if im is not None: A_[:, i * 256:(i + 1) * 256] = np.asarray(Image.fromarray((np.clip(pixels(im)[::-1, :, :3], 0, 1) * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS))
    Image.fromarray(A_).save(path)
def tint_iris(im, hue, sat=1., val=1.):
    """recolour the painted amber iris, keeping pupil and catch-lights"""
    import colorsys
    a = pixels(im); c = a[..., :3]; mx, mn = c.max(-1), c.min(-1); s = (mx - mn) / np.maximum(mx, 1e-4); h = np.array(colorsys.hsv_to_rgb(hue, 1, 1)); S = np.clip(s * 1.5 * sat, 0, 1)[..., None] * (mx < .93)[..., None]
    v = np.clip(mx * (1 + (val - 1) * (mx < .9)), 0, 1)[..., None]; a[..., :3] = v * (1 - S) + v * S * h; im.pixels.foreach_set(a.ravel()); im.update()

# ---------------------------------------------------------------- shapes for clothes and props
def loft(zs, rx, ry, cx=0., cy=.012, n=40, k=2.3, mat=0, sh=0., caps=True, a0=0., a1=360.):
    """superellipse rings stacked in z; give a0..a1 (degrees from the front, towards her left) for an open sheet of points"""
    full = a1 - a0 >= 360; n = lod(n, 14); a = np.radians(np.linspace(a0, a1, n, endpoint=not full)); zs = np.asarray(zs, float); rx, ry, cx, cy = (np.broadcast_to(np.asarray(q, float), zs.shape) for q in (rx, ry, cx, cy))
    s, c = np.sin(a), np.cos(a); r = (np.abs(s) ** k + np.abs(c) ** k) ** (-1 / k); G = np.stack([np.stack([cx[i] + rx[i] * s * r, cy[i] - ry[i] * c * r, np.full(n, zs[i])], -1) for i in range(len(zs))])
    if not full: return G
    F = grid_faces(len(zs), n, wrap=True); V = G.reshape(-1, 3)
    if caps: F += [tuple(range(n))[::-1], tuple(range((len(zs) - 1) * n, len(zs) * n))]
    p = orient(Piece(V, F, None, mat, sh=sh)); N = norm(np.cross(np.gradient(G, axis=0), np.roll(G, -1, 1) - np.roll(G, 1, 1))); d = np.sign(((G - G.mean(1, keepdims=True)) * N).sum(-1).mean()) or 1; p.n = (N * d).reshape(-1, 3); return p
def prof(z, pts): return interp(np.asarray(z, float), pts)
def solid(f, lo, hi, step=.012, quads=None, mat=0, sh=0.):
    v, t, n = sdf_mesh(f, lo, hi, step, quads); return Piece(v, t, n, mat, sh=sh)
def rbox(c, h, r=.006, axes=None, mat=0, sh=0., seg=3):
    """rounded box with smooth normals (keeps the ink outline closed); axes = 3 column vectors"""
    c, h = np.asarray(c, float), np.asarray(h, float); u = np.concatenate([np.linspace(-1, -1 + 1e-9, 1), np.linspace(-1, 1, seg + 1)[1:-1], [1.]]); P, F, off = [], [], 0; ax = np.eye(3) if axes is None else np.stack([norm(a) for a in axes], 1)
    for d in range(3):
        for s in (-1, 1):
            a, b = [(1, 2), (2, 0), (0, 1)][d]; g = np.zeros((len(u), len(u), 3)); U, W = np.meshgrid(u, u, indexing='ij'); g[..., d] = s; g[..., a] = U; g[..., b] = W; P.append(g.reshape(-1, 3)); f = grid_faces(len(u), len(u), flip=s < 0); F += [tuple(i + off for i in q) for q in f]; off += len(u) ** 2
    P = np.concatenate(P); key = np.round(P, 6); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); P = P[first]; F = [tuple(int(inv[i]) for i in q) for q in F]
    q = P * h; core = np.clip(q, -(h - r), h - r); e = np.abs(P) > 1 - 1e-6; n = norm(np.where(e, np.sign(P) * 1., q / h * .25)); v = np.where(e, core + n * r * np.where(e, 1, 0), q); v = np.where(e & (e.sum(-1, keepdims=True) == 1), np.sign(P) * h, v)
    return orient(Piece(c + v @ ax.T, F, n @ ax.T, mat, sh=sh))
def prism(pts, h, c, axes, mat=0, sh=0.):
    """flat blade: 2-D outline pts, thickness tapering to the rim; axes = (u, v, thickness)"""
    p = np.asarray(pts, float); n = len(p); m = p.mean(0); ax = np.stack([norm(a) for a in axes], 1); inner = m + (p - m) * .72; L = [np.c_[inner, np.full(n, h)], np.c_[p, np.zeros(n)], np.c_[inner, np.full(n, -h)]]; V = np.concatenate(L) @ ax.T + np.asarray(c, float); F = grid_faces(3, n, wrap=True) + [tuple(range(n))[::-1], tuple(range(2 * n, 3 * n))]
    q = orient(Piece(V, F, None, mat, sh=sh)); return q
def xf(p, move=(0, 0, 0), scale=1.): return Piece(np.asarray(p.v) * scale + np.asarray(move, float), p.f, p.n, p.m, **p.at)

def lathe(pr, c, ax, n=28, mat=0, sh=0., caps=(1, 1), flip=False):
    """profile [(radius, height)] turned around axis ax through c"""
    n = lod(n, 14); ax = norm(ax); u = norm(np.cross(ax, A(.3, .2, .9))); v = np.cross(ax, u); pr = np.array(pr, float); th = np.linspace(0, 2 * pi, n, endpoint=False); G = np.asarray(c, float) + pr[:, 1][:, None, None] * ax + pr[:, 0][:, None, None] * (np.cos(th)[None, :, None] * u + np.sin(th)[None, :, None] * v)
    p = orient(Piece(G.reshape(-1, 3), grid_faces(len(pr), n, wrap=True) + [tuple(range(n))[::-1]] * caps[0] + [tuple(range((len(pr) - 1) * n, len(pr) * n))] * caps[1], None, mat, sh=sh))
    if flip: p.f = [q[::-1] for q in p.f]
    return p

# ---------------------------------------------------------------- actions (24 fps)
def world_rot(ob, bone, x=0, y=0, z=0):
    b = ob.pose.bones[bone]; R = Euler([math.radians(v) for v in (x, y, z)], 'XYZ').to_matrix(); M = ob.data.bones[bone].matrix_local.to_3x3(); b.rotation_euler = (M.inverted() @ R @ M).to_euler('XYZ')
def add_pose(*D):
    o = {}
    for d in D:
        for k, v in d.items(): o[k] = tuple(np.asarray(o.get(k, (0, 0, 0)), float) + np.asarray(v, float))
    return o
def mix(a, b, t): return {k: tuple(lerp(np.asarray(a.get(k, (0, 0, 0)), float), np.asarray(b.get(k, (0, 0, 0)), float), t)) for k in {*a, *b}}
def keyed(t, *K):
    """pose at time t through [(time, pose), ...] with eased steps"""
    for (a, p), (b, q) in zip(K[:-1], K[1:]):
        if t <= b: return mix(p, q, float(sstep(0, 1, (t - a) / max(b - a, 1e-6))))
    return K[-1][1]
def action(rig_, name, N, f, loc=('hips', 'root')):
    a = bpy.data.actions.new(name); a.use_fake_user = True; rig_.animation_data_create(); rig_.animation_data.action = a
    for i in range(N + 1):
        P = f(i / N)
        for b in rig_.pose.bones: world_rot(rig_, b.name, *P.get(b.name, (0, 0, 0))); b.keyframe_insert('rotation_euler', frame=i + 1)
        for b in loc:
            l = P.get(b + '@', (0, 0, 0)); q = rig_.pose.bones[b]; q.location = rig_.data.bones[b].matrix_local.to_3x3().inverted() @ Vector(l); q.keyframe_insert('location', frame=i + 1)
