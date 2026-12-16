"""mesh.py: MD3 in, gun-frame parts out.

Gun frame (the engine code's): cm here, metres in the OBJ files; x forward (muzzle), y left, z up; origin at the middle of
the grip, where the controller sits. OBJ axes as QuestZDoom's loader wants them for the MODELDEF blocks build.py writes:
x forward, y up, z right."""
import struct, math, os, numpy as np

def read_md3(path, frame=0):
    d = open(path, 'rb').read()
    nfr, ntag, nsurf, nskin, ofr, otag, osurf, oeof = struct.unpack_from('<8i', d, 76)
    out = []; off = osurf
    for s in range(nsurf):
        name = d[off + 4:off + 68].split(b'\0')[0].decode('latin-1')
        flags, snfr, nsh, nv, nt, otri, osh, ost, oxyz, oend = struct.unpack_from('<10i', d, off + 68)
        tris = np.frombuffer(d, dtype='<i4', count=nt * 3, offset=off + otri).reshape(nt, 3).copy()
        st = np.frombuffer(d, dtype='<f4', count=nv * 2, offset=off + ost).reshape(nv, 2).copy()
        raw = np.frombuffer(d, dtype='<i2', count=snfr * nv * 4, offset=off + oxyz).reshape(snfr, nv, 4)[min(frame, snfr - 1)]
        xyz = raw[:, :3].astype(float) / 64.0
        lat = ((raw[:, 3].astype(np.int32) >> 8) & 255) * (2 * math.pi / 255); lng = (raw[:, 3].astype(np.int32) & 255) * (2 * math.pi / 255)
        nrm = np.stack([np.cos(lat) * np.sin(lng), np.sin(lat) * np.sin(lng), np.cos(lng)], 1)
        shader = d[off + osh:off + osh + 64].split(b'\0')[0].decode('latin-1') if nsh else ''
        out.append(dict(name=name, xyz=xyz, st=st, tris=tris, nrm=nrm, shader=shader, index=s))
        off += oend
    return out

def rot_y(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])

def normalise(spec):
    """the source mesh turned to +x muzzle / +z up, scaled to its real length, rear end at x 0, lowest point z 0, y centred on
    the bore. Returns the surfaces (cm)."""
    S = read_md3(spec['src'], spec.get('frame', 0))
    S = [s for s in S if s['index'] not in spec.get('drop', ()) and len(s['tris']) and np.ptp(s['xyz'], axis=0).max() > 1e-6]
    R = np.eye(3)
    if spec.get('pitch_deg') is not None: R = rot_y(math.radians(spec['pitch_deg']))
    if spec.get('flip_x'): R = np.diag([-1.0, -1.0, 1.0]) @ R
    for s in S:
        s['xyz'] = s['xyz'] @ R.T; s['nrm'] = s['nrm'] @ R.T
    ref = [s for s in S if s['index'] not in spec.get('not_length', ())]
    A = np.concatenate([s['xyz'] for s in ref])
    k = spec['length_cm'] / np.ptp(A[:, 0])
    ky = k * spec.get('fatten', 1.0)
    yc = spec.get('y_centre')
    if yc is None:
        C = A
        if spec.get('centre_on') is not None: C = [s for s in S if s['index'] == spec['centre_on']][0]['xyz']
        yc = (C[:, 1].min() + C[:, 1].max()) / 2
    o = np.array([A[:, 0].min(), yc, A[:, 2].min()])
    for s in S:
        s['xyz'] = (s['xyz'] - o) * np.array([k, ky, k])
    return S

def to_gun(S, grip):
    """origin to the grip (cm): grip = (x, y, z) in the normalised frame"""
    g = np.array(grip, float)
    for s in S: s['xyz'] = s['xyz'] - g
    return S

def write_obj(path, surfs, skin_of):
    """surfs in the gun frame, cm. skin_of(surface) -> texture file name"""
    L = ['# RSQ Golden Souls Reloaded: tools/lib/mesh.py', 'o ' + os.path.basename(path)[:-4]]; base = 0
    for s in surfs:
        for v in s['xyz']: L.append('v %.6f %.6f %.6f' % (v[0] / 100, v[2] / 100, -v[1] / 100))
        for t in s['st']: L.append('vt %.5f %.5f' % (t[0], 1.0 - t[1]))
        for n in s['nrm']: L.append('vn %.4f %.4f %.4f' % (n[0], n[2], -n[1]))
        L.append('usemtl ' + skin_of(s)); L.append('s 1')
        for a, b, c in s['tris']:
            a, b, c = (int(a) + base + 1, int(b) + base + 1, int(c) + base + 1)
            L.append('f %d/%d/%d %d/%d/%d %d/%d/%d' % (c, c, c, b, b, b, a, a, a))
        base += len(s['xyz'])
    open(path, 'w').write('\n'.join(L) + '\n')

def pts(surfs): return np.concatenate([s['xyz'] for s in surfs])
def box(surfs):
    P = pts(surfs); return P.min(0), P.max(0)
