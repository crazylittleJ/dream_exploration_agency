"""Armature, skin weights, expression drivers and the idle loop."""
from kit import *
from mathutils import Euler, Matrix
import cat as catmod
PROPS = {'blink': ('眨眼', [('Face', 'Blink'), ('Lashes', 'Blink')]), 'smile_eyes': ('笑眼', [('Face', 'SmileEyes'), ('Lashes', 'SmileEyes')]),
         'mouth_smile': ('微笑', [('Mouth', 'MouthSmile')]), 'mouth_open': ('開口笑', [('Mouth', 'MouthOpenSmile')]), 'mouth_o': ('小驚訝', [('Mouth', 'MouthSmallO')]),
         'mouth_worry': ('不安的嘴', [('Mouth', 'MouthWorry')]), 'mouth_serious': ('認真的嘴', [('Mouth', 'MouthSerious')]),
         'brow_worry': ('八字眉', [('Brows', 'BrowWorry')]), 'brow_serious': ('認真眉', [('Brows', 'BrowSerious')]), 'brow_up': ('抬眉', [('Brows', 'BrowUp')]),
         'look_left': ('看向她的左方', [('Iris', 'LookLeft')]), 'look_right': ('看向她的右方', [('Iris', 'LookRight')]), 'look_up': ('看上方', [('Iris', 'LookUp')]), 'look_down': ('看下方', [('Iris', 'LookDown')]),
         'pupil_small': ('瞳孔縮小', [('Iris', 'PupilSmall')]), 'cat_blink': ('黑貓眨眼', [('Cat eyes', 'Blink'), ('Cat eye rims', 'Blink')])}
def cw(p):
    a = np.radians(catmod.TURN); return A(p[0] * np.cos(a) - p[1] * np.sin(a), p[0] * np.sin(a) + p[1] * np.cos(a), p[2]) + catmod.AT
TAIL = [cw(p) for p in [(-.040, .108, .028), (-.095, .105, .027), (-.132, .066, .038), (-.146, .034, .084), (-.140, .026, .135), (-.184, .026, .200)]]
BONES = {'root': ((0, 0, 0), (0, .12, 0), None), 'hips': ((0, .012, .60), (0, .012, .68), 'root'), 'spine': ((0, .012, .68), (0, .012, .78), 'hips'), 'chest': ((0, .012, .78), (0, .012, .895), 'spine'),
         'neck': ((0, .014, .895), (0, .014, .965), 'chest'), 'head': ((0, .014, .965), (0, .014, 1.49), 'neck'), 'hair_sway': ((0, .06, 1.20), (0, .10, .95), 'head'), 'bow': ((0, .29, 1.268), (0, .33, 1.0), 'head'),
         'cat_root': (catmod.AT, catmod.AT + A(0, .08, 0), 'root'), 'cat_body': (cw((0, .03, .04)), cw((0, -.01, .24)), 'cat_root'), 'cat_head': (cw((0, -.01, .245)), cw((0, -.01, .42)), 'cat_body')}
for s, n in ((1, 'L'), (-1, 'R')):
    k = A(s, 1, 1)
    BONES |= {f'upper_arm.{n}': (A(.075, .012, .855) * k, A(.121, .000, .735) * k, 'chest'), f'forearm.{n}': (A(.121, .000, .735) * k, A(.060, -.149, .596) * k, f'upper_arm.{n}'), f'hand.{n}': (A(.060, -.149, .596) * k, A(.010, -.19, .515) * k, f'forearm.{n}'),
              f'cat_ear.{n}': (cw((s * .066, -.045, .400)), cw((s * .106, -.045, .490)), 'cat_head')}
for i in range(5): BONES[f'cat_tail.{i + 1}'] = (TAIL[i], TAIL[i + 1], f'cat_tail.{i}' if i else 'cat_body')

def build():
    arm = bpy.data.armatures.new('Kiyone rig'); ob = bpy.data.objects.new('Kiyone rig', arm); coll('Rig').objects.link(ob); arm.display_type = 'STICK'
    bpy.context.view_layer.objects.active = ob; bpy.ops.object.mode_set(mode='EDIT')
    for n, (a, b, p) in BONES.items():
        e = arm.edit_bones.new(n); e.head, e.tail = Vector(a), Vector(b)
        if p: e.parent = arm.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT')
    def co(o): v = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get('co', v); return v.reshape(-1, 3)
    def assign(o, W):
        n = len(o.data.vertices); tot = sum(np.broadcast_to(w, (n,)) for w in W.values())
        for b, w in W.items():
            w = np.round(np.broadcast_to(w, (n,)) / tot, 2); g = o.vertex_groups.new(name=b)
            for val in np.unique(w[w > 0]): g.add(np.nonzero(w == val)[0].tolist(), float(val), 'REPLACE')
        m = o.modifiers.new('Armature', 'ARMATURE'); m.object = ob; o.modifiers.move(len(o.modifiers) - 1, 0); o.parent = ob
    def column(z):
        h = sstep(.70, .62, z); c = sstep(.72, .82, z); return {'hips': h, 'spine': np.maximum(1 - h - c, 0), 'chest': c}
    for o in COLL['Head'].objects:
        v = co(o); z = v[:, 2]
        if o.name.startswith('Hair bob'): w = .75 * sstep(1.16, .94, z); assign(o, {'head': 1 - w, 'hair_sway': w})
        elif o.name.startswith('Red bow'): w = .9 * sstep(1.24, 1.02, z); assign(o, {'head': 1 - w, 'bow': w})
        else: assign(o, {'head': np.ones(len(v))})
    for o in COLL['Body'].objects:
        v = co(o); x, y, z = v.T; n = o.name
        if n == 'Neck': h = sstep(.930, .965, z); c = sstep(.925, .895, z); assign(o, {'chest': c, 'neck': np.maximum(1 - h - c, 0), 'head': h})
        elif n.startswith('Sleeve'):
            g = np.empty(len(v)); o.data.attributes['gr'].data.foreach_get('value', g); c = sstep(.22, .02, g); f = sstep(.38, .62, g); u = np.maximum(1 - c - f, 0)
            assign(o, {'chest': c, 'upper_arm.L': u * (x > 0), 'upper_arm.R': u * (x < 0), 'forearm.L': f * (x > 0), 'forearm.R': f * (x < 0)})
        elif n.startswith('Hand'):
            L = y < -1; f = sstep(.575, .600, z); half = len(v)
            # islands: the two hands never share vertices, so split by connectivity
            lab = islands(o.data); sgn = np.array([np.sign(x[(lab == lab[i])][np.argmax(z[lab == lab[i]])]) for i in range(len(v))]) if len(v) < 1 else side_by_island(x, z, lab, n)
            assign(o, {'hand.L': (1 - f) * (sgn > 0), 'hand.R': (1 - f) * (sgn < 0), 'forearm.L': f * (sgn > 0), 'forearm.R': f * (sgn < 0)})
        elif n.startswith(('Tabi', 'Zori')): assign(o, {'root': np.ones(len(v))})
        elif 'skirt' in n: w = sstep(.45, .12, z) * .85; assign(o, {'hips': 1 - w, 'root': w})
        elif n in ('Obi bow', 'Obi bow strokes'): assign(o, {'spine': np.ones(len(v))})
        else: assign(o, column(z))
    a = np.radians(catmod.TURN)
    for o in COLL['Cat'].objects:
        v = co(o); n = o.name; lx = (v[:, 0] - catmod.AT[0]) * np.cos(a) + (v[:, 1] - catmod.AT[1]) * np.sin(a)
        if n in ('Cat body', 'Cat strokes'): w = sstep(.06, .14, v[:, 2]); k = sstep(.225, .27, v[:, 2]) * .8; assign(o, {'cat_root': 1 - w, 'cat_body': w * (1 - k), 'cat_head': w * k})
        elif n.startswith('Cat ears'): w = sstep(.395, .435, v[:, 2]); assign(o, {'cat_head': 1 - w, 'cat_ear.L': w * (lx > 0), 'cat_ear.R': w * (lx < 0)})
        elif n == 'Cat tail':
            P = np.array(TAIL); seg = P[1:] - P[:-1]; D = []
            for i in range(5): t = np.clip(((v - P[i]) @ seg[i]) / (seg[i] @ seg[i]), 0, 1); D.append(np.linalg.norm(v - P[i] - t[:, None] * seg[i], axis=1))
            D = np.array(D); W = np.exp(-(D / .016) ** 2) + 1e-9; assign(o, {f'cat_tail.{i + 1}': W[i] for i in range(5)})
        else: assign(o, {'cat_head': np.ones(len(v))})
    # expression sliders live on the rig object
    for k, (label, tg) in PROPS.items():
        ob[k] = 0.; ui = ob.id_properties_ui(k); ui.update(min=0., max=1., soft_min=0., soft_max=1., description=label)
        for on, key in tg:
            d = bpy.data.objects[on].data.shape_keys.key_blocks[key].driver_add('value').driver; d.type = 'AVERAGE'; q = d.variables.new(); q.targets[0].id = ob; q.targets[0].data_path = f'["{k}"]'
    for b in ob.pose.bones: b.rotation_mode = 'XYZ'
    return ob
def islands(me):
    n = len(me.vertices); p = np.arange(n)
    def f(i):
        while p[i] != i: p[i] = p[p[i]]; i = p[i]
        return i
    for e in me.edges:
        a, b = f(e.vertices[0]), f(e.vertices[1])
        if a != b: p[a] = b
    return np.array([f(i) for i in range(n)])
def side_by_island(x, z, lab, n):
    s = np.zeros(len(x))
    for l in np.unique(lab): m = lab == l; s[m] = np.sign(x[m][np.argmax(z[m])]) if n == 'Hands' else np.sign(x[m].mean())
    return s

def world_rot(ob, bone, x=0, y=0, z=0):
    """euler (degrees) about world axes through the bone head"""
    b = ob.pose.bones[bone]; R = Euler([math.radians(v) for v in (x, y, z)], 'XYZ').to_matrix(); M = ob.data.bones[bone].matrix_local.to_3x3(); b.rotation_euler = (M.inverted() @ R @ M).to_euler('XYZ')
def express(ob, **k):
    for p in PROPS: ob[p] = float(k.get(p, 0.))
    ob.update_tag()
def idle(ob, N=96):
    """four-second seamless loop"""
    s = bpy.context.scene; s.frame_start = 1; s.frame_end = N; s.render.fps = 24
    act = None
    def pulse(f, c, up=2, hold=1, dn=3): d = f - c; return float(np.interp(d, [-up, 0, hold, hold + dn], [0, 1, 1, 0]))
    for f in range(1, N + 2, 3):
        t = (f - 1) / N * 2 * np.pi; S = np.sin
        world_rot(ob, 'head', x=.8 * S(t - .5), y=2.6 + .9 * S(t), z=1.2 * S(t + 1.)); world_rot(ob, 'neck', x=.4 * S(t - .3), y=.6 * S(t)); world_rot(ob, 'spine', y=.35 * S(t)); world_rot(ob, 'chest', x=-.5 * S(t))
        world_rot(ob, 'hair_sway', x=1.0 * S(t - 1.3), y=1.5 * S(t - 1.0)); world_rot(ob, 'bow', x=2. * S(t - 1.5), y=2.2 * S(t - 1.2))
        world_rot(ob, 'cat_head', x=1.2 * S(t + .8), y=-5 + 1.6 * S(t + 2.), z=3.5 * S(t + .4)); world_rot(ob, 'cat_body', x=-.5 * S(t * 2))
        for i in range(5): world_rot(ob, f'cat_tail.{i + 1}', y=(3.0 + 1.6 * i) * S(t * 2 - .75 * i) * (i > 1), z=1.5 * S(t * 2 - .6 * i) * (i > 0))
        for b in ('head', 'neck', 'spine', 'chest', 'hair_sway', 'bow', 'cat_head', 'cat_body', *[f'cat_tail.{i}' for i in range(1, 6)]): ob.pose.bones[b].keyframe_insert('rotation_euler', frame=f)
        for n in 'LR':
            world_rot(ob, f'upper_arm.{n}', x=.5 * S(t)); ob.pose.bones[f'upper_arm.{n}'].keyframe_insert('rotation_euler', frame=f)
    for f in range(1, N + 2):
        ob['blink'] = max(pulse(f, 38), pulse(f, 46)); ob['cat_blink'] = pulse(f, 66, 2, 2, 3); e = max(pulse(f, 78, 2, 0, 3), pulse(f, 84, 2, 0, 3)); world_rot(ob, 'cat_ear.R', y=-16 * e, z=8 * e)
        ob.keyframe_insert('["blink"]', frame=f); ob.keyframe_insert('["cat_blink"]', frame=f); ob.pose.bones['cat_ear.R'].keyframe_insert('rotation_euler', frame=f)
    ob.animation_data.action.name = 'Idle'; s.frame_set(1)

def clue(ob):
    """'found a clue': hand to the chin, brows set, the cat looks the same way"""
    ob.animation_data.action.use_fake_user = True; a = bpy.data.actions.new('Clue'); a.use_fake_user = True; ob.animation_data.action = a
    pose = {'upper_arm.R': (-3, 2, -16), 'forearm.R': (-80, -14, 17), 'hand.R': (-14, 0, 0), 'head': (7, 3.5, 9), 'neck': (2, 0, 3), 'spine': (1.5, 0, 0), 'cat_head': (-5, -3, 20), 'cat_ear.L': (0, 4, 0), 'cat_ear.R': (0, -4, 0)}
    ex = {'brow_serious': 1., 'mouth_serious': 1., 'look_left': .55, 'look_down': .15}
    for f, k in ((1, 0.), (4, -.04), (13, 1.05), (17, 1.), (48, 1.), (96, 1.)):
        for b, r in pose.items(): world_rot(ob, b, *(v * k for v in r)); ob.pose.bones[b].keyframe_insert('rotation_euler', frame=f)
        for p, v in ex.items(): ob[p] = max(0., min(1., v * k)); ob.keyframe_insert(f'["{p}"]', frame=f)
    for f, v in ((1, 0), (6, 0), (8, 1), (9, 1), (12, 0), (96, 0)): ob['blink'] = float(v); ob.keyframe_insert('["blink"]', frame=f)
    ob.animation_data.action = bpy.data.actions['Idle']
    for b in ob.pose.bones: b.rotation_euler = (0, 0, 0)
    express(ob); bpy.context.scene.frame_set(1)
