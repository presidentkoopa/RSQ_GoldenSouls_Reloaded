# Converts an FBX / GLB gun into MD3 parts for QuestZDoom: one surface per named part, 1 unit = 1 cm,
# +x = muzzle, +y = the gun's left, +z = up. Base colour textures are saved beside it, at most 1024 px.
#   python3 tools/to_md3.py <job.json>
# job: {src, out_dir, name, length_cm, forward:[x,y,z] (source axis that points at the muzzle), up:[x,y,z],
#       keep: regex of object names to keep (optional), split_bones: true to cut one skinned mesh by bone,
#       skin_file: a texture to use when the model names none,
#       parts: {surface name: regex of object/bone names} (optional; default one surface per object)}
import bpy, sys, json, re, os, math, struct
import numpy as np
from mathutils import Vector
sys.path.insert(0, '/home/claude/presidentkoopa/rsq_brutaldoom_reloaded/tools/rsm_nades')
import md3io

job = json.load(open(sys.argv[-1]))
bpy.ops.wm.read_factory_settings(use_empty=True)
if job['src'].lower().endswith('.fbx'):
    bpy.ops.import_scene.fbx(filepath=job['src'])
else:
    bpy.ops.import_scene.gltf(filepath=job['src'])
if bpy.data.actions:                                   # rest pose, not the first animation's
    for o in bpy.data.objects:
        if o.type == 'ARMATURE':
            o.data.pose_position = 'REST'
bpy.context.view_layer.update()
keep = re.compile(job.get('keep', '.*'))
objs = [o for o in bpy.data.objects if o.type == 'MESH' and keep.fullmatch(o.name)]
f = Vector(job['forward']).normalized(); u = Vector(job['up']).normalized(); l = u.cross(f)
R = np.array([list(f), list(l), list(u)])              # source world -> (x fwd, y left, z up)

def enc_normal(n):
    x, y, z = n
    if abs(x) < 1e-6 and abs(y) < 1e-6:
        return 0 if z > 0 else 128
    lng = int(round(math.atan2(y, x) * 255 / (2 * math.pi))) & 255
    lat = int(round(math.acos(max(-1, min(1, z))) * 255 / (2 * math.pi))) & 255
    return struct.unpack('<h', struct.pack('<BB', lat, lng))[0]

chunks = {}                                            # (part, image name) -> list of (pos, nrm, uv) per corner
images = {}
for o in objs:
    me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh() if not job.get('split_bones') else o.data
    me.calc_loop_triangles()
    uvl = me.uv_layers.active.data if me.uv_layers.active else None
    M = np.array(o.matrix_world)
    groups = {g.index: g.name for g in o.vertex_groups}
    def img_of(mi):
        mat = me.materials[mi] if mi < len(me.materials) else None
        if mat and mat.use_nodes:
            for n in mat.node_tree.nodes:
                if n.type == 'BSDF_PRINCIPLED' and n.inputs['Base Color'].is_linked:
                    src = n.inputs['Base Color'].links[0].from_node
                    while src.type != 'TEX_IMAGE' and src.inputs and src.inputs[0].is_linked:
                        src = src.inputs[0].links[0].from_node
                    if src.type == 'TEX_IMAGE' and src.image:
                        return src.image
        return None
    for t in me.loop_triangles:
        part = o.name
        if job.get('split_bones'):
            w = {}
            for vi in t.vertices:
                for g in me.vertices[vi].groups:
                    w[groups[g.group]] = w.get(groups[g.group], 0) + g.weight
            part = max(w, key=w.get) if w else 'body'
        for sname, rx in job.get('parts', {}).items():
            if re.fullmatch(rx, part):
                part = sname
                break
        else:
            if job.get('parts'):
                part = job.get('default_part', 'body')
        im = img_of(t.material_index)
        key = (part, im.name if im else '')
        if im:
            images[im.name] = im
        for li, vi in zip(t.loops, t.vertices):
            p = M[:3, :3] @ np.array(me.vertices[vi].co) + M[:3, 3]
            n = M[:3, :3] @ np.array(me.loops[li].normal if hasattr(me.loops[li], 'normal') else me.vertices[vi].normal)
            n = n / (np.linalg.norm(n) or 1)
            uv = uvl[li].uv if uvl else (0, 0)
            chunks.setdefault(key, []).append((R @ p, R @ n, (uv[0], 1 - uv[1])))

allp = np.array([c[0] for v in chunks.values() for c in v])
scale = job['length_cm'] / (allp[:, 0].max() - allp[:, 0].min())
origin = np.array(job.get('origin_frac', [0.0, 0.5, 0.0]))     # where 0,0,0 sits inside the bounds (x rear, y middle, z bottom)
mn, mx = allp.min(0), allp.max(0)
shift = mn + (mx - mn) * origin
os.makedirs(job['out_dir'], exist_ok=True)
skins = {}
for nm, im in images.items():
    fn = re.sub(r'[^A-Za-z0-9]+', '_', os.path.splitext(nm)[0]).strip('_').lower()[:24] + '.png'
    dst = os.path.join(job['out_dir'], fn)
    from PIL import Image
    cand = [bpy.path.abspath(im.filepath)] + [os.path.join(job.get('tex_dir', ''), os.path.basename(im.filepath.replace('\\', '/')))]
    srcf = next((c for c in cand if c and os.path.isfile(c)), None)
    if srcf is None:                                   # packed inside the file (GLB)
        srcf = dst + '.src.png'
        im.filepath_raw = srcf; im.file_format = 'PNG'; im.save()
    pim = Image.open(srcf).convert('RGBA')
    if max(pim.size) > 1024:
        k = 1024 / max(pim.size)
        pim = pim.resize((int(pim.width * k), int(pim.height * k)), Image.LANCZOS)
    pim.save(dst)
    if srcf.endswith('.src.png'):
        os.remove(srcf)
    skins[nm] = fn
if job.get('skin_file'):                               # the file names no texture: use this one for every surface
    from PIL import Image
    pim = Image.open(job['skin_file']).convert('RGBA')
    if max(pim.size) > 1024:
        k = 1024 / max(pim.size)
        pim = pim.resize((int(pim.width * k), int(pim.height * k)), Image.LANCZOS)
    pim.save(os.path.join(job['out_dir'], job['name'] + '.png'))
    skins[''] = job['name'] + '.png'
surfs = []; report = []
for (part, imn), corners in sorted(chunks.items()):
    idx = {}; xyz = []; nrm = []; st = []; tris = []
    for k in range(0, len(corners), 3):
        tri = []
        for p, n, uv in corners[k:k + 3]:
            q = tuple(np.round((p - shift) * scale * 64)) + (round(uv[0], 5), round(uv[1], 5), enc_normal(n))
            if q not in idx:
                idx[q] = len(xyz); xyz.append((p - shift) * scale); nrm.append(enc_normal(n)); st.append(uv)
            tri.append(idx[q])
        tris.append((tri[0], tri[2], tri[1]))
    sname = re.sub(r'[^A-Za-z0-9_]+', '_', part)[:60]
    surfs.append(dict(name=sname.encode(), tris=np.array(tris), st=np.array(st), xyz=np.array(xyz), nrm=np.array(nrm, dtype='<i2'),
                      shader=skins.get(imn, '').encode()))
    a = np.array(xyz)
    report.append(dict(surface=sname, skin=skins.get(imn, ''), tris=len(tris), verts=len(xyz),
                       min=[round(float(v), 1) for v in a.min(0)], max=[round(float(v), 1) for v in a.max(0)]))
md3io.write(os.path.join(job['out_dir'], job['name'] + '.md3'), job['name'].encode(), surfs)
json.dump(dict(job=job, scale=scale, surfaces=report), open(os.path.join(job['out_dir'], job['name'] + '_parts.json'), 'w'), indent=1)
print('MD3', job['name'], 'surfaces', len(surfs), 'tris', sum(r['tris'] for r in report), 'skins', sorted(set(skins.values())))
for r in report:
    print('   %-22s %-26s tris %5d  x %6.1f..%6.1f  y %5.1f..%5.1f  z %5.1f..%5.1f' % (r['surface'], r['skin'], r['tris'], r['min'][0], r['max'][0], r['min'][1], r['max'][1], r['min'][2], r['max'][2]))
