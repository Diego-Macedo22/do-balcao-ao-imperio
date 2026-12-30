"""Assa os clientes do jogo (os mesmos modelos que entram na loja), o cachorro e o gato em malhas leves de multidão.
    python3 fontes_blender/vida/gente.py
UV.x = membro (0 tronco, 1 e 2 pernas que alternam, 3 braço esq, 4 braço dir, 5 cabeça, 6 rabo); UV.y = quanto da cor
do pelo vem da instância (bichos); UV2 = eixo do membro (y, z). Frente em -Z e altura já na escala do jogo."""
import io, json, re, sys
import numpy as np
import bpy  # noqa: F401
import bmesh
from PIL import Image
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from comum import Glb, RAIZ, SAIDA, gravar, hexa

ESCALA = 1.15  # Visuais.ESCALA_PERSONAGEM
MEMBROS = {"leg-left": 1, "leg-right": 2, "arm-left": 3, "arm-right": 4, "head": 5}
VIRA = np.array([-1, 1, -1.0])


def quat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def pose(g, anim, t):
    """Matriz de mundo de cada nó no tempo t da animação."""
    j = g.j
    loc = [dict(t=np.array(n.get("translation", [0, 0, 0]), float), r=np.array(n.get("rotation", [0, 0, 0, 1]), float),
                s=np.array(n.get("scale", [1, 1, 1]), float)) for n in j["nodes"]]
    a = next(x for x in j["animations"] if x["name"] == anim)
    for c in a["channels"]:
        s = a["samplers"][c["sampler"]]
        T, V = g.ler(s["input"]).reshape(-1), g.ler(s["output"])
        i = min(int(np.searchsorted(T, t)), len(T) - 1)
        loc[c["target"]["node"]][{"translation": "t", "rotation": "r", "scale": "s"}[c["target"]["path"]]] = V[i].astype(float)
    M = [None] * len(loc)
    pai = {f: i for i, n in enumerate(j["nodes"]) for f in n.get("children", [])}

    def mundo(i):
        if M[i] is None:
            m = np.eye(4)
            m[:3, :3] = quat(loc[i]["r"] / np.linalg.norm(loc[i]["r"])) * loc[i]["s"]
            m[:3, 3] = loc[i]["t"]
            M[i] = mundo(pai[i]) @ m if i in pai else m
        return M[i]
    return [mundo(i) for i in range(len(loc))]


def pessoa(caminho, pintada=False):
    g = Glb(caminho)
    nomes = [n.get("name", "") for n in g.j["nodes"]]
    M = pose(g, "idle", 0.0)
    im = g.j["images"][0]
    img = np.asarray(Image.open(io.BytesIO(g.bytes_da(im["bufferView"]))).convert("RGB")) / 255.0
    pele = g.j["skins"][0]
    inv = g.ler(pele["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    juntas = pele["joints"]
    J = np.stack([M[n] @ inv[k] for k, n in enumerate(juntas)])
    partes = []
    for n in g.j["nodes"]:
        if "mesh" not in n:
            continue
        for p in g.j["meshes"][n["mesh"]]["primitives"]:
            at = p["attributes"]
            P, N, UV = (g.ler(at[k]).astype(float) for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
            Q, W = g.ler(at["JOINTS_0"]).astype(int), g.ler(at["WEIGHTS_0"]).astype(float)
            W = W / np.maximum(W.sum(1, keepdims=True), 1e-6)
            mv = np.einsum("ij,ijkl->ikl", W, J[Q])
            Pw = np.einsum("ikl,il->ik", mv, np.c_[P, np.ones(len(P))])[:, :3]
            Nw = np.einsum("ikl,il->ik", mv[:, :3, :3], N)
            Nw /= np.maximum(np.linalg.norm(Nw, axis=1, keepdims=True), 1e-9)
            manda = Q[np.arange(len(Q)), W.argmax(1)]
            membro = np.array([MEMBROS.get(nomes[juntas[k]], 0) for k in manda])
            px = np.clip((UV * [img.shape[1], img.shape[0]]).astype(int), 0, [img.shape[1] - 1, img.shape[0] - 1])
            cor = img[px[:, 1], px[:, 0]]
            eixo = np.zeros((len(P), 2))
            for nome, m in MEMBROS.items():
                if nome in nomes:
                    eixo[membro == m] = M[nomes.index(nome)][[1, 2], 3] * ESCALA * [1, -1]
            I = g.ler(p["indices"]).reshape(-1)
            partes.append(dict(P=Pw[I] * VIRA * ESCALA, N=Nw[I] * VIRA, C=cor[I], UV=np.c_[membro, np.zeros(len(P))][I], UV2=eixo[I]) | ({"T": UV[I]} if pintada else {}))
    m = {k: np.concatenate([p[k] for p in partes]) for k in partes[0]}
    if pintada:
        m = repartir({k: v for k, v in m.items() if k != "T"}, img, m["T"])
    m["P"][:, 1] -= m["P"][:, 1].min()
    return m


def repartir(m, img, uvs, vezes=2):
    """Parte os triângulos que cruzam a borda de uma roupa pintada: a cor vai no vértice e a borda tem que aparecer."""
    def cor(uv):
        px = np.clip((uv * [img.shape[1], img.shape[0]]).astype(int), 0, [img.shape[1] - 1, img.shape[0] - 1])
        return img[px[..., 1], px[..., 0]]
    T = {k: v.reshape(-1, 3, v.shape[-1]) for k, v in m.items() } | {"T": uvs.reshape(-1, 3, 2)}
    pronto = []
    for passo in range(vezes + 1):
        t = T["T"]
        meio = [(t[:, a] + t[:, b]) / 2 for a, b in ((0, 1), (1, 2), (2, 0))]
        am = np.stack([cor(q) for q in (t.mean(1), *meio, *[t[:, k] * .8 + t.mean(1) * .2 for k in range(3)])], 1)
        lado = np.linalg.norm(T["P"][:, 0] - T["P"][:, 1], axis=1).clip(np.linalg.norm(T["P"][:, 1] - T["P"][:, 2], axis=1))
        parte = (np.abs(am - am[:, :1]).max((1, 2)) > .16) & (lado > .07) & (passo < vezes) & (T["UV"][:, 0, 0] < 4.5)
        fica = {k: v[~parte] for k, v in T.items()}
        corpo = fica["UV"][:, 0, 0] < 4.5  # a cabeça fica com a cor (e o degradê) de sempre
        fica["C"] = np.where(corpo[:, None, None], np.repeat(np.median(am[~parte], axis=1)[:, None], 3, 1), fica["C"])
        pronto.append(fica)
        novo = {}
        for k, v in T.items():
            a, b, c = (v[parte][:, i] for i in range(3))
            if k in ("UV", "UV2"):
                ab, bc, ca = a, b, c
            else:
                ab, bc, ca = (a + b) / 2, (b + c) / 2, (c + a) / 2
            novo[k] = np.concatenate([np.stack(q, 1) for q in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))])
        T = novo
        if not len(T["P"]):
            break
    r = {k: np.concatenate([q[k] for q in pronto]) for k in ("P", "N", "C", "UV", "UV2")}
    return {k: v.reshape(-1, v.shape[-1]) for k, v in r.items()}


def dominante(m, filtro, fora=()):
    """Cor que cobre mais área entre os triângulos do filtro."""
    P = m["P"].reshape(-1, 3, 3)
    area = np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1)
    soma = {}
    for a, c, ok in zip(area, m["C"].reshape(-1, 3, 3)[:, 0], filtro.reshape(-1, 3)[:, 0]):
        if ok:
            k = tuple(np.round(c, 2))
            if all(np.abs(np.array(k) - f).sum() > .12 for f in fora):
                soma[k] = soma.get(k, 0) + a
    return np.array(max(soma, key=soma.get)) if soma else np.array([.5, .5, .5])


def bicho(id, alvo, eixo_perna, pelo):
    """O .glb de três nós (corpo com pernas, cabeça, rabo) numa malha só, com menos triângulos."""
    g = Glb(RAIZ / f"assets/modelos/mundo/{id}.glb")
    partes = []
    for n in g.j["nodes"]:
        p = g.j["meshes"][n["mesh"]]["primitives"][0]
        at = p["attributes"]
        t = np.array(n.get("translation", [0, 0, 0]), float)
        P, C, I = g.ler(at["POSITION"]) + t, g.ler(at["COLOR_0"])[:, :3].astype(float), g.ler(p["indices"]).reshape(-1, 3)
        membro = {"cabeca": 5, "rabo": 6}.get(n["name"], 0)
        # a cor destes modelos já vem em sRGB; a sombra de contato vem na cor: a conta das regiões usa a cor média da face
        bm = bmesh.new()
        uniq, inv = np.unique(np.round(P, 5), axis=0, return_inverse=True)
        cam = bm.verts.layers.float_vector.new("cor")
        vs = [bm.verts.new(q) for q in uniq]
        inv = inv.reshape(-1)
        for k, v in enumerate(inv):
            vs[v][cam] = C[k]
        for f in I:
            q = [vs[inv[k]] for k in f]
            if len(set(q)) == 3:
                try:
                    bm.faces.new(q)
                except ValueError:
                    pass
        me = bpy.data.meshes.new(id + n["name"])
        bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new(me.name, me)
        bpy.context.scene.collection.objects.link(ob)
        mod = ob.modifiers.new("d", "DECIMATE")
        mod.ratio = min(1.0, alvo[n["name"]] / max(len(me.polygons), 1))
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        ev.calc_loop_triangles()
        cor = np.array([d.vector for d in ev.attributes["cor"].data])
        V = np.array([v.co for v in ev.vertices])
        NV = np.array([v.normal for v in ev.vertices])
        T = np.array([t_.vertices for t_ in ev.loop_triangles]).reshape(-1)
        mm = np.full(len(V), membro)
        eixo = np.tile([t[1], t[2]], (len(V), 1)).astype(float)
        if membro == 0:
            baixo = V[:, 1] < eixo_perna
            frente, esq = V[:, 2] > 0, V[:, 0] > 0
            mm = np.where(baixo, np.where(frente == esq, 1, 2), 0)
            for lado in (True, False):
                s = baixo & (frente == lado)
                if s.any():
                    eixo[s] = [eixo_perna, V[s][:, 2].mean()]
        # quanto o vértice é "pelo" (pega a cor da instância): perto da cor base, no matiz
        base = np.array(pelo)
        d = np.abs(cor / np.maximum(cor.max(1, keepdims=True), 1e-3) - base / base.max()).sum(1)
        tinta = np.clip(1.6 - d * 3.2, 0, 1)
        claro = np.clip(cor.max(1, keepdims=True) / base.max(), 0, 1.15)
        c2 = cor * (1 - tinta[:, None]) + claro * .86 * tinta[:, None]
        partes.append(dict(P=V[T] * VIRA, N=NV[T] * VIRA, C=c2[T], UV=np.c_[mm, tinta][T], UV2=(eixo * [1, -1])[T]))
    m = {k: np.concatenate([p[k] for p in partes]) for k in partes[0]}
    m["P"][:, 1] -= m["P"][:, 1].min()
    return m


def boneco_de_longe():
    """Gente a mais de 40 m: seis caixas. A cor é máscara (r pele, g blusa, b calça; preto = cabelo)."""
    partes = []

    def cx(c, t, cor, membro=0, eixo=(0, 0), topo=1.0):
        x, y, z = np.array(t) / 2
        q = np.array([[-x, -y, -z], [x, -y, -z], [x, -y, z], [-x, -y, z], [-x * topo, y, -z * topo], [x * topo, y, -z * topo], [x * topo, y, z * topo], [-x * topo, y, z * topo]]) + c
        F = [(4, 5, 1, 0), (6, 7, 3, 2), (5, 6, 2, 1), (7, 4, 0, 3), (7, 6, 5, 4)]
        for f in F:
            a, b, c_, d = q[list(f)]
            tri = np.array([a, b, c_, a, c_, d])
            n = np.cross(b - a, c_ - a); n /= -np.linalg.norm(n)
            if n @ (tri.mean(0) - np.array(c)) < 0:
                n = -n
            e1 = np.cross(tri[1] - tri[0], tri[2] - tri[0])
            if e1 @ n < 0:
                tri = tri[[0, 2, 1, 3, 5, 4]]
            partes.append(dict(P=tri, N=np.tile(n, (6, 1)), C=np.tile(cor, (6, 1)).astype(float), UV=np.tile([membro, 0], (6, 1)).astype(float), UV2=np.tile(eixo, (6, 1)).astype(float)))
    for s, m in ((-1, 2), (1, 1)):
        cx((s * -.13, .18, 0), (.2, .38, .24), (0, 0, 1), m, (.37, 0))
        cx((s * -.29, .52, 0), (.13, .36, .17), (0, 1, 0), m + 2, (.67, 0), .9)
    cx((0, .53, 0), (.44, .38, .3), (0, 1, 0), topo=.84)
    cx((0, .98, -.02), (.6, .54, .5), (1, 0, 0), 5, (.7, 0), .9)
    cx((0, 1.2, .05), (.64, .34, .5), (0, 0, 0), 5, (.7, 0), .84)
    return {k: np.concatenate([p[k] for p in partes]) for k in partes[0]}


if __name__ == "__main__":
    malhas, ficha = {}, {}
    arqs = [a for a in (RAIZ / "assets/personagens").glob("cliente_normal*.glb") if re.fullmatch(r"cliente_normal(_\d+)?", a.stem)]
    praia = [RAIZ / f"assets/personagens/cliente_praia{s}.glb" for s in ("", *[f"_{i}" for i in range(2, 13)])]  # banhistas.py
    for a in sorted(arqs, key=lambda a: int((re.findall(r"\d+", a.stem) or [1])[0])) + praia:
        m = pessoa(a, a in praia)
        malhas[a.stem] = m
        mb = m["UV"][:, 0]
        pele = dominante(m, (mb == 5) & (m["N"][:, 2] < -.5))
        roupa = [dominante(m, mb == 0), dominante(m, mb == 1 if (mb == 1).any() else mb == 2)]
        cabelo = dominante(m, (mb == 5) & (m["N"][:, 2] > .2), [pele])
        ficha[a.stem] = {"altura": round(float(m["P"][:, 1].max()), 2), "quadril": round(float(m["UV2"][np.round(m["UV"][:, 0]) == 1][0, 0]), 2), "cores": [hexa(c) for c in (pele, *roupa, cabelo)]} | ({"praia": True} if a in praia else {})
    malhas["longe"] = boneco_de_longe()
    malhas["cachorro"] = bicho("cachorro", {"atlas": 420, "cabeca": 520, "rabo": 60}, .17, (.85, .60, .33))
    malhas["gato"] = bicho("gato", {"atlas": 380, "cabeca": 460, "rabo": 90}, .11, (.88, .55, .27))
    gravar(SAIDA / "gente.glb", malhas)
    (RAIZ / "data/vida_gente.json").write_text(json.dumps(ficha, indent=1) + "\n")
