"""O que os geradores de ramo de varejo (geek.py, roupas.py) têm em comum: catálogo, móveis, plantas e textos num arquivo só.

    r = Ramo("geek", nivel=4)
    r.tipo("manga", "livro", "livros", ("Mangá", "Manga", "Manga"), ("...", "...", "..."), cap=7)
    r.prod(...); r.movel(...); r.expositor(...); r.plantas = [...]
    r.gravar(...)

Escreve data/varejo/<ramo>.json, data/varejo/moveis_<ramo>.json, data/layouts/<ramo>.json e data/textos/<ramo>_<idioma>.json.
A forma dos dados é a de esportes.py / esportes_loja.py (é lá que cada campo está explicado). Texto: (pt, en, es).
"""
import niveis
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IDIOMAS = ("ptbr", "en", "es")
FATIAS = [(40, 0.58), (100, 0.62), (200, 0.66), (400, 0.69), (10 ** 9, 0.72)]  # quanto o lojista paga da etiqueta
LOTES_TERRENO = [([-4.5, 4.5], [-4, 7]), ([-5.5, 5.5], [-5, 7]), ([-7.5, 7.5], [-6, 7])]

ESPORTES = json.load(open(os.path.join(RAIZ, "data", "varejo", "moveis_esportes.json"), encoding="utf-8"))["pecas"]
GERAL = json.load(open(os.path.join(RAIZ, "data", "construcao.json"), encoding="utf-8"))["pecas"]
# móveis do esporte com a faixa colorida: na planta do ramo novo eles já vêm na cor da casa
VESTE = ["gondola", "arara", "painel_camisas", "expositor_ganchos", "vitrine_vidro", "manequim", "mesa_dobrados", "caixote_ofertas", "estante_estoque", "parede_calcados",
         "caixa_expresso", "provador", "espelho_loja", "placa_setor", "banco_prova", "medidor_pe", "ilha_exposicao", "bancada_servico"]


def grade(cols, linhas, z=0.0, giro=0):
    """Vagas em colunas e linhas; z pode ser um por linha."""
    zs = z if isinstance(z, (list, tuple)) else [z] * len(linhas)
    return [[round(x, 3), round(y, 3), q, giro] for y, q in zip(linhas, zs) for x in cols]


def espalhar(n, largura):
    p = largura / n
    return [-largura / 2 + p * (i + .5) for i in range(n)]


def linhas(d, recuo):
    return ",\n".join("%s%s: %s" % (recuo, json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in d.items())


class Ramo:
    def __init__(self, id_, lotes, acabamento=None):
        self.acabamento = acabamento  # {componente: "tinta/pitaya"} dos móveis emprestados
        self.id, self.lotes = id_, lotes  # lotes: onde -> de quantos em quantos o fornecedor vende
        self.pintura = self.piso = id_  # parede e chão de fábrica (parede_<id>, piso_<id>); ramo sem os próprios aponta pra outros
        self.T, self.P, self.M, self.niveis, self.textos = {}, {}, {}, {}, {}
        self.setores, self.fornecedores, self.perfis, self.marcas = {}, {}, {}, {}

    # --- textos ---
    def texto(self, chave, tres):
        assert len(tres) == 3, chave
        assert chave not in self.textos, chave
        self.textos[chave] = tres

    # --- catálogo ---
    def tipo(self, id_, onde, categoria, nome=None, desc=None, tam="unico", prova="", vol=1, cap=6, **k):
        """nome/desc None: o tipo já existe em outro ramo (mesmo modelo e mesmo texto)."""
        self.T[id_] = {"onde": onde, "categoria": categoria, "grade": tam, "vol": vol, "cap": cap, **({"prova": prova} if prova else {}), **k}
        if nome:
            self.texto("vtipo_" + id_, nome)
            self.texto("vdesc_" + id_, desc)

    def prod(self, id_, nome, tp, marca, setor, nivel, qual, preco, cores, tags, publico="adulto", peso=3, **k):
        assert id_ not in self.P, id_
        custo = round(preco * next(f for ate, f in FATIAS if preco < ate))
        self.P[id_] = {"nome": nome, "tipo": tp, "marca": marca, "setor": setor, "nivel": nivel, "qual": qual, "custo": custo, "preco": preco,
                       "cores": [c.split("/") for c in cores.split()], "tags": tags.split(), "publico": publico, "peso": peso, **k,
                       "lote": 1 if custo >= 250 else self.lotes[self.T[tp]["onde"]]}

    def setor(self, id_, nivel, preco, cor, nome):
        self.setores[id_] = {"nivel": nivel, "preco": preco, "cor": cor}
        self.texto("setor_" + id_, nome)

    def perfil(self, id_, nome, dica, **k):
        self.perfis[id_] = k
        if nome:
            self.texto("vperfil_" + id_, nome)
            self.texto("vperfil_dica_" + id_, dica)

    def fornecedor(self, id_, nome, nivel, prazo, mult, minimo, frete, pechincha, cor, marcas):
        self.fornecedores[id_] = {"nome": nome, "nivel": nivel, "prazo": prazo, "mult": mult, "minimo": minimo, "frete": frete, "pechincha": pechincha, "cor": cor,
                                  "marcas": marcas.split() if marcas != "*" else list(self.marcas)}

    # --- móveis ---
    def movel(self, id_, tam, preco, nome, caixa="g", nivel=0, **k):
        self.M[id_] = {"categoria": "loja", "ramos": [self.id], "grupo": "varejo", "movel": True, "bloqueia": True, "tamanho": tam, "preco": preco, "caixa": caixa, **k}
        if nivel:
            self.niveis[id_] = nivel
        self.texto("obj_" + id_, nome)
        self.texto("peca_" + id_, nome)

    def expositor(self, id_, tam, preco, nome, aceita, vagas, arruma, nivel=0, **k):
        ex = {"aceita": aceita, "vagas": vagas, "arruma": arruma}
        for c in ("amostra", "rende", "liquida"):
            if c in k:
                ex[c] = k.pop(c)
        self.movel(id_, tam, preco, nome, nivel=nivel, script="expositor", rotulo="obj_" + id_, pontos={"ponto_uso": [0, 0, round(tam[2] / 2 + .45, 2)]}, expo=ex, **k)

    def enfeite(self, id_, tam, preco, nome, charme=0, caixa="g", parede=0.0, nivel=0, **k):
        """Decoração. parede: altura em que fica pendurado."""
        if parede:
            k.update(na_parede=True, elevar=parede, bloqueia=False)
            caixa = "tv"
        if charme:
            k["charme"] = charme
        self.movel(id_, tam, preco, nome, caixa, nivel, interagivel=False, **k)
        self.M[id_]["grupo"] = "decoracao"

    def letreiro(self, cor, nome):
        i = "letreiro_" + self.id
        self.M[i] = {"categoria": "loja", "tamanho": [5.0, .8, .15], "cor": cor, "script": "letreiro", "interagivel": False, "bloqueia": False}
        self.texto("peca_" + i, nome)

    # --- plantas ---
    def planta(self, n, porta, pecas):
        """A loja montada no terreno `n` (0 a 2): paredes, depósito atrás da parede de z=-1.8, porta, letreiro e os móveis (id, x, z[, giro])."""
        (x0, x1), (z0, _) = LOTES_TERRENO[n]
        p = [{"id": "parede_fundo", "pos": [0, 0, z0 - 1.1]}, {"id": "parede_esquerda", "pos": [x0 - .1, 0, 1]}, {"id": "parede_direita", "pos": [x1 + .1, 0, 1]},
             {"id": "parede_frente_esq", "pos": [-3.6, 0, 7.1]}, {"id": "parede_frente_dir", "pos": [3.6, 0, 7.1]},
             {"id": "parede_frente_verga", "pos": [0, 2.6, 7.1]}, {"id": "letreiro_" + self.id, "pos": [0, 3.0, 7.25]}, {"id": "porta", "pos": [0, 0, 7.0]}]
        x = x0 + .5
        while x < x1:
            p.append({"id": "parede_porta" if abs(x - porta) < .1 else "parede", "pos": [x, 0, -1.8]})
            x += 1
        for id_, x, z, *giro in pecas:
            d = {"id": id_, "pos": [x, .7 if id_ == "caixa_registradora" else 0, z]}
            if giro and giro[0]:
                d["giro"] = giro[0]
            if id_ in VESTE and self.acabamento:
                d["acabamento"] = self.acabamento
            p.append(d)
        self._confere(n, [q for q in p if not q["id"].startswith(("parede", "letreiro", "porta"))])
        return p

    def peca(self, id_):
        return self.M.get(id_) or ESPORTES.get(id_) or GERAL[id_]

    def _confere(self, n, pecas):
        """Avisa de móvel em cima de móvel ou fora do terreno."""
        (x0, x1), (z0, z1) = LOTES_TERRENO[n]
        caixas = []
        for q in pecas:
            c = self.peca(q["id"])
            if not c.get("bloqueia", True) or c.get("em_cima") or c.get("na_parede"):
                continue
            w, _, d = c["tamanho"]
            if q.get("giro", 0) % 180:
                w, d = d, w
            x, _, z = q["pos"]
            b = (x - w / 2, x + w / 2, z - d / 2, z + d / 2, q["id"])
            if b[0] < x0 - .001 or b[1] > x1 + .001 or b[2] < z0 - 1.01 or b[3] > z1 + .001:
                print("  planta %d: %s fora do terreno (%.2f..%.2f, %.2f..%.2f)" % (n, b[4], *b[:4]))
            for a in caixas:
                if min(a[1], b[1]) - max(a[0], b[0]) > .01 and min(a[3], b[3]) - max(a[2], b[2]) > .01:
                    print("  planta %d: %s em cima de %s (%.1f, %.1f)" % (n, b[4], a[4], x, z))
            caixas.append(b)

    # --- gravar ---
    def gravar(self, doc, inicial, grades, numeros, compartilha, plantas, ampliacoes, extra=None):
        for i, p in self.P.items():
            assert p["setor"] in self.setores and p["marca"] in self.marcas, i
            assert any(p["marca"] in f["marcas"] and not f["minimo"] for f in self.fornecedores.values()), i + " sem fornecedor sem mínimo"
        assert not set(self.T) - {p["tipo"] for p in self.P.values()}, set(self.T) - {p["tipo"] for p in self.P.values()}
        d = {"_doc": doc, "inicial": inicial, "grades": grades, "marcas": {k: {"nome": v[0], "cor": v[1]} for k, v in self.marcas.items()}, **(extra or {}),
             "setores": self.setores, "tipos": self.T, "produtos": self.P, "fornecedores": self.fornecedores, "perfis": self.perfis, "numeros": numeros}
        niveis.loja(self.id, d)
        s = []
        for k, v in d.items():
            s.append("  %s: {\n%s\n  }" % (json.dumps(k), linhas(v, "    ")) if isinstance(v, dict) and k not in ("inicial", "numeros")
                     else "  %s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)))
        self._escreve("varejo/%s.json" % self.id, "{\n" + ",\n".join(s) + "\n}\n")
        self._escreve("varejo/moveis_%s.json" % self.id,
                      '{\n  "_doc": "Gerado por fontes_dados/%s.py. Entra no catálogo de móveis (data/construcao.json) quando o jogo carrega. compartilha: móveis de outro ramo que este também usa.",\n'
                      '  "pecas": {\n%s\n  },\n  "niveis": %s,\n  "compartilha": %s\n}\n' % (self.id, linhas(self.M, "    "), json.dumps(niveis.moveis(self.id, self.niveis)), json.dumps(compartilha)))
        L = LOTES_TERRENO
        self._escreve("layouts/%s.json" % self.id, "{\n%s\n}\n" % linhas({
            "_doc": "Loja do ramo %s (fontes_dados/%s.py). plantas: a loja já montada em cada tamanho; as filiais grandes nascem com a delas." % (self.id, self.id),
            "lote": {"x": L[0][0], "z": L[0][1]}, "rua": {"x": [-10.0, 10.0], "z": [7.2, 13.0], "nascer": [0, 0, 11.0]},
            "pintura": self.pintura, "piso": self.piso, "versao": 1, "pecas": plantas[0],
            "ampliacoes": [{"lote": {"x": x, "z": z}, **e} for (x, z), e in zip(L, niveis.ampliacoes(self.id, ampliacoes))], "plantas": plantas}, "  "))
        for k, i in enumerate(IDIOMAS):
            self._escreve("textos/%s_%s.json" % (self.id, i), "{\n%s\n}\n" % linhas({c: v[k] for c, v in self.textos.items()}, "  "))
        print(self.id + ":", len(self.P), "produtos,", len(self.T), "tipos,", len(self.M), "móveis,", len(self.fornecedores), "fornecedores,",
              [len(p) for p in plantas], "peças por planta,", len(self.textos), "textos")

    @staticmethod
    def _escreve(arq, s):
        json.loads(s)
        with open(os.path.join(RAIZ, "data", arq), "w", encoding="utf-8") as f:
            f.write(s)
