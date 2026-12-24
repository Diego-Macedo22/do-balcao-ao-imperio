"""Mãos dos clientes (e do cozinheiro) na cor da pele do próprio rosto (alguns modelos vinham de luva azul ou verde-água).
Só troca o UV da mão (peça de 64 vértices na ponta do braço) pra faixa de pele que o rosto usa. Na família
"female-a" também tira o lança-coisas de brinquedo preso no pulso, que fazia a mão parecer azul.
Uso: /root/ferr/bl/bin/python fontes_blender/estudio/maos_clientes.py [--fazer]   (sem --fazer só lista)"""
import colorsys, glob, io, json, os, pathlib, struct, sys
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

RAIZ = pathlib.Path(__file__).resolve().parents[2]
TIPO = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def leitor(j, b):
    def ler(i):  # vista gravável direto no buffer
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
        t, c = np.dtype(TIPO[a["componentType"]]), N[a["type"]]
        p = v.get("byteStride", t.itemsize * c)
        return np.ndarray((a["count"], c), t, b, v.get("byteOffset", 0) + a.get("byteOffset", 0), (p, t.itemsize))
    return ler


def pedacos(P, I):
    w = np.unique(np.round(P, 4), axis=0, return_inverse=True)[1].reshape(-1)
    J = w[I]
    e = np.concatenate([J[:, [0, 1]], J[:, [1, 2]]])
    return connected_components(coo_matrix((np.ones(len(e)), e.T), shape=(w.max() + 1,) * 2), directed=False)[1][w]


def trata(f, fazer):
    d = open(f, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j, b = json.loads(d[20:20 + n]), bytearray(d[28 + n:])
    ler = leitor(j, b)
    nomes = [j["nodes"][k].get("name") for k in j["skins"][0]["joints"]]
    v = j["bufferViews"][j["images"][0]["bufferView"]]
    tex = np.array(Image.open(io.BytesIO(bytes(b[v["byteOffset"]:v["byteOffset"] + v["byteLength"]]))).convert("RGB")) / 255
    cor = lambda uv: tex[(uv[:, 1] % 1 * tex.shape[0]).astype(int), (uv[:, 0] % 1 * tex.shape[1]).astype(int)].mean(0)
    malhas = {}
    for m in j["meshes"]:
        a = m["primitives"][0]
        if "JOINTS_0" not in a["attributes"]:
            continue  # enfeite solto (chapéu, crachá)
        P, UV, I = ler(a["attributes"]["POSITION"]), ler(a["attributes"]["TEXCOORD_0"]), ler(a["indices"])
        O = ler(a["attributes"]["JOINTS_0"])[np.arange(len(P)), ler(a["attributes"]["WEIGHTS_0"]).argmax(1)]
        malhas[m["name"]] = (a, P, UV, I, np.array([nomes[o] for o in O]), pedacos(P, I.reshape(-1, 3)))
    a, P, UV, I, _, l = malhas["head-mesh"]
    rosto = max((UV[l == k] for k in range(l.max() + 1) if (l == k).sum() == 136), key=len, default=None)
    a, P, UV, I, O, l = malhas["body-mesh"]
    maos = [k for k in range(l.max() + 1) if "arm" in O[l == k][0] and (l == k).sum() == 64 and np.abs(P[l == k][:, 0]).max() > np.abs(P[:, 0]).max() * .65]
    if rosto is None or len(maos) != 2:
        return print("?", f, "rosto" if rosto is None else "", len(maos))
    pele, mao = cor(rosto), cor(UV[l == maos[0]])
    h, s, _ = colorsys.rgb_to_hsv(*mao)
    fria = s > .25 and .30 < h < .85  # azul ou verde-água; luva preta e pele ficam
    # acessório do pulso: os pedaços do braço, fora a mão, que vão além de 0,60 (o punho da roupa para em 0,58) ou são da cor deles
    longe = [k for k in range(l.max() + 1) if "arm" in O[l == k][0] and k not in maos and np.abs(P[l == k][:, 0]).max() > np.abs(P[np.isin(l, maos)][:, 0]).max() * .9]
    if longe:
        us = np.unique(np.round(np.concatenate([UV[l == k][:, 0] for k in longe]), 2))
        longe += [k for k in range(l.max() + 1) if "arm" in O[l == k][0] and k not in maos + longe and np.isin(np.round(UV[l == k][:, 0], 2), us[:1]).all()]
    ex = lambda c: "#%02X%02X%02X" % tuple(int(x * 255) for x in c)
    print(os.path.basename(f), "mão", ex(mao), "rosto", ex(pele), "TROCA" if fria else "", f"tira {len(longe)} pedaços do pulso" if longe else "")
    if not fazer or not (fria or longe):
        return
    if fria:
        r0, r1 = rosto.min(0).copy(), rosto.max(0).copy()
        for k in maos:
            q = l == k
            v = UV[q][:, 1]
            UV[q] = np.stack([np.full(q.sum(), rosto[0, 0]), r0[1] + (v - v.min()) / (v.max() - v.min()) * (r1[1] - r0[1])], 1)
    if longe:
        T = I.reshape(-1, 3)
        fica = T[~np.isin(l[T[:, 0]], longe)]
        I[:fica.size] = fica.reshape(-1, 1)
        j["accessors"][a["indices"]]["count"] = fica.size
        for k in longe:  # os vértices soltos vão pra dentro da mão
            q = l == k
            perto = P[np.isin(l, maos) & (np.sign(P[:, 0]) == np.sign(P[q][0, 0]))].mean(0)
            P[q] = perto
        ac = j["accessors"][a["attributes"]["POSITION"]]
        ac["min"], ac["max"] = P.min(0).tolist(), P.max(0).tolist()
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    with open(f, "wb") as s:
        s.write(struct.pack("<III", 0x46546C67, 2, 20 + len(t) + 8 + len(b)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(b), 0x004E4942) + b)


for f in sorted(glob.glob(str(RAIZ / "assets/personagens/cliente_*.glb")) + glob.glob(str(RAIZ / "assets/personagens/funcionario_cozinheiro*.glb")) + glob.glob(str(RAIZ / "assets/modelos/personagens/cliente_*.glb"))):
    trata(f, "--fazer" in sys.argv)
