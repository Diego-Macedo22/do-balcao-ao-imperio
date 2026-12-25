#!/usr/bin/env python3
"""Confere (e conserta) onde cada coisa da cidade 2 está, contra o chão do .glb e as formas de colisão.

    python3 fontes_dados/auditar_cidade.py            # só confere e conta os problemas
    python3 fontes_dados/auditar_cidade.py --corrigir # regrava data/cidade2/pedacos_cidade2.json e conta de novo
    python3 fontes_dados/auditar_cidade.py --mobiliar # sorteia placas de rua, floreiras, lixeiras e hidrantes nas calçadas

Depois de corrigir, rode tests/gerar_niveis_cidade.tscn: os níveis leves e a sombra de contato são assados
nas posições do JSON. O conserto é determinístico e, rodado de novo, não mexe em mais nada.
Eixo do JSON = Blender (Godot = x, z, -y); aqui tudo é plano: X = x, Z = -y.
"""
import collections, json, math, os, struct, sys
import numpy as np
from PIL import Image, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOBILIARIO = RAIZ + "/data/cidade2/mobiliario_cidade2.json"
JSON = RAIZ + "/data/cidade2/pedacos_cidade2.json"
COLISORES = RAIZ + "/data/cidade2/colisores_cidade2.json"
CHAO = RAIZ + "/assets/modelos/cidade/cidade2/cidade2_chao.glb"

PASSO = 0.25  # metros por ponto do mapa do chão
X0, Z0, LARG, FUNDO = -505.0, -105.0, 1010.0, 980.0
# do mais baixo pro mais alto: quem vem depois cobre
CAMADAS = [("areia", 1), ("asfalto", 2), ("quadras_calcada", 3), ("calcadao", 3), ("estacionamentos", 4), ("gramados", 5),
           ("pracas", 6), ("pisos", 6), ("caminhos", 7), ("ruas_condominio", 2), ("lago_borda", 8), ("lago", 9), ("muro_condominio", 10)]
NOME = {0: "nada", 1: "areia", 2: "rua", 3: "calçada", 4: "estacionamento", 5: "gramado", 6: "praça", 7: "caminho", 8: "borda do lago", 9: "lago", 10: "muro"}
MIUDOS = {"arvore", "palmeira", "banco_praca", "guarda_sol"}
VAZIOS = {"quadra_volei", "quadra_poli", "parquinho", "terreno_vende"}  # se anda por dentro
RAIO = {"placa": 0.12, "floreira": 0.62, "lixeira": 0.28, "hidrante": 0.2, "arvore": 0.29, "palmeira": 0.32, "banco_praca": 0.75, "guarda_sol": 1.9}
COPA = 1.1  # metros da parede: mais perto que isso o tronco encosta e a copa entra na casa
PASSAGEM = 1.0  # metros livres pra cápsula do jogador (0,6 m) passar com folga
FOLGA_CHAO = 0.05
FORMATO = {"separators": (",", ":")}
PROBLEMAS = ["flutuando", "enterrado", "na rua, na água ou em cima do meio-fio", "bloqueando a calçada", "tapando a ponta da faixa de pedestre",
             "dentro de uma construção", "copa entrando na parede", "um em cima do outro", "banco torto em relação à borda",
             "escala fora do padrão", "construções atravessadas", "construção em cima da rua"]


# --- Chão ------------------------------------------------------------------------------------

def ler_chao():
    b = open(CHAO, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    g = json.loads(b[20:20 + n])
    bin_ = b[28 + n:]

    def acc(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        tipo = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a["componentType"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(bin_, tipo, a["count"] * k, ini).reshape(-1, k)

    W, H = int(LARG / PASSO), int(FUNDO / PASSO)
    classe = Image.new("L", (W, H), 0)
    faixa = Image.new("L", (W, H), 0)
    altura = Image.new("F", (W, H), -9.0)
    dc, da, df = ImageDraw.Draw(classe), ImageDraw.Draw(altura), ImageDraw.Draw(faixa)
    areia = []
    malhas = {no["name"]: no for no in g["nodes"] if "mesh" in no}
    for nome, id_ in CAMADAS + [("faixas", 0)]:
        no = malhas[nome]
        t = np.array(no.get("translation", [0, 0, 0]))
        for p in g["meshes"][no["mesh"]]["primitives"]:
            v = acc(p["attributes"]["POSITION"]) + t
            tri = v[acc(p["indices"]).reshape(-1, 3).astype(int)]
            nor = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
            deitado = np.abs(nor[:, 1]) > 0.5 * np.linalg.norm(nor, axis=1)
            if nome == "areia":
                areia.append(tri[deitado])  # em rampa: a altura sai da conta exata, não do mapa
            for q in tri[deitado]:
                pts = [((a[0] - X0) / PASSO - 0.5, (a[2] - Z0) / PASSO - 0.5) for a in q]
                if nome == "faixas":
                    df.polygon(pts, fill=1)
                    continue
                dc.polygon(pts, fill=id_)
                da.polygon(pts, fill=float(q[:, 1].mean()))
    marcos = {no["name"]: (np.array(no["translation"])[[0, 2]], 2 * math.atan2(no.get("rotation", [0, 0, 0, 1])[1], no.get("rotation", [0, 0, 0, 1])[3]))
              for no in g["nodes"] if "mesh" not in no and "translation" in no}
    return np.array(classe), np.array(altura), np.array(faixa), marcos, np.concatenate(areia)


class Mundo:
    def __init__(self):
        self.classe, self.altura, self.faixa, self.marcos, self.areia = ler_chao()
        self.formas = json.load(open(COLISORES))

    def em(self, x, z):
        i, j = int((z - Z0) / PASSO), int((x - X0) / PASSO)
        h, w = self.classe.shape
        if not (0 <= i < h and 0 <= j < w):
            return 0, -9.0
        c = int(self.classe[i, j])
        return c, self.na_areia(x, z) if c == 1 else float(self.altura[i, j])

    def na_areia(self, x, z):
        a, b, c = self.areia[:, 0], self.areia[:, 1], self.areia[:, 2]
        det = (b[:, 2] - c[:, 2]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 2] - c[:, 2])
        det = np.where(np.abs(det) < 1e-9, 1e-9, det)
        u = ((b[:, 2] - c[:, 2]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z - c[:, 2])) / det
        v = ((c[:, 2] - a[:, 2]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 2])) / det
        k = int(np.argmax(np.minimum(np.minimum(u, v), 1 - u - v)))
        return float(u[k] * a[k, 1] + v[k] * b[k, 1] + (1 - u[k] - v[k]) * c[k, 1])

    def faixa_a(self, x, z, r=2.5):
        """distância até a faixa de pedestre mais perto (até r)"""
        i, j = int((z - Z0) / PASSO), int((x - X0) / PASSO)
        k = int(r / PASSO) + 1
        ii, jj = np.nonzero(self.faixa[max(0, i - k):i + k + 1, max(0, j - k):j + k + 1])
        return float(np.hypot(ii - min(i, k), jj - min(j, k)).min() * PASSO) if len(ii) else 1e9

    def janela(self, x, z, r):
        """classes num quadrado de meia-aresta r, com o x e o z de cada ponto"""
        i0, i1 = int((z - r - Z0) / PASSO), int((z + r - Z0) / PASSO) + 1
        j0, j1 = int((x - r - X0) / PASSO), int((x + r - X0) / PASSO) + 1
        i0, j0 = max(0, i0), max(0, j0)
        c = self.classe[i0:i1, j0:j1]
        zz, xx = np.mgrid[i0:i0 + c.shape[0], j0:j0 + c.shape[1]]
        return c, X0 + (xx + 0.5) * PASSO, Z0 + (zz + 0.5) * PASSO

    def pegadas(self, tipo, x, z, rot, esc):
        """contornos (convexos) das formas de colisão no chão"""
        r = []
        co, si = math.cos(rot), math.sin(rot)
        for f in self.formas.get(tipo, []):
            if f[-2] > 1.9:
                continue
            if f[0] == "b":
                pts = [(f[1], f[2]), (f[3], f[2]), (f[3], f[4]), (f[1], f[4])]
            elif f[0] == "p":
                pts = f[1]
            else:
                pts = [(f[1] + f[3] * math.cos(a * math.pi / 4), f[2] + f[3] * math.sin(a * math.pi / 4)) for a in range(8)]
            r.append(np.array([(x + esc * (px * co + pz * si), z + esc * (-px * si + pz * co)) for px, pz in pts]))
        return r


# --- Geometria -------------------------------------------------------------------------------

def dist_ponto(p, pol):
    """distância do ponto ao contorno convexo (negativa por dentro)"""
    a, b = pol, np.roll(pol, -1, 0)
    ab = b - a
    t = np.clip(((p - a) * ab).sum(1) / np.maximum((ab * ab).sum(1), 1e-9), 0, 1)
    d = np.linalg.norm(p - (a + ab * t[:, None]), axis=1).min()
    lado = ab[:, 0] * (p - a)[:, 1] - ab[:, 1] * (p - a)[:, 0]
    return -d if (lado >= 0).all() or (lado <= 0).all() else d


def penetra(p, q):
    """quanto dois convexos se atravessam (SAT); <= 0 = separados. Também o eixo de saída de p."""
    menor, eixo = 1e9, None
    for pol in (p, q):
        for n in np.roll(pol, -1, 0) - pol:
            l = np.linalg.norm(n)
            if l < 1e-6:
                continue
            n = np.array([-n[1], n[0]]) / l
            a, b = p @ n, q @ n
            s = min(a.max() - b.min(), b.max() - a.min())
            if s < menor:
                menor, eixo = s, n * (1 if a.mean() > b.mean() else -1)
    return menor, eixo


def giro_da_borda(m, x, z, r=6.0):
    """direção (rad) da beira de calçada/caminho/praça mais perto, e a distância até ela; None se não há"""
    c, xx, zz = m.janela(x, z, r)
    b = np.zeros(c.shape, bool)
    b[:, 1:] |= c[:, 1:] != c[:, :-1]
    b[1:, :] |= c[1:, :] != c[:-1, :]
    d = np.hypot(xx - x, zz - z)
    b &= d < r
    if b.sum() < 6:
        return None
    perto = d[b].min()
    s = b & (d < perto + 1.5)
    px, pz = xx[s] - xx[s].mean(), zz[s] - zz[s].mean()
    if len(px) < 5:
        return None
    cov = np.cov(np.stack([px, pz]))
    val, vec = np.linalg.eigh(cov)
    if val[0] > 0.15 * val[1]:  # quina ou curva fechada: não tem direção
        return None
    return math.atan2(-vec[1, 1], vec[0, 1]), perto


def desalinho(rot, borda):
    """graus até o múltiplo de 90° mais perto da borda"""
    d = (rot - borda) % (math.pi / 2)
    return math.degrees(min(d, math.pi / 2 - d))


# --- Conferir --------------------------------------------------------------------------------

class Cidade:
    def __init__(self, m, dados):
        self.m, self.d = m, dados
        self.itens = []
        for id_, p in dados["pedacos"].items():
            for it in p["itens"]:
                self.itens.append((id_, it))
        self.grade = collections.defaultdict(list)  # construções por quadrado de 20 m
        self.obras = []
        for it in [i for _, i in self.itens if i["tipo"] not in MIUDOS] + dados["lojas"]:
            pes = m.pegadas(it["tipo"], it["x"], -it["y"], it["rot"], it.get("escala", 1.0))
            if not pes:
                continue
            tudo = np.concatenate(pes)
            k = len(self.obras)
            self.obras.append((it, pes, tudo.min(0), tudo.max(0)))
            for gx in range(int(tudo[:, 0].min() // 20), int(tudo[:, 0].max() // 20) + 1):
                for gz in range(int(tudo[:, 1].min() // 20), int(tudo[:, 1].max() // 20) + 1):
                    self.grade[gx, gz].append(k)

    def parede(self, x, z, fora=None):
        """[distância, contorno] da parede mais perto"""
        r = (1e9, None)
        p = np.array([x, z])
        vistos = set()
        for gx in range(int((x - 4) // 20), int((x + 4) // 20) + 1):
            for gz in range(int((z - 4) // 20), int((z + 4) // 20) + 1):
                vistos |= set(self.grade[gx, gz])
        for k in sorted(vistos):
            it, pes, _, _ = self.obras[k]
            if it is fora:
                continue
            for pol in pes:
                d = dist_ponto(p, pol)
                if d < r[0]:
                    r = (d, pol)
        return r

    def miudos(self):
        return [it for _, it in self.itens if it["tipo"] in MIUDOS]

    def passagem(self, it, x, z):
        """largura que sobra (a melhor) pra passar pelo item na calçada, atravessando ela; None se não está na calçada"""
        if self.m.em(x, z)[0] != 3:
            return None
        g = giro_da_borda(self.m, x, z, 5.0)
        if g is None:
            return None
        n = np.array([math.sin(g[0]), math.cos(g[0])])
        r = RAIO[it["tipo"]] * it.get("escala", 1.0)
        livre = []
        for s in (1, -1):
            k = r
            while k < 8.0:
                p = np.array([x, z]) + n * s * k
                c = self.m.em(*p)[0]
                if c in (0, 2, 9, 10) or self.parede(*p)[0] < 0.0:
                    break
                k += PASSO / 2
            livre.append(k - r)
        return max(livre)

    def do_lugar(self, it, x, z):
        """[(problema, detalhe)] de pôr este miúdo em x, z (rua, parede, passagem)"""
        r = []
        t, esc = it["tipo"], it.get("escala", 1.0)
        raio = RAIO[t] * esc
        c = self.m.em(x, z)[0]
        cc, xx, zz = self.m.janela(x, z, raio + 0.3)
        perto = cc[np.hypot(xx - x, zz - z) < raio + 0.15]
        if c in (0, 2, 9, 10) or np.isin(perto, (2, 9)).any():
            r.append(("na rua, na água ou em cima do meio-fio", NOME[c]))
        d = self.parede(x, z)[0]
        if d < raio:
            r.append(("dentro de uma construção", round(d, 2)))
        elif t in ("arvore", "palmeira") and d < COPA * esc:
            r.append(("copa entrando na parede", round(d, 2)))
        p = self.passagem(it, x, z)
        if p is not None and p < PASSAGEM:
            r.append(("bloqueando a calçada", round(p, 2)))
        if c == 3 and self.m.faixa_a(x, z) < 2.0 + raio:
            r.append(("tapando a ponta da faixa de pedestre", round(self.m.faixa_a(x, z), 2)))
        return r

    def conferir(self):
        """[(problema, item, detalhe)]"""
        r = []
        escalas = collections.defaultdict(list)
        for _, it in self.itens:
            escalas[it["tipo"]].append(it.get("escala", 1.0))
        for _, it in self.itens:
            x, z, t = it["x"], -it["y"], it["tipo"]
            c, h = self.m.em(x, z)
            if t in MIUDOS or t == "terreno_vende":
                f = it["z"] - h
                if f > FOLGA_CHAO:
                    r.append(("flutuando", it, round(f, 2)))
                elif f < -0.12:
                    r.append(("enterrado", it, round(f, 2)))
            med = float(np.median(escalas[t]))
            if not 0.7 * med <= it.get("escala", 1.0) <= 1.35 * med:
                r.append(("escala fora do padrão", it, it.get("escala", 1.0)))
            if t not in MIUDOS:
                continue
            r += [(p, it, d) for p, d in self.do_lugar(it, x, z)]
            if t == "banco_praca":
                g = giro_da_borda(self.m, x, z)
                if g is not None and desalinho(it["rot"], g[0]) > 12.0:
                    r.append(("banco torto em relação à borda", it, round(desalinho(it["rot"], g[0]))))
        m = self.miudos()
        pos = np.array([[i["x"], -i["y"]] for i in m])
        for i in range(len(m)):
            d = np.hypot(*(pos[i + 1:] - pos[i]).T)
            for k in np.nonzero(d < 6.0)[0]:
                o = m[i + 1 + k]
                if d[k] < perto_demais(m[i], o):
                    r.append(("um em cima do outro", o, "%s a %.1f m" % (m[i]["nome"], d[k])))
        for a in range(len(self.obras)):
            ia, pa, mina, maxa = self.obras[a]
            for b in range(a + 1, len(self.obras)):
                ib, pb, minb, maxb = self.obras[b]
                if (mina > maxb).any() or (minb > maxa).any():
                    continue
                s = max((penetra(p, q)[0] for p in pa for q in pb), default=0)
                if s > 0.1:
                    r.append(("construções atravessadas", ia, "%s %.2f m" % (ib["nome"], s)))
        for it, pes, _, _ in self.obras:
            if it["tipo"] in VAZIOS:
                continue
            fora = 0
            for pol in pes:
                for p in pol:
                    fora += self.m.em(*p)[0] == 2
            if fora and it["tipo"] != "shopping":
                r.append(("construção em cima da rua", it, "%d cantos" % fora))
        return r


def perto_demais(a, b):
    """distância mínima entre dois miúdos (duas árvores: uma copa não nasce dentro da outra)"""
    return 1.8 if a["tipo"] == b["tipo"] == "arvore" else RAIO[a["tipo"]] + RAIO[b["tipo"]]


def corrigir(c):
    """Muda o mínimo: assenta no chão, alinha o banco e leva o que atrapalha pro lugar livre mais perto
    (até 8 m, no mesmo tipo de chão). Árvore sem lugar perto sai. Devolve a contagem do que fez."""
    fez = collections.Counter()
    m = c.miudos()
    onde = np.array([[i["x"], -i["y"]] for i in m])
    sai = []
    for k, it in enumerate(m):
        x, z = onde[k]
        vizinhos = [j for j in np.nonzero(np.hypot(*(onde - onde[k]).T) < 16.0)[0] if j != k]

        def serve(px, pz, todos):
            if c.do_lugar(it, px, pz):
                return False
            return all(math.hypot(px - onde[j][0], pz - onde[j][1]) >= perto_demais(it, m[j]) + 0.05 for j in vizinhos if todos or j < k)

        if not serve(x, z, False):
            chao = c.m.em(x, z)[0]
            achou = None
            for d in np.arange(0.25, 8.01, 0.25):
                n = max(8, int(d * 8))
                for a in range(n):
                    p = (round(x + d * math.cos(a * 2 * math.pi / n), 2), round(z + d * math.sin(a * 2 * math.pi / n), 2))
                    if (c.m.em(*p)[0] == chao or chao in (0, 2, 9)) and serve(p[0], p[1], True):
                        achou = p
                        break
                if achou:
                    break
            if achou:
                onde[k] = achou
                it["x"], it["y"] = achou[0], round(-achou[1], 2)
                fez["mudou de lugar"] += 1
            else:
                sai.append(it)
                onde[k] = (1e6, 1e6)
                fez["saiu (sem lugar livre perto)"] += 1
                continue
        x, z = onde[k]
        h = c.m.em(x, z)[1]
        if not -0.12 <= it["z"] - h <= FOLGA_CHAO:
            it["z"] = round(h, 2)
            fez["assentou no chão"] += 1
        if it["tipo"] == "banco_praca":
            g = giro_da_borda(c.m, x, z)
            if g is not None and desalinho(it["rot"], g[0]) > 12.0:
                quarto = math.pi / 2
                it["rot"] = round(g[0] + round((it["rot"] - g[0]) / quarto) * quarto, 4)
                fez["banco alinhado"] += 1
    for p in c.d["pedacos"].values():
        p["itens"] = [i for i in p["itens"] if not any(i is s for s in sai)]
    return fez


def mobiliar(c):
    """Miudeza de calçada a um passo do meio-fio, sem tapar porta, faixa nem passagem. Sorteio com semente fixa.
    Placa: perto das faixas (esquinas), com o bairro do centro mais perto."""
    m = c.m
    rng = np.random.default_rng(20261225)
    rua = m.classe == 2

    def engorda(r):
        k = int(round(r / PASSO))
        q = rua.copy()
        for i in range(-k, k + 1):
            for j in range(-k, k + 1):
                if i * i + j * j <= (r / PASSO) ** 2:
                    q |= np.roll(rua, (i, j), (0, 1))
        return q

    beira = (m.classe == 3) & engorda(1.25) & ~engorda(0.9)
    ii, jj = np.nonzero(beira)
    ordem = rng.permutation(len(ii))
    pontos = np.stack([X0 + (jj[ordem] + 0.5) * PASSO, Z0 + (ii[ordem] + 0.5) * PASSO], 1)
    portas = [(p, g, 11.0 if n.startswith("terreno") else 1.7) for n, (p, g) in m.marcos.items() if not n.startswith("bairro")]
    bairros = {n: p for n, (p, g) in m.marcos.items() if n.startswith("bairro_")}
    arvores = np.array([[i["x"], -i["y"]] for i in c.miudos()])
    postos = []

    def livre(tipo, p):
        if c.do_lugar({"tipo": tipo}, p[0], p[1]) or np.hypot(*(arvores - p).T).min() < 1.6:
            return False
        larga = c.passagem({"tipo": tipo}, p[0], p[1])
        if larga is not None and larga < 1.3:
            return False
        for q, g, meia in portas:
            d = p - q
            if abs(d @ np.array([math.cos(g), -math.sin(g)])) < meia and -2.0 < d @ np.array([math.sin(g), math.cos(g)]) < 16.0:
                return False
        return True

    def por(tipo, p, **mais):
        cc, xx, zz = m.janela(p[0], p[1], 1.8)  # de frente pra rua
        s = cc == 2
        g = math.atan2(xx[s].mean() - p[0], zz[s].mean() - p[1])
        postos.append({"tipo": tipo, "x": round(float(p[0]), 2), "y": round(float(m.em(*p)[1]), 2), "z": round(float(p[1]), 2), "rot": round(g, 3), **mais})

    def longe_de(p, tipos, d):
        return all(math.hypot(q["x"] - p[0], q["z"] - p[1]) >= d for q in postos if q["tipo"] in tipos)

    for p in pontos:
        if 2.4 < m.faixa_a(p[0], p[1], 4.0) < 4.0 and longe_de(p, ["placa"], 45.0) and livre("placa", p):
            por("placa", p, bairro=min(bairros, key=lambda b: np.hypot(*(bairros[b] - p))))
    todos = ["placa", "floreira", "lixeira", "hidrante"]
    for tipo, d in [("hidrante", 85.0), ("lixeira", 42.0), ("floreira", 24.0)]:
        for p in pontos:
            if longe_de(p, [tipo], d) and longe_de(p, todos, 5.0) and livre(tipo, p):
                por(tipo, p)
    json.dump(postos, open(MOBILIARIO, "w"), **FORMATO)
    print("mobiliário:", dict(contar([(q["tipo"], 0, 0) for q in postos])))


def contar(prob):
    return collections.Counter(p for p, _, _ in prob)


def main():
    m = Mundo()
    dados = json.load(open(JSON))
    c = Cidade(m, dados)
    antes = c.conferir()
    depois = antes
    if "--corrigir" in sys.argv:
        fez = corrigir(c)
        for k, n in fez.items():
            print("consertou: %4d  %s" % (n, k))
        json.dump(dados, open(JSON, "w"), **FORMATO)
        depois = Cidade(m, dados).conferir()
    if "--mobiliar" in sys.argv:
        mobiliar(Cidade(m, dados))
    a, d = contar(antes), contar(depois)
    print("%-42s %6s %6s   (%d itens)" % ("problema", "antes", "depois", len(c.itens)))
    for k in PROBLEMAS:
        print("%-42s %6d %6d" % (k, a[k], d[k]))
    if "--lista" in sys.argv:
        for p, it, x in depois:
            print("  %-40s %-28s (%.1f, %.1f) %s" % (p, it["nome"], it["x"], -it["y"], x))
    sys.exit(1 if depois else 0)


if __name__ == "__main__":
    main()
