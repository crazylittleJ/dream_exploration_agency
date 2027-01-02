"""小潔與黑貓：把 chibi/ 的展示模型轉成遊戲用的輕量模型。  python kiyone.py OUT_DIR"""
import sys
from gamekit import *
import gamekit as gk
out = os.path.abspath(sys.argv[1]); os.makedirs(out, exist_ok=True)
def groups(ob):
    n = len(ob.data.vertices); W = {}; nm = {g.index: g.name for g in ob.vertex_groups}
    for v in ob.data.vertices:
        for g in v.groups:
            b = nm[g.group]
            if b != 'outline': W.setdefault(b, np.zeros(n))[v.index] = g.weight
    return W
def settle():
    """the cat's eyes are placed on the Blender object, so repeat that move on the recorded parts"""
    a = np.radians(cat.TURN); R = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
    for n in ('Cat eyes', 'Cat eye rims'): r = REC[n]; r['p'].v = r['p'].v @ R.T + cat.AT; r['p'].n = r['p'].n @ R.T; r['keys'] = {k: np.asarray(v, float) @ R.T + cat.AT for k, v in r['keys'].items()}
for who, colls, keys in (('Kiyone', ('Head', 'Body'), [k for k in KEYS]), ('Cat', ('Cat',), ['blink'])):
    begin(); head.build(); hair.build(); kimono.build(); cat.build(); settle(); arm = rig.build(); arm.animation_data_clear()
    eyes = [next((n.image for n in bpy.data.materials[m].node_tree.nodes if n.type == 'TEX_IMAGE'), None) for m in ('Iris', 'CatEye')]
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o.data.shape_keys: o.data.shape_keys.animation_data_clear()
    rig.idle(arm); rig.clue(arm)
    for a in bpy.data.actions: a.use_fake_user = True
    m = Model(who, {})
    for c in colls:
        for o in kit.COLL[c].objects: m.add_rec(o.name, groups(o))
    for o in list(bpy.data.objects):
        if o is not arm: bpy.data.objects.remove(o)
    m.save(out, arm, keys, eyes)
sys.stdout.flush(); os._exit(0)
