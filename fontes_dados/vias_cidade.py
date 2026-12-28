"""A malha viva da cidade: por onde anda o trânsito e por onde anda gente. Sai do mesmo mapa das ruas que a rota e o
minimapa usam (data/cidade2/mapa.json) e do chão de verdade (auditar_cidade.Mundo), pra faixa cair no asfalto e
passeio cair na calçada, desviando de poste, floreira e árvore.
    python3 fontes_dados/vias_cidade.py [conferir.png]      (precisa de numpy e pillow)
Grava data/cidade2/vias.json (metros no espaço do .glb da cidade, igual ao mapa):
  faixas    [{pts, m, vel, rua, meio}]        um sentido só; mão direita; param na linha antes da faixa de pedestre
  ligacoes  [{de, para, pts, m, giro, no, contra: [ligações que se cruzam com esta]}]
  passeios  [{a, b, pts, m, tipo}]            tipo: 0 calçada, 1 esquina, 2 travessia (com faixas = quem ela corta), 3 areia (com ys)
  nos_pe    [[x, z]...]
  portas    [{p, passeio, s, tipo, vitrine}]  por onde alguém entra e sai de uma construção, e a vitrine dela
  areia     {x0, z0, passo, l, ys}            altura da areia em cm, linha por linha
  vagas     [[x, z, giro]...]                 meio-fio onde cabe carro estacionado
"""
import collections, json, math, sys
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, __file__.rsplit("/", 1)[0])
import auditar_cidade as A

MAPA = "data/cidade2/mapa.json"
SAIDA = "data/cidade2/vias.json"
RECUO = 4.3   # da beira da rua que cruza até a linha de parada (a faixa de pedestre fica no meio disso: cidade2.py)
FAIXA = 1.9   # da linha de parada até o meio da faixa de pedestre
OFFSET = {7: 1.7, 8: 1.95, 9: 0.0, 10: 2.45, 12: 2.9, 14: 3.1, 16: 3.4, 22: 3.9}
VEL = {"avenida": 9.5, "rua": 7.5, "travessa": 5.5, "beco": 5.0, "alameda": 5.5, "rotatoria": 5.5}
JUNTA = 16.0  # nós ligados por um trecho mais curto que isso são um cruzamento só


def comp(p):
    return float(np.linalg.norm(np.diff(p, axis=0), axis=1).sum())


def em(p, s):
    d = np.linalg.norm(np.diff(p, axis=0), axis=1)
    for i, k in enumerate(d):
        if s <= k or i == len(d) - 1:
            return p[i] + (p[i + 1] - p[i]) * (s / max(k, 1e-9))
        s -= k


def corta(p, s0, s1):
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    dentro = [q for q, k in zip(p, d) if s0 + .05 < k < s1 - .05]
    return np.array([em(p, s0), *dentro, em(p, s1)])


def rumo(p, fim=False):
    d = p[-1] - p[-2] if fim else p[1] - p[0]
    return d / max(np.linalg.norm(d), 1e-9)


def direita(d):
    return np.array([-d[1], d[0]])  # x pra direita, z pra baixo: a direita de quem vai pro norte (0,-1) é (1,0)


def desloca(p, o):
    """Paralela a `o` metros à direita, com esquadria nas dobras."""
    r = []
    for i in range(len(p)):
        a = rumo(p[max(i - 1, 0):max(i - 1, 0) + 2]) if i else rumo(p[:2])
        b = rumo(p[i:i + 2]) if i < len(p) - 1 else a
        na, nb = direita(a), direita(b)
        n = na + nb
        n = n / max(np.linalg.norm(n), 1e-9)
        r.append(p[i] + n * o / max(n @ na, .6))
    return np.array(r)


def densifica(p, passo):
    n = max(2, int(math.ceil(comp(p) / passo)) + 1)
    L = comp(p)
    return np.array([em(p, L * i / (n - 1)) for i in range(n)])


def simplifica(p, tol=.06):
    if len(p) < 3:
        return p
    a, b = p[0], p[-1]
    ab = b - a
    n = np.linalg.norm(ab)
    d = np.abs(ab[0] * (p[:, 1] - a[1]) - ab[1] * (p[:, 0] - a[0])) / n if n > 1e-6 else np.linalg.norm(p - a, axis=1)
    k = int(d.argmax())
    if d[k] < tol:
        return np.array([a, b])
    return np.concatenate([simplifica(p[:k + 1], tol)[:-1], simplifica(p[k:], tol)])


def bez(a, da, b, db, passo=.9):
    d = np.linalg.norm(b - a)
    cos = float(da @ db)
    k = d * (.36 if cos > .5 else .52 if cos > -.5 else .75)
    c0, c1 = a + da * k, b - db * k
    n = max(3, int(d / passo) + 2)
    t = np.linspace(0, 1, n)[:, None]
    return (1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * c0 + 3 * (1 - t) * t * t * c1 + t ** 3 * b


class Vias:
    def __init__(self):
        self.d = json.load(open(MAPA))
        self.m = A.Mundo()
        self.nos = np.array(self.d["nos"], float)
        self.trechos = [dict(a=t["a"], b=t["b"], rua=t["rua"], pts=np.array(t["pts"], float), larg=self.d["ruas"][t["rua"]]["largura"],
                             tipo=self.d["ruas"][t["rua"]]["tipo"]) for t in self.d["trechos"]]
        self.fontes = [np.array(l["pos"], float) for l in self.d["lugares"] if l["nome"] == "fonte"]
        self.grupos()
        self.obstaculos()
        self.faixas, self.ligacoes, self.passeios, self.nos_pe, self.portas, self.vagas = [], [], [], [], [], []

    # --- Cruzamentos: nós muito juntos viram um só ------------------------------------------
    def grupos(self):
        pai = list(range(len(self.nos)))

        def raiz(i):
            while pai[i] != i:
                i = pai[i]
            return i
        for t in self.trechos:
            t["m"] = comp(t["pts"])
            t["dentro"] = t["m"] < (JUNTA if t["tipo"] != "rotatoria" else 14.0)
            if t["dentro"]:
                pai[raiz(t["a"])] = raiz(t["b"])
        self.no = [raiz(i) for i in range(len(self.nos))]
        for t in self.trechos:  # sentido da rotatória: anti-horário vista de cima (z pra baixo: área negativa)
            if t["tipo"] == "rotatoria":
                c = min(self.fontes, key=lambda f: np.linalg.norm(f - t["pts"].mean(0)))
                q = t["pts"] - c
                if sum(q[i][0] * q[i + 1][1] - q[i][1] * q[i + 1][0] for i in range(len(q) - 1)) > 0:
                    t["pts"] = t["pts"][::-1]
                    t["a"], t["b"] = t["b"], t["a"]
                t["centro"] = c

    def recuo(self, t, no, inicio):
        """Quanto o trecho para antes do cruzamento: até sair de cima das ruas que cruzam, mais a faixa de pedestre."""
        p = t["pts"] if inicio else t["pts"][::-1]
        n0 = p[0]
        dir0 = rumo(densifica(p, 2.0)[:4][[0, -1]])
        outros = []
        for o in self.trechos:
            if o is t:
                continue
            for q, k in ((o["pts"], o["a"]), (o["pts"][::-1], o["b"])):
                if self.no[k] != self.no[no] or o["dentro"] and o["tipo"] != "rotatoria":
                    continue
                q2 = densifica(q, 1.0)[:45]
                if rumo(q2[[0, min(3, len(q2) - 1)]]) @ dir0 < -.9 and np.linalg.norm(q[0] - n0) < 1:
                    continue  # é a continuação da mesma rua
                outros.append((q2, o["larg"] / 2, o["tipo"]))
        if not outros:
            return (2.2 if sum(1 for o in self.trechos for k in (o["a"], o["b"]) if self.no[k] == self.no[no]) > 1 else 3.6), False
        L = t["m"]
        folga = RECUO if t["tipo"] != "rotatoria" else 1.2
        s = 0.0
        while s < L * .42:
            q = em(p, s)
            if all(np.linalg.norm(o - q, axis=1).min() > w + folga - (.15 if t["tipo"] != "rotatoria" else 0) for o, w, _ in outros) \
                    and (t["tipo"] == "rotatoria" or self.beira(p, max(s - FAIXA, 0), t["larg"] / 2 + 1.3)):
                break
            s += .25
        return s, t["tipo"] != "rotatoria" and t["larg"] >= 7

    def beira(self, p, s, o):
        """Dos dois lados desta altura da rua já é calçada (numa esquina fechada, ainda é o asfalto da outra)?"""
        q, d = em(p, s), em(p, s + .5) - em(p, max(s - .5, 0))
        n = direita(d / max(np.linalg.norm(d), 1e-9)) * o
        return self.classe(*(q + n)) != 2 and self.classe(*(q - n)) != 2

    # --- O que há em cima da calçada ----------------------------------------------------------
    def obstaculos(self):
        P = json.load(open("data/cidade2/pedacos_cidade2.json"))
        h, w = self.m.classe.shape
        im = Image.new("L", (w, h), 0)
        d = ImageDraw.Draw(im)
        self.itens = [dict(tipo=i["tipo"], x=i["x"], z=-i["y"], rot=i["rot"], esc=i.get("escala", 1.0)) for q in P["pedacos"].values() for i in q["itens"]]
        self.itens += [dict(tipo=i["tipo"], x=i["x"], z=-i["y"], rot=i["rot"], esc=i.get("escala", 1.0)) for i in P["lojas"]]
        mob = [dict(tipo=i["tipo"], x=i["x"], z=i["z"], rot=i["rot"], esc=1.0) for i in json.load(open("data/cidade2/mobiliario_cidade2.json"))]
        px = lambda x, z: ((x - A.X0) / A.PASSO - .5, (z - A.Z0) / A.PASSO - .5)
        for i in self.itens:
            for q in self.m.pegadas(i["tipo"], i["x"], i["z"], i["rot"], i["esc"]):
                d.polygon([px(*k) for k in q], fill=1)
        for i in mob:
            r = A.RAIO.get(i["tipo"], .3)
            a, b = px(i["x"] - r, i["z"] - r), px(i["x"] + r, i["z"] + r)
            d.ellipse([*a, *b], fill=1)
        o = np.array(im) > 0
        g = o.copy()  # engorda 0,5 m: o ombro de quem passa
        for dx in range(-2, 3):
            for dz in range(-2, 3):
                if dx * dx + dz * dz <= 5:
                    g |= np.roll(np.roll(o, dz, 0), dx, 1)
        self.obst = g

    def tem(self, x, z):
        i, j = int((z - A.Z0) / A.PASSO), int((x - A.X0) / A.PASSO)
        return bool(self.obst[i, j]) if 0 <= i < self.obst.shape[0] and 0 <= j < self.obst.shape[1] else True

    def classe(self, x, z):
        return self.m.em(x, z)[0] if self._dentro(x, z) else 0

    def _dentro(self, x, z):
        return A.X0 < x < A.X0 + A.LARG - 1 and A.Z0 < z < A.Z0 + A.FUNDO - 1

    # --- Faixas -------------------------------------------------------------------------------
    def montar_faixas(self):
        self.chega, self.sai = collections.defaultdict(list), collections.defaultdict(list)
        for k, t in enumerate(self.trechos):
            if t["dentro"]:
                continue
            ra, za = self.recuo(t, t["a"], True)
            rb, zb = self.recuo(t, t["b"], False)
            if ra + rb > t["m"] - 4:
                f = (t["m"] - 4) / (ra + rb)
                ra, rb = ra * max(f, 0), rb * max(f, 0)
            t["corte"], t["zebra"] = (ra, t["m"] - rb), (za, zb)
            o = OFFSET[t["larg"]]
            vias = [(t["pts"], t["a"], t["b"], ra, rb)]
            if t["tipo"] != "rotatoria":
                vias.append((t["pts"][::-1], t["b"], t["a"], rb, ra))
            t["faixas"] = []
            for pts, a, b, r0, r1 in vias:
                eixo = corta(pts, r0, t["m"] - r1)
                p = simplifica(desloca(densifica(eixo, 2.0), o), .04) if o else simplifica(eixo, .02)
                i = len(self.faixas)
                self.faixas.append(dict(pts=p, m=comp(p), vel=VEL[t["tipo"]], rua=t["rua"], trecho=k, roda=t["tipo"] == "rotatoria"))
                t["faixas"].append(i)
                self.sai[self.no[a]].append(i)
                self.chega[self.no[b]].append(i)

    def montar_ligacoes(self):
        rodas = {self.no[k]: (t["centro"], np.linalg.norm(t["pts"] - t["centro"], axis=1).mean()) for t in self.trechos if t["tipo"] == "rotatoria" for k in (t["a"], t["b"])}
        for n in set(self.no):
            for i in self.chega[n]:
                fi = self.faixas[i]
                a, da = fi["pts"][-1], rumo(fi["pts"], True)
                ops = []
                for k in self.sai[n]:
                    fk = self.faixas[k]
                    b, db = fk["pts"][0], rumo(fk["pts"])
                    volta = fk["trecho"] == fi["trecho"] and not fi["roda"]
                    ops.append((k, b, db, volta))
                so_volta = all(o[3] for o in ops)
                for k, b, db, volta in ops:
                    if volta and not so_volta:
                        continue
                    if n in rodas:
                        # na rotatória só se anda pra frente
                        v = b - a
                        if v @ da < 0 and np.linalg.norm(v) > 3:
                            continue
                        c, raio = rodas[n]
                        if np.linalg.norm(bez(a, da, b, db) - c, axis=1).min() < raio - 2.6:
                            continue
                        g = (a - c)[0] * (b - c)[1] - (a - c)[1] * (b - c)[0]
                        if g > 2.0 and not (fi["roda"] and not self.faixas[k]["roda"] and g < np.linalg.norm(a - c) * 3):
                            continue
                    if volta:  # fim de rua: contorna
                        self.por_volta(i, k, n)
                        continue
                    p = bez(a, da, b, db)
                    giro = math.atan2(da[0] * db[1] - da[1] * db[0], da @ db)
                    self.ligacoes.append(dict(de=i, para=k, pts=p, m=comp(p), giro=giro, no=n, contra=[], volta=False, borda=False))

    def fora(self, pts):
        p = densifica(pts, .8)
        n = np.array([direita(rumo(p[max(k - 1, 0):k + 2][[0, -1]])) for k in range(len(p))])
        return sum(self.classe(*(q + v * w)) != 2 for q, v in zip(p, n) for w in (-.75, .75) if abs(q[0]) < 496 and q[1] < 836)

    def podar(self):
        """Tira a conversão que subiria na calçada (há rua desenhada que não encosta na outra), dá a volta em quem ficou
        sem saída e fica só com o pedaço da malha de onde se chega a qualquer lugar."""
        fica = []
        for l in self.ligacoes:
            outras = any(o is not l and o["de"] == l["de"] and abs(o["giro"]) < 2.2 for o in self.ligacoes)
            if l["volta"] or not (self.fora(l["pts"]) > 3 or abs(l["giro"]) > 2.35 and outras):
                fica.append(l)
        self.ligacoes = fica
        for i, f in enumerate(self.faixas):
            if not any(l["de"] == i for l in self.ligacoes):
                k = next((k for k, g in enumerate(self.faixas) if k != i and g["trecho"] == f["trecho"]), None)
                if k is not None:
                    self.por_volta(i, k, -1)
        viz = collections.defaultdict(set)
        for l in self.ligacoes:
            viz[l["de"]].add(l["para"])

        def alcanca(i, g):
            visto, fila = {i}, [i]
            while fila:
                for q in g[fila.pop()]:
                    if q not in visto:
                        visto.add(q); fila.append(q)
            return visto
        volta = collections.defaultdict(set)
        for a, bs in viz.items():
            for b in bs:
                volta[b].add(a)
        boas = max((alcanca(i, viz) & alcanca(i, volta) for i in range(0, len(self.faixas), 7)), key=len)
        print("faixas fora da malha:", sorted({self.faixas[i]["rua"] for i in range(len(self.faixas)) if i not in boas}))
        novo = {i: k for k, i in enumerate(sorted(boas))}
        self.faixas = [self.faixas[i] for i in sorted(boas)]
        self.ligacoes = [l for l in self.ligacoes if l["de"] in novo and l["para"] in novo]
        for l in self.ligacoes:
            l["de"], l["para"], l["contra"] = novo[l["de"]], novo[l["para"]], []
        por_no = collections.defaultdict(list)
        for i, l in enumerate(self.ligacoes):
            por_no[l["no"]].append(i)
        for grupo in por_no.values():
            for x in grupo:
                for y in grupo:
                    if x < y and self.ligacoes[x]["de"] != self.ligacoes[y]["de"]:
                        A_, B_ = (densifica(self.ligacoes[q]["pts"], .5) for q in (x, y))
                        if np.linalg.norm(A_[:, None] - B_[None], axis=2).min() < 2.0:
                            self.ligacoes[x]["contra"].append(y)
                            self.ligacoes[y]["contra"].append(x)
        for p in self.passeios:
            if p["tipo"] == 2:
                p["faixas"] = [novo.get(i, -1) for i in p["faixas"]]

    def por_volta(self, i, k, no):
        fi, fk = self.faixas[i], self.faixas[k]
        a, da, b, db = fi["pts"][-1], rumo(fi["pts"], True), fk["pts"][0], rumo(fk["pts"])
        n_ = direita(da)
        meio = (a + b) / 2 + da * 2.4
        p = np.concatenate([bez(a, da, meio, -n_, .6)[:-1], bez(meio, -n_, b, db, .6)])
        self.ligacoes.append(dict(de=i, para=k, pts=p, m=comp(p), giro=-math.pi, no=no if no >= 0 else 10000 + i, contra=[], volta=True, borda=abs(a[0]) > 485 or a[1] > 832))

    # --- Calçadas -------------------------------------------------------------------------------
    def passeio(self, eixo, meia):
        """A linha da calçada de um lado: programação dinâmica no afastamento, fugindo do que está no caminho."""
        p = densifica(eixo, 1.0)
        ops = np.arange(meia + .6, meia + 4.6, .2)
        n = np.array([direita(rumo(p[max(i - 1, 0):i + 2][[0, -1]])) for i in range(len(p))])
        custo = np.zeros((len(p), len(ops)))
        for i in range(len(p)):
            for j, o in enumerate(ops):
                x, z = p[i] + n[i] * o
                c = self.classe(x, z)
                custo[i, j] = (60 if self.tem(x, z) else 0) + (40 if c in (0, 2) else 6 if c != 3 else 0) + abs(o - meia - 1.7) * .25
        ac = custo.copy()
        de = np.zeros(custo.shape, int)
        for i in range(1, len(p)):
            passo = ac[i - 1][None] + 5 * np.abs(ops[:, None] - ops[None]) + 1e4 * (np.abs(ops[:, None] - ops[None]) > .7)
            de[i] = passo.argmin(1)
            ac[i] += passo.min(1)
        j = int(ac[-1].argmin())
        cam = [j]
        for i in range(len(p) - 1, 0, -1):
            j = de[i][j]
            cam.append(j)
        cam = cam[::-1]
        pts = np.array([p[i] + n[i] * ops[cam[i]] for i in range(len(p))])
        ruim = sum(self.tem(*(p[i] + n[i] * ops[cam[i]])) for i in range(len(p)))
        self.no_asfalto += sum(self.classe(*(p[i] + n[i] * ops[cam[i]])) == 2 for i in range(len(p)))
        return simplifica(pts, .1), ruim

    def no_pe(self, q):
        self.nos_pe.append(q)
        return len(self.nos_pe) - 1

    def montar_passeios(self):
        pontas = collections.defaultdict(list)  # nó -> [(ângulo, trecho, lado esquerdo de quem sai, lado direito)]
        ruins, self.no_asfalto = 0, 0
        for k, t in enumerate(self.trechos):
            if t["dentro"]:
                continue
            s0, s1 = t["corte"]
            s0 = max(s0 - (FAIXA if t["zebra"][0] else .5), 0)
            s1 = min(s1 + (FAIXA if t["zebra"][1] else .5), t["m"])
            eixo = corta(t["pts"], s0, s1)
            lados = {}
            for lado in (1, -1):  # 1 = à direita de quem vai de a pra b
                if t["tipo"] == "rotatoria" and lado == -1:
                    continue  # a ilha da fonte não tem travessia
                p, r = self.passeio(eixo if lado == 1 else eixo[::-1], t["larg"] / 2)
                ruins += r
                if lado == -1:
                    p = p[::-1]
                lados[lado] = (self.no_pe(p[0]), self.no_pe(p[-1]))
                self.passeios.append(dict(a=lados[lado][0], b=lados[lado][1], pts=p, m=comp(p), tipo=0, trecho=k, ruim=r))
            t["lados"] = lados
            for ponta, (no, vira) in enumerate(((t["a"], 1), (t["b"], -1))):
                d = rumo(eixo) if ponta == 0 else -rumo(eixo, True)
                c = eixo[0] if ponta == 0 else eixo[-1]
                # de quem SAI do cruzamento por este trecho: à direita e à esquerda
                dr, es = lados.get(vira), lados.get(-vira)
                pontas[self.no[no]].append(dict(t=k, d=d, c=c, dir=dr and dr[ponta], esq=es and es[ponta], roda=t["tipo"] == "rotatoria"))
                if t["tipo"] != "rotatoria" and t["zebra"][ponta]:
                    a, b = self.nos_pe[lados[1][ponta]], self.nos_pe[lados[-1][ponta]]
                    self.passeios.append(dict(a=lados[1][ponta], b=lados[-1][ponta], pts=np.array([a, b]), m=comp(np.array([a, b])), tipo=2, trecho=k,
                                              faixas=[t["faixas"][0], t["faixas"][1]], ponta=ponta, ruim=0))
        for n, ps in pontas.items():
            c = np.mean([self.nos[i] for i in range(len(self.nos)) if self.no[i] == n], axis=0)
            ps.sort(key=lambda p: math.atan2(p["c"][1] - c[1], p["c"][0] - c[0]))
            for i, p in enumerate(ps):  # ângulo crescente com z pra baixo = horário: o lado direito de um olha o esquerdo do seguinte
                q = ps[(i + 1) % len(ps)]
                a, b = p["dir"], q["esq"]
                if a is None or b is None or a == b:
                    continue
                A_, B_ = self.nos_pe[a], self.nos_pe[b]
                if np.linalg.norm(A_ - B_) > 60 or (len(ps) == 1 and abs(c[0]) > 485):
                    continue
                if len(ps) == 1:  # fim da rua: dá a volta pela cabeceira
                    e = -p["d"] * 5.5
                    g = np.array([A_, A_ + e, B_ + e, B_])
                else:
                    g = self.esquina(A_, -p["d"], B_, q["d"])
                self.passeios.append(dict(a=a, b=b, pts=simplifica(g, .1), m=comp(g), tipo=1, trecho=-1, ruim=0))
        print("metros de calçada com algo no caminho:", ruins, "no asfalto:", self.no_asfalto, "de", round(sum(p["m"] for p in self.passeios if p["tipo"] == 0)))

    # --- A orla: o calçadão, o meio da areia e a beira do mar ------------------------------------
    def areia_livre(self, x, z):
        for r in np.arange(0, 6, .5):
            for a in np.linspace(0, 2 * math.pi, 12, endpoint=False):
                q = np.array([x + r * math.cos(a), z + r * math.sin(a)])
                if not self.tem(*q):
                    return q
        return np.array([x, z])

    def linha_solta(self, a, b):
        """De um ponto a outro em terreno aberto, contornando o que tiver no meio."""
        p = densifica(np.array([a, b]), 1.0)
        n = direita(rumo(np.array([a, b])))
        ops = np.arange(-4, 4.1, .4)
        custo = np.array([[(60 if self.tem(*(q + n * o)) else 0) + (90 if self.classe(*(q + n * o)) in (0, 2) else 0) + abs(o) * (.2 if 2 < i < len(p) - 3 else 40) for o in ops] for i, q in enumerate(p)])
        ac, de = custo.copy(), np.zeros(custo.shape, int)
        for i in range(1, len(p)):
            passo = ac[i - 1][None] + 1.2 * np.abs(ops[:, None] - ops[None]) + 1e4 * (np.abs(ops[:, None] - ops[None]) > .9)
            de[i] = passo.argmin(1)
            ac[i] += passo.min(1)
        j, cam = int(ac[-1].argmin()), []
        for i in range(len(p) - 1, -1, -1):
            cam.append(j)
            j = de[i][j]
        return simplifica(np.array([p[i] + n * ops[c] for i, c in enumerate(cam[::-1])]), .12)

    def montar_orla(self):
        beira = sorted({i for p in self.passeios if p["tipo"] == 0 and self.trechos[p["trecho"]]["rua"] == "avenida_orla" for i in (p["a"], p["b"])
                        if self.nos_pe[i][1] < 0 and abs(self.nos_pe[i][0]) < 470}, key=lambda i: self.nos_pe[i][0])
        antes = None
        for k, i in enumerate(beira):
            x = self.nos_pe[i][0]
            if antes is not None and x - antes[0] < 14:
                continue
            fila = [self.no_pe(self.areia_livre(x, z)) for z in (-19.5, -52.0 - 5 * (k % 3), -84.0)]
            liga = [(i, fila[0], 1), (fila[0], fila[1], 3), (fila[1], fila[2], 3)]
            if antes is not None:
                liga += [(a, b, 1 if n == 0 else 3) for n, (a, b) in enumerate(zip(antes[1], fila))]
            for a, b, tipo in liga:
                g = self.linha_solta(self.nos_pe[a], self.nos_pe[b])
                self.nos_pe[a], self.nos_pe[b] = self.nos_pe[a], self.nos_pe[b]
                g[0], g[-1] = self.nos_pe[a], self.nos_pe[b]
                e = dict(a=a, b=b, pts=g, m=comp(g), tipo=tipo, trecho=-1, ruim=0)
                if tipo == 3:
                    g = densifica(g, 6.0) if len(g) < 3 else g
                    e.update(pts=g, m=comp(g), ys=[round(self.m.em(*q)[1], 2) if self._dentro(*q) else .2 for q in g])
                self.passeios.append(e)
            antes = (x, fila)

    def esquina(self, a, da, b, db):
        """Da calçada de uma rua pra da outra, dobrando a esquina sem pisar no asfalto nem no poste."""
        melhor, custo = None, 1e18
        den = da[0] * db[1] - da[1] * db[0]
        cands = [np.array([a, b])]
        if abs(den) > .2:
            w = b - a
            q = a + da * ((w[0] * db[1] - w[1] * db[0]) / den)
            for f in np.linspace(-.2, 1.25, 16):
                for lado in (-1.2, -.6, 0, .6, 1.2):
                    v = q - (a + b) / 2
                    l = np.linalg.norm(v)
                    c = (a + b) / 2 + v * f + (np.array([-v[1], v[0]]) / l * lado if l > .1 else 0)
                    t = np.linspace(0, 1, 9)[:, None]
                    cands.append((1 - t) ** 2 * a + 2 * t * (1 - t) * c + t * t * b)
                    cands.append(np.array([a, c, b]))
        for g in cands:
            e = 0.0
            for x, z in densifica(g, .4):
                c = self.classe(x, z)
                e += (12 if c in (0, 2) else 0) + (15 if self.tem(x, z) else 0)
            e += comp(g) * .3
            if e < custo:
                melhor, custo = g, e
        return melhor

    # --- Portas, vitrines e meio-fio ---------------------------------------------------------------
    def linha_livre(self, a, b, pula):
        L = np.linalg.norm(b - a)
        for s in np.arange(pula, L, .3):  # da porta pra fora: a parede dela mesma não conta
            x, z = b + (a - b) * (s / max(L, .01))
            if self.tem(x, z) or self.classe(x, z) in (0, 2):
                return False
        return True

    def montar_portas(self):
        cal = [(k, densifica(p["pts"], 1.0)) for k, p in enumerate(self.passeios) if p["tipo"] == 0]
        cands = []
        for i in self.itens:
            co, si = math.cos(i["rot"]), math.sin(i["rot"])
            em_ = lambda px, pz: np.array([i["x"] + i["esc"] * (px * co + pz * si), i["z"] + i["esc"] * (-px * si + pz * co)])
            if i["tipo"].startswith("loja_toldo"):
                cands.append((em_(1.6, 3.9), em_(1.6, 5.4), "loja", em_(-1.3, 5.0), em_(-1.3, 3.6)))
            elif i["tipo"].startswith(("predio", "torre", "casa")):
                f = self.m.formas.get(i["tipo"], [])
                z1 = max([q[4] for q in f if q[0] == "b" and q[1] < .3 and q[3] > -.3 and q[-1] > 1.8] or [0])
                if z1 > 0:
                    cands.append((em_(0, z1 + .1), em_(0, z1 + 1.4), "casa" if i["tipo"].startswith("casa") else "predio", None, None))
        for l in self.d["lugares"]:
            if l["nome"] in ("shopping", "mercado", "restaurante", "bigode", "igreja", "farmacia"):
                e = np.array(l["entrada"], float)
                cands.append((e, e, l["nome"], None, None))
        for porta, frente, tipo, vit, olha in cands:
            melhor = None
            for k, p in cal:
                d = np.linalg.norm(p - frente, axis=1)
                j = int(d.argmin())
                lim = 26 if tipo in ("shopping", "mercado", "restaurante", "bigode", "igreja") else 9
                if d[j] < lim and (melhor is None or d[j] < melhor[0]) and self.linha_livre(p[j], porta, 1.6 if tipo not in ("shopping", "mercado", "restaurante", "bigode", "igreja") else 5.0):
                    melhor = (float(d[j]), k, comp(p[:j + 1]) if j else 0.0)
            if melhor:
                q = dict(p=porta, passeio=melhor[1], s=melhor[2], tipo=tipo)
                if vit is not None and not self.tem(*vit):
                    q["vitrine"] = [*vit, math.atan2(-(olha - vit)[0], -(olha - vit)[1])]
                self.portas.append(q)

    def montar_vagas(self):
        """Carros parados junto do meio-fio das avenidas largas (a faixa que anda fica no meio da pista)."""
        for t in self.trechos:
            if t["dentro"] or t["larg"] < 14 or t["tipo"] != "avenida":
                continue
            s0, s1 = t["corte"]
            for lado in (1, -1):
                s = s0 + 7
                while s < s1 - 7:
                    q, d = em(t["pts"], s), em(t["pts"], s + .5) - em(t["pts"], s - .5)
                    d = d / np.linalg.norm(d) * lado
                    c = q + direita(d) * (t["larg"] / 2 - 1.05)
                    if all(self.classe(*(c + d * f + direita(d) * g)) == 2 for f in (-1.9, 0, 1.9) for g in (-.7, .7)):
                        self.vagas.append([*c, math.atan2(-d[0], -d[1])])
                    s += 5.2

    # --- Conferir e gravar -----------------------------------------------------------------------------
    def conferir(self):
        erros = collections.Counter()
        for nome, l in (("faixa", self.faixas), ("ligacao", self.ligacoes)):
            for i, f in enumerate(l):
                p = densifica(f["pts"], .8)
                n = np.array([direita(rumo(p[max(k - 1, 0):k + 2][[0, -1]])) for k in range(len(p))])
                fora = sum(self.classe(*(q + v * w)) != 2 for q, v in zip(p, n) for w in (-.75, .75) if self._dentro(*q) and abs(q[0]) < 496 and q[1] < 836)
                f["fora"] = fora
                if fora:
                    erros[nome] += 1
        print("fora do asfalto:", dict(erros), [(i, l["fora"], np.round(l["pts"][0]).tolist(), l["volta"]) for i, l in enumerate(self.ligacoes) if l["fora"] > 1][:30])
        print("faixas fora:", [(i, f["fora"], f["rua"], np.round(f["pts"][0]).tolist()) for i, f in enumerate(self.faixas) if f["fora"] > 1][:20])
        sem_saida = [i for i in range(len(self.faixas)) if not any(l["de"] == i for l in self.ligacoes)]
        sem_chegada = [i for i in range(len(self.faixas)) if not any(l["para"] == i for l in self.ligacoes)]
        print("faixas sem saída:", sem_saida, "sem chegada:", sem_chegada)

    def gravar(self):
        r = lambda p: [[round(float(x), 2), round(float(z), 2)] for x, z in p]
        s = {"_doc": "Gerado por fontes_dados/vias_cidade.py: não edite à mão. Metros no espaço do .glb da cidade (x, z).",
             "faixas": [{"pts": r(f["pts"]), "m": round(f["m"], 2), "vel": f["vel"], "rua": f["rua"], "roda": int(f["roda"])} for f in self.faixas],
             "ligacoes": [{"de": l["de"], "para": l["para"], "pts": r(l["pts"]), "m": round(l["m"], 2), "giro": round(l["giro"], 2), "borda": int(l["borda"] and l["volta"]), "contra": l["contra"]} for l in self.ligacoes],
             "nos_pe": r(self.nos_pe),
             "passeios": [{"a": p["a"], "b": p["b"], "pts": r(p["pts"]), "m": round(p["m"], 2), "tipo": p["tipo"], **({"faixas": p["faixas"], "ponta": p["ponta"]} if p["tipo"] == 2 else {}), **({"ys": p["ys"]} if "ys" in p else {})} for p in self.passeios],
             "portas": [{"p": [round(float(x), 2) for x in p["p"]], "passeio": p["passeio"], "s": round(p["s"], 1), "tipo": p["tipo"], **({"vitrine": [round(float(x), 2) for x in p["vitrine"]]} if "vitrine" in p else {})} for p in self.portas],
             "areia": self.grade_da_areia(),
             "pontos": {t: [[round(i["x"], 2), round(i["z"], 2), round(i["rot"], 3)] for i in self.itens if i["tipo"] == t] for t in ("guarda_sol", "quiosque_orla", "quadra_volei", "posto_salva_vidas", "banco_praca")},
             "vagas": [[round(float(x), 2) for x in v] for v in self.vagas]}
        open(SAIDA, "w").write(json.dumps(s, ensure_ascii=False, separators=(",", ":")) + "\n")
        print("faixas", len(s["faixas"]), "ligações", len(s["ligacoes"]), "passeios", len(s["passeios"]), "portas", collections.Counter(p["tipo"] for p in s["portas"]), "vagas", len(s["vagas"]))

    def grade_da_areia(self, passo=5.0):
        """Altura da areia (cm) de 5 em 5 m: quem anda ou deita na praia pisa nela sem perguntar pra física."""
        xs, zs = np.arange(-500, 500.1, passo), np.arange(-100, -23.9, passo)
        ys = [[int(round((self.m.em(x, z)[1] if self.classe(x, z) in (1, 3) else -.05) * 100)) for x in np.clip(xs, -499, 499)] for z in zs]
        return {"x0": -500, "z0": -100, "passo": passo, "l": len(xs), "ys": sum(ys, [])}

    def desenhar(self, arq):
        e = 4
        cor = np.array([[60, 90, 140], [230, 215, 170], [90, 90, 95], [190, 190, 190], [160, 160, 170], [120, 170, 110], [150, 130, 110], [140, 140, 130], [80, 130, 180]], np.uint8)
        im = Image.fromarray(cor[np.clip(self.m.classe, 0, 8)])
        ob = np.array(im); ob[self.obst] = [70, 60, 60]
        im = Image.fromarray(ob)
        d = ImageDraw.Draw(im)
        f = lambda p: [((x - A.X0) * e, (z - A.Z0) * e) for x, z in p]
        for l in self.ligacoes:
            d.line(f(l["pts"]), fill=(255, 160, 60) if not l["fora"] else (255, 0, 0), width=1)
        for l in self.faixas:
            d.line(f(l["pts"]), fill=(255, 235, 80), width=2)
            x, z = f(l["pts"])[-1]; d.ellipse([x - 3, z - 3, x + 3, z + 3], fill=(255, 0, 0))
        for p in self.passeios:
            d.line(f(p["pts"]), fill=[(30, 110, 255), (0, 200, 200), (255, 0, 255), (200, 60, 0)][p["tipo"]], width=2)
        for p in self.portas:
            x, z = f([p["p"]])[0]; d.rectangle([x - 3, z - 3, x + 3, z + 3], fill=(0, 255, 0))
        for v in self.vagas:
            x, z = f([v[:2]])[0]; d.rectangle([x - 2, z - 2, x + 2, z + 2], fill=(255, 255, 255))
        im.save(arq)


if __name__ == "__main__":
    v = Vias()
    v.montar_faixas(); v.montar_ligacoes(); v.montar_passeios(); v.montar_orla(); v.podar(); v.montar_portas(); v.montar_vagas(); v.conferir(); v.gravar()
    if len(sys.argv) > 1:
        v.desenhar(sys.argv[1])
