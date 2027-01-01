"""Shared tools: signed-distance shapes, mesh builder, cel materials, preview rendering."""
import math, os
import numpy as np
import bpy, bmesh
from mathutils import Vector

LEVEL = {'grid': 1., 'quads': 1.}        # mesh density: 1 = display model, lower = game model (see game.py)
def lod(n, lo=4): return n if LEVEL['grid'] == 1 else max(lo, int(round(n * LEVEL['grid'])))
def thin(G):
    """drop rows / columns of a surface grid at the game density"""
    if LEVEL['grid'] == 1: return G, slice(None), slice(None)
    r, c = (np.unique(np.round(np.linspace(0, n - 1, lod(n, lo))).astype(int)) for n, lo in zip(G.shape[:2], (6, 4))); return G[r][:, c], r, c
# ---------------------------------------------------------------- numeric helpers
def A(*v): return np.array(v, float)
def norm(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)
def sstep(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
def lerp(a, b, t): return a + (b - a) * t
def interp(t, pts):
    """smooth (monotone-ish) 1-D profile through [(t, v), ...]"""
    from scipy.interpolate import PchipInterpolator
    p = np.array(pts, float)
    return PchipInterpolator(p[:, 0], p[:, 1], axis=0)(np.clip(t, p[0, 0], p[-1, 0]))
def spline(ctrl, n, closed=False):
    """centripetal-ish cubic through control points, resampled evenly by arc length"""
    from scipy.interpolate import CubicSpline
    c = np.array(ctrl, float)
    d = np.r_[0, np.cumsum(np.maximum(np.linalg.norm(np.diff(c, axis=0), axis=1), 1e-6) ** .6)]
    cs = CubicSpline(d, c, bc_type='natural')
    f = cs(np.linspace(0, d[-1], 400))
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(f, axis=0), axis=1))]
    u = np.linspace(0, s[-1], n) if np.isscalar(n) else np.asarray(n) * s[-1]
    return np.stack([np.interp(u, s, f[:, k]) for k in range(f.shape[1])], 1)

# ---------------------------------------------------------------- signed distance
def ell(p, c, r):
    q = p - np.asarray(c, float); r = np.asarray(r, float)
    k0 = np.linalg.norm(q / r, axis=-1); k1 = np.linalg.norm(q / (r * r), axis=-1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-9)
def cap(p, a, b, ra, rb=None):
    a = np.asarray(a, float); b = np.asarray(b, float); rb = ra if rb is None else rb
    ab = b - a; h = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - h[..., None] * ab, axis=-1) - (ra + (rb - ra) * h)
def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25
def smax(a, b, k): return -smin(-a, -b, k)
def grad(f, p, e=1e-4):
    g = np.stack([f(p + e * np.eye(3)[i]) - f(p - e * np.eye(3)[i]) for i in range(3)], -1)
    return norm(g)
def project(f, p, it=6):
    for _ in range(it): p = p - f(p)[..., None] * grad(f, p)
    return p
def sdf_mesh(f, lo, hi, step, quads=None, sym=False):
    """polygonise an SDF, retopologise to quads and snap the result back onto the SDF"""
    from skimage.measure import marching_cubes
    lo, hi = np.array(lo, float), np.array(hi, float)
    ax = [np.arange(lo[i], hi[i] + step, step) for i in range(3)]
    g = np.stack(np.meshgrid(*ax, indexing='ij'), -1)
    vol = f(g.reshape(-1, 3)).reshape(g.shape[:3])
    v, t, _, _ = marching_cubes(vol, 0, spacing=(step,) * 3)
    v = v + lo; t = t[:, ::-1]
    if quads:
        me = bpy.data.meshes.new('tmp'); me.from_pydata(v.tolist(), [], t.tolist())
        ob = bpy.data.objects.new('tmp', me); bpy.context.scene.collection.objects.link(ob)
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=step * .05)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
        bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active = ob
        try:
            r = bpy.ops.object.quadriflow_remesh(target_faces=int(quads * LEVEL['quads']), use_mesh_symmetry=sym, seed=1)
        except Exception as e:
            print('quadriflow', e)
        me = ob.data
        v = np.array([x.co[:] for x in me.vertices]); t = [tuple(q.vertices) for q in me.polygons]
        bpy.data.objects.remove(ob)
    else: t = [tuple(int(i) for i in q) for q in t]
    v = project(f, v, 5)
    n = grad(f, v)
    # orient faces outward
    q = t[0]; a, b, c = v[q[0]], v[q[1]], v[q[2]]
    if np.cross(b - a, c - a) @ n[q[0]] < 0: t = [tuple(reversed(q)) for q in t]
    return v, t, n

# ---------------------------------------------------------------- mesh pieces
class Piece:
    """verts / faces / vertex normals / per-vertex attributes; pieces can be joined"""
    def __init__(s, v, f, n=None, mat=0, **at):
        s.v = np.asarray(v, float); s.f = [tuple(int(i) for i in q) for q in f]
        s.n = None if n is None else norm(n); s.m = [mat] * len(s.f) if np.isscalar(mat) else list(mat)
        s.at = {k: (np.full(len(s.v), float(x)) if np.isscalar(x) else np.asarray(x, float)) for k, x in at.items()}
    def auto_normals(s):
        n = np.zeros_like(s.v)
        for q in s.f:
            p = s.v[list(q)]; c = np.zeros(3)
            for i in range(1, len(q) - 1): c += np.cross(p[i] - p[0], p[i + 1] - p[0])
            n[list(q)] += c
        return norm(n)
    def mirrored(s):
        k = A(-1, 1, 1)
        return Piece(s.v * k, [q[::-1] for q in s.f], None if s.n is None else s.n * k, s.m, **s.at)
def join(ps):
    v, f, n, m, off = [], [], [], [], 0
    keys = sorted({k for p in ps for k in p.at}); at = {k: [] for k in keys}
    for p in ps:
        v.append(p.v); n.append(p.n if p.n is not None else p.auto_normals())
        f += [tuple(i + off for i in q) for q in p.f]; m += p.m
        for k in keys:
            d = p.at.get(k); at[k].append(np.zeros(len(p.v)) if d is None else d)
        off += len(p.v)
    return Piece(np.concatenate(v), f, np.concatenate(n), m, **{k: np.concatenate(x) for k, x in at.items()})
def grid_faces(r, c, wrap=False, flip=False):
    F = []
    for i in range(r - 1):
        for j in range(c if wrap else c - 1):
            a, b = i * c + j, i * c + (j + 1) % c
            q = (a, b, b + c, a + c); F.append(q[::-1] if flip else q)
    return F

COLL = {}
def coll(name, parent=None):
    if name in COLL: return COLL[name]
    c = bpy.data.collections.new(name); (parent or bpy.context.scene.collection).children.link(c); COLL[name] = c
    return c

def make(name, piece, mats, where='Kiyone', outline=.0045, owidth=None, uv=None, keys=None, parent=None, subsurf=0, omat=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata(piece.v.tolist(), [], piece.f); me.validate(clean_customdata=False)
    for m in mats: me.materials.append(MAT[m])
    me.polygons.foreach_set('material_index', piece.m); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    for k, x in piece.at.items():
        a = me.attributes.new(k, 'FLOAT', 'POINT'); a.data.foreach_set('value', x.astype(np.float32))
    if uv is not None:
        l = me.uv_layers.new(name='UVMap'); idx = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', idx)
        l.data.foreach_set('uv', np.asarray(uv, np.float32)[idx].ravel())
    if piece.n is not None: me.normals_split_custom_set_from_vertices(piece.n.tolist())
    ob = bpy.data.objects.new(name, me); coll(where).objects.link(ob)
    if keys:
        ob.shape_key_add(name='Basis')
        for k, x in keys.items():
            b = ob.shape_key_add(name=k); b.data.foreach_set('co', np.asarray(x, np.float32).ravel()); b.slider_min = 0; b.slider_max = 1; b.value = 0
    if outline:
        me.materials.append(MAT[omat or 'Outline'])
        g = ob.vertex_groups.new(name='outline')
        w = np.ones(len(piece.v)) if owidth is None else np.clip(owidth, 0, 1)
        for val in np.unique(np.round(w, 2)):
            ids = np.nonzero(np.round(w, 2) == val)[0].tolist()
            if val > 0: g.add(ids, float(val), 'REPLACE')
        s = ob.modifiers.new('Outline (inverted hull)', 'SOLIDIFY')
        s.thickness = outline; s.offset = 1; s.use_flip_normals = True; s.use_rim = False; s.vertex_group = 'outline'
        s.material_offset = len(mats); s.thickness_vertex_group = 0; s.use_quality_normals = False
        s.show_in_editmode = False
    if subsurf:
        q = ob.modifiers.new('Subdivision', 'SUBSURF'); q.levels = q.render_levels = subsurf
        if outline: ob.modifiers.move(len(ob.modifiers) - 1, 0)
    if parent: ob.parent = parent
    return ob

# ---------------------------------------------------------------- materials
MAT = {}
def lin(h):
    h = h.lstrip('#'); c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return tuple(np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)) + (1.,)

def toon_group():
    """Light-independent cel shading: key light direction = position of the empty 'Key Light (move me)'."""
    e = bpy.data.objects.new('Key Light (move me)', None); e.empty_display_type = 'SPHERE'; e.empty_display_size = .05
    e.location = (-1.05, -1.9, 2.0); coll('Lights').objects.link(e)
    r = bpy.data.objects.new('Rim Light (move me)', None); r.empty_display_type = 'SPHERE'; r.empty_display_size = .04
    r.location = (1.6, 1.5, 1.7); coll('Lights').objects.link(r)
    bk = bpy.data.objects.new('Back Light (move me)', None); bk.empty_display_type = 'SPHERE'; bk.empty_display_size = .04
    bk.location = (1.15, 2.1, 2.0); coll('Lights').objects.link(bk)
    g = bpy.data.node_groups.new('Cel Shade', 'ShaderNodeTree'); I = g.interface
    def s(n, t, d=None, out=False):
        k = I.new_socket(n, in_out='OUTPUT' if out else 'INPUT', socket_type='NodeSocket' + t)
        if d is not None: k.default_value = d
    s('Lit', 'Color', (1, 1, 1, 1)); s('Shade', 'Color', (.5, .5, .5, 1)); s('Threshold', 'Float', .5); s('Softness', 'Float', .015)
    s('Light Weight', 'Float', 1.); s('Rim Color', 'Color', (0, 0, 0, 1)); s('Rim Width', 'Float', .3)
    s('Extra Color', 'Color', (1, 1, 1, 1)); s('Extra Mask', 'Float', 0.); s('Painted Shadow', 'Float', 0.)
    s('Shader', 'Shader', out=True); s('Color', 'Color', out=True)
    N, L = g.nodes, g.links
    gi = N.new('NodeGroupInput'); go = N.new('NodeGroupOutput')
    def math_(op, a, b=None, c=None, clamp=False):
        n = N.new('ShaderNodeMath'); n.operation = op; n.use_clamp = clamp
        for i, x in enumerate((a, b, c)):
            if x is None: continue
            if isinstance(x, (int, float)): n.inputs[i].default_value = x
            else: L.new(x, n.inputs[i])
        return n.outputs[0]
    def light(ob):
        c = N.new('ShaderNodeCombineXYZ'); c.label = ob.name
        for i, ax in enumerate('XYZ'):
            d = c.inputs[i].driver_add('default_value').driver; d.type = 'AVERAGE'
            v = d.variables.new(); v.type = 'TRANSFORMS'; v.targets[0].id = ob; v.targets[0].transform_type = 'LOC_' + ax
            v.targets[0].transform_space = 'WORLD_SPACE'; c.inputs[i].default_value = ob.location[i]
        sub = N.new('ShaderNodeVectorMath'); sub.operation = 'SUBTRACT'; sub.inputs[1].default_value = (0, 0, .8); L.new(c.outputs[0], sub.inputs[0])
        n = N.new('ShaderNodeVectorMath'); n.operation = 'NORMALIZE'; L.new(sub.outputs[0], n.inputs[0]); return n.outputs[0]
    geo = N.new('ShaderNodeNewGeometry')
    def dot(a, b):
        n = N.new('ShaderNodeVectorMath'); n.operation = 'DOT_PRODUCT'; L.new(a, n.inputs[0]); L.new(b, n.inputs[1]); return n.outputs['Value']
    key = math_('MULTIPLY_ADD', dot(geo.outputs['Normal'], light(e)), .5, .5)
    at = N.new('ShaderNodeAttribute'); at.attribute_name = 'sh'
    back = math_('SUBTRACT', math_('MULTIPLY_ADD', dot(geo.outputs['Normal'], light(bk)), .5, .5), .12)   # weaker second key so the back view keeps its form
    k = math_('ADD', math_('MULTIPLY', math_('MAXIMUM', key, back), gi.outputs['Light Weight']), math_('SUBTRACT', at.outputs['Fac'], gi.outputs['Painted Shadow']))
    def step(x, lo, hi):
        m = N.new('ShaderNodeMapRange'); m.interpolation_type = 'SMOOTHSTEP'; L.new(x, m.inputs['Value'])
        for nme, q in (('From Min', lo), ('From Max', hi)):
            if isinstance(q, (int, float)): m.inputs[nme].default_value = q
            else: L.new(q, m.inputs[nme])
        return m.outputs['Result']
    lit = step(k, math_('SUBTRACT', gi.outputs['Threshold'], gi.outputs['Softness']), math_('ADD', gi.outputs['Threshold'], gi.outputs['Softness']))
    def mix(f, a, b, mode='MIX'):
        m = N.new('ShaderNodeMix'); m.data_type = 'RGBA'; m.blend_type = mode; m.clamp_factor = True
        L.new(f, m.inputs[0]); L.new(a, m.inputs[6]); L.new(b, m.inputs[7]); return m.outputs[2]
    c = mix(lit, gi.outputs['Shade'], gi.outputs['Lit'])
    c = mix(gi.outputs['Extra Mask'], c, gi.outputs['Extra Color'])
    fr = math_('SUBTRACT', 1., math_('ABSOLUTE', dot(geo.outputs['Normal'], geo.outputs['Incoming'])))
    rw = math_('SUBTRACT', 1., gi.outputs['Rim Width'])
    rim = math_('MULTIPLY', step(fr, rw, math_('ADD', rw, .06)), step(dot(geo.outputs['Normal'], light(r)), .05, .35))
    c = mix(rim, c, gi.outputs['Rim Color'], 'ADD')
    em = N.new('ShaderNodeEmission'); L.new(c, em.inputs['Color']); L.new(em.outputs[0], go.inputs['Shader']); L.new(c, go.inputs['Color'])
    for i, n in enumerate(N): n.location = ((i % 8) * 190 - 900, -(i // 8) * 260)
    return g

def toon(name, lit, shade, thr=.5, soft=.015, w=1., rim=None, rimw=.3, extra=None, tex=None, rough=.8, shadow=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; m.diffuse_color = lin(lit); m.roughness = rough
    N, L = m.node_tree.nodes, m.node_tree.links; N.clear()
    out = N.new('ShaderNodeOutputMaterial'); g = N.new('ShaderNodeGroup'); g.node_tree = bpy.data.node_groups['Cel Shade']; g.width = 220
    g.name = 'Cel'; out.location = (300, 0); L.new(g.outputs['Shader'], out.inputs['Surface'])
    q = g.inputs; q['Lit'].default_value = lin(lit); q['Shade'].default_value = lin(shade); q['Threshold'].default_value = thr
    q['Softness'].default_value = soft; q['Light Weight'].default_value = w; q['Rim Width'].default_value = rimw
    if rim: q['Rim Color'].default_value = lin(rim)
    if extra:                                   # (colour, attribute, lo, hi): crisp painted shape from a vertex field
        col, attr, lo, hi = extra; q['Extra Color'].default_value = lin(col)
        a = N.new('ShaderNodeAttribute'); a.attribute_name = attr; a.location = (-600, -250)
        r = N.new('ShaderNodeMapRange'); r.interpolation_type = 'SMOOTHSTEP'; r.location = (-380, -250)
        r.inputs['From Min'].default_value = lo; r.inputs['From Max'].default_value = hi
        L.new(a.outputs['Fac'], r.inputs['Value']); L.new(r.outputs['Result'], q['Extra Mask'])
    if tex:
        t = N.new('ShaderNodeTexImage'); t.image = tex; t.location = (-420, 120); L.new(t.outputs['Color'], q['Lit']); L.new(t.outputs['Color'], q['Shade'])
    if shadow:
        t = N.new('ShaderNodeTexImage'); t.image = shadow; t.extension = 'EXTEND'; t.location = (-420, -560); t.label = 'Hair shadow'; L.new(t.outputs['Color'], q['Painted Shadow'])
    m.use_backface_culling = False
    MAT[name] = m; return m

def flat(name, col, outline=False, tex=None, alpha=False):
    m = bpy.data.materials.new(name); m.use_nodes = True; m.diffuse_color = lin(col)
    N, L = m.node_tree.nodes, m.node_tree.links; N.clear()
    out = N.new('ShaderNodeOutputMaterial'); e = N.new('ShaderNodeEmission'); e.inputs['Color'].default_value = lin(col)
    sh = e.outputs[0]
    if tex:
        t = N.new('ShaderNodeTexImage'); t.image = tex; L.new(t.outputs['Color'], e.inputs['Color'])
    if outline:
        m.use_backface_culling = True
        g = N.new('ShaderNodeNewGeometry'); tr = N.new('ShaderNodeBsdfTransparent'); mx = N.new('ShaderNodeMixShader')
        L.new(g.outputs['Backfacing'], mx.inputs[0]); L.new(sh, mx.inputs[1]); L.new(tr.outputs[0], mx.inputs[2]); sh = mx.outputs[0]
        mx.location = (150, 0)
    L.new(sh, out.inputs['Surface']); out.location = (350, 0)
    MAT[name] = m; return m

# ---------------------------------------------------------------- scene / preview
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); COLL.clear(); MAT.clear()
    s = bpy.context.scene; s.unit_settings.system = 'METRIC'; s.view_settings.view_transform = 'Standard'; s.render.fps = 24
    w = bpy.data.worlds.new('World'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = lin('F4EFE9')
    toon_group()

def shot(path, target=(0, 0, .75), yaw=0, pitch=4, dist=6, ortho=1.75, res=(700, 900), spp=12, engine='CYCLES', lens=None):
    s = bpy.context.scene; cam = bpy.data.objects.get('PreviewCam')
    if not cam:
        cam = bpy.data.objects.new('PreviewCam', bpy.data.cameras.new('PreviewCam')); s.collection.objects.link(cam)
    a, b = math.radians(yaw), math.radians(pitch); t = Vector(target)
    cam.location = t + Vector((math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b))) * dist
    cam.rotation_euler = (t - cam.location).to_track_quat('-Z', 'Y').to_euler()
    if lens: cam.data.type = 'PERSP'; cam.data.lens = lens
    else: cam.data.type = 'ORTHO'; cam.data.ortho_scale = ortho
    s.camera = cam; s.render.engine = engine
    if engine == 'CYCLES':
        s.cycles.samples = spp; s.cycles.use_denoising = False; s.cycles.transparent_max_bounces = 128; s.cycles.max_bounces = 1; s.cycles.use_adaptive_sampling = False
    else: s.eevee.taa_render_samples = spp
    s.render.resolution_x, s.render.resolution_y = res; s.render.filepath = path
    bpy.ops.render.render(write_still=True)

# ---------------------------------------------------------------- orientation, strokes, sheets, tubes
def orient(p):
    """make the faces of a (nearly) closed piece point outwards"""
    c = p.v.mean(0); vol = 0.
    for q in p.f:
        a = p.v[q[0]] - c
        for i in range(1, len(q) - 1): vol += a @ np.cross(p.v[q[i]] - c, p.v[q[i + 1]] - c)
    if vol < 0: p.f = [q[::-1] for q in p.f]
    return p
def ribbon_on(C, N, hw, mat=0, flat_ends=False):
    """ink stroke: centre points C, surface normals N, half width hw"""
    C = np.asarray(C, float); k = len(C); q = np.linspace(0, 1, k); T = norm(np.gradient(C, axis=0)); B = norm(np.cross(N, T))
    h = hw * (np.ones(k) if flat_ends else np.sin(np.pi * np.clip(q, .004, .996)) ** .6)
    v = np.concatenate([C - B * h[:, None], C, C + B * h[:, None]]); f = grid_faces(3, k); m = f[len(f) // 4]; a = v[list(m)]
    if np.cross(a[1] - a[0], a[2] - a[0]) @ N[k // 2] < 0: f = [z[::-1] for z in f]
    return Piece(v, f, np.tile(N, (3, 1)), mat)
def stroke_grid(G, path, hw=.0013, lift=.0010, n=28, wrap=False, mat=0, out=None, flat_ends=False):
    n = lod(n, 7)
    """stroke drawn in (row, column) coordinates of a surface grid G[rows, cols, 3]"""
    from scipy.ndimage import map_coordinates as mc
    r = spline(np.array(path, float), n); md = ['nearest', 'wrap'] if 0 else 'grid-wrap' if wrap else 'nearest'
    def s(M): return np.stack([mc(M[..., k], r.T, order=1, mode=md) for k in range(3)], -1)
    gu = np.gradient(G, axis=0); gv = (np.roll(G, -1, 1) - np.roll(G, 1, 1)) / 2 if wrap else np.gradient(G, axis=1)
    N = norm(np.cross(gu, gv)); C = s(G); N = norm(s(N))
    if out is not None:
        d = np.sign(((C - out) * N).sum(-1).mean()) or 1; N = N * d
    p = ribbon_on(C + N * lift, N, hw, mat, flat_ends); p.at['gr'] = np.tile(r[:, 0] / (G.shape[0] - 1), 3); return p
def stroke_sdf(f, pts, hw=.0012, lift=.0008, n=18, mat=0):
    c = spline(pts, lod(n, 6)); c = project(f, c, 8); N = grad(f, c); return ribbon_on(c + N * lift, N, hw, mat)
def tube(ctrl, r, n=24, m=10, mat=0, caps=True, sh=0.):
    n, m = lod(n, 8), lod(m, 6); C = spline(ctrl, n); T = norm(np.gradient(C, axis=0)); ref = norm(np.cross(T[0], A(.31, .2, .93))); V, NN = [], []
    R = np.full(n, r) if np.isscalar(r) else interp(np.linspace(0, 1, n), r); ph = np.linspace(0, 2 * np.pi, m, endpoint=False)
    for i in range(n):
        ref = norm(ref - T[i] * (ref @ T[i])); b = np.cross(T[i], ref); d = np.outer(np.cos(ph), ref) + np.outer(np.sin(ph), b); V.append(C[i] + d * R[i]); NN.append(d)
    F = grid_faces(n, m, wrap=True) + ([tuple(range(m))[::-1], tuple(range((n - 1) * m, n * m))] if caps else [])
    return orient(Piece(np.concatenate(V), F, np.concatenate(NN), mat, sh=sh))
