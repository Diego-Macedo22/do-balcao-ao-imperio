#!/usr/bin/env python3
"""Assa o mapa da cidade 2 a partir das MESMAS peças que o jogo monta: nada aqui é desenhado à mão.

    python3 fontes_dados/mapa_cidade.py      (pip install numpy pillow shapely)

Lê  assets/modelos/cidade/cidade2/cidade2_chao.glb   o chão (ruas, calçadas, gramados, lago...) e os marcadores
    assets/modelos/cidade/cidade2/cidade2_lojas.glb  as lojas sempre carregadas
    data/cidade2/pedacos_cidade2.json                cada casa, árvore e quadra, no lugar em que o jogo põe
    data/cidade2/colisores_cidade2.json              por onde não se passa
    fontes_blender/cidade_v2/layout2.json            o eixo e o nome das ruas, o contorno dos bairros
Grava
    assets/ui/mapa/cidade.png     a cidade vista de cima (3 px por metro), com telhado, sombra e copa de árvore
    assets/ui/mapa/passagem.png   1 px por metro: 0 = parede, 1 = rua, 2 = calçada, 3 = chão livre (vira Image no jogo)
    data/cidade2/mapa.json        malha de ruas (nós e trechos com nome), bairros, letreiros das ruas e pontos de interesse

Eixo: o do .glb da cidade no Godot (X = x do Blender, Z = -y do Blender). Quem leva pro mundo é
`MapaCidade.para_o_mapa/para_o_mundo` (src/mapa/mapa_cidade.gd), pela transform da cidade: vale também com ela girada
em volta de uma filial. Rode de novo sempre que a cidade mudar; tests/teste_mapa.tscn confere os dois lados.
"""
import json, math, os, struct, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from shapely.geometry import LineString, MultiLineString, Point, Polygon
from shapely import maximum_inscribed_circle
from shapely.ops import unary_union, substring

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CIDADE = RAIZ + "/assets/modelos/cidade/cidade2/"
X0, Z0, LADO = -512.0, -150.0, 1024.0  # o quadrado do mapa, em metros do .glb
PX = 3  # px por metro da textura
SUPER = 2  # desenha maior e reduz: borda lisa
E = PX * SUPER
N = int(LADO * E)
# O lote da nossa loja fica vazio na cidade (Cidade.LIVRE), no espaço da matriz
PORTA = (0.0, 11.3)
LIVRE = (-16.0, -12.0, 32.0, 40.0)
BIGODE = {"tipo": "rival_restaurante", "x": -2.0, "z": 41.5, "rot": math.pi, "escala": 1.6}  # src/loja/rival.gd

COR = {  # a paleta do mapa: a do jogo, mais clara, pro nome e o pino lerem por cima
    "terra": "#C5DFA0", "mar": "#7CC9E2", "espuma": "#DFF4F6", "areia": "#F6E3B4", "rua": "#FFFDF6", "borda_rua": "#DCCDB2",
    "calcada": "#EEE2CA", "grama": "#BFDD97", "parque": "#A9D383", "praca": "#F0D9B0", "estacionamento": "#E2D8C8",
    "caminho": "#F4E6C6", "lago": "#7CC9E2", "borda_lago": "#D8CDB6", "muro": "#A98F78", "morro": "#A6CB86", "faixa": "#EAD9A8",
    "residencia": "#F2BE8E", "predio": "#E4A67C", "comercio": "#F08A5D", "publico": "#A98BD6", "mansao": "#E8C36A",
    "copa": "#7DB85C", "quadra": "#6FAFD6", "agua": "#8FD0E6", "campo": "#8CC46A", "terreno": "#D9C39A",
}
CLASSE = {"loja_toldo_azul": "comercio", "loja_toldo_tomate": "comercio", "shopping": "comercio", "rival_restaurante": "comercio",
          "rival_farmacia": "comercio", "rival_supermercado": "comercio", "quiosque_orla": "comercio",
          "estadio": "publico", "igreja_barroca": "publico", "guarita": "publico", "posto_salva_vidas": "publico", "fonte": "agua",
          "torre_orla": "predio", "motel_kitnets": "predio", "arvore": "copa", "palmeira": "copa", "guarda_sol": "comercio",
          "quadra_poli": "quadra", "quadra_volei": "terreno", "parquinho": "publico", "terreno_vende": None, "banco_praca": None}


def rgb(nome):
    h = COR[nome]
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32)


# --- .glb ------------------------------------------------------------------------------------

class Glb:
    def __init__(self, caminho):
        b = open(caminho, "rb").read()
        n = struct.unpack("<I", b[12:16])[0]
        self.g = json.loads(b[20:20 + n])
        self.bin = b[28 + n:]
        self.nos = {no["name"]: no for no in self.g["nodes"]}

    def acc(self, i):
        a = self.g["accessors"][i]
        v = self.g["bufferViews"][a["bufferView"]]
        tipo = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a["componentType"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(self.bin, tipo, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)

    def triangulos(self, no, parte=None):
        r = []
        for p in self.g["meshes"][no["mesh"]]["primitives"]:
            if parte is not None and self.g["materials"][p["material"]]["name"] != parte:
                continue
            r.append(self.acc(p["attributes"]["POSITION"])[self.acc(p["indices"]).reshape(-1, 3).astype(int)])
        return np.concatenate(r) if r else np.zeros((0, 3, 3), np.float32)


def giro_y(no):
    q = no.get("rotation", [0, 0, 0, 1])
    return 2 * math.atan2(q[1], q[3])


def girar(p, a):
    """Gira pontos (..., x, z) em torno do Y do Godot."""
    x, z = p[..., 0], p[..., 1]
    return np.stack([x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)], -1)


chao = Glb(CIDADE + "cidade2_chao.glb")
_loja = chao.nos["loja"]
LOJA = np.array(_loja["translation"])[[0, 2]]
GIRO_LOJA = giro_y(_loja)


def da_matriz(p):
    """Espaço da matriz (loja na origem) -> .glb da cidade."""
    return girar(np.asarray(p, float) - np.array(PORTA), GIRO_LOJA) + LOJA


def pra_matriz(p):
    return girar(np.asarray(p, float) - LOJA, -GIRO_LOJA) + np.array(PORTA)


def no_lote(p):
    q = pra_matriz(p)
    return LIVRE[0] <= q[0] < LIVRE[0] + LIVRE[2] and LIVRE[1] <= q[1] < LIVRE[1] + LIVRE[3]


# --- O que existe na cidade ------------------------------------------------------------------

pedacos = json.load(open(RAIZ + "/data/cidade2/pedacos_cidade2.json"))
colisores = json.load(open(RAIZ + "/data/cidade2/colisores_cidade2.json"))
layout = json.load(open(RAIZ + "/fontes_blender/cidade_v2/layout2.json"))
itens = []
for d in pedacos["lojas"]:
    itens.append(dict(tipo=d["tipo"], nome=d["nome"], x=d["x"], z=-d["y"], rot=d["rot"], escala=1.0, fixa=True))
for ped in pedacos["pedacos"].values():
    for d in ped["itens"]:
        itens.append(dict(tipo=d["tipo"], nome=d["nome"], x=d["x"], z=-d["y"], rot=d.get("rot", 0.0), escala=d.get("escala", 1.0), fixa=False))
itens = [i for i in itens if not no_lote((i["x"], i["z"]))]
_b = da_matriz((BIGODE["x"], BIGODE["z"]))
itens.append(dict(tipo=BIGODE["tipo"], nome="bigode", x=float(_b[0]), z=float(_b[1]), rot=BIGODE["rot"] + GIRO_LOJA, escala=BIGODE["escala"], fixa=False))


def formas(it):
    """As formas de colisão do item, no chão: (Polygon, y0, y1)."""
    chave = it["nome"] if it["fixa"] and it["nome"] in colisores else it["tipo"]
    e = it["escala"]
    for m in colisores.get(chave, []):
        if m[0] == "b":
            q = [(m[1], m[2]), (m[3], m[2]), (m[3], m[4]), (m[1], m[4])]
        elif m[0] == "c":
            q = [(m[1] + m[3] * math.cos(a), m[2] + m[3] * math.sin(a)) for a in np.linspace(0, math.tau, 9)[:-1]]
        else:
            q = m[1]
        w = girar(np.array(q, float) * e, it["rot"]) + np.array([it["x"], it["z"]])
        yield Polygon(w).buffer(0), m[-2] * e, m[-1] * e


# --- 1. O chão -------------------------------------------------------------------------------

def px(p):
    return (np.asarray(p) - np.array([X0, Z0])) * E


def camada(mascara, tris):
    d = ImageDraw.Draw(mascara)
    n = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
    deitado = np.abs(n[:, 1]) > 0.5 * np.linalg.norm(n, axis=1)
    for q in px(tris[deitado][:, :, [0, 2]]):
        d.polygon([tuple(a) for a in q], fill=255)
    return mascara


def malha(nome, parte=None):
    no = chao.nos[nome]
    return chao.triangulos(no, parte) + np.array(no.get("translation", [0, 0, 0]), np.float32)


print("chão...")
cor = np.empty((N, N, 3), np.float32)
cor[:] = rgb("terra")
classe = Image.new("L", (N, N), 3)  # 1 rua, 2 calçada, 3 livre, 0 água/muro
zz = Z0 + (np.arange(N) + 0.5) / E
MAR_Z = -95.0
fundo_mar = zz < MAR_Z
prof = np.clip((MAR_Z - zz) / 55.0, 0, 1)[:, None, None]
cor = np.where(fundo_mar[:, None, None], rgb("mar") * (1 - 0.16 * prof), cor)


def pintar(nome_malha, qual_cor, id_, parte=None, borda=None):
    m = camada(Image.new("L", (N, N), 0), malha(nome_malha, parte))
    a = np.asarray(m)
    if borda:
        larga = np.asarray(m.filter(ImageFilter.MaxFilter(2 * SUPER + 1)))
        cor[(larga > 0) & (a == 0)] = rgb(borda)
    cor[a > 0] = rgb(qual_cor)
    if id_ is not None:
        classe.paste(id_, (0, 0), m)
    return a > 0


pintar("morros", "morro", 0)
areia = pintar("areia", "areia", 3)
espuma = np.abs(zz - MAR_Z - 0.8 * 1.0)[:, None] < 1.1 + 0.6 * np.sin(np.arange(N)[None, :] / E / 6.0)
cor[espuma] = rgb("espuma")
rua = pintar("asfalto", "rua", 1)
pintar("quadras_calcada", "calcada", 2, borda="borda_rua")
pintar("calcadao", "calcada", 2)
pintar("estacionamentos", "estacionamento", 3)
pintar("gramados", "grama", 3)
parques = Image.new("L", (N, N), 0)
for a in layout["areas"]["parques"]:
    ImageDraw.Draw(parques).polygon([tuple(px((x, -y))) for x, y in a["ext"]], fill=255)
verde = np.asarray(parques) > 0
cor[verde & (cor == rgb("grama")).all(-1)] = rgb("parque")
pintar("pracas", "praca", 2)
pintar("pisos", "praca", 2)
pintar("caminhos", "caminho", 2)
pintar("ruas_condominio", "rua", 1, borda="borda_rua")
pintar("lago_borda", "borda_lago", 3)
pintar("lago", "lago", 0)
pintar("muro_condominio", "muro", 0, borda="muro")
pintar("faixas", "faixa", None)

# --- 2. Os prédios: cada modelo vira um relevo (altura vista de cima), e a luz da tarde faz telhado e sombra ---

print("prédios...")
E_REL = E
_relevos = {}


def relevo_do_modelo(tris):
    """Altura do modelo visto de cima, em células de 1/E_REL m. Devolve (matriz, x0, z0)."""
    tris = tris.astype(np.float64)
    lo, hi = tris[:, :, [0, 2]].min((0, 1)) - 0.3, tris[:, :, [0, 2]].max((0, 1)) + 0.3
    w, h = np.ceil((hi - lo) * E_REL).astype(int)
    m = np.full((h, w), -1.0, np.float32)
    area = np.linalg.norm(np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]), axis=1) / 2
    quantos = np.clip(np.ceil(area * E_REL * E_REL * 5), 6, 200000).astype(int)
    idx = np.repeat(np.arange(len(tris)), quantos)
    rng = np.random.default_rng(7)
    for parte in np.array_split(idx, max(1, len(idx) // 2_000_000)):
        u, v = rng.random(len(parte)), rng.random(len(parte))
        vira = u + v > 1
        u[vira], v[vira] = 1 - u[vira], 1 - v[vira]
        t = tris[parte]
        p = t[:, 0] + (t[:, 1] - t[:, 0]) * u[:, None] + (t[:, 2] - t[:, 0]) * v[:, None]
        ix = ((p[:, 0] - lo[0]) * E_REL).astype(int).clip(0, w - 1)
        iz = ((p[:, 2] - lo[1]) * E_REL).astype(int).clip(0, h - 1)
        np.maximum.at(m, (iz, ix), p[:, 1].astype(np.float32))
    return m, lo[0], lo[1]


def relevo(it, lojas):
    chave = it["nome"] if it["fixa"] else it["tipo"]
    if chave not in _relevos:
        if it["fixa"]:
            t = lojas.triangulos(lojas.nos[it["nome"]])
        else:
            g = Glb(RAIZ + "/" + pedacos["modelos"].get(it["tipo"], "res://assets/modelos/cidade/pecas/%s.glb" % it["tipo"]).replace("res://", ""))
            t = np.concatenate([g.triangulos(no) for no in g.g["nodes"] if "mesh" in no])
        _relevos[chave] = relevo_do_modelo(t)
    return _relevos[chave]


lojas_glb = Glb(CIDADE + "cidade2_lojas.glb")
ALT = np.zeros((N, N), np.float32)
QUEM = np.zeros((N, N), np.uint8)
CLASSES = ["", "residencia", "predio", "comercio", "publico", "mansao", "copa", "quadra", "terreno", "agua", "campo"]


def classe_do(tipo):
    if tipo in CLASSE:
        return CLASSE[tipo]
    return "mansao" if tipo.startswith("mansao") else "predio" if tipo.startswith("predio") else "residencia"


for it in itens:
    c = classe_do(it["tipo"])
    if c is None or it["nome"] == "bigode":  # o Bigode só abre depois de uns dias: quem desenha é o jogo (PintorMapa)
        continue
    m, lx, lz = relevo(it, lojas_glb)
    h, w = m.shape
    e = it["escala"]
    cantos = np.array([(lx, lz), (lx + w / E_REL, lz), (lx + w / E_REL, lz + h / E_REL), (lx, lz + h / E_REL)]) * e
    g = px(girar(cantos, it["rot"]) + np.array([it["x"], it["z"]]))
    a0, a1 = np.floor(g.min(0)).astype(int) - 1, np.ceil(g.max(0)).astype(int) + 2
    a0, a1 = np.maximum(a0, 0), np.minimum(a1, N)
    if (a1 <= a0).any():
        continue
    xs, zs = np.meshgrid(np.arange(a0[0], a1[0]) + 0.5, np.arange(a0[1], a1[1]) + 0.5)
    mundo = np.stack([xs / E + X0 - it["x"], zs / E + Z0 - it["z"]], -1)
    loc = girar(mundo, -it["rot"]) / e
    ix, iz = np.floor((loc[..., 0] - lx) * E_REL).astype(int), np.floor((loc[..., 1] - lz) * E_REL).astype(int)
    dentro = (ix >= 0) & (iz >= 0) & (ix < w) & (iz < h)
    alt = np.where(dentro, m[iz.clip(0, h - 1), ix.clip(0, w - 1)], -1.0) * e
    janela = np.s_[a0[1]:a1[1], a0[0]:a1[0]]
    minimo = 0.02 if c in ("quadra", "terreno") or it["tipo"] == "estadio" else 0.35
    por = (alt > minimo) & (alt > ALT[janela])
    ALT[janela][por] = alt[por]
    QUEM[janela][por] = CLASSES.index(c)
    if it["tipo"] == "estadio":  # lá dentro, o gramado
        QUEM[janela][por & (alt < 1.0)] = CLASSES.index("campo")

print("luz...")
suave = np.asarray(Image.fromarray(ALT, "F").resize((N // 2, N // 2), Image.BILINEAR).resize((N, N), Image.BILINEAR))
gz, gx = np.gradient(suave, 1.0 / E)
gx, gz = np.clip(gx, -1.6, 1.6), np.clip(gz, -1.6, 1.6)
luz = (-gx * -0.55 + -gz * -0.65 + 1.0) / np.sqrt(gx * gx + gz * gz + 1.0)  # o sol vem do alto à esquerda
sombra = np.zeros((N, N), bool)
for passo in range(1, 15):  # a sombra anda pra baixo e pra direita, e para em 14 m: prédio alto não apaga a rua
    d = int(passo * E * 0.62)
    s = np.zeros_like(sombra)
    s[d:, d:] = np.minimum(ALT[:-d, :-d], 11.0) > passo * 0.95 + ALT[d:, d:]
    sombra |= s
    del s
for i, c in enumerate(CLASSES):
    if i:
        mm = QUEM == i
        base = rgb(c)
        forca = {"copa": 0.10, "quadra": 0.0, "terreno": 0.0, "campo": 0.0}.get(c, 0.17)
        cor[mm] = base * np.clip(1 + forca * (luz[mm][:, None] - 0.9) * 1.5, 0.72, 1.18)
# contorno fininho em volta das paredes: separa casa de calçada
parede = (QUEM > 0) & (QUEM < 6)
gordo = np.asarray(Image.fromarray(parede.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(3))) > 0
cor[gordo & ~parede] = cor[gordo & ~parede] * 0.72
macia = np.asarray(Image.fromarray(sombra.astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(SUPER)), np.float32) / 255
cor *= 1 - 0.20 * macia[..., None] * np.array([1.0, 0.92, 0.72])
img = Image.fromarray(np.clip(cor, 0, 255).astype(np.uint8)).resize((N // SUPER, N // SUPER), Image.LANCZOS)
os.makedirs(RAIZ + "/assets/ui/mapa", exist_ok=True)
img.save(RAIZ + "/assets/ui/mapa/cidade.png", optimize=True)
del cor, ALT, QUEM, luz, suave, sombra

# --- 3. Por onde se passa --------------------------------------------------------------------

print("passagem...")
FOLGA = 0.35  # o raio do jogador
G = int(LADO)
grade = np.asarray(classe)[E // 2::E, E // 2::E].copy()
K = 4  # a parede é marcada em 1/4 m: vão estreito continua vão
bloco = Image.new("L", (G * K, G * K), 0)
db = ImageDraw.Draw(bloco)
for it in itens:
    for pol, y0, y1 in formas(it):
        if y1 < 0.45 or y0 > 1.7 or pol.is_empty:
            continue  # degrau se sobe; marquise se passa por baixo
        db.polygon([tuple((np.array(q) - np.array([X0, Z0])) * K) for q in pol.buffer(FOLGA, join_style=2).exterior.coords], fill=1)
# floreira, lixeira e hidrante (COLISOR em mobiliario_cidade.gd): do tamanho deles, e pelo menos o metro onde estão
for q in json.load(open(RAIZ + "/data/cidade2/mobiliario_cidade2.json")):
    larg = {"floreira": (1.1, 0.46), "lixeira": (0.44, 0.44), "hidrante": (0.32, 0.32)}.get(q["tipo"])
    if larg:
        a, b = larg[0] / 2 + 0.25, larg[1] / 2 + 0.25
        w = girar(np.array([(-a, -b), (a, -b), (a, b), (-a, b)]), q["rot"]) + np.array([q["x"], q["z"]])
        db.polygon([tuple((p - np.array([X0, Z0])) * K) for p in w], fill=1)
b4 = np.asarray(bloco).reshape(G, K, G, K).mean((1, 3))
grade[b4 > 0.18] = 0
muro = camada(Image.new("L", (N, N), 0), malha("muro_condominio"))
grade[np.asarray(muro).reshape(G, E, G, E).max((1, 3)) > 0] = 0
grade[(Z0 + np.arange(G) + 0.5) < -92.0, :] = 0
xs = X0 + np.arange(G) + 0.5
grade[:, np.abs(xs) > 499.0] = 0
Image.fromarray(grade.astype(np.uint8)).save(RAIZ + "/assets/ui/mapa/passagem.png", optimize=True)


def passagem(p):
    x, z = int(math.floor(p[0] - X0)), int(math.floor(p[1] - Z0))
    return int(grade[z, x]) if 0 <= x < G and 0 <= z < G else 0


# --- 4. A malha das ruas ---------------------------------------------------------------------

print("ruas...")
linhas = []  # [nome, largura, tipo, LineString]
for nome, r in layout["ruas"].items():
    partes = r["pontos"] if isinstance(r["pontos"][0][0], list) else [r["pontos"]]
    for pts in partes:
        l = LineString([(x, -y) for x, y in pts])
        linhas.append([nome, r["largura"], r["tipo"], l])
moldura = Polygon([(-498, -30), (498, -30), (498, 868), (-498, 868)])
anel = Polygon(layout["areas"]["ruas_internas"][0]["ext"], layout["areas"]["ruas_internas"][0]["furos"])
furo = Polygon(anel.interiors[0])
meia = furo.exterior.distance(Point(anel.exterior.coords[0])) / 2
meio = furo.buffer(meia).exterior.simplify(0.15)
linhas.append(["alameda_condominio", 2 * meia, "alameda", LineString([(x, -y) for x, y in meio.coords])])
q = np.array(layout["areas"]["ruas_internas"][1]["ext"])[:4]
a, b = (q[0] + q[1]) / 2, (q[2] + q[3]) / 2
fora = b + (b - a) / np.linalg.norm(b - a) * 14
linhas.append(["alameda_condominio", 7, "alameda", LineString([(a[0], -a[1]), (fora[0], -fora[1])])])
linhas = [[n, w, t, l.intersection(moldura)] for n, w, t, l in linhas]
solto = []
for n, w, t, l in linhas:
    solto += [[n, w, t, p] for p in (l.geoms if hasattr(l, "geoms") else [l]) if p.length > 1]
linhas = solto
# ponta que morre perto de outra rua: segue reto até o eixo dela (as ruas do desenho param na borda da rotatória);
# ponta que passou do eixo da outra: apara a sobra
for i, (n, w, t, l) in enumerate(linhas):
    if t == "rotatoria" or l.is_ring:
        continue
    c = list(l.coords)
    outras = unary_union([m[3] for j, m in enumerate(linhas) if j != i and m[0] != n])
    for ponta in (0, 1):
        if ponta:
            c.reverse()
        p = Point(c[0])
        if abs(p.x) <= 496 and p.y <= 866:
            l = LineString(c)
            rabo = substring(l, 0.0, min(16.0, l.length / 3)).intersection(outras)
            if not rabo.is_empty:
                corte = max(l.project(Point(q.coords[0])) for q in (rabo.geoms if hasattr(rabo, "geoms") else [rabo]))
                c = list(substring(l, corte, l.length).coords)
            elif outras.distance(p) < 16:
                q = l.interpolate(min(3.0, l.length / 2))
                k = 24.0 / p.distance(q)
                reta = LineString([p, (p.x + (p.x - q.x) * k, p.y + (p.y - q.y) * k)]).intersection(outras)
                alvo = min((reta.geoms if hasattr(reta, "geoms") else [reta]), key=p.distance) if not reta.is_empty else outras.interpolate(outras.project(p)) if outras.geom_type == "LineString" else min((g.interpolate(g.project(p)) for g in outras.geoms), key=p.distance)
                c = [alvo.coords[0]] + c
        if ponta:
            c.reverse()
    linhas[i][3] = LineString(c)
tudo = unary_union([l for _, _, _, l in linhas])
nos, indice, trechos = [], {}, []


def no_de(p):
    k = (round(p[0] * 2), round(p[1] * 2))
    for dx in (-1, 0, 1):
        for dz in (-1, 0, 1):
            if (k[0] + dx, k[1] + dz) in indice:
                return indice[(k[0] + dx, k[1] + dz)]
    indice[k] = len(nos)
    nos.append([round(p[0], 2), round(p[1], 2)])
    return indice[k]


nomes = sorted({l[0] for l in linhas})
grade_l = {n: unary_union([l[3] for l in linhas if l[0] == n]) for n in nomes}
largura = {l[0]: l[1] for l in linhas}
tipo_de = {l[0]: l[2] for l in linhas}
for s in tudo.geoms:
    s = s.simplify(0.25)
    if s.length < 0.6:
        continue
    m = s.interpolate(0.5, normalized=True)
    nome = min(nomes, key=lambda n: grade_l[n].distance(m))
    trechos.append([s, nome])
# pontas mortas de poucos metros (sobra do cruzamento) saem; T com sobra do outro lado também
while True:
    grau = {}
    for s, _ in trechos:
        for p in (s.coords[0], s.coords[-1]):
            k = no_de(p)
            grau[k] = grau.get(k, 0) + 1
    sai = [i for i, (s, n) in enumerate(trechos) if s.length < 14 and abs(s.coords[0][0]) < 490 and 1 in (grau[no_de(s.coords[0])], grau[no_de(s.coords[-1])])]
    nos, indice = [], {}
    if not sai:
        break
    trechos = [t for i, t in enumerate(trechos) if i not in sai]
arestas = []

def desviar(s):
    """Uma árvore bem no eixo (acontece na emenda de duas ruas): a linha passa do lado dela, pelo asfalto."""
    livre = lambda p: all(passagem((p[0] + dx, p[1] + dz)) for dx in (-0.7, 0, 0.7) for dz in (-0.7, 0, 0.7))
    m = [d for d in np.arange(1.0, s.length - 1.0, 0.25) if not livre(s.interpolate(d).coords[0])]
    if not m:
        return s
    pts = [(0.0, s.coords[0]), (s.length, s.coords[-1])] + [(s.project(Point(c)), c) for c in s.coords[1:-1]]
    grupos = []
    for d in m:
        if grupos and d - grupos[-1][1] < 4.0:
            grupos[-1][1] = d
        else:
            grupos.append([d, d])
    for d0, d1 in grupos:
        for lado in (1.5, -1.5, 2.0, -2.0, 2.5, -2.5, 3.0, -3.0):
            novo = []
            for d in (d0 - 0.5, d1 + 0.5):
                p, q = np.array(s.interpolate(max(d - 1, 0)).coords[0]), np.array(s.interpolate(d + 1).coords[0])
                u = (q - p) / np.linalg.norm(q - p)
                novo.append((d, tuple(np.array(s.interpolate(d).coords[0]) + np.array([-u[1], u[0]]) * lado)))
            linha = LineString([novo[0][1], novo[1][1]])
            if all(livre(linha.interpolate(t, normalized=True).coords[0]) for t in np.linspace(0, 1, 12)):
                pts = [x for x in pts if x[0] in (0.0, s.length) or not d0 - 1.5 < x[0] < d1 + 1.5] + novo
                print("  desvio de %.1f m em %s" % (lado, np.round(s.interpolate((d0 + d1) / 2).coords[0], 1)))
                break
        else:
            print("  SEM DESVIO em", np.round(s.interpolate((d0 + d1) / 2).coords[0], 1))
    return LineString([c for _, c in sorted(pts)])


trechos = [[desviar(s), nome] for s, nome in trechos]
for s, nome in trechos:
    c = [list(p) for p in s.coords]
    a, b = no_de(c[0]), no_de(c[-1])
    if a == b and s.length < 5:
        continue
    pts = [nos[a]] + [[round(x, 2), round(z, 2)] for x, z in c[1:-1]] + [nos[b]]
    arestas.append({"a": a, "b": b, "rua": nome, "m": round(sum(math.dist(p, q) for p, q in zip(pts, pts[1:])), 1), "pts": pts})
# uma malha só?
pai = list(range(len(nos)))


def raiz(i):
    while pai[i] != i:
        i = pai[i]
    return i


for t in arestas:
    pai[raiz(t["a"])] = raiz(t["b"])
from collections import Counter
partes = Counter(raiz(i) for i in range(len(nos)) if any(i in (t["a"], t["b"]) for t in arestas))
ruim = [(t["rua"], q) for t in arestas for q in np.linspace(0, 1, max(2, int(t["m"] / 2))) if passagem(LineString(t["pts"]).interpolate(q, normalized=True).coords[0]) != 1]
print("  %d nós, %d trechos, partes %s, fora do asfalto: %s" % (len(nos), len(arestas), list(partes.values()), Counter(r for r, _ in ruim)))

letreiros = []  # onde escrever o nome: os pedaços mais retos e compridos de cada rua
for n in nomes:
    if tipo_de[n] == "rotatoria":
        continue
    g = grade_l[n]
    for l in (g.geoms if hasattr(g, "geoms") else [g]):
        quantos = max(1, int(l.length // 260))
        for k in range(quantos):
            meio_ = l.length * (k + 0.5) / quantos
            t = substring(l, max(0, meio_ - 45), min(l.length, meio_ + 45)).simplify(0.8)
            if t.length > 24:
                letreiros.append({"rua": n, "largura": largura[n], "pts": [[round(x, 1), round(z, 1)] for x, z in t.coords]})

# --- 5. Bairros e pontos de interesse --------------------------------------------------------

print("bairros e lugares...")
bairros = {}
for id_, pts in layout["bairros"].items():
    pol = Polygon([(x, -y) for x, y in pts])
    c = maximum_inscribed_circle(pol.intersection(Polygon([(-455, -30), (455, -30), (455, 826), (-455, 826)])))
    bairros[id_] = {"centro": [round(c.coords[0][0], 1), round(c.coords[0][1], 1)], "pts": [[round(x, 1), round(z, 1)] for x, z in pol.exterior.coords[:-1]]}


def frente(it, folga=1.2):
    """O chão livre na frente (+Z do modelo), do lado de fora de tudo que é dele."""
    fundo_ = max([float(np.array([girar(np.array(q) - np.array([it["x"], it["z"]]), -it["rot"])[1] for q in pol.exterior.coords]).max()) for pol, y0, y1 in formas(it) if not pol.is_empty], default=0.0)
    for d in np.arange(fundo_ + folga, fundo_ + 30, 0.5):
        for lado in (0, 1, -1, 2, -2, 4, -4):
            p = girar(np.array([float(lado), d]), it["rot"]) + np.array([it["x"], it["z"]])
            if passagem(p):
                return [round(float(p[0]), 2), round(float(p[1]), 2)]
    sys.exit("sem frente livre: " + it["nome"])


def bairro_em(p):
    for id_, d in bairros.items():
        if Polygon(d["pts"]).contains(Point(p)):
            return id_
    return min(bairros, key=lambda i: Polygon(bairros[i]["pts"]).distance(Point(p)))


POIS = {  # tipo do modelo -> [categoria, ícone, chave do nome, importância]
    "predio_rival_shopping": ["compras", "shopping", 3], "predio_rival_supermercado": ["compras", "mercado", 2],
    "predio_rival_farmacia": ["servicos", "farmacia", 2], "predio_rival_restaurante_1": ["comida", "restaurante", 2],
    "predio_rival_restaurante_2": ["comida", "restaurante", 2], "predio_rival_restaurante_3": ["comida", "restaurante", 2],
    "bigode": ["comida", "bigode", 2], "estadio": ["lazer", "estadio", 3], "igreja_barroca": ["lazer", "igreja", 2],
    "parquinho": ["lazer", "parquinho", 1], "quadra_poli": ["lazer", "quadra", 1], "quadra_volei": ["lazer", "volei", 1],
    "quiosque_orla": ["comida", "quiosque", 1], "posto_salva_vidas": ["servicos", "salva_vidas", 1], "guarita": ["servicos", "portaria", 1],
    "fonte": ["lazer", "fonte", 1]}
lugares, conta = [], Counter()
for it in sorted(itens, key=lambda i: (i["nome"])):
    d = POIS.get(it["nome"]) or (POIS.get(it["tipo"]) if not it["fixa"] else None)
    if d is None:
        continue
    conta[d[1]] += 1
    f = frente(it)
    lugares.append({"id": "%s_%d" % (d[1], conta[d[1]]), "cat": d[0], "nome": d[1], "n": conta[d[1]], "peso": d[2],
                    "pos": [round(it["x"], 2), round(it["z"], 2)], "entrada": f, "bairro": bairro_em((it["x"], it["z"])), "modelo": it["nome"]})
    if it["nome"] == "bigode":
        base = unary_union([p for p, y0, y1 in formas(it) if y1 > 2.0]).minimum_rotated_rectangle
        lugares[-1]["planta"] = [[round(x, 2), round(z, 2)] for x, z in base.exterior.coords[:-1]]
praia = chao.nos.get("ponto_da_praia")
if praia:
    x, _, z = praia["translation"]
    lugares.append({"id": "praia_1", "cat": "lazer", "nome": "praia", "n": 1, "peso": 3, "pos": [round(x, 2), round(z, 2)], "entrada": [round(x, 2), round(z, 2)], "bairro": "orla_apartamentos", "modelo": ""})
lx, lz = Polygon([(x, -y) for x, y in layout["areas"]["lagos"][0]["ext"]]).centroid.coords[0]
for d in np.arange(0, 80, 0.5):  # a beira do lago, do lado do caminho
    if passagem((lx, lz - d)) == 2:
        lugares.append({"id": "lago_1", "cat": "lazer", "nome": "lago", "n": 1, "peso": 2, "pos": [round(lx, 2), round(lz, 2)], "entrada": [round(lx, 2), round(lz - d, 2)], "bairro": "parque", "modelo": ""})
        break
total = Counter(l["nome"] for l in lugares)
for l in lugares:
    if total[l["nome"]] == 1:
        l["n"] = 0  # único: sem número no nome

json.dump({"_doc": "Gerado por fontes_dados/mapa_cidade.py: não edite à mão. Metros no espaço do .glb da cidade (x, z).",
           "marcas": {n: [round(float(v), 4) for v in no["translation"]] + [round(giro_y(no), 5)] for n, no in sorted(chao.nos.items()) if n == "loja" or n.startswith("terreno")},
           "origem": [X0, Z0], "lado": LADO, "nos": nos, "trechos": arestas,
           "ruas": {n: {"largura": round(largura[n], 1), "tipo": tipo_de[n]} for n in nomes},
           "letreiros": letreiros, "bairros": bairros, "lugares": lugares},
          open(RAIZ + "/data/cidade2/mapa.json", "w"), ensure_ascii=False, separators=(",", ":"))
print("  %d lugares, %d letreiros" % (len(lugares), len(letreiros)), dict(conta))
