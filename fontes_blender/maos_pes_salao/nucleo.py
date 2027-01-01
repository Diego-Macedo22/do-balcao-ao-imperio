import io, json, pathlib, struct
import bpy, bmesh
import numpy as np
from PIL import Image

F = np.float32


def v(*a):
    return np.array(a, F)


def smin(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def cone(p, a, b, ra, rb, achata=1.0):
    a, b = v(*a), v(*b)
    q = p - a
    ba = b - a
    t = np.clip((q @ ba) / (ba @ ba), 0, 1)
    d = q - t[..., None] * ba
    if achata != 1.0:
        d = d * v(1, 1 / achata, 1)
    return np.sqrt((d * d).sum(-1)) - (ra + (rb - ra) * t)


def elipsoide(p, c, r, M=None):
    q = p - v(*c)
    if M is not None:
        q = q @ M
    r = v(*r)
    k0 = np.sqrt(((q / r) ** 2).sum(-1))
    k1 = np.sqrt(((q / (r * r)) ** 2).sum(-1)) + 1e-9
    return k0 * (k0 - 1) / k1


def em_partes(f, P, n=400000):
    s = P.reshape(-1, 3)
    return np.concatenate([f(s[i:i + n]) for i in range(0, len(s), n)]).reshape(P.shape[:-1])


def normal(f, P, e=6e-4):
    g = np.stack([em_partes(f, P + v(*d) * e) - em_partes(f, P - v(*d) * e) for d in np.eye(3)], -1)
    return g / (np.linalg.norm(g, axis=-1, keepdims=True) + 1e-12)


def casca(f, lo, hi, h):
    eixos = [np.arange(a, b + h, h, dtype=F) for a, b in zip(lo, hi)]
    G = np.stack(np.meshgrid(*eixos, indexing="ij"), -1)
    D = em_partes(f, G)
    n = np.array(D.shape)
    s = D < 0
    c = np.zeros(n - 1, int)
    for i in (0, 1):
        for j in (0, 1):
            for k in (0, 1):
                c += s[i:n[0] - 1 + i, j:n[1] - 1 + j, k:n[2] - 1 + k]
    ativo = (c > 0) & (c < 8)
    idx = -np.ones(ativo.shape, int)
    idx[ativo] = np.arange(ativo.sum())
    cel = np.argwhere(ativo)
    soma, cont = np.zeros((len(cel), 3)), np.zeros(len(cel))
    cantos = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    for a in cantos:
        for e in range(3):
            if a[e]:
                continue
            b = list(a); b[e] = 1
            da, db = D[tuple((cel + a).T)], D[tuple((cel + b).T)]
            x = (da < 0) != (db < 0)
            t = np.where(x, da / np.where(x, da - db, 1), 0)
            soma += np.where(x[:, None], np.array(a) + t[:, None] * (np.array(b) - a), 0)
            cont += x
    V = (cel + soma / cont[:, None]) * h + np.array(lo)
    Q = []
    for e in range(3):
        u, w = (e + 1) % 3, (e + 2) % 3
        corte = np.take(s, range(n[e] - 1), e) != np.take(s, range(1, n[e]), e)
        p = np.argwhere(corte)
        p = p[(p[:, u] > 0) & (p[:, w] > 0) & (p[:, u] < n[u] - 1) & (p[:, w] < n[w] - 1)]
        du, dw = np.eye(3, dtype=int)[u], np.eye(3, dtype=int)[w]
        q = np.stack([idx[tuple((p - a).T)] for a in (du + dw, dw, 0 * du, du)], 1)
        dentro = s[tuple(p.T)]
        q[~dentro] = q[~dentro][:, ::-1]
        Q.append(q)
    return V, np.concatenate(Q)


def reduz(V, Q, alvo, f, tira=None):
    me = bpy.data.meshes.new("m")
    me.from_pydata(V.tolist(), [], Q.tolist())
    ob = bpy.data.objects.new("m", me)
    bpy.context.scene.collection.objects.link(ob)
    md = ob.modifiers.new("d", "DECIMATE")
    md.ratio = alvo / (2 * len(Q))
    av = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    bm = bmesh.new(); bm.from_mesh(av)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    if tira:
        bmesh.ops.delete(bm, geom=[x for x in bm.faces if tira(x)], context="FACES")
    for _ in range(2):
        bmesh.ops.smooth_vert(bm, verts=[x for x in bm.verts if not x.is_boundary], factor=.25, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.verts.index_update()
    P = np.array([x.co for x in bm.verts], F)
    T = np.array([[x.index for x in t.verts] for t in bm.faces], int)
    bm.free(); bpy.data.objects.remove(ob)
    for _ in range(3):
        P = P - normal(f, P) * f(P)[:, None]
    return P.astype(F), T, normal(f, P).astype(F)


def normais(P, T, lim=40):
    a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
    fn = np.cross(b - a, c - a)
    ar = np.linalg.norm(fn, axis=1, keepdims=True)
    un = fn / np.maximum(ar, 1e-15)
    viz = [[] for _ in P]
    for i, t in enumerate(T):
        for k in t:
            viz[k].append(i)
    N = np.zeros((len(T), 3, 3))
    cl = np.cos(np.radians(lim))
    for i, t in enumerate(T):
        for k in range(3):
            g = [j for j in viz[t[k]] if un[i] @ un[j] >= cl]
            s = fn[g].sum(0)
            N[i, k] = s / max(np.linalg.norm(s), 1e-20)
    return N


def facetas(P, T, U=None, lim=40):
    P, T = np.array(P, float), np.array(T, int)
    N = normais(P, T, lim).reshape(-1, 3)
    q = P[T].reshape(-1, 3)
    u = (U[T].reshape(-1, 2) if U is not None else np.zeros((len(q), 2)))
    _, i, inv = np.unique(np.round(np.c_[q, N, u], 5), axis=0, return_index=True, return_inverse=True)
    return dict(P=q[i], N=N[i], U=u[i], T=inv.reshape(-1, 3))


def linear(h):
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


class Glb:
    def __init__(self, id):
        self.id, self.bin, self.vistas, self.aces = id, bytearray(), [], []
        self.mats, self.malhas, self.nos, self.imgs, self.texs = [], [], [], [], []
        self.nome_mat, self.nome_malha, self.tri = {}, {}, 0

    def _vista(self, b, alvo=None):
        while len(self.bin) % 4:
            self.bin.append(0)
        d = dict(buffer=0, byteOffset=len(self.bin), byteLength=len(b))
        if alvo:
            d["target"] = alvo
        self.vistas.append(d); self.bin.extend(b)
        return len(self.vistas) - 1

    def _ac(self, a, tipo, ct, alvo):
        d = dict(bufferView=self._vista(a.tobytes(), alvo), componentType=ct, count=a.size if tipo == "SCALAR" else len(a), type=tipo)
        if tipo == "VEC3":
            d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
        self.aces.append(d)
        return len(self.aces) - 1

    def textura(self, img, nome, q=90):
        b = io.BytesIO(); img.convert("RGB").save(b, "JPEG", quality=q)
        self.imgs.append(dict(bufferView=self._vista(b.getvalue()), mimeType="image/jpeg", name=nome))
        self.texs.append(dict(sampler=0, source=len(self.imgs) - 1))
        return len(self.texs) - 1

    def material(self, nome, cor="#FFFFFF", rug=.6, metal=0.0, tex=None, alfa=1.0, dupla=False):
        pbr = dict(baseColorFactor=[*linear(cor).round(5).tolist(), alfa], metallicFactor=metal, roughnessFactor=rug)
        if tex is not None:
            pbr["baseColorTexture"] = dict(index=tex)
        m = dict(name=nome, pbrMetallicRoughness=pbr)
        if alfa < 1:
            m["alphaMode"] = "BLEND"
        if dupla:
            m["doubleSided"] = True
        self.mats.append(m); self.nome_mat[nome] = len(self.mats) - 1

    def malha(self, nome, partes):
        ps = []
        for mat, m in partes:
            n = len(m["P"])
            at = dict(POSITION=self._ac(np.ascontiguousarray(m["P"], "<f4"), "VEC3", 5126, 34962), NORMAL=self._ac(np.ascontiguousarray(m["N"], "<f4"), "VEC3", 5126, 34962),
                      TEXCOORD_0=self._ac(np.ascontiguousarray(m["U"], "<f4"), "VEC2", 5126, 34962))
            ps.append(dict(attributes=at, indices=self._ac(np.ascontiguousarray(m["T"].reshape(-1), "<u2"), "SCALAR", 5123, 34963), material=self.nome_mat[mat]))
        self.malhas.append(dict(name=nome, primitives=ps))
        self.nome_malha[nome] = (len(self.malhas) - 1, sum(len(m["T"]) for _, m in partes))

    def no(self, nome, malha=None, pos=None, quat=None, esc=None, pai=None):
        d = dict(name=nome)
        if malha:
            d["mesh"] = self.nome_malha[malha][0]; self.tri += self.nome_malha[malha][1]
        if pos is not None: d["translation"] = [float(x) for x in pos]
        if quat is not None: d["rotation"] = [float(x) for x in quat]
        if esc is not None: d["scale"] = [float(x) for x in esc]
        self.nos.append(d)
        i = len(self.nos) - 1
        if pai is not None:
            self.nos[pai].setdefault("children", []).append(i); d["_f"] = 1
        return i

    def salvar(self, caminho):
        raiz = [i for i, n in enumerate(self.nos) if not n.pop("_f", 0)]
        while len(self.bin) % 4:
            self.bin.append(0)
        g = dict(asset=dict(version="2.0", generator="Duet maos_pes"), scene=0, scenes=[dict(nodes=raiz)], nodes=self.nos, meshes=self.malhas,
                 materials=self.mats, accessors=self.aces, bufferViews=self.vistas, buffers=[dict(byteLength=len(self.bin))])
        if self.imgs:
            g.update(images=self.imgs, textures=self.texs, samplers=[dict(magFilter=9729, minFilter=9987, wrapS=33071, wrapT=33071)])
        j = json.dumps(g, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
        c = pathlib.Path(caminho); c.parent.mkdir(parents=True, exist_ok=True)
        c.write_bytes(struct.pack("<III", 0x46546C67, 2, 20 + len(j) + 8 + len(self.bin)) + struct.pack("<II", len(j), 0x4E4F534A) + j
                      + struct.pack("<II", len(self.bin), 0x004E4942) + bytes(self.bin))
        print(f"{self.id}: {self.tri} triangulos, {len(self.mats)} materiais, {c.stat().st_size // 1024} KB")


def quat(M):
    from mathutils import Matrix
    q = Matrix(M.tolist()).to_quaternion()
    return (q.x, q.y, q.z, q.w)
