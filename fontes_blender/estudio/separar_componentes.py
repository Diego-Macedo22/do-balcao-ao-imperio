"""Mesas e bancadas antigas que eram uma peça só: separa tampo, pés, madeira, metal e pintura em materiais
`<id>_<componente>` (o que a tela de Cores entende) SEM mudar a aparência: nenhum vértice anda; a cor média de cada
parte sai da textura e vai pro albedo do material, e as duas multiplicadas dão a cor de antes.
Quem já passou por aqui (asset.extras.componentes) é pulado. Uso (Blender como módulo): python fontes_blender/estudio/separar_componentes.py [ids...]"""
import io, json, struct, sys
import numpy as np
from ajustar_duet import ler, acessor, partes
from base import RAIZ, linear, srgb
from PIL import Image, ImageDraw, ImageFilter

M = "assets/modelos/"
CAFE, DINER = M + "restaurantes/foto5_cafe_madeira/", M + "restaurantes/foto6_diner/"


# regra: (nome do material, mínimo da peça, máximo da peça, triângulos) -> componente ou None (fica como está)
def por_altura(corte):
    return lambda mat, a, b, n: "tampo" if a[1] >= corte else "pes"


def bancada(mat, a, b, n):
    return {"corpo": "pintura", "tampo": "tampo", "porta": "detalhe", "gaveta": "detalhe", "puxador": "puxador"}[mat.split("_")[0].split("-")[0].rstrip("01")]


def barril(mat, a, b, n):
    if a[1] > .85:
        return "tampo" if b[1] > .90 else "metal"
    return "madeira" if n == 240 else ("metal" if n == 192 else None)


def massa(mat, a, b, n):
    if n == 108 and b[0] - a[0] > 1.3:
        return "tampo"
    if b[1] <= .85 and (b[0] - a[0] > 1.2 or b[0] - a[0] < .06):
        return "metal"


REGRAS = {
    "mesa_marmore": (M + "pizzaria/", lambda mat, a, b, n: "tampo" if a[1] >= .715 and b[0] - a[0] > .6 else "pes"),
    "barril_mesa": (M + "bar/", barril), "bancada_massa": (M + "pizzaria/", massa),
    "mesa_redonda": (CAFE, por_altura(.70)), "mesa_dupla": (CAFE, lambda mat, a, b, n: "metal" if "Metal" in mat else ("tampo" if b[0] - a[0] > .4 else "pes")),
    "mesa_lateral": (CAFE, por_altura(.49)),
    "mesa_rustica": (M + "restaurantes/foto3_jardim/", lambda mat, a, b, n: "pes" if "grafite" in mat else "tampo"),
    "mesa_bar_madeira": (M + "restaurantes/foto7_fachada/", por_altura(.60)),
    "mesa_xadrez": (DINER, lambda mat, a, b, n: "pes" if "Metal" in mat else None),
    "bancada_madeira": (M + "cozinha/", bancada), "bancada_retro": (M + "cozinha/", bancada), "bancada_inox": (M + "cozinha/", bancada),
}


def separar(id):
    pasta, regra = REGRAS[id]
    dest = RAIZ / (pasta + id + ".glb")
    g, b = ler(dest.read_bytes())
    if g["asset"].get("extras", {}).get("componentes"):
        print(id, "já separado"); return
    b = bytearray(b)
    novos, usos = {}, []          # (comp, material de origem) -> índice; (comp, material novo, triângulos UV)

    def material(comp, orig):
        m0 = g["materials"][orig]
        chave = (comp, json.dumps(m0["pbrMetallicRoughness"], sort_keys=True))
        if chave not in novos:
            m = json.loads(json.dumps(m0)); m["name"] = f"{id}_{comp}"
            if "baseColorTexture" not in m["pbrMetallicRoughness"]:   # cor lisa: o jogo a desenhava com a tinta fosca da paleta
                m["pbrMetallicRoughness"].update(metallicFactor=0.0, roughnessFactor=.72)
            g["materials"].append(m); novos[chave] = len(g["materials"]) - 1
        return novos[chave]

    for n in g["nodes"]:
        if "mesh" not in n:
            continue
        T = np.array(n.get("translation", [0, 0, 0]), float); S = np.array(n.get("scale", [1, 1, 1]), float)
        malha = g["meshes"][n["mesh"]]
        saem = []
        for p in malha["primitives"]:
            P = acessor(g, bytes(b), p["attributes"]["POSITION"]).astype(float) * S + T
            F = acessor(g, bytes(b), p["indices"]).reshape(-1, 3).astype(int)
            U = acessor(g, bytes(b), p["attributes"]["TEXCOORD_0"]).astype(float) if "TEXCOORD_0" in p["attributes"] else None
            nome = g["materials"][p["material"]]["name"]
            pt = partes(P, F)
            comp = np.empty(len(F), object)
            for q in np.unique(pt):
                v = P[F[pt == q].reshape(-1)]
                comp[pt == q] = regra(nome, v.min(0), v.max(0), int((pt == q).sum()))
            grupos = []
            for c in dict.fromkeys(comp.tolist()):
                s = np.array([x == c for x in comp])
                mat = p["material"] if c is None else material(c, p["material"])
                if U is not None:
                    usos.append((c, mat, U[F[s]]))
                grupos.append((c, mat, F[s]))
            for c, mat, f in grupos:
                q = dict(p); q["material"] = mat
                if len(grupos) > 1:
                    while len(b) % 4:
                        b.append(0)
                    d = f.astype("<u4").tobytes()
                    g["bufferViews"].append(dict(buffer=0, byteOffset=len(b), byteLength=len(d), target=34963))
                    g["accessors"].append(dict(bufferView=len(g["bufferViews"]) - 1, componentType=5125, count=f.size, type="SCALAR"))
                    b.extend(d); q["indices"] = len(g["accessors"]) - 1
                saem.append(q)
        malha["primitives"] = saem
    # --- textura: divide cada parte pela cor de referência dela; o albedo devolve
    trocas = {}
    imagem = {}
    for c, mat, tri in usos:
        t = g["materials"][mat]["pbrMetallicRoughness"].get("baseColorTexture")
        if not t:
            continue
        i = g["textures"][t["index"]]["source"]
        if i not in imagem:
            v = g["bufferViews"][g["images"][i]["bufferView"]]
            im = Image.open(io.BytesIO(bytes(b[v["byteOffset"]:v["byteOffset"] + v["byteLength"]])))
            imagem[i] = [np.array(im.convert("RGB")).astype(float) / 255, {}]
        A, masc = imagem[i]
        H, W = A.shape[:2]
        im = masc.setdefault((c, mat), Image.new("L", (W, H)))
        d = ImageDraw.Draw(im)
        for q in tri:
            d.polygon([(float(x * W), float(y * H)) for x, y in q], fill=255, outline=255)
    for i, (A, masc) in imagem.items():
        ocup = {k: np.array(m) > 0 for k, m in masc.items()}
        novo = A.copy()
        for (c, mat), s in ocup.items():
            if c in (None, "metal"):
                continue              # metal já vem com o inox pintado, como o Acabamentos espera
            outros = np.zeros_like(s)
            for k, o in ocup.items():
                if k[1] != mat:
                    outros |= o
            divide = (s & outros).sum() / s.sum()
            assert divide < .04, f"{id}: {c} divide {divide:.0%} da textura com outra parte"
            alem = (np.array(masc[(c, mat)].filter(ImageFilter.MaxFilter(9))) > 0) & (~outros | s)
            L = np.where(A <= .04045, A / 12.92, ((A + .055) / 1.055) ** 2.4)
            ref = np.maximum(np.percentile(L[s], 96, axis=0), .012)
            q = np.clip(L[alem] / ref, 0, 1)
            if ref.max() < .03:       # quase preto: 8 bits não têm desenho, só ruído de jpeg
                q = np.ones_like(q)
            novo[alem] = srgb(q)
            p = g["materials"][mat]["pbrMetallicRoughness"]
            f = np.array(p.get("baseColorFactor", [1, 1, 1, 1]), float)
            p["baseColorFactor"] = [*(f[:3] * ref).round(5).tolist(), float(f[3])]
        buf = io.BytesIO()
        jpg = g["images"][i].get("mimeType") == "image/jpeg"
        Image.fromarray((novo * 255 + .5).astype(np.uint8)).save(buf, "JPEG" if jpg else "PNG", **(dict(quality=95, subsampling=0) if jpg else dict(optimize=True)))
        trocas[g["images"][i]["bufferView"]] = buf.getvalue()
        (dest.parent / f"{id}_{g['images'][i]['name']}.{'jpg' if jpg else 'png'}").write_bytes(buf.getvalue())
    # --- tira material sem uso e regrava
    usados = sorted({p["material"] for m in g["meshes"] for p in m["primitives"]})
    for m in g["meshes"]:
        for p in m["primitives"]:
            p["material"] = usados.index(p["material"])
    g["materials"] = [g["materials"][i] for i in usados]
    dados = bytearray()
    for i, v in enumerate(g["bufferViews"]):
        d = trocas.get(i, bytes(b[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]))
        while len(dados) % 4:
            dados.append(0)
        v.update(byteOffset=len(dados), byteLength=len(d)); dados.extend(d)
    while len(dados) % 4:
        dados.append(0)
    g["buffers"] = [dict(byteLength=len(dados))]
    g["asset"].setdefault("extras", {})["componentes"] = "estudio/separar_componentes.py"
    j = json.dumps(g, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    dest.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(dados)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(dados), 0x004E4942) + dados)
    print(id, [m["name"].replace(id + "_", "") for m in g["materials"]], dest.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    for i in REGRAS:
        if len(sys.argv) < 2 or i in sys.argv[1:]:
            separar(i)
