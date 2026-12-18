import bmesh, mathutils
from comum import celula_da_face, cor_kenney, peso_unico, caixa

def cara_de_vilao(cabeca, frente_y=-0.158, dz=0.0, sobr_y=None, boca=True, lente_y=None):
    bm = bmesh.new(); bm.from_mesh(cabeca.data)
    uvl = bm.loops.layers.uv.active
    def no_rosto(f):
        c = f.calc_center_median()
        return celula_da_face(f, uvl) == (7, 3) and all(abs(v.co.y + 0.16) < 0.002 for v in f.verts) and c.z < 0.52
    escuros = [f for f in bm.faces if no_rosto(f)]
    f_olhos = [f for f in escuros if f.calc_center_median().z > 0.45 and abs(f.calc_center_median().x) > 0.03]
    olhos = {v for f in f_olhos for v in f.verts}
    labios = {v for f in escuros if f.calc_center_median().z < 0.45 and abs(f.calc_center_median().x) < 0.05 for v in f.verts}
    for v in olhos:
        ax = abs(v.co.x)
        topo = 0.487 + (ax - 0.044) / 0.056 * 0.02
        if v.co.z > topo:
            v.co.z = topo
    novos = []
    if lente_y is not None:
        mapa = {}
        for f in f_olhos:
            vs = []
            for v in f.verts:
                if v not in mapa:
                    mapa[v] = bm.verts.new((v.co.x, lente_y, v.co.z))
                vs.append(mapa[v])
            nf = bm.faces.new(vs)
            for l, lo in zip(nf.loops, f.loops):
                l[uvl].uv = lo[uvl].uv.copy()
        novos += list(mapa.values())
    if boca and labios:
        zc = (min(v.co.z for v in labios) + max(v.co.z for v in labios)) / 2
        for v in labios:
            v.co.z = zc - (v.co.z - zc) * 0.55 + 0.09 * v.co.x
    if sobr_y is None:
        sobr_y = frente_y - 0.006
    for lado in (1, -1):
        a = mathutils.Vector((0.034 * lado, sobr_y, 0.503 + dz))
        b = mathutils.Vector((0.114 * lado, sobr_y, 0.537 + dz))
        c = (a + b) / 2
        d = b - a
        ang = mathutils.Vector((d.x, d.z)).angle_signed(mathutils.Vector((1, 0)))
        rot = mathutils.Matrix.Rotation(-ang, 3, 'Y')
        vs, fs = caixa(bm, c, (d.length, 0.012, 0.016), rot=rot, bisel=0.003)
        for f in fs:
            cor_kenney(f, uvl, 7, 3)
        novos += vs
    bm.verts.layers.deform.verify()
    peso_unico(cabeca, bm, novos, "head")
    bm.normal_update()
    bm.to_mesh(cabeca.data); bm.free()
