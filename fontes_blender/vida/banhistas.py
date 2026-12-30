"""Roupa de praia: veste os bonecos do jogo com biquíni, maiô, sunga, short, camisa florida... e a equipe do quiosque.
    python3 fontes_blender/vida/banhistas.py        (precisa de numpy e Pillow; depois rode o gente.py pra multidão)
Um corpo feminino e um masculino, cabeças variadas. A roupa é pintura: o corpo ganha um UV planificado (frente, costas,
lado, braço) na metade de cima da textura; a metade de baixo é a paleta de sempre, que a cabeça continua usando."""
import copy, io, json, math, struct, sys
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from comum import Glb, RAIZ

EM_PE, SENTADO = RAIZ / "assets/personagens", RAIZ / "assets/modelos/personagens"
CORPO = {"f": 5, "m": 2}
LADO, ALTO = 512, 256  # a textura inteira é LADO x 2*ALTO
AA = 3  # desenha maior e reduz: borda lisa
# tile: (x0, largura) em px; frente/costas cobrem x de -0,32 a 0,32; lado cobre z de -0,30 a 0,30; braço cobre |x| de 0,08 a 0,70
TILES = {"frente": (0, 160), "costas": (160, 160), "lado": (320, 100), "braco": (420, 92)}
Y1 = 0.70
PALHA, ESCURO, SANDALIA = "#E9CB84", "#23242B", "#7A5230"


def nome(i):
    return "cliente_normal" + ("" if i == 1 else f"_{i}")


def hx(c):
    c = c.lstrip("#")
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


class Pano:
    """Desenha em metros do corpo, num tile: (u, y), com u = x (frente/costas), z (lado) ou o comprimento do braço (y)."""

    def __init__(self, pele):
        self.im = Image.new("RGB", (LADO * AA, ALTO * AA), hx(pele))
        self.d = ImageDraw.Draw(self.im)

    def px(self, t, u, y):
        x0, w = TILES[t]
        k = {"lado": (u + .30) / .60}.get(t, (u + .32) / .64)
        return ((x0 + k * w) * AA, (1 - y / Y1) * ALTO * AA)

    def pol(self, t, pts, cor):
        mask = Image.new("L", self.im.size, 0)
        ImageDraw.Draw(mask).polygon([self.px(t, *p) for p in pts], fill=255)
        x0, w = TILES[t]
        corte = Image.new("L", self.im.size, 0)
        corte.paste(255, (x0 * AA, 0, (x0 + w) * AA, ALTO * AA))
        mask = Image.composite(mask, Image.new("L", self.im.size, 0), corte)
        self.im.paste(cor if isinstance(cor, Image.Image) else Image.new("RGB", self.im.size, hx(cor)), (0, 0), mask)

    def faixa(self, y0, y1, cor, onde=("frente", "costas", "lado")):
        for t in onde:
            self.pol(t, [(-.4, y0), (.4, y0), (.4, y1), (-.4, y1)], cor)

    def manga(self, ate, cor, de=.08):
        x0, w = TILES["braco"]
        a, b = ((v - .08) / .62 * ALTO * AA for v in (de, ate))
        cx = (x0 * AA, int(a), (x0 + w) * AA, int(b))
        self.im.paste(cor.crop(cx) if isinstance(cor, Image.Image) else hx(cor), cx)


def estampa(tipo, a, b, c="#FFF8EE", semente=1):
    """Pano repetido do tamanho da textura: listra, bolinha ou flor."""
    im = Image.new("RGB", (LADO * AA, ALTO * AA), hx(a))
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(semente)
    if tipo == "listra":
        for y in range(0, ALTO * AA, 20 * AA):
            d.rectangle([0, y, LADO * AA, y + 9 * AA], fill=hx(b))
    elif tipo == "pe":
        for x in range(0, LADO * AA, 20 * AA):
            d.rectangle([x, 0, x + 9 * AA, ALTO * AA], fill=hx(b))
    elif tipo == "bolinha":
        for j, y in enumerate(range(0, ALTO * AA, 11 * AA)):
            for x in range((j % 2) * 8 * AA, LADO * AA, 16 * AA):
                d.ellipse([x, y, x + 5 * AA, y + 5 * AA], fill=hx(b))
    elif tipo == "flor":
        for j, y in enumerate(range(0, ALTO * AA + 40, 24 * AA)):
            for x in range((j % 2) * 14 * AA, LADO * AA, 28 * AA):
                x2, y2, g, r = x + rng.integers(-4, 5) * AA, y + rng.integers(-3, 4) * AA, rng.random() * 6.28, 4.2 * AA
                fl = b if rng.random() < .65 else c
                for k in range(5):
                    px, py = x2 + math.cos(g + k * 1.257) * r, y2 + math.sin(g + k * 1.257) * r
                    d.ellipse([px - r * .8, py - r * .8, px + r * .8, py + r * .8], fill=hx(fl))
                d.ellipse([x2 - r * .55, y2 - r * .55, x2 + r * .55, y2 + r * .55], fill=hx("#FFC24B"))
                hx_, hy = x2 + 13 * AA, y2 + 9 * AA  # folhinha
                d.ellipse([hx_ - 5 * AA, hy - 2 * AA, hx_ + 5 * AA, hy + 2 * AA], fill=hx("#4C9F70"))
    return im


# --- Roupas: cada uma pinta o Pano. Ombro ~0,60; cintura ~0,33; as pernas começam em 0,35 ---------------------------

def calcinha(p, cor, cava=.245):
    for t in ("frente", "costas"):
        c = cava if t == "frente" else cava - .02
        p.pol(t, [(-.4, .365), (.4, .365), (.4, .325), (.14, c + .015), (.05, c - .02), (-.05, c - .02), (-.14, c + .015), (-.4, .325)], cor)
    p.pol("lado", [(-.4, .365), (.4, .365), (.4, .32), (-.4, .32)], cor)


def biquini(p, cor, laco):
    calcinha(p, cor)
    p.pol("frente", [(-.4, .50), (-.17, .575), (-.03, .505), (.03, .505), (.17, .575), (.4, .50), (.4, .445), (-.4, .445)], cor)
    p.faixa(.462, .492, cor, ("costas", "lado"))
    for s in (-1, 1):
        p.pol("frente", [(s * .155, .56), (s * .185, .56), (s * .165, .70), (s * .135, .70)], laco)
        p.pol("costas", [(s * .155, .48), (s * .185, .48), (s * .165, .70), (s * .135, .70)], laco)
        p.pol("costas", [(0, .478), (s * .055, .505), (s * .055, .45)], laco)


def maio(p, cor, debrum):
    for t in ("frente", "costas"):
        fundo = .525 if t == "frente" else .46
        for c, f in ((debrum, .012), (cor, 0)):
            p.pol(t, [(-.4, .54 + f), (-.21, .56 + f), (-.19, .70), (-.13, .70), (-.11, fundo + f), (.11, fundo + f), (.13, .70), (.19, .70), (.21, .56 + f), (.4, .54 + f),
                      (.4, .325 - f), (.14, .255 - f), (.05, .225 - f), (-.05, .225 - f), (-.14, .255 - f), (-.4, .325 - f)], c)
    p.faixa(.32, .54, cor, ("lado",))


def sunga(p, cor, faixa):
    calcinha(p, cor, .23)
    p.faixa(.235, .37, cor, ("lado",))
    p.faixa(.345, .372, faixa)


def short(p, cor, cos, barra=.13):
    p.faixa(barra, .37, cor)
    p.faixa(.345, .375, cos)
    for s in (-1, 1):
        p.pol("frente", [(s * .008, .352), (s * .022, .352), (s * .034, .285), (s * .02, .285)], "#FFF8EE")


def camiseta(p, cor, gola, ate=.30, base=.33):
    p.faixa(base, .72, cor)
    p.pol("frente", [(-.115, .72), (.115, .72), (.07, .585), (-.07, .585)], gola)
    if ate:
        p.manga(ate, cor)
        p.manga(ate, gola, ate - .02)


def regata(p, cor, debrum, pele):
    p.faixa(.33, .72, cor)
    for t in ("frente", "costas"):
        p.pol(t, [(-.10, .72), (.10, .72), (.085, .56), (-.085, .56)], debrum)
        p.pol(t, [(-.085, .72), (.085, .72), (.07, .575), (-.07, .575)], pele)


def aberta(p, cor):
    """Camisa florida aberta no peito."""
    p.faixa(.31, .72, cor, ("costas", "lado"))
    for s in (-1, 1):
        p.pol("frente", [(s * .4, .72), (s * .075, .72), (s * .055, .50), (s * .10, .31), (s * .4, .31)], cor)
    p.manga(.36, cor)


def canga(p, cor, no):
    p.pol("frente", [(-.4, .365), (.4, .365), (.4, .11), (.08, .15), (-.02, .33), (-.4, .10)], cor)
    p.faixa(.10, .365, cor, ("costas", "lado"))
    p.pol("frente", [(-.05, .372), (.03, .372), (.03, .325), (-.05, .325)], no)


def avental(p, cor, bolso):
    p.pol("frente", [(-.15, .54), (.15, .54), (.23, .36), (.23, .16), (-.23, .16), (-.23, .36)], cor)
    p.pol("frente", [(-.10, .34), (.10, .34), (.10, .25), (-.10, .25)], bolso)
    for s in (-1, 1):
        p.pol("frente", [(s * .12, .54), (s * .15, .54), (s * .13, .72), (s * .10, .72)], bolso)
    p.faixa(.36, .385, bolso, ("costas", "lado"))


def sol(p, x, y, r, cor):
    """O emblema do quiosque no peito."""
    for k in range(8):
        a = k * math.pi / 4
        p.pol("frente", [(x + math.cos(a + d) * r * q, y + math.sin(a + d) * r * q) for d, q in ((-.2, 1.2), (0, 1.75), (.2, 1.2))], cor)
    p.pol("frente", [(x + math.cos(a) * r, y + math.sin(a) * r) for a in np.linspace(0, 6.28, 20)], cor)


def chinelo(p, cor):
    p.faixa(0, .022, cor)
    for s in (-1, 1):
        p.pol("frente", [(s * .145, .085), (s * .245, .03), (s * .245, .012), (s * .145, .062), (s * .045, .012), (s * .045, .03)], cor)


# --- Acessórios de cabeça: malha simples pintada com um ponto da textura -----------------------------------------------

def malha(tri, uv):
    P = np.array(tri, float).reshape(-1, 3)
    n = np.cross(P[1::3] - P[::3], P[2::3] - P[::3])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    return P, np.repeat(n, 3, 0), np.tile(uv, (len(P), 1))


def torno(perfil, uvs, lados=20, z=0.0):
    partes = []
    for (r0, y0), (r1, y1), uv in zip(perfil, perfil[1:], uvs):
        t = []
        for k in range(lados):
            a, b = 2 * math.pi * k / lados, 2 * math.pi * (k + 1) / lados
            q = [(r * math.sin(g), y, r * math.cos(g) + z) for r, y, g in ((r0, y0, a), (r0, y0, b), (r1, y1, b), (r1, y1, a))]
            t += [q[0], q[1], q[2], q[0], q[2], q[3]]
        partes.append(malha(t, uv))
    return partes


def caixa(c, t, uv):
    x, y, z = np.array(t) / 2
    v = np.array([[-x, -y, -z], [x, -y, -z], [x, y, -z], [-x, y, -z], [-x, -y, z], [x, -y, z], [x, y, z], [-x, y, z]]) + c
    f = [(4, 5, 6, 7), (1, 0, 3, 2), (5, 1, 2, 6), (0, 4, 7, 3), (7, 6, 2, 3), (0, 1, 5, 4)]
    return malha([v[i] for q in f for i in (q[0], q[1], q[2], q[0], q[2], q[3])], uv)


def chapeu(P, cor_uv, fita_uv):
    """Palha: a copa abraça o cabelo, a aba faz sombra no rosto."""
    y = 1.0
    topo, r, z = 1.27, .43, 0.0
    # o cabelo que sobra acima da aba (coque, topete) fica dentro da copa
    q = np.hypot(P[:, 0], P[:, 2])
    alto = P[:, 1] > y - .03
    k = np.where(alto, np.minimum(1, r * .86 / np.maximum(q, 1e-6)), 1)
    P[:, 0], P[:, 2] = P[:, 0] * k, P[:, 2] * k
    P[:, 1] = np.where(alto, np.minimum(P[:, 1], topo - .06), P[:, 1])
    return torno([(.02, y + .005), (r + .24, y - .035), (r + .25, y - .015), (r + .02, y + .03), (r, y + .09), (r * .84, topo - .02), (.02, topo + .02)],
                 [cor_uv, cor_uv, cor_uv, fita_uv, cor_uv, cor_uv], 22, z)


def oculos(P, uv, y=.80):
    z = float(P[(np.abs(P[:, 1] - y) < .12) & (np.abs(P[:, 0]) < .2)][:, 2].max()) + .012
    lx = .30
    return [caixa((s * .14, y, z), (.18, .115, .025), uv) for s in (-1, 1)] + [caixa((0, y + .035, z), (.10, .025, .02), uv)] + \
        [caixa((s * (lx + .005), y + .035, z / 2), (.02, .025, z), uv) for s in (-1, 1)]


def viseira(P, uv, fita_uv):
    y = .985
    r = min(np.abs(P[np.abs(P[:, 1] - y) < .1][:, 0]).max(), .42) + .02
    b = torno([(r, y - .035), (r + .012, y), (r, y + .035)], [fita_uv, fita_uv], 22)
    t = []
    for k in range(10):
        a, c = -1.0 + .2 * k, -1.0 + .2 * (k + 1)
        q = [(q_ * math.sin(g), y - .02 - (.05 if q_ > r + .05 else 0), q_ * math.cos(g)) for q_, g in ((r, a), (r, c), (r + .17, c), (r + .17, a))]
        t += [q[0], q[2], q[1], q[0], q[3], q[2], q[0], q[1], q[2], q[0], q[2], q[3]]
    return b + [malha(t, uv)]


# --- Montagem -------------------------------------------------------------------------------------------------------------

def no(g, n):
    return next(x for x in g.j["nodes"] if x.get("name") == n)


def prim(g, n):
    return g.j["meshes"][no(g, n)["mesh"]]["primitives"][0]


def junta(g, n):
    return next(k for k, i in enumerate(g.j["skins"][0]["joints"]) if g.j["nodes"][i]["name"] == n)


def imagem(g):
    return Image.open(io.BytesIO(g.bytes_da(g.j["images"][0]["bufferView"]))).convert("RGB")


def corpo_planificado(g):
    p = prim(g, "body-mesh")
    at, I = p["attributes"], g.ler(p["indices"]).reshape(-1)
    P, N, J, W = (g.ler(at[k]) for k in ("POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0"))
    P, N, J, W = P[I], N[I], J[I], W[I]
    bracos = [junta(g, "arm-left"), junta(g, "arm-right")]
    UV = np.zeros((len(P), 2))
    for t in range(0, len(P), 3):
        q, n = P[t:t + 3], N[t:t + 3].mean(0)
        manda = J[t:t + 3][np.arange(3), W[t:t + 3].argmax(1)]
        if np.isin(manda, bracos).sum() >= 2:
            x0, w = TILES["braco"]
            u = (x0 + w * np.clip((q[:, 2] + .15) / .34, .05, .95)) / LADO
            v = np.clip((np.abs(q[:, 0]) - .08) / .62, .004, .996) * .5
        else:
            tile = "lado" if abs(n[0]) > .72 * np.linalg.norm(n) else ("frente" if n[2] >= 0 else "costas")
            x0, w = TILES[tile]
            k = np.clip((q[:, 2] + .30) / .60 if tile == "lado" else (q[:, 0] + .32) / .64, .01, .99)
            u, v = (x0 + w * k) / LADO, np.clip(1 - q[:, 1] / Y1, .004, .996) * .5
        UV[t:t + 3] = np.c_[u, v]
    return P, N, UV, J, W


def gravar(g, dest, corpo, cabeca, im):
    """O .glb do corpo com as duas malhas e a imagem trocadas; o que sobrou do arquivo antigo não vai junto."""
    j = copy.deepcopy(g.j)
    buf, vistas, acess = bytearray(), [], []

    def vista(b, **k):
        while len(buf) % 4:
            buf.append(0)
        vistas.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(b), **k})
        buf.extend(b)
        return len(vistas) - 1

    def ac(a, tipo, comp, **k):
        acess.append({"bufferView": vista(a.tobytes(), **({"target": k.pop("alvo")} if "alvo" in k else {})), "componentType": comp, "count": len(a), "type": tipo, **k})
        return len(acess) - 1

    visto = {}

    def leva(i):
        if i not in visto:
            a = g.j["accessors"][i]
            t = {5126: "<f4", 5123: "<u2", 5121: "u1", 5125: "<u4"}[a["componentType"]]
            v = g.ler(i)
            if a.get("normalized"):
                v = np.round(v * np.iinfo(np.dtype(t)).max)
            visto[i] = ac(np.ascontiguousarray(v.astype(t)), a["type"], a["componentType"], **{k: a[k] for k in ("min", "max", "normalized") if k in a})
        return visto[i]

    for n, m in (("body-mesh", corpo), ("head-mesh", cabeca)):
        junto = np.concatenate([np.round(m[0], 5), np.round(m[1], 3), np.round(m[2], 5), m[3], np.round(m[4], 4)], 1).astype(np.float32)
        u, inv = np.unique(junto, axis=0, return_inverse=True)
        nor = u[:, 3:6] / np.maximum(np.linalg.norm(u[:, 3:6], axis=1, keepdims=True), 1e-6)
        P = u[:, :3].astype("<f4")
        no(type("x", (), {"j": j}), n)
        mesh = j["meshes"][next(x for x in j["nodes"] if x.get("name") == n)["mesh"]]
        mesh["primitives"] = [{"attributes": {
            "POSITION": ac(P, "VEC3", 5126, alvo=34962, min=P.min(0).tolist(), max=P.max(0).tolist()), "NORMAL": ac(nor.astype("<f4"), "VEC3", 5126, alvo=34962),
            "TEXCOORD_0": ac(u[:, 6:8].astype("<f4"), "VEC2", 5126, alvo=34962), "JOINTS_0": ac(u[:, 8:12].astype("u1"), "VEC4", 5121, alvo=34962),
            "WEIGHTS_0": ac(u[:, 12:16].astype("<f4"), "VEC4", 5126, alvo=34962)}, "indices": ac(inv.reshape(-1).astype("<u2"), "SCALAR", 5123, alvo=34963), "material": 0}]
    for a in j.get("animations", []):
        for s in a["samplers"]:
            s["input"], s["output"] = leva(s["input"]), leva(s["output"])
    for s in j["skins"]:
        if "inverseBindMatrices" in s:
            s["inverseBindMatrices"] = leva(s["inverseBindMatrices"])
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    j["images"] = [{"bufferView": vista(b.getvalue()), "mimeType": "image/png", "name": "colormap"}]
    j["accessors"], j["bufferViews"] = acess, vistas
    while len(buf) % 4:
        buf.append(0)
    j["buffers"] = [{"byteLength": len(buf)}]
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    dest.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(buf)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))


def pele_de(g):
    """A cor da mão deste boneco (a ponta do braço)."""
    p = prim(g, "body-mesh")["attributes"]
    P, UV, im = g.ler(p["POSITION"]), g.ler(p["TEXCOORD_0"]), np.asarray(imagem(g))
    x = np.abs(P[:, 0])
    s = x > x.max() - .04
    px = np.clip((UV[s] * [im.shape[1], im.shape[0]]).astype(int), 0, im.shape[0] - 1)
    if im[px[:, 1], px[:, 0]].mean(0)[0] < 110:  # luva ou manga comprida: olha o queixo
        a = prim(g, "head-mesh")["attributes"]
        P, UV = g.ler(a["POSITION"]), g.ler(a["TEXCOORD_0"])
        px = np.clip((UV[P[:, 1] < .66] * [im.shape[1], im.shape[0]]).astype(int), 0, im.shape[0] - 1)
    return "#%02X%02X%02X" % tuple(int(v) for v in np.percentile(im[px[:, 1], px[:, 0]], 80, axis=0))


def vestir(dest, sexo, rosto, roupa, enfeites=(), pele=""):
    for pasta, suf in ((EM_PE, ""), (SENTADO, "_sentado")):
        def acha(i):
            return Glb((SENTADO if suf else EM_PE) / f"{nome(i)}{suf}.glb")
        g, r = acha(CORPO[sexo]), acha(rosto)
        cor = pele or pele_de(r)
        pano = Pano(cor)
        roupa(pano, cor)
        tex = Image.new("RGB", (LADO, ALTO * 2))
        tex.paste(pano.im.resize((LADO, ALTO), Image.LANCZOS), (0, 0))
        pal = imagem(r)
        tex.paste(pal.resize((LADO, ALTO), Image.NEAREST), (0, ALTO))
        # a faixa vazia do alto da paleta vira as tintas dos enfeites
        tintas = [PALHA, ESCURO, "#2BA6A0", "#FF7A59", "#FFC24B", "#FFF8EE"]
        for k, c in enumerate(tintas):
            tex.paste(hx(c), (k * 32, ALTO, k * 32 + 32, ALTO + 32))
        uv = {c: ((k * 32 + 16) / LADO, .5 + 16 / 512) for k, c in enumerate(tintas)}
        p = prim(r, "head-mesh")
        I = r.ler(p["indices"]).reshape(-1)
        P, N, UV = (r.ler(p["attributes"][k])[I].astype(float) for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
        partes = [(P, N, np.c_[UV[:, 0], .5 + UV[:, 1] / 2])]
        for e in enfeites:
            partes += {"chapeu": lambda: chapeu(P, uv[PALHA], uv["#FF7A59"]), "chapeu2": lambda: chapeu(P, uv[PALHA], uv["#2BA6A0"]), "oculos": lambda: oculos(P, uv[ESCURO]),
                       "viseira": lambda: viseira(P, uv["#FFF8EE"], uv["#2BA6A0"]), "viseira2": lambda: viseira(P, uv["#FFC24B"], uv["#FF7A59"])}[e]()
        P, N, UV = (np.concatenate([q[k] for q in partes]) for k in range(3))
        J = np.zeros((len(P), 4)); J[:, 0] = junta(g, "head")
        W = np.zeros((len(P), 4)); W[:, 0] = 1
        gravar(g, pasta / f"{dest}{suf}.glb", corpo_planificado(g), (P, N, UV, J, W), tex)
    print(" ", dest, cor)


def r(*passos):
    return lambda p, pele: [q(p, pele) for q in passos]


CORAL, TURQ, SOL, CREME = "#FF7A59", "#2BA6A0", "#FFC24B", "#FFF8EE"
CLIENTES = [
    ("f", 1, r(lambda p, k: biquini(p, "#D8236B", SOL)), ["chapeu2"]),
    ("m", 2, r(lambda p, k: sunga(p, "#2F6FB0", SOL)), []),
    ("f", 15, r(lambda p, k: maio(p, estampa("listra", TURQ, CREME), "#1B6F6B")), ["oculos"]),
    ("m", 14, r(lambda p, k: short(p, estampa("flor", "#2F6FB0", CREME, CORAL), SOL), lambda p, k: chinelo(p, ESCURO)), ["oculos"]),
    ("f", 23, r(lambda p, k: camiseta(p, "#FBE3B0", CORAL, .24), lambda p, k: short(p, "#5B8FBF", "#3F6E9C", .19), lambda p, k: chinelo(p, CORAL)), []),
    ("m", 9, r(lambda p, k: short(p, "#E9CB84", "#B98A57"), lambda p, k: aberta(p, estampa("flor", CORAL, CREME, SOL, 4)), lambda p, k: chinelo(p, SANDALIA)), ["chapeu2"]),
    ("f", 13, r(lambda p, k: biquini(p, SOL, CORAL), lambda p, k: canga(p, estampa("flor", "#8A4FA8", SOL, CREME, 7), CORAL)), []),
    ("m", 8, r(lambda p, k: regata(p, CREME, TURQ, k), lambda p, k: short(p, TURQ, "#1B6F6B"), lambda p, k: chinelo(p, TURQ)), []),
    ("f", 6, r(lambda p, k: maio(p, estampa("bolinha", "#C73E5C", CREME), CREME)), ["chapeu"]),
    ("m", 22, r(lambda p, k: sunga(p, estampa("listra", "#D8402F", CREME), "#8C2B1E")), ["oculos"]),
    ("f", 3, r(lambda p, k: camiseta(p, estampa("flor", CREME, TURQ, CORAL, 9), TURQ, 0, .12), lambda p, k: chinelo(p, SOL)), ["oculos"]),
    ("m", 18, r(lambda p, k: short(p, estampa("pe", SOL, "#F59A3C"), CORAL)), []),
]
bermuda = lambda c, d: (lambda p, k: short(p, c, d, .15))
EQUIPE = {
    "cozinheiro": (r(lambda p, k: camiseta(p, CREME, CORAL, .28), bermuda("#3F6E9C", "#2C4F72"), lambda p, k: avental(p, CORAL, "#C9533A"), lambda p, k: chinelo(p, ESCURO)), []),
    "bartender": (r(lambda p, k: camiseta(p, estampa("flor", TURQ, CREME, SOL, 3), "#1B6F6B", .32), bermuda(CREME, "#E9CB84"), lambda p, k: chinelo(p, SANDALIA)), ["chapeu"]),
    "atendente": (r(lambda p, k: camiseta(p, SOL, TURQ, .28), bermuda(TURQ, "#1B6F6B"), lambda p, k: sol(p, 0, .47, .045, CORAL), lambda p, k: chinelo(p, TURQ)), ["viseira"]),
    "garcom": (r(lambda p, k: camiseta(p, estampa("listra", CREME, TURQ), CORAL, .28), bermuda(CORAL, "#C9533A"), lambda p, k: chinelo(p, CORAL)), ["viseira2"]),
    "auxiliar": (r(lambda p, k: regata(p, TURQ, CREME, k), bermuda("#E9CB84", "#B98A57"), lambda p, k: avental(p, CREME, TURQ), lambda p, k: chinelo(p, ESCURO)), []),
    "gerente": (r(lambda p, k: camiseta(p, estampa("flor", "#22405C", SOL, CORAL, 5), "#162B3F", .32), bermuda("#E9CB84", "#B98A57"), lambda p, k: chinelo(p, SANDALIA)), ["oculos"]),
}
CARAS = {"cozinheiro": (17, 14), "bartender": (5, 27), "atendente": (26, 25), "garcom": (19, 18), "auxiliar": (30, 8), "gerente": (4, 22)}

if __name__ == "__main__":
    for i, (sexo, cara, roupa, enf) in enumerate(CLIENTES):
        vestir("cliente_praia" + ("" if i == 0 else f"_{i + 1}"), sexo, cara, roupa, enf)
    for cargo, (roupa, enf) in EQUIPE.items():
        for sexo, cara in zip("fm", CARAS[cargo]):
            vestir(f"praia_{cargo}_{sexo}", sexo, cara, roupa, enf)
