"""Ajuste dos 7 móveis neutros do Duet pro padrão da casa (DIRECAO_ARTE.md), sem mexer em malha, medida, id ou Empties.
O que muda, sempre a partir do pacote original (assets_binarios/*.b64), então pode rodar de novo à vontade:
 - sombra assada refeita: a antiga era marrom e manchada (parecia mofo); a nova é cinza, a mesma conta do base.py;
   das linhas pintadas (rejunte, vão de porta, xadrez da cortina) fica só o desenho;
 - `_metal` = inox da casa (#C3CBD1 escovado, metálico 0,5, rugosidade 0,33); `_puxador` = latão da casa (#D9A845);
   `_madeira` = o veio e o mel dos nossos móveis;
 - cor de fábrica de `_pintura` e `_detalhe` igual à que o Duet combinou (#CBBFAE e #F8F2E6; forno #F4EBDD e #E3D5BE).
Uso (Blender como módulo): python fontes_blender/estudio/ajustar_duet.py [ids...]"""
import base64, io, json, struct, sys
import numpy as np
from base import RAIZ, TEXTURAS, linear, INOX, LATAO, MADEIRA_MEL
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image, ImageFilter

M = "assets/modelos/"
MOVEIS = {"bancada_montagem": M + "loja/lanchonete/", "geladeira": M + "loja/lanchonete/", "suporte_vassoura": M + "loja/lanchonete/",
          "estufa_carnes": M + "cozinha/", "estufa_salgados": M + "cozinha/", "pia_cozinha": M + "cozinha/", "forno_cupula": M + "pizzaria/"}
FABRICA = {"pintura": ("#CBBFAE", 0.0, .42), "detalhe": ("#F8F2E6", 0.0, .42), "metal": ("#FFFFFF", INOX[1], INOX[2]),
           "puxador": LATAO[:3], "madeira": MADEIRA_MEL[:3]}
SO_NESTE = {"forno_cupula": {"pintura": ("#F4EBDD", 0.0, .7), "detalhe": ("#E3D5BE", 0.0, .5)}}
LINHA = {"pia_cozinha": .74}      # quanto do desenho pintado sobra no mais escuro (o xadrez da cortina brigava com as pregas)
FUNDO = ("estufa_carnes", "estufa_salgados")   # costas pintadas no atlas marrom: viram `_pintura`
FORCA, ALCANCE, RAIOS = .52, .28, 32
TIPOS = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}
QTD = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def ler(dados):
    n = struct.unpack("<I", dados[12:16])[0]
    return json.loads(dados[20:20 + n]), dados[28 + n:]


def acessor(g, b, i):
    a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]
    assert "byteStride" not in v or v["byteStride"] == np.dtype(TIPOS[a["componentType"]]).itemsize * QTD[a["type"]]
    return np.frombuffer(b, TIPOS[a["componentType"]], a["count"] * QTD[a["type"]], v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], -1)


def textura(nome):
    return np.array(Image.open(TEXTURAS / f"{nome}.png").convert("RGB")).astype(float) / 255


def amostra(tex, uv):
    h, w = tex.shape[:2]
    return tex[(uv[:, 1] % 1 * h).astype(int) % h, (uv[:, 0] % 1 * w).astype(int) % w]


def partes(P, F):
    """Peças soltas da malha (vértice no mesmo lugar conta como um só): serve pra saber o comprimento de cada tábua."""
    _, w = np.unique(P.round(5), axis=0, return_inverse=True)
    w = w.reshape(-1)
    pai = np.arange(w.max() + 1)

    def raiz(i):
        while pai[i] != i:
            pai[i] = pai[pai[i]]; i = pai[i]
        return i
    for a, b, c in w[F]:
        ra, rb, rc = raiz(a), raiz(b), raiz(c)
        pai[rb] = ra; pai[raiz(rc)] = raiz(ra)
    return np.array([raiz(i) for i in w[F[:, 0]]])


def borrao(a, sigma=2.2, r=5):
    k = np.exp(-np.arange(-r, r + 1) ** 2 / (2 * sigma ** 2)); k /= k.sum()
    for eixo in (0, 1):
        a = sum(p * np.roll(a, i - r, eixo) for i, p in enumerate(k))
    return a


def morfo(a, r, maior):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    return np.array(im.filter((ImageFilter.MaxFilter if maior else ImageFilter.MinFilter)(2 * r + 1))).astype(float) / 255


def costas(g, b):
    """Passa os triângulos grandes das costas (normal em ±Z) do `_atlas` pra `_pintura`; devolve os índices novos."""
    im = {m["name"].rsplit("_", 1)[-1]: i for i, m in enumerate(g["materials"])}
    sai, base = b"", len(b)
    for m in g["meshes"]:
        for p in list(m["primitives"]):
            if p["material"] != im["atlas"]:
                continue
            P, F = acessor(g, b, p["attributes"]["POSITION"]).astype(float), acessor(g, b, p["indices"]).reshape(-1, 3)
            v = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
            ar = np.linalg.norm(v, axis=1)
            vai = (np.abs(v[:, 2]) > .95 * ar) & (ar / 2 > .02)
            if not vai.any():
                continue
            print("  costas:", int(vai.sum()), "triângulos,", round(float(ar[vai].sum() / 2), 3), "m²")
            for quais, mat in ((~vai, im["atlas"]), (vai, im["pintura"])):
                d = F[quais].astype("<u4").tobytes()
                g["bufferViews"].append(dict(buffer=0, byteOffset=base + len(sai), byteLength=len(d), target=34963))
                g["accessors"].append(dict(bufferView=len(g["bufferViews"]) - 1, componentType=5125, count=len(d) // 4, type="SCALAR"))
                sai += d
                if mat == im["atlas"]:
                    p["indices"] = len(g["accessors"]) - 1
                else:
                    m["primitives"].append(dict(attributes=dict(p["attributes"]), indices=len(g["accessors"]) - 1, material=mat))
                    # o avesso, 3 mm pra dentro: pelo vidro da frente via-se a parede da loja através do móvel
                    u, inv = np.unique(F[quais], return_inverse=True)
                    N = acessor(g, b, p["attributes"]["NORMAL"])[u]
                    at = {}
                    for nome, a in (("POSITION", P[u] - N * .003), ("NORMAL", -N), ("TEXCOORD_0", acessor(g, b, p["attributes"]["TEXCOORD_0"])[u])):
                        a = np.ascontiguousarray(a, "<f4")
                        g["bufferViews"].append(dict(buffer=0, byteOffset=base + len(sai), byteLength=a.nbytes, target=34962))
                        g["accessors"].append(dict(bufferView=len(g["bufferViews"]) - 1, componentType=5126, count=len(a), type=f"VEC{a.shape[1]}"))
                        if nome == "POSITION":
                            g["accessors"][-1].update(min=a.min(0).tolist(), max=a.max(0).tolist())
                        sai += a.tobytes(); at[nome] = len(g["accessors"]) - 1
                    i = inv.reshape(-1, 3)[:, ::-1].astype("<u4").tobytes()
                    g["bufferViews"].append(dict(buffer=0, byteOffset=base + len(sai), byteLength=len(i), target=34963))
                    g["accessors"].append(dict(bufferView=len(g["bufferViews"]) - 1, componentType=5125, count=len(i) // 4, type="SCALAR"))
                    sai += i
                    m["primitives"].append(dict(attributes=at, indices=len(g["accessors"]) - 1, material=mat))
    return sai


def ajustar(id):
    orig = RAIZ / "assets_binarios" / (MOVEIS[id] + id + ".glb.b64")
    g, b = ler(base64.decodebytes(orig.read_bytes()))
    fab = {**FABRICA, **SO_NESTE.get(id, {})}
    comp = lambda i: g["materials"][i]["name"].rsplit("_", 1)[-1]
    extra = b""
    if id in FUNDO:
        extra = costas(g, b)
        b = b + extra
    # --- geometria inteira, no lugar
    desloc = {n["mesh"]: np.array(n.get("translation", [0, 0, 0]), float) for n in g["nodes"] if "mesh" in n}
    prims = []
    for k, m in enumerate(g["meshes"]):
        for p in m["primitives"]:
            a = p["attributes"]
            prims.append((comp(p["material"]), acessor(g, b, a["POSITION"]).astype(float) + desloc.get(k, 0), acessor(g, b, a["NORMAL"]).astype(float),
                          acessor(g, b, a["TEXCOORD_0"]).astype(float) if "TEXCOORD_0" in a else None, acessor(g, b, p["indices"]).reshape(-1, 3).astype(int)))
    V, FF, n = [], [], 0
    for c, P, _, _, F in prims:
        if c != "vidro":
            V.append(P); FF += (F + n).tolist(); n += len(P)
    chao = [[-9, 0, -9], [-9, 0, 9], [9, 0, 9], [9, 0, -9]]
    y0 = min(p[1][:, 1].min() for p in prims)
    V.append(np.array(chao, float) + [0, y0, 0]); FF += [[n, n + 1, n + 2], [n, n + 2, n + 3]]
    arv = BVHTree.FromPolygons([tuple(v) for v in np.concatenate(V)], FF)
    # --- desenha posição, normal, parte e componente em cada pixel do atlas
    mat = next(m for m in g["materials"] if m["name"].endswith("_atlas"))["pbrMetallicRoughness"]
    ic = g["textures"][mat["baseColorTexture"]["index"]]["source"]
    ir = g["textures"][mat["metallicRoughnessTexture"]["index"]]["source"]
    def bytes_de(i):
        v = g["bufferViews"][g["images"][i]["bufferView"]]
        return b[v["byteOffset"]:v["byteOffset"] + v["byteLength"]]
    cor = np.array(Image.open(io.BytesIO(bytes_de(ic))).convert("RGB")).astype(float) / 255
    H, W = cor.shape[:2]
    pos, nor = np.zeros((H, W, 3)), np.zeros((H, W, 3))
    dono = np.full((H, W), -1); veio = np.zeros((H, W), int)
    nomes = ["pintura", "detalhe", "metal", "puxador", "madeira", "atlas"]
    semente = np.zeros((H, W, 2))
    for c, P, N, U, F in prims:
        if c not in nomes:
            continue
        pt = partes(P, F)
        longo, desl = {}, {}
        for q in np.unique(pt):
            v = P[F[pt == q].reshape(-1)]
            longo[q] = int(np.argmax(v.max(0) - v.min(0))); desl[q] = np.random.default_rng(int(q) + 5).random(2)
        for t, f in enumerate(F):
            uv = U[f] * [W, H] - .5
            lo, hi = np.floor(uv.min(0)).astype(int) - 1, np.ceil(uv.max(0)).astype(int) + 1
            lo, hi = np.maximum(lo, 0), np.minimum(hi, [W - 1, H - 1])
            if np.any(hi < lo):
                continue
            X, Y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
            (x0, y_0), (x1, y1), (x2, y2) = uv
            det = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y_0 - y2)
            if abs(det) < 1e-9:
                continue
            l0 = ((y1 - y2) * (X - x2) + (x2 - x1) * (Y - y2)) / det
            l1 = ((y2 - y_0) * (X - x2) + (x0 - x2) * (Y - y2)) / det
            l2 = 1 - l0 - l1
            folga = 1.0 / max(np.sqrt(abs(det)), 1)      # meio pixel pra fora: a borda da ilha não fica com a cor velha
            ok = (l0 > -folga) & (l1 > -folga) & (l2 > -folga)
            dentro = (l0 >= 0) & (l1 >= 0) & (l2 >= 0)
            ok &= dentro | (dono[Y, X] < 0)
            L = np.clip(np.stack([l0, l1, l2], -1)[ok], 0, 1); L /= L.sum(1, keepdims=True)
            yy, xx = Y[ok], X[ok]
            pos[yy, xx] = L @ P[f]; nor[yy, xx] = L @ N[f]
            dono[yy, xx] = nomes.index(c); veio[yy, xx] = longo[pt[t]]; semente[yy, xx] = desl[pt[t]]
    nor /= np.maximum(np.linalg.norm(nor, axis=2, keepdims=True), 1e-9)
    # --- sombra de contato (raios), de 2 em 2 pixels, e borrão leve por dentro da ilha
    k = np.arange(RAIOS) + .5
    r, t = np.sqrt(k / RAIOS), np.pi * (1 + 5 ** .5) * k
    disco = np.stack([r * np.cos(t), r * np.sin(t), np.sqrt(1 - r * r)], 1)
    troca = (dono >= 0) & (dono != nomes.index("atlas"))
    passo = np.zeros_like(troca); passo[::2, ::2] = True
    ys, xs = np.nonzero(troca & passo)
    ao = np.ones((H, W)); tem = np.zeros((H, W))
    raio_ = arv.ray_cast
    for y, x in zip(ys, xs):
        z = nor[y, x]
        ex = np.cross(z, [0, 1, 0] if abs(z[1]) < .9 else [1, 0, 0]); ex /= np.linalg.norm(ex) + 1e-12
        D = disco @ np.stack([ex, np.cross(z, ex), z])
        o = Vector(pos[y, x] + z * .0018)
        s = 0.0
        for d in D:
            q = raio_(o, Vector(d), ALCANCE)[3]
            if q is not None:
                s += 1 - q / ALCANCE
        ao[y, x] = 1 - s / RAIOS; tem[y, x] = 1
    ao = np.where(troca, borrao(ao * tem) / np.maximum(borrao(tem), 1e-3), 1)
    sombra = 1 - (1 - np.clip(ao, 0, 1)) * FORCA
    # --- linhas pintadas: o que é fino e bem mais escuro que a vizinhança
    lum = np.where(dono >= 0, cor.mean(2), 0)
    cheio = morfo(morfo(lum, 5, True), 5, False)
    linha = np.clip(lum / np.maximum(cheio, .02), 0, 1)
    linha = np.where(linha > .93, 1, linha / .93)
    piso = LINHA.get(id, .35)
    linha = piso + (1 - piso) * linha              # mais macia, sem marrom
    # --- cor nova por componente (cinza; quem dá a cor é o albedo do material)
    sai = cor.copy()
    base = (sombra * linha)[..., None] * np.ones(3)
    e = np.abs(nor).argmax(2)
    uv = np.zeros((H, W, 2))
    for ax in range(3):
        o = [i for i in range(3) if i != ax]
        for vv in range(3):
            s = (e == ax) & (veio == vv)
            u = vv if vv in o else o[0]
            uv[s] = np.stack([pos[..., u][s], pos[..., [i for i in o if i != u][0]][s]], 1)
    uv += semente
    for c, tx, tinta in (("metal", INOX[3], INOX[0]), ("madeira", MADEIRA_MEL[3], None)):
        s = dono == nomes.index(c)
        if s.any():
            a = amostra(textura(tx), uv[s])
            if tinta:                              # o Acabamentos espera o inox já pintado na textura
                a = a * np.array([int(tinta[i:i + 2], 16) / 255 for i in (1, 3, 5)])
            base[s] *= a
    sai[troca] = base[troca]
    # sangria: a cor da ilha escorre pra fora (senão o fundo preto entra nos mipmaps)
    cheia = dono >= 0
    for _ in range(8):
        viz = np.zeros((H, W, 3)); q = np.zeros((H, W))
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            m = np.roll(cheia, (dy, dx), (0, 1)); viz += np.roll(sai, (dy, dx), (0, 1)) * m[..., None]; q += m
        novo = ~cheia & (q > 0)
        sai[novo] = viz[novo] / q[novo][:, None]
        cheia |= novo
    sai[~cheia] = .8
    # --- materiais: cor de fábrica, metal e brilho iguais aos da casa; o mapa de rugosidade fica só no `_atlas`
    for m in g["materials"]:
        c = m["name"].rsplit("_", 1)[-1]
        if c in fab:
            p = m["pbrMetallicRoughness"]
            p["baseColorFactor"] = [*linear(fab[c][0]).round(5).tolist(), 1.0]
            p["metallicFactor"], p["roughnessFactor"] = fab[c][1], fab[c][2]
            p.pop("metallicRoughnessTexture", None)
    # --- regrava com a imagem nova
    buf = io.BytesIO()
    Image.fromarray((np.clip(sai, 0, 1) * 255 + .5).astype(np.uint8)).save(buf, "PNG", optimize=True)
    novo, vistas = bytearray(), []
    alvo = g["images"][ic]["bufferView"]
    for i, v in enumerate(g["bufferViews"]):
        d = buf.getvalue() if i == alvo else b[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        while len(novo) % 4:
            novo.append(0)
        vistas.append({**v, "byteOffset": len(novo), "byteLength": len(d)})
        novo.extend(d)
    while len(novo) % 4:
        novo.append(0)
    g["bufferViews"] = vistas; g["buffers"] = [dict(byteLength=len(novo))]
    g["asset"]["extras"] = {"ajuste": "estudio/ajustar_duet.py"}
    j = json.dumps(g, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    dest = RAIZ / (MOVEIS[id] + id + ".glb")
    antes = dest.stat().st_size // 1024
    dest.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(novo)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(novo), 0x004E4942) + novo)
    (dest.parent / f"{id}_{g['images'][ic].get('name', 'cor')}.png").write_bytes(buf.getvalue())   # a cópia que o Godot tira do .glb
    print(f"{id}: {len(ys)} pontos de sombra, atlas {W}x{H}, {antes} -> {dest.stat().st_size // 1024} KB")


if __name__ == "__main__":
    for i in MOVEIS:
        if len(sys.argv) < 2 or i in sys.argv[1:]:
            ajustar(i)
