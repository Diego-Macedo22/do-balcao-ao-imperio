#!/usr/bin/env python3
"""Modelos da empresa de correios (móveis, pacotes, papelaria e a van), feitos só com código: caixas de quina macia, cilindros
e esferas viram .glb direto daqui, sem Blender.

Uso: python3 fontes_dados/correios_modelos.py   (depois: godot --headless --import)

Material com nome `*_pintura` e `*_detalhe` é o que o jogo tinge (ModeloMercadoria, Forma.tingir, Acabamentos).
Medidas em metros, Y pra cima, frente pro +Z, pé no zero.
"""
import json, math, struct
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent / "assets" / "modelos"
VERDE, VERDE_E, CREME, LARANJA = "#159A8C", "#0E6F66", "#FFF3DC", "#F4793B"
PAPELAO, PAPELAO_E, FITA, MADEIRA, MADEIRA_E = "#C99A63", "#A87A48", "#E8D3A4", "#C08A55", "#8F6038"
# de que é feita a parte ("mttecido:#cor"): aspereza e metal. O desenho de cada uma é do jogo (Materia.DITAS)
FEITO = {"mttinta": (0.32, 0.0), "mtmadeira": (0.62, 0.0), "mtverniz": (0.30, 0.0), "mtmetal": (0.34, 0.85), "mtesmaltado": (0.24, 0.24),
         "mttecido": (0.94, 0.0), "mtcouro": (0.46, 0.0), "mtpedra": (0.55, 0.0), "mtpalha": (0.85, 0.0), "mtborracha": (0.9, 0.0),
         "mttela": (0.10, 0.0), "mtpapelao": (0.92, 0.0)}
METAL, ESCURO, BRANCO, AMARELO = "#AEB6BD", "#2E3440", "#FFFFFF", "#F7C548"


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]


class Malha:
    def __init__(self, nome):
        self.nome, self.nos = nome, {}
        self.no("corpo")

    def no(self, nome, pos=(0, 0, 0)):
        """As formas seguintes entram neste nó (roda, porta, ponteiro: o que se mexe sozinho)."""
        self.atual = self.nos.setdefault(nome, {"pos": pos, "mats": {}})
        return self

    def _por(self, mat, vs, ns, ts, giro, em):
        g = self.atual["mats"].setdefault(mat, ([], [], []))
        base = len(g[0])
        rx, ry, rz = [math.radians(a) for a in giro]

        def r(p):
            x, y, z = p
            y, z = y * math.cos(rx) - z * math.sin(rx), y * math.sin(rx) + z * math.cos(rx)
            x, z = x * math.cos(ry) + z * math.sin(ry), -x * math.sin(ry) + z * math.cos(ry)
            x, y = x * math.cos(rz) - y * math.sin(rz), x * math.sin(rz) + y * math.cos(rz)
            return (x, y, z)
        for v, n in zip(vs, ns):
            p = r(v)
            g[0].append(tuple(p[i] + em[i] for i in range(3)))
            g[1].append(r(n))
        g[2].extend(base + t for t in ts)

    def caixa(self, t, em, cor, q=0.02, giro=(0, 0, 0)):
        """Caixa de `t`, com o centro em `em` e a quina amaciada em `q`."""
        h = [x / 2 for x in t]
        q = min(q, min(h) * 0.9)
        vs, ns, ts = [], [], []
        for eixo in range(3):
            a, b = [(1, 2), (2, 0), (0, 1)][eixo]
            for s in (1, -1):
                k0 = len(vs)
                la = [-h[a], -h[a] + q, h[a] - q, h[a]]
                lb = [-h[b], -h[b] + q, h[b] - q, h[b]]
                for u in la:
                    for v in lb:
                        p = [0, 0, 0]
                        p[eixo], p[a], p[b] = s * h[eixo], u, v
                        d = [max(-(h[i] - q), min(h[i] - q, p[i])) for i in range(3)]
                        n = [p[i] - d[i] for i in range(3)]
                        m = math.sqrt(sum(x * x for x in n)) or 1
                        n = [x / m for x in n]
                        vs.append(tuple(d[i] + n[i] * q for i in range(3)))
                        ns.append(tuple(n))
                for i in range(3):
                    for j in range(3):
                        c = k0 + i * 4 + j
                        f = [c, c + 4, c + 5, c, c + 5, c + 1]
                        ts += f if s > 0 else f[::-1]
        self._por(cor, vs, ns, ts, giro, em)
        return self

    def bloco(self, t, em, cor, giro=(0, 0, 0)):
        """Caixa seca de 12 triângulos: pro que fica escondido ou se repete muito (pés e bandeja das esteiras)."""
        h = [x / 2 for x in t]
        vs, ns, ts = [], [], []
        for eixo in range(3):
            a, b = [(1, 2), (2, 0), (0, 1)][eixo]
            for s in (1, -1):
                k = len(vs)
                for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p, n = [0, 0, 0], [0, 0, 0]
                    p[eixo], p[a], p[b] = s * h[eixo], u * h[a], v * h[b]
                    n[eixo] = s
                    vs.append(tuple(p)); ns.append(tuple(n))
                f = [k, k + 1, k + 2, k, k + 2, k + 3]
                ts += f if s > 0 else f[::-1]
        self._por(cor, vs, ns, ts, giro, em)
        return self

    def tubo(self, r, alt, em, cor, giro=(0, 0, 0), r2=None, lados=16):
        """Cilindro (ou tronco de cone, com `r2` em cima) em pé, com o centro em `em`."""
        r2 = r if r2 is None else r2
        vs, ns, ts = [], [], []
        inc = (r - r2) / alt
        for i in range(lados + 1):
            a = math.tau * i / lados
            c, s = math.cos(a), math.sin(a)
            m = math.sqrt(1 + inc * inc)
            for y, raio in ((-alt / 2, r), (alt / 2, r2)):
                vs.append((c * raio, y, s * raio)); ns.append((c / m, inc / m, s / m))
        for i in range(lados):
            k = i * 2
            ts += [k, k + 1, k + 3, k, k + 3, k + 2]
        for y, raio, s in ((alt / 2, r2, 1), (-alt / 2, r, -1)):
            if raio <= 0.0005:
                continue
            k = len(vs)
            vs.append((0, y, 0)); ns.append((0, s, 0))
            for i in range(lados + 1):
                a = math.tau * i / lados
                vs.append((math.cos(a) * raio, y, math.sin(a) * raio)); ns.append((0, s, 0))
            for i in range(lados):
                ts += [k, k + 2 + i, k + 1 + i] if s > 0 else [k, k + 1 + i, k + 2 + i]
        self._por(cor, vs, ns, ts, giro, em)
        return self

    def bola(self, r, em, cor, esc=(1, 1, 1), giro=(0, 0, 0), lados=14, aneis=9):
        vs, ns, ts = [], [], []
        for j in range(aneis + 1):
            t = math.pi * j / aneis
            for i in range(lados + 1):
                a = math.tau * i / lados
                n = (math.sin(t) * math.cos(a), math.cos(t), math.sin(t) * math.sin(a))
                vs.append(tuple(n[k] * r * esc[k] for k in range(3)))
                m = [n[k] / esc[k] for k in range(3)]
                q = math.sqrt(sum(x * x for x in m))
                ns.append(tuple(x / q for x in m))
        w = lados + 1
        for j in range(aneis):
            for i in range(lados):
                k = j * w + i
                ts += [k, k + 1, k + w + 1, k, k + w + 1, k + w]
        self._por(cor, vs, ns, ts, giro, em)
        return self

    def salvar(self, pasta):
        g = {"asset": {"version": "2.0", "generator": "correios_modelos.py"}, "scene": 0, "scenes": [{"nodes": []}],
             "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": []}
        buf, mats = bytearray(), {}

        def acc(dados, tipo, comp, alvo):
            while len(buf) % 4:
                buf.append(0)
            ini = len(buf)
            buf.extend(dados)
            g["bufferViews"].append({"buffer": 0, "byteOffset": ini, "byteLength": len(dados), "target": alvo})
            n = len(dados) // {("VEC3", 5126): 12, ("SCALAR", 5125): 4}[(tipo, comp)]
            g["accessors"].append({"bufferView": len(g["bufferViews"]) - 1, "componentType": comp, "count": n, "type": tipo})
            return len(g["accessors"]) - 1
        for nome, no in self.nos.items():
            prims = []
            for mat, (vs, ns, ts) in no["mats"].items():
                if mat not in mats:
                    mats[mat] = len(mats)
                    parte, _, cor = mat.rpartition(":")  # "pintura:#fff" ou só a cor
                    vidro = parte.startswith("vidro")
                    pbr = {"baseColorFactor": lin(cor) + [0.45 if vidro else 1.0], "metallicFactor": FEITO.get(parte, (0.75, 0.0))[1], "roughnessFactor": FEITO.get(parte, (0.75, 0.0))[0]}
                    m = {"name": parte if vidro else "%s_%s" % (self.nome, parte or "cor%d" % len(mats)), "pbrMetallicRoughness": pbr}
                    if vidro:
                        m["alphaMode"] = "BLEND"
                    g["materials"].append(m)
                p = acc(b"".join(struct.pack("<3f", *v) for v in vs), "VEC3", 5126, 34962)
                g["accessors"][p]["min"] = [min(v[i] for v in vs) for i in range(3)]
                g["accessors"][p]["max"] = [max(v[i] for v in vs) for i in range(3)]
                n = acc(b"".join(struct.pack("<3f", *v) for v in ns), "VEC3", 5126, 34962)
                t = acc(struct.pack("<%dI" % len(ts), *ts), "SCALAR", 5125, 34963)
                prims.append({"attributes": {"POSITION": p, "NORMAL": n}, "indices": t, "material": mats[mat]})
            if not prims and nome == "corpo":
                continue
            d = {"name": nome, "translation": list(no["pos"])}
            if prims:
                g["meshes"].append({"name": nome, "primitives": prims})
                d["mesh"] = len(g["meshes"]) - 1
            g["nodes"].append(d)
            g["scenes"][0]["nodes"].append(len(g["nodes"]) - 1)
        while len(buf) % 4:
            buf.append(0)
        g["buffers"] = [{"byteLength": len(buf)}]
        j = json.dumps(g, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        alvo = RAIZ / pasta / (self.nome + ".glb")
        alvo.parent.mkdir(parents=True, exist_ok=True)
        alvo.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(j) + 8 + len(buf)) + struct.pack("<I4s", len(j), b"JSON") + j
                         + struct.pack("<I4s", len(buf), b"BIN\0") + bytes(buf))
        print("%-24s %6.1f KB" % (self.nome, alvo.stat().st_size / 1024))


P, D = "pintura:" + BRANCO, "detalhe:" + BRANCO
LOJA, PROD = "loja/correios", "produtos/correios"


def pombo(m, x, y, z, e=1.0, giro=0.0):
    """O Pombo Ligeiro, mascote da casa: gordinho, de boné e com um envelope no bico."""
    def p(dx, dy, dz):
        a = math.radians(giro)
        return (x + (dx * math.cos(a) + dz * math.sin(a)) * e, y + dy * e, z + (-dx * math.sin(a) + dz * math.cos(a)) * e)
    g = (0, giro, 0)
    m.bola(0.20 * e, p(0, 0.24, 0), "#8FA6B8", (1, 1.05, 1.15), g)
    m.bola(0.15 * e, p(0, 0.22, 0.09), "#E9EEF2", (0.95, 1.0, 0.95), g)
    m.bola(0.135 * e, p(0, 0.50, 0.05), "#7E97AB", (1, 1, 1), g)
    m.bola(0.12 * e, p(0, 0.39, 0.04), VERDE, (1.05, 0.5, 1.05), g)
    for s in (-1, 1):
        m.bola(0.035 * e, p(s * 0.066, 0.53, 0.155), BRANCO, (1, 1.15, 0.6), g)
        m.bola(0.018 * e, p(s * 0.064, 0.53, 0.176), ESCURO, (1, 1.2, 0.6), g)
        m.bola(0.12 * e, p(s * 0.19, 0.26, -0.03), "#6D869A", (0.35, 0.9, 1.25), g)
        m.tubo(0.014 * e, 0.09 * e, p(s * 0.07, 0.045, 0.03), LARANJA)
        m.caixa((0.075 * e, 0.018 * e, 0.10 * e), p(s * 0.07, 0.009, 0.055), LARANJA, 0.008 * e, g)
    m.tubo(0.032 * e, 0.075 * e, p(0, 0.485, 0.205), AMARELO, (90, giro, 0), 0.004 * e, 10)
    m.caixa((0.15 * e, 0.10 * e, 0.012 * e), p(0, 0.41, 0.235), CREME, 0.004 * e, (-8, giro, 0))
    m.bola(0.013 * e, p(0, 0.415, 0.243), "#D8433B", (1, 1, 0.5), g, 10, 6)
    m.tubo(0.125 * e, 0.06 * e, p(0, 0.615, 0.03), VERDE, r2=0.115 * e)
    m.bola(0.115 * e, p(0, 0.645, 0.03), VERDE, (1, 0.45, 1), g)
    m.caixa((0.16 * e, 0.014 * e, 0.09 * e), p(0, 0.59, 0.155), VERDE_E, 0.006 * e, (6, giro, 0))
    m.caixa((0.15 * e, 0.05 * e, 0.14 * e), p(0, 0.2, -0.24), "#6D869A", 0.02 * e, (18, giro, 0))


def moveis():
    m = Malha("balcao_postal")  # 2,1 x 0,70 x 0,80; o cliente fica no +Z
    m.caixa((2.1, 0.05, 0.80), (0, 0.675, 0), "madeira:" + MADEIRA, 0.018)
    m.caixa((2.0, 0.58, 0.60), (0, 0.36, -0.02), "pintura:" + VERDE, 0.03)
    m.caixa((2.04, 0.08, 0.64), (0, 0.04, -0.02), "detalhe:" + VERDE_E, 0.02)
    m.caixa((1.96, 0.05, 0.02), (0, 0.57, 0.285), "detalhe:" + VERDE_E, 0.008)
    for x in (-0.66, 0, 0.66):  # três envelopes de enfeite na frente
        m.caixa((0.46, 0.28, 0.03), (x, 0.34, 0.285), CREME, 0.012)
        for s in (-1, 1):
            m.caixa((0.27, 0.018, 0.012), (x + s * 0.108, 0.40, 0.303), "#D9C7A4", 0.004, (0, 0, s * 31))
        m.bola(0.032, (x, 0.335, 0.303), "#D8433B", (1, 1, 0.45), lados=12, aneis=6)
    for x in (-0.55, 0.5):  # prateleira de dentro
        m.caixa((0.78, 0.30, 0.02), (x, 0.36, -0.325), "#F0E3C8", 0.006)
    m.salvar(LOJA)

    m = Malha("mesa_embalar")  # 1,9 x 0,76 x 0,85, com rolo de papel e painel atrás
    m.caixa((1.9, 0.055, 0.85), (0, 0.7325, 0), "madeira:" + MADEIRA, 0.018)
    m.caixa((1.05, 0.006, 0.62), (0, 0.762, 0.06), "#5FA79E", 0.002)
    for x in (-0.86, 0.86):
        for z in (-0.35, 0.35):
            m.caixa((0.08, 0.71, 0.08), (x, 0.355, z), "madeira:" + MADEIRA_E, 0.015)
    m.caixa((1.72, 0.035, 0.70), (0, 0.22, 0), "madeira:" + MADEIRA_E, 0.012)
    for i, (x, c) in enumerate(((-0.62, PAPELAO), (-0.38, "#D7AC76"), (-0.14, PAPELAO), (0.1, "#D7AC76"))):  # caixas dobradas em pé
        m.caixa((0.035, 0.34, 0.5), (x, 0.40, 0), c, 0.006, (0, 0, 6 - i * 3))
    m.tubo(0.13, 0.42, (0.55, 0.37, 0), "#CFE6F2", (90, 0, 0))  # rolo de plástico bolha
    m.tubo(0.04, 0.43, (0.55, 0.37, 0), PAPELAO_E, (90, 0, 0), lados=10)
    m.caixa((1.9, 0.62, 0.04), (0, 1.07, -0.40), "pintura:" + VERDE, 0.015)
    m.caixa((1.82, 0.05, 0.14), (0, 1.02, -0.34), "madeira:" + MADEIRA, 0.012)
    for i, c in enumerate(("#4C9F70", "#3D7EA6", "#D9822B", "#8E5BA6", "#C0392B", "#E3B23C")):  # os carimbos na prateleira
        x = -0.72 + i * 0.17
        m.caixa((0.075, 0.035, 0.075), (x, 1.062, -0.34), c, 0.008)
        m.tubo(0.014, 0.07, (x, 1.11, -0.34), MADEIRA_E, lados=10)
        m.bola(0.024, (x, 1.155, -0.34), c, lados=10, aneis=6)
    for i, c in enumerate((LARANJA, FITA, VERDE)):  # rolos de fita no gancho
        m.tubo(0.065, 0.045, (0.42 + i * 0.17, 1.24, -0.355), c, (90, 0, 0))
        m.tubo(0.035, 0.05, (0.42 + i * 0.17, 1.24, -0.355), VERDE_E, (90, 0, 0), lados=12)
    m.salvar(LOJA)

    m = Malha("gaiola_postal")  # carrinho-gaiola: 0,95 x 1,45 x 0,75, frente aberta, placa em cima
    for x in (-0.44, 0.44):
        for z in (-0.34, 0.34):
            m.caixa((0.04, 1.18, 0.04), (x, 0.72, z), "metal:" + METAL, 0.012)
            m.tubo(0.055, 0.04, (x, 0.055, z), ESCURO, (0, 0, 90), lados=12)
    m.caixa((0.93, 0.05, 0.73), (0, 0.14, 0), "pintura:" + VERDE, 0.015)
    for y in (0.42, 0.66, 0.90, 1.14):
        m.caixa((0.88, 0.018, 0.018), (0, y, -0.345), "metal:" + METAL, 0.006)
        for x in (-0.445, 0.445):
            m.caixa((0.018, 0.018, 0.68), (x, y, 0), "metal:" + METAL, 0.006)
    for x in (-0.27, -0.09, 0.09, 0.27):
        m.caixa((0.016, 1.12, 0.016), (x, 0.72, -0.345), "metal:" + METAL, 0.005)
    for x in (-0.445, 0.445):
        for z in (-0.13, 0.1):
            m.caixa((0.016, 1.12, 0.016), (x, 0.72, z), "metal:" + METAL, 0.005)
    m.caixa((0.90, 0.045, 0.045), (0, 1.29, 0.34), "metal:" + METAL, 0.012)
    m.caixa((0.90, 0.045, 0.045), (0, 1.29, -0.34), "metal:" + METAL, 0.012)
    m.caixa((0.90, 0.13, 0.035), (0, 0.23, 0.35), "pintura:" + VERDE, 0.012)
    m.salvar(LOJA)

    m = Malha("estante_retirada")  # 1,9 x 1,62 x 0,46: 3 andares de 4 vãos
    for x in (-0.93, -0.465, 0, 0.465, 0.93):
        m.caixa((0.035, 1.58, 0.44), (x, 0.80, 0), "madeira:" + MADEIRA, 0.01)
    for y in (0.08, 0.58, 1.08):
        m.caixa((1.89, 0.035, 0.44), (0, y, 0), "madeira:" + MADEIRA, 0.01)
        m.caixa((1.89, 0.075, 0.02), (0, y - 0.012, 0.225), "pintura:" + VERDE, 0.006)
    m.caixa((1.92, 0.05, 0.47), (0, 1.60, 0), "pintura:" + VERDE, 0.015)
    m.caixa((1.88, 1.52, 0.02), (0, 0.82, -0.215), CREME, 0.006)
    m.salvar(LOJA)

    m = Malha("balanca_postal")  # vai em cima do balcão: 0,42 x 0,34 x 0,40
    m.caixa((0.40, 0.07, 0.36), (0, 0.045, 0), "pintura:" + VERDE, 0.02)
    m.tubo(0.05, 0.05, (0, 0.10, 0.02), METAL, lados=12)
    m.caixa((0.38, 0.022, 0.30), (0, 0.135, 0.02), "metal:" + "#D5DBE0", 0.01)
    m.caixa((0.05, 0.20, 0.03), (0, 0.17, -0.17), "metal:" + METAL, 0.01)
    m.caixa((0.24, 0.12, 0.05), (0, 0.29, -0.17), ESCURO, 0.018, (-12, 0, 0))
    m.salvar(LOJA)

    m = Malha("pombo_ligeiro")  # a estátua do mascote na entrada
    m.tubo(0.30, 0.10, (0, 0.05, 0), "pintura:" + VERDE)
    m.tubo(0.27, 0.05, (0, 0.12, 0), "detalhe:" + CREME)
    pombo(m, 0, 0.145, 0, 1.35)
    m.salvar(LOJA)

    m = Malha("mapa_rotas")  # quadro de parede: 1,5 x 1,0, o mapa inventado com as rotas
    m.caixa((1.5, 1.0, 0.05), (0, 0.5, 0), "madeira:" + MADEIRA_E, 0.015)
    m.caixa((1.38, 0.88, 0.02), (0, 0.5, 0.025), "#BFE3EE", 0.004)
    for x, y, a, b, g in ((-0.25, 0.52, 0.62, 0.50, 12), (0.18, 0.60, 0.42, 0.36, -20), (0.42, 0.30, 0.20, 0.13, 25), (-0.5, 0.78, 0.22, 0.12, 0)):
        m.caixa((a, b, 0.012), (x, y, 0.036), "#9CCB86", 0.005, (0, 0, g))
    pts = [(-0.38, 0.42, VERDE), (-0.12, 0.66, "#3D7EA6"), (-0.48, 0.64, "#D9822B"), (0.2, 0.62, "#8E5BA6"), (0.42, 0.30, "#C0392B")]
    for x, y, c in pts[1:]:
        dx, dy = x - pts[0][0], y - pts[0][1]
        m.caixa((math.hypot(dx, dy), 0.012, 0.006), ((x + pts[0][0]) / 2, (y + pts[0][1]) / 2, 0.046), "#FFFFFF", 0.002, (0, 0, math.degrees(math.atan2(dy, dx))))
    for x, y, c in pts:
        m.bola(0.032, (x, y, 0.055), c, lados=12, aneis=7)
    m.salvar(LOJA)

    m = Malha("letreiro_correios")
    m.caixa((5.0, 0.72, 0.10), (0, 0.38, 0), "pintura:" + VERDE, 0.03)
    m.caixa((4.8, 0.05, 0.03), (0, 0.10, 0.05), "detalhe:" + CREME, 0.01)
    m.caixa((0.62, 0.40, 0.05), (-2.05, 0.40, 0.055), CREME, 0.015)
    for s in (-1, 1):
        m.caixa((0.37, 0.025, 0.015), (-2.05 + s * 0.147, 0.485, 0.085), "#D9C7A4", 0.005, (0, 0, s * 31))
    m.bola(0.045, (-2.05, 0.39, 0.085), "#D8433B", (1, 1, 0.45), lados=12, aneis=6)
    m.salvar(LOJA)


VP = "pintura:" + VERDE


def _trilho(m, x0, x1, z, pes=True):
    """Um pedaço reto de esteira ao longo do X: duas guardas, a bandeja e os pés. A borracha quem desenha é a RedeEsteiras."""
    c, x = x1 - x0, (x0 + x1) / 2
    for s in (-1, 1):
        m.caixa((c, 0.13, 0.045), (x, 0.585, z + s * 0.226), VP, 0.014)
        m.bloco((c, 0.02, 0.012), (x, 0.60, z + s * 0.251), "detalhe:" + CREME)
    m.bloco((c, 0.10, 0.41), (x, 0.56, z), ESCURO)
    if pes:
        for px in ((x0 + 0.12, x1 - 0.12) if c > 0.7 else (x,)):
            for s in (-1, 1):
                m.bloco((0.05, 0.50, 0.05), (px, 0.26, z + s * 0.19), ESCURO)
                m.bloco((0.09, 0.02, 0.09), (px, 0.01, z + s * 0.19), "metal:" + METAL)
            m.bloco((0.03, 0.03, 0.36), (px, 0.20, z), "metal:" + METAL)


def _mesa_de_bolas(m, lado, cor):
    """O miolo dos cruzamentos: chapa com esferas, por onde a caixa desliza pra qualquer lado. Quatro postes nas quinas."""
    h = lado / 2
    m.caixa((lado - 0.02, 0.10, lado - 0.02), (0, 0.555, 0), VP, 0.02)
    m.bloco((lado - 0.09, 0.012, lado - 0.09), (0, 0.607, 0), ESCURO)
    n = int(round(lado / 0.125)) - 1
    for i in range(n):
        for j in range(n):
            m.bola(0.022, ((i - (n - 1) / 2) * 0.125, 0.607, (j - (n - 1) / 2) * 0.125), "metal:#D5DBE0", (1, 0.8, 1), lados=6, aneis=4)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.caixa((0.07, 0.17, 0.07), (sx * (h - 0.035), 0.60, sz * (h - 0.035)), cor, 0.02)
            m.bloco((0.05, 0.50, 0.05), (sx * (h - 0.06), 0.26, sz * (h - 0.06)), ESCURO)
            m.bloco((0.09, 0.02, 0.09), (sx * (h - 0.06), 0.01, sz * (h - 0.06)), "metal:" + METAL)


def esteiras():
    for nome, c in (("esteira_reta", 1.0), ("esteira_postal", 2.0)):
        m = Malha(nome)
        _trilho(m, -c / 2, c / 2, 0)
        for s in (-1, 1):  # rolete na ponta: é ele que se vê quando a linha acaba ali
            m.tubo(0.045, 0.41, (s * (c / 2 - 0.045), 0.568, 0), "metal:" + METAL, (90, 0, 0), lados=8)
        if c > 1.5:
            m.caixa((0.24, 0.17, 0.10), (0.1, 0.40, 0.23), LARANJA, 0.025)
            m.bola(0.022, (0.16, 0.42, 0.285), "#7BE07B", lados=8, aneis=5)
        m.salvar(LOJA)

    m = Malha("esteira_curva")  # vem do -X e sai pro +Z; o centro da curva é a quina (-0,5, +0,5)
    n = 6
    for i in range(n):
        a = -math.pi / 2 + (i + 0.5) * math.pi / 2 / n
        g = math.degrees(-a) - 90
        for r, e in ((0.726, 0.045), (0.274, 0.045)):
            c = 2 * r * math.tan(math.pi / 4 / n) + (0.012 if r > 0.5 else 0.004)
            m.caixa((c, 0.13, e), (-0.5 + r * math.cos(a), 0.585, 0.5 + r * math.sin(a)), VP, 0.012, (0, g, 0))
        c = 2 * 0.70 * math.tan(math.pi / 4 / n)
        m.bloco((c, 0.10, 0.44), (-0.5 + 0.49 * math.cos(a), 0.558, 0.5 + 0.49 * math.sin(a)), ESCURO, (0, g, 0))
        c = 2 * 0.75 * math.tan(math.pi / 4 / n) + 0.005
        m.bloco((c, 0.02, 0.012), (-0.5 + 0.751 * math.cos(a), 0.60, 0.5 + 0.751 * math.sin(a)), "detalhe:" + CREME, (0, g, 0))
    for a in (-80, -45, -10):
        for r in (0.69, 0.32):
            x, z = -0.5 + r * math.cos(math.radians(a)), 0.5 + r * math.sin(math.radians(a))
            m.bloco((0.05, 0.50, 0.05), (x, 0.26, z), ESCURO)
            m.bloco((0.09, 0.02, 0.09), (x, 0.01, z), "metal:" + METAL)
    m.salvar(LOJA)

    m = Malha("esteira_entrada")  # boca de carregar: costas altas, abas abertas e a luzinha no poste
    _trilho(m, -0.5, 0.5, 0)
    m.caixa((0.05, 0.30, 0.50), (-0.475, 0.72, 0), AMARELO, 0.02)
    for s in (-1, 1):
        m.caixa((0.46, 0.13, 0.025), (-0.25, 0.70, s * 0.262), AMARELO, 0.010, (s * 24, 0, 0))
        m.bloco((0.06, 0.05, 0.012), (-0.30 + 0.12, 0.70, s * 0.276), ESCURO, (s * 24, 0, 0))
        m.bloco((0.06, 0.05, 0.012), (-0.30 - 0.02, 0.70, s * 0.276), ESCURO, (s * 24, 0, 0))
    m.tubo(0.016, 0.10, (-0.42, 0.80, 0), ESCURO, lados=8)
    m.tubo(0.045, 0.41, (0.455, 0.568, 0), "metal:" + METAL, (90, 0, 0), lados=8)
    m.salvar(LOJA)

    m = Malha("esteira_saida")  # o portãozinho que solta na gaiola, na estante ou na mesa da frente
    _trilho(m, -0.25, 0.10, 0)
    m.caixa((0.20, 0.022, 0.40), (0.17, 0.585, 0), LARANJA, 0.008, (0, 0, -16))
    for s in (-1, 1):
        m.caixa((0.05, 0.30, 0.05), (0.12, 0.66, s * 0.235), LARANJA, 0.015)
        m.caixa((0.18, 0.09, 0.022), (0.19, 0.60, s * 0.215), LARANJA, 0.008, (0, 0, -16))
    for k in range(3):
        m.bloco((0.012, 0.05, 0.006), (0.147, 0.58 + k * 0.08, 0.235), CREME)
    m.salvar(LOJA)

    m = Malha("esteira_juncao")  # três entram, uma sai: a saída (+X) tem o lábio laranja
    _mesa_de_bolas(m, 0.5, LARANJA)
    m.caixa((0.03, 0.05, 0.34), (0.236, 0.585, 0), CREME, 0.01)
    m.salvar(LOJA)

    m = Malha("esteira_desvio")  # uma entra, três saem: a caixa de comando com a alavanca fica na quina
    _mesa_de_bolas(m, 0.5, AMARELO)
    m.caixa((0.03, 0.05, 0.34), (-0.236, 0.585, 0), CREME, 0.01)
    m.caixa((0.13, 0.12, 0.10), (-0.18, 0.40, 0.20), ESCURO, 0.02)
    m.tubo(0.012, 0.26, (-0.215, 0.78, 0.215), "metal:" + METAL, lados=6)
    m.bola(0.035, (-0.215, 0.92, 0.215), "#D8433B", lados=10, aneis=6)
    m.salvar(LOJA)

    m = Malha("esteira_triagem")  # a mesa grande: uma entra, três saem, o sinaleiro na quina e a bandeja das duvidosas
    _mesa_de_bolas(m, 1.0, AMARELO)
    m.caixa((0.03, 0.05, 0.40), (-0.485, 0.585, 0), CREME, 0.01)
    m.tubo(0.022, 0.42, (-0.462, 0.86, 0.462), ESCURO, lados=8)  # o poste do sinaleiro, na quina de quem trabalha
    m.tubo(0.055, 0.05, (-0.462, 1.08, 0.462), "metal:" + METAL, lados=10)
    m.caixa((0.02, 0.15, 0.24), (-0.462, 0.93, 0.33), CREME, 0.008)
    for k in range(3):
        m.bloco((0.024, 0.018, 0.17 - 0.03 * k), (-0.462, 0.965 - k * 0.035, 0.33), VP)
    m.caixa((0.40, 0.05, 0.36), (-0.22, 0.30, 0.0), LARANJA, 0.014)  # a bandeja, embaixo do tampo
    for s in (-1, 1):
        m.caixa((0.40, 0.12, 0.022), (-0.22, 0.36, s * 0.18), LARANJA, 0.008)
    m.salvar(LOJA)

    m = Malha("esteira_auto")  # o desviador que lê o carimbo: dois olhos de lente num pescoço, porque alguém tinha de vigiar
    _mesa_de_bolas(m, 0.5, "#7FA287")
    m.caixa((0.03, 0.05, 0.34), (-0.236, 0.585, 0), CREME, 0.01)
    m.tubo(0.022, 0.52, (-0.215, 0.88, -0.215), ESCURO, lados=8)
    m.caixa((0.30, 0.05, 0.05), (-0.12, 1.14, -0.15), ESCURO, 0.012, (0, -34, 0))
    m.caixa((0.17, 0.12, 0.24), (0.0, 1.10, 0.0), VP, 0.03)
    for s in (-1, 1):
        m.tubo(0.044, 0.05, (0.0, 1.03, s * 0.058), "metal:" + METAL, lados=12)
        m.bola(0.034, (0.0, 1.012, s * 0.058), "#2F6F7E", (1, 0.5, 1), lados=12, aneis=6)
        m.caixa((0.012, 0.018, 0.07), (0.09, 1.165, s * 0.055), ESCURO, 0.004, (s * 14, 0, 0))
    m.tubo(0.008, 0.10, (0.0, 1.20, 0.0), "metal:" + METAL, lados=6)
    m.bola(0.02, (0.0, 1.26, 0.0), "#D8433B", lados=8, aneis=6)
    m.salvar(LOJA)

    m = Malha("esteira_serpentina")  # três voltas num quadrado: a fila de espera da linha
    m.bloco((1.44, 0.10, 1.44), (0, 0.555, 0), ESCURO)
    for s in (-1, 1):
        m.caixa((1.5, 0.13, 0.045), (0, 0.585, s * 0.727), VP, 0.014)
        m.bloco((1.5, 0.02, 0.012), (0, 0.60, s * 0.751), "detalhe:" + CREME)
        m.caixa((0.045, 0.13, 1.0), (s * 0.727, 0.585, s * -0.25), VP, 0.014)  # do lado da boca fica aberto
        m.caixa((1.2, 0.12, 0.05), (s * 0.13, 0.60, s * 0.25), LARANJA, 0.02)
    for x in (-0.66, 0, 0.66):
        for z in (-0.66, 0.66):
            m.bloco((0.05, 0.50, 0.05), (x, 0.26, z), ESCURO)
            m.bloco((0.09, 0.02, 0.09), (x, 0.01, z), "metal:" + METAL)
    for z in (-0.66, 0.66):
        m.bloco((1.36, 0.04, 0.03), (0, 0.18, z), "metal:" + METAL)
    m.salvar(LOJA)

    m = Malha("esteira_passagem")  # duas torres e um alçapão: a caixa passa por baixo do piso e a gente por cima
    for s in (-1, 1):
        x = s * 0.79
        m.caixa((0.42, 0.56, 0.50), (x, 0.28, 0), VP, 0.025)
        for k in (-1, 1):
            m.caixa((0.42, 0.44, 0.045), (x, 0.78, k * 0.226), VP, 0.014)
            m.bloco((0.42, 0.02, 0.012), (x, 0.60, k * 0.251), "detalhe:" + CREME)
        m.caixa((0.045, 0.44, 0.48), (s * 0.602, 0.78, 0), VP, 0.014)
        m.caixa((0.44, 0.045, 0.50), (x, 1.0, 0), AMARELO, 0.02)
        m.bloco((0.34, 0.012, 0.40), (x + s * 0.02, 0.575, 0), ESCURO)
        for k in range(5):  # as tirinhas de borracha da boca
            m.bloco((0.008, 0.13 if k % 2 else 0.16, 0.074), (x + s * 0.17, 0.90, -0.16 + k * 0.08), "#4A5560")
        m.bloco((0.07, 0.014, 0.50), (s * 0.54, 0.007, 0), AMARELO)
        for k in range(3):
            m.bloco((0.072, 0.0145, 0.07), (s * 0.54, 0.0075, -0.16 + k * 0.16), ESCURO)
    m.bloco((1.02, 0.010, 0.46), (0, 0.005, 0), "metal:#8D979F")
    for k in range(4):
        m.bloco((0.02, 0.013, 0.40), (-0.36 + k * 0.24, 0.0065, 0), "metal:#6F7980")
    m.salvar(LOJA)


def van(nome, comp, alt, larg, cab, c1=VERDE, c2=VERDE_E, faixa=LARANJA, postal=True):
    """Anda pro +X. As rodas (roda0..3) giram e as duas folhas de trás (porta_e, porta_d) abrem: são nós soltos. O baú é oco, com
    piso, paredes e luz, porque a carga aparece lá dentro. O motorista vai do lado esquerdo (-Z). Medidas que o jogo usa: data/veiculos_carga.json."""
    m = Malha(nome)
    c1, c2, faixa = ("mttinta:" + x if ":" not in x else x for x in (c1, c2, faixa))
    x0, x1 = -comp / 2, comp / 2
    bau = comp - cab
    cx, xb = x0 + bau / 2, x0 + bau  # meio do baú e a parede da cabine
    w = larg / 2
    piso, topo = 0.56, 0.56 + alt
    m.caixa((comp - 0.16, 0.16, larg - 0.34), (0, 0.42, 0), ESCURO, 0.03)
    m.caixa((bau, 0.08, larg), (cx, piso - 0.04, 0), c2, 0.02)
    m.caixa((bau - 0.08, 0.012, larg - 0.14), (cx, piso + 0.004, 0), "mtmadeira:#B98A55", 0.004)  # piso de madeira
    for k in range(4):
        m.bloco((bau - 0.12, 0.006, 0.012), (cx, piso + 0.012, -w * 0.6 + k * w * 0.4), "mtmadeira:#8F6038")
    m.caixa((bau, 0.08, larg), (cx, topo, 0), CREME, 0.03)
    m.caixa((0.06, alt, larg - 0.02), (xb - 0.03, piso + alt / 2, 0), c1, 0.02)
    for s in (-1, 1):
        z = s * (w - 0.03)
        m.caixa((bau, alt, 0.06), (cx, piso + alt / 2, z), c1, 0.02)
        for k in range(int(bau / 0.62)):  # ripas de amarrar, por dentro
            m.bloco((0.05, alt - 0.1, 0.018), (x0 + 0.36 + k * 0.62, piso + alt / 2, s * (w - 0.068)), "mtmetal:" + METAL)
        m.caixa((bau - 0.06, 0.13, 0.02), (cx, piso + 0.18, s * (w + 0.006)), faixa, 0.006)
        m.caixa((bau - 0.06, 0.04, 0.02), (cx, piso + 0.30, s * (w + 0.006)), CREME, 0.006)
        e = min(alt * 0.44, 0.62)
        yl = piso + alt * 0.62
        if postal:  # o envelope da casa
            m.caixa((e * 1.55, e, 0.022), (cx, yl, s * (w + 0.008)), CREME, 0.012)
            for t in (-1, 1):
                m.caixa((e * 0.89, 0.03, 0.012), (cx + t * e * 0.37, yl + e * 0.22, s * (w + 0.022)), "#D9C7A4", 0.004, (0, 0, t * s * 0 + t * 31))
            m.bola(0.07, (cx, yl - 0.03, s * (w + 0.02)), "#D8433B", (1, 1, 0.4), lados=12, aneis=6)
        else:  # uma caixa sorrindo
            m.caixa((e * 1.1, e, 0.022), (cx, yl, s * (w + 0.008)), PAPELAO, 0.02)
            m.caixa((e * 1.1, e * 0.16, 0.012), (cx, yl + e * 0.18, s * (w + 0.022)), FITA, 0.004)
            for t in (-1, 1):
                m.bola(0.035, (cx + t * e * 0.2, yl - e * 0.06, s * (w + 0.02)), ESCURO, (1, 1.2, 0.4), lados=10, aneis=6)
                m.caixa((e * 0.16, 0.025, 0.012), (cx + t * e * 0.07, yl - e * 0.25, s * (w + 0.022)), ESCURO, 0.006, (0, 0, t * 22))
    for y in (piso - 0.02, topo - 0.02):  # o batente de trás
        m.caixa((0.06, 0.09, larg), (x0 + 0.01, y, 0), c2, 0.02)
    m.caixa((0.30, 0.03, 0.10), (x0 + 0.2, topo - 0.055, 0), "#FFF2B8", 0.01)  # luz do baú
    # --- cabine
    ct = min(topo - 0.06, 2.12)  # teto da cabine
    cc = xb + cab / 2
    m.caixa((cab - 0.02, 0.10, larg - 0.10), (cc, 0.52, 0), ESCURO, 0.02)  # assoalho
    for s in (-1, 1):
        z = s * (w - 0.05)
        m.caixa((cab - 0.04, 0.60, 0.07), (cc, 0.84, z), c1, 0.03)  # porta
        m.bloco((0.012, 0.52, 0.012), (xb + 0.09, 0.86, s * (w - 0.012)), c2)
        m.bloco((0.012, 0.52, 0.012), (x1 - 0.42, 0.86, s * (w - 0.012)), c2)
        m.caixa((0.14, 0.035, 0.03), (xb + 0.22, 1.02, s * (w - 0.004)), CREME, 0.01)  # maçaneta
        m.caixa((cab - 0.06, 0.13, 0.02), (cc, 0.66, s * (w - 0.012)), faixa, 0.006)
        m.caixa((0.07, ct - 1.10, 0.07), (xb + 0.05, (ct + 1.10) / 2, z), c1, 0.02)
        m.caixa((0.07, ct - 1.06, 0.07), (x1 - 0.17, (ct + 1.10) / 2 - 0.01, z), c1, 0.02, (0, 0, 13))
        m.caixa((cab - 0.36, ct - 1.16, 0.015), (cc - 0.08, (ct + 1.12) / 2, z), "vidro:#BFE6EF", 0.004)
        m.caixa((0.06, 0.26, 0.15), (x1 - 0.12, 1.36, s * (w + 0.13)), ESCURO, 0.03)  # retrovisor
        m.caixa((0.03, 0.03, 0.16), (x1 - 0.14, 1.28, s * (w + 0.05)), ESCURO, 0.01)
    m.caixa((0.15, 0.62, larg - 0.06), (x1 - 0.10, 0.83, 0), c1, 0.06)  # frente
    m.caixa((0.30, 0.10, larg - 0.16), (x1 - 0.24, 1.12, 0), ESCURO, 0.03)  # painel
    m.caixa((0.015, ct - 1.10, larg - 0.18), (x1 - 0.17, (ct + 1.10) / 2, 0), "vidro:#BFE6EF", 0.004, (0, 0, 13))
    m.caixa((cab - 0.20, 0.09, larg - 0.04), (cc - 0.06, ct, 0), CREME, 0.035)
    m.caixa((0.16, 0.20, larg * 0.62), (x1 - 0.36, ct + 0.09, 0), c1, 0.05)  # letreirinho em cima
    m.caixa((0.02, 0.10, larg * 0.50), (x1 - 0.275, ct + 0.09, 0), CREME, 0.006)
    for z in (-w * 0.45, w * 0.45):
        m.caixa((0.40, 0.14, 0.44), (xb + 0.33, 0.72, z), "mtcouro:#6B4A34", 0.05)
        m.caixa((0.12, 0.50, 0.44), (xb + 0.14, 0.99, z), "mtcouro:#6B4A34", 0.05, (0, 0, 6))
    m.caixa((0.02, 0.14, larg * 0.42), (x1 - 0.022, 0.80, 0), ESCURO, 0.006)  # grade
    for y in (0.77, 0.83):
        m.bloco((0.012, 0.012, larg * 0.40), (x1 - 0.008, y, 0), "mtmetal:" + METAL)
    m.caixa((0.16, 0.17, larg + 0.02), (x1 - 0.02, 0.45, 0), CREME, 0.05)
    m.caixa((0.02, 0.10, 0.34), (x1 + 0.062, 0.45, 0), BRANCO, 0.006)
    m.caixa((0.14, 0.14, larg), (x0 + 0.03, 0.43, 0), CREME, 0.04)
    for s in (-1, 1):
        m.tubo(0.10, 0.05, (x1 - 0.02, 0.80, s * (w - 0.20)), "#FFF2B8", (0, 0, 90), lados=16)
        m.caixa((0.03, 0.05, 0.14), (x1 - 0.022, 0.64, s * (w - 0.20)), faixa, 0.01)
        m.caixa((0.035, 0.09, 0.16), (x0 - 0.045, 0.44, s * (w - 0.16)), "#D8433B", 0.01)
    r = 0.34
    xr = (x0 + 0.78, x1 - 0.62)
    for s in (-1, 1):  # para-lamas
        for x in xr:
            m.caixa((0.86, 0.09, 0.14), (x, 0.74, s * (w - 0.02)), c2, 0.035)
            for t in (-1, 1):
                m.caixa((0.09, 0.26, 0.14), (x + t * 0.40, 0.62, s * (w - 0.02)), c2, 0.03, (0, 0, t * 12))
    for s in (-1, 1):  # folhas da traseira: a dobradiça é a origem do nó
        m.no("porta_e" if s < 0 else "porta_d", (x0 - 0.01, piso, s * (w - 0.02)))
        m.caixa((0.05, alt - 0.06, w - 0.03), (0, alt / 2, -s * (w - 0.02) / 2), c1, 0.02)
        m.caixa((0.02, 0.13, w - 0.06), (-0.028, 0.18, -s * (w - 0.02) / 2), faixa, 0.006)
        m.caixa((0.03, alt * 0.62, 0.035), (-0.035, alt * 0.5, -s * (w - 0.13)), "mtmetal:" + METAL, 0.012)
        m.caixa((0.05, 0.05, 0.12), (-0.045, alt * 0.45, -s * (w - 0.16)), "mtmetal:" + METAL, 0.014)
    for i, (x, s) in enumerate(((xr[0], -1), (xr[0], 1), (xr[1], -1), (xr[1], 1))):
        m.no("roda%d" % i, (x, r, s * (w - 0.10)))
        m.tubo(r, 0.24, (0, 0, 0), "mtborracha:#2B2F36", (90, 0, 0), lados=20)
        m.tubo(0.20, 0.02, (0, 0, s * 0.125), CREME, (90, 0, 0), lados=16)
        for k in range(3):
            m.caixa((0.31, 0.055, 0.02), (0, 0, s * 0.138), faixa, 0.006, (0, 0, k * 60))
    m.no("volante", (x1 - 0.40, 1.33, -w * 0.45))  # gira no eixo dele: o jogo inclina
    m.tubo(0.035, 0.03, (0, 0, 0), ESCURO, lados=10)
    for k in range(12):
        a = math.tau * k / 12
        m.caixa((0.032, 0.032, 0.105), (math.cos(a) * 0.17, 0, math.sin(a) * 0.17), ESCURO, 0.012, (0, -math.degrees(a), 0))
    for k in range(3):
        a = math.tau * k / 3 + math.pi
        m.caixa((0.16, 0.018, 0.03), (math.cos(a) * 0.09, 0, math.sin(a) * 0.09), "mtmetal:" + METAL, 0.006, (0, -math.degrees(a), 0))
    m.salvar(LOJA)


# --- Encomendas grandes ------------------------------------------------------------------------------
# Cada uma é um móvel de verdade, do tamanho dele. As partes que desmontam são modelos à parte (parte_*): o jogo põe e tira.

MAD, MAD_E, MAD_C = "#B9763F", "#8A5227", "#D9A066"


def _roda_bici(m, em, r):
    for k in range(28):
        a = math.tau * k / 28
        m.caixa((0.034, 2 * r * math.tan(math.pi / 28) + 0.012, 0.034), (em[0] + math.cos(a) * r, em[1] + math.sin(a) * r, em[2]), "mtborracha:" + ESCURO, 0.012, (0, 0, math.degrees(a)))
    for k in range(4):
        m.bloco((r * 1.9, 0.008, 0.008), em, "mtmetal:" + METAL, (0, 0, k * 45 + 10))
    m.tubo(0.032, 0.07, em, "mtmetal:" + METAL, (90, 0, 0), lados=10)


def volumes():
    m = Malha("coisa_sofa")  # 1,50 x 0,76 x 0,72
    c, c2, c3 = "mttecido:#D9695A", "mttecido:#C2513F", "mttecido:#F0A08C"
    m.caixa((1.42, 0.20, 0.64), (0, 0.21, 0), c2, 0.05)
    m.caixa((1.36, 0.46, 0.20), (0, 0.52, -0.25), c, 0.09, (-9, 0, 0))
    for s in (-1, 1):
        m.caixa((0.19, 0.42, 0.68), (s * 0.655, 0.33, 0.01), c, 0.08)
        m.caixa((0.58, 0.17, 0.52), (s * 0.285, 0.375, 0.06), c3, 0.07)
        m.caixa((0.54, 0.36, 0.15), (s * 0.285, 0.58, -0.14), c3, 0.07, (-12, 0, 0))
        m.bola(0.018, (s * 0.285, 0.59, -0.058), c2, (1, 1, 0.5), lados=10, aneis=6)
        for z in (-0.25, 0.25):
            m.tubo(0.026, 0.12, (s * 0.60, 0.06, z), "mtmadeira:" + MAD_E, r2=0.036, lados=12)
    m.caixa((0.30, 0.28, 0.10), (-0.40, 0.56, 0.02), "mttecido:" + AMARELO, 0.045, (-20, 14, 8))
    m.salvar(PROD)

    m = Malha("coisa_geladeira")  # 0,64 x 1,40 x 0,62, de quina redonda
    c, c2 = "mtesmaltado:#9ED6C6", "mtesmaltado:#7CBBA9"
    m.caixa((0.62, 1.32, 0.54), (0, 0.72, -0.03), c, 0.09)
    m.caixa((0.60, 0.84, 0.09), (0, 0.50, 0.255), c, 0.045)
    m.caixa((0.60, 0.40, 0.09), (0, 1.16, 0.255), c, 0.045)
    m.bloco((0.58, 0.018, 0.05), (0, 0.94, 0.25), c2)
    for y, a in ((0.62, 0.32), (1.12, 0.20)):
        m.caixa((0.035, a, 0.035), (-0.23, y, 0.325), "mtmetal:#DDE3E6", 0.016)
        for t in (-1, 1):
            m.caixa((0.035, 0.03, 0.05), (-0.23, y + t * (a / 2 - 0.03), 0.305), "mtmetal:" + METAL, 0.01)
    m.caixa((0.17, 0.045, 0.012), (0.14, 1.28, 0.302), "mtmetal:#DDE3E6", 0.008)
    for x, y, q in ((0.05, 0.78, "mttinta:#F4793B"), (0.17, 0.72, "mttinta:" + AMARELO), (0.10, 0.62, "mttinta:#D8433B")):  # ímãs
        m.caixa((0.055, 0.055, 0.014), (x, y, 0.304), q, 0.016, (0, 0, x * 90))
    for s in (-1, 1):
        for z in (-0.22, 0.20):
            m.tubo(0.034, 0.07, (s * 0.24, 0.035, z), "mtborracha:" + ESCURO, lados=10)
    m.bloco((0.46, 0.9, 0.02), (0, 0.62, -0.305), "mtborracha:" + ESCURO)
    m.salvar(PROD)

    m = Malha("coisa_mesa")  # só o tampo (1,24 x 0,09 x 0,74): as pernas são parte_perna
    m.caixa((1.24, 0.05, 0.74), (0, 0.065, 0), "mtmadeira:" + MAD_C, 0.02)
    for z in (-0.18, 0.06, 0.25):
        m.bloco((1.18, 0.002, 0.006), (0, 0.091, z), "mtmadeira:" + MAD)
    m.caixa((1.06, 0.045, 0.56), (0, 0.022, 0), "mtmadeira:" + MAD_E, 0.01)
    m.salvar(PROD)
    m = Malha("parte_perna")  # 0,62 de altura, o parafuso em cima
    m.tubo(0.026, 0.58, (0, 0.29, 0), "mtmadeira:" + MAD, r2=0.044, lados=12)
    m.caixa((0.11, 0.05, 0.11), (0, 0.60, 0), "mtmadeira:" + MAD_E, 0.015)
    m.tubo(0.028, 0.02, (0, 0.01, 0), "mtborracha:" + ESCURO, lados=12)
    m.salvar(PROD)

    m = Malha("coisa_piano")  # de parede: 1,28 x 1,06 x 0,56
    c, c2 = "mtverniz:#5B3424", "mtverniz:#43251A"
    m.caixa((1.26, 1.00, 0.30), (0, 0.55, -0.12), c, 0.03)
    m.caixa((1.30, 0.045, 0.36), (0, 1.05, -0.10), c2, 0.018)
    m.caixa((1.26, 0.10, 0.28), (0, 0.60, 0.14), c, 0.03)
    for s in (-1, 1):
        m.caixa((0.07, 0.56, 0.24), (s * 0.60, 0.30, 0.15), c2, 0.025)
        m.caixa((0.08, 0.16, 0.28), (s * 0.60, 0.70, 0.13), c2, 0.03)
        m.caixa((0.40, 0.30, 0.012), (s * 0.30, 0.86, 0.034), c2, 0.02)
        m.tubo(0.035, 0.05, (s * 0.54, 0.03, 0.18), "mtmetal:" + METAL, (90, 0, 0), lados=10)
        m.tubo(0.035, 0.05, (s * 0.54, 0.03, -0.18), "mtmetal:" + METAL, (90, 0, 0), lados=10)
        m.tubo(0.012, 0.12, (s * 0.34, 0.93, 0.08), "mtmetal:" + AMARELO, (70, 0, 0), lados=8)
    m.caixa((1.10, 0.025, 0.17), (0, 0.662, 0.18), "mttinta:#FFF8EC", 0.006)
    for k in range(20):
        m.bloco((0.004, 0.004, 0.168), (-0.522 + k * 0.055, 0.676, 0.18), "#B8AA96")
        if k % 7 not in (2, 6):
            m.caixa((0.030, 0.026, 0.10), (-0.522 + k * 0.055, 0.685, 0.145), "mttinta:" + ESCURO, 0.006)
    m.caixa((0.50, 0.035, 0.05), (0, 0.80, 0.055), c2, 0.01)
    m.caixa((0.30, 0.22, 0.008), (0, 0.92, 0.060), "#FFF8EC", 0.003, (-8, 0, 0))
    for s in (-1, 0, 1):
        m.caixa((0.035, 0.014, 0.10), (s * 0.08, 0.10, 0.07), "mtmetal:" + AMARELO, 0.006)
    m.salvar(PROD)

    m = Malha("coisa_bicicleta")  # sem a roda da frente e sem os pedais: parte_roda e parte_pedal
    c = "mttinta:#3D8FD1"

    def cano(a, b, r, cor):
        dx, dy = b[0] - a[0], b[1] - a[1]
        m.tubo(r, math.hypot(dx, dy), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, a[2] if len(a) > 2 else 0), cor, (0, 0, math.degrees(math.atan2(dy, dx)) - 90), lados=10)
    _roda_bici(m, (-0.46, 0.30, 0), 0.28)
    cano((-0.10, 0.28), (0.30, 0.66), 0.024, c)
    cano((-0.18, 0.66), (0.29, 0.70), 0.021, c)
    cano((-0.10, 0.28), (-0.20, 0.72), 0.022, c)
    for z in (-0.045, 0.045):
        cano((-0.10, 0.28, z), (-0.46, 0.30, z), 0.014, c)
        cano((-0.18, 0.64, z), (-0.46, 0.30, z), 0.014, c)
        cano((0.32, 0.62, z), (0.46, 0.30, z), 0.016, "mtmetal:#DDE3E6")
    cano((0.27, 0.78), (0.33, 0.60), 0.030, c)
    m.tubo(0.018, 0.14, (0.262, 0.82, 0), "mtmetal:#DDE3E6", (0, 0, 14), lados=10)
    m.tubo(0.016, 0.50, (0.25, 0.88, 0), "mtmetal:#DDE3E6", (90, 0, 0), lados=10)
    for s in (-1, 1):
        m.tubo(0.024, 0.11, (0.25, 0.88, s * 0.225), "mtborracha:" + ESCURO, (90, 0, 0), lados=10)
    m.caixa((0.26, 0.06, 0.15), (-0.215, 0.77, 0), "mtcouro:#5A3A28", 0.028, (0, 0, 4))
    m.tubo(0.075, 0.018, (-0.10, 0.28, 0.03), "mtmetal:#DDE3E6", (90, 0, 0), lados=16)
    cesto = "mtpalha:#D9A066"  # cestinha de vime, oca, presa no guidão
    m.caixa((0.28, 0.015, 0.22), (0.45, 0.735, 0), cesto, 0.006)
    for s in (-1, 1):
        m.caixa((0.30, 0.15, 0.016), (0.45, 0.80, s * 0.115), cesto, 0.007)
        m.caixa((0.016, 0.15, 0.24), (0.45 + s * 0.142, 0.80, 0), cesto, 0.007)
        m.caixa((0.32, 0.022, 0.026), (0.45, 0.878, s * 0.115), "mtcouro:#8A5227", 0.008)
        m.caixa((0.026, 0.022, 0.25), (0.45 + s * 0.142, 0.878, 0), "mtcouro:#8A5227", 0.008)
        cano((0.25, 0.86, s * 0.05), (0.33, 0.82, s * 0.05), 0.009, "mtmetal:#DDE3E6")
    m.salvar(PROD)
    m = Malha("parte_roda")  # a origem é o eixo
    _roda_bici(m, (0, 0, 0), 0.28)
    m.salvar(PROD)
    m = Malha("parte_pedal")
    m.caixa((0.022, 0.15, 0.016), (0, -0.065, 0), "mtmetal:#DDE3E6", 0.006)
    m.caixa((0.085, 0.024, 0.075), (0, -0.14, 0.045), "mtborracha:" + ESCURO, 0.008)
    m.salvar(PROD)

    m = Malha("coisa_televisao")  # 1,26 x 0,80 x 0,24, com o pé
    m.caixa((1.26, 0.72, 0.055), (0, 0.44, 0), "mttinta:" + ESCURO, 0.018)
    m.caixa((1.20, 0.655, 0.008), (0, 0.447, 0.029), "mttela:#22344F", 0.003)
    for x, a, q in ((-0.34, 0.10, "mttela:#35507A"), (-0.18, 0.045, "mttela:#35507A")):  # o reflexo na tela
        m.caixa((a, 0.56, 0.002), (x, 0.45, 0.034), q, 0.001, (0, 0, -18))
    m.caixa((0.60, 0.40, 0.05), (0, 0.42, -0.045), "mttinta:#3A4150", 0.02)
    m.caixa((0.10, 0.10, 0.05), (0, 0.055, -0.01), "mttinta:" + ESCURO, 0.01)
    m.caixa((0.56, 0.022, 0.24), (0, 0.012, 0), "mttinta:" + ESCURO, 0.010)
    m.bola(0.009, (0.57, 0.105, 0.032), "#F4793B", (1, 1, 0.5), lados=8, aneis=5)
    m.salvar(PROD)

    m = Malha("coisa_escultura")  # o busto do fundador, com base: pesado e frágil
    g, g2 = "mtpedra:#EFE7DA", "mtpedra:#D8CCB9"
    m.caixa((0.52, 0.14, 0.52), (0, 0.07, 0), "mtpedra:#8E8A86", 0.02)
    m.caixa((0.42, 0.30, 0.42), (0, 0.29, 0), g2, 0.03)
    m.bola(0.24, (0, 0.56, 0), g, (1.15, 0.75, 0.8)); m.tubo(0.085, 0.16, (0, 0.74, 0), g, lados=14)
    m.bola(0.17, (0, 0.92, 0.01), g, (1, 1.12, 1)); m.bola(0.03, (0, 0.91, 0.18), g, (0.9, 1.1, 1))
    m.caixa((0.19, 0.045, 0.05), (0, 0.85, 0.165), g2, 0.022); m.tubo(0.20, 0.025, (0, 1.04, 0), g2, lados=18); m.tubo(0.12, 0.13, (0, 1.10, -0.01), g2, lados=18)
    for s in (-1, 1):
        m.bola(0.026, (s * 0.065, 0.95, 0.155), g2, lados=10, aneis=6); m.bola(0.035, (s * 0.17, 0.92, 0), g, (0.6, 1, 1), lados=10, aneis=6)
    m.caixa((0.22, 0.09, 0.012), (0, 0.29, 0.212), "mtmetal:" + AMARELO, 0.008)
    m.salvar(PROD)

    m = Malha("carrinho_carga")  # plataforma baixa com alça: o que leva a encomenda grande. O puxador fica no +Z
    m.caixa((1.20, 0.05, 0.66), (0, 0.155, 0), "mttinta:" + LARANJA, 0.02)
    m.caixa((1.12, 0.012, 0.58), (0, 0.184, 0), "mtborracha:" + ESCURO, 0.004)
    for x in (-0.46, 0.46):
        for z in (-0.24, 0.24):
            m.tubo(0.065, 0.045, (x, 0.065, z), "mtborracha:" + ESCURO, (0, 0, 90), lados=14); m.bloco((0.03, 0.06, 0.08), (x, 0.115, z), "mtmetal:" + METAL)
        m.tubo(0.018, 0.78, (x * 0.8, 0.55, 0.36), "mtmetal:" + METAL, (10, 0, 0), lados=10)
    m.tubo(0.022, 0.80, (0, 0.935, 0.43), "mttinta:" + VERDE, (0, 0, 90), lados=12)
    m.caixa((0.60, 0.10, 0.02), (0, 0.66, 0.385), "mttinta:" + VERDE, 0.01, (10, 0, 0))
    m.salvar(LOJA)
    m = Malha("caixa_pecas")  # a bandeja das peças soltas
    m.caixa((0.62, 0.03, 0.40), (0, 0.015, 0), "mttinta:" + VERDE_E, 0.01)
    for s in (-1, 1):
        m.caixa((0.62, 0.12, 0.025), (0, 0.06, s * 0.19), "mttinta:" + VERDE, 0.01); m.caixa((0.025, 0.12, 0.40), (s * 0.30, 0.06, 0), "mttinta:" + VERDE, 0.01)
    m.caixa((0.16, 0.05, 0.02), (0, 0.06, 0.205), CREME, 0.008)
    m.salvar(LOJA)


def volumes3():
    """Móveis de escritório, eletrodomésticos e equipamentos de trabalho."""
    madeira, mel = "mtmadeira:#824331", "mtverniz:#D29255"
    azul, celeste = "mttecido:#2A546B", "mttecido:#458697"
    aco, pneu, visor = "mtmetal:#C3CBD0", "mtborracha:#313241", "mttela:#244557"
    marfim, verde = "mtesmaltado:#FFEFDA", "mtesmaltado:#34998B"
    coral, ouro = "mttinta:#E9694F", "mtmetal:#F3B751"
    frente = (90, 0, 0)

    def pes(m, x, z, altura, cor):
        for i in (-1, 1):
            for j in (-1, 1):
                m.tubo(0.024, altura, (i*x, altura/2, j*z), cor, r2=0.036, lados=10)

    def grade(m, n, x, y, z, largura, passo):
        for k in range(n):
            m.bloco((largura, passo*0.45, 0.008), (x, y+k*passo, z), pneu)

    m = Malha("coisa_poltrona")
    pes(m, 0.29, 0.26, 0.14, ouro)
    m.caixa((0.80, 0.23, 0.72), (0, 0.24, 0), azul, 0.09)
    m.caixa((0.60, 0.18, 0.54), (0, 0.39, 0.095), celeste, 0.08)
    m.caixa((0.74, 0.71, 0.18), (0, 0.60, -0.24), celeste, 0.085, (-12, 0, 0))
    for s in (-1, 1):
        m.caixa((0.18, 0.40, 0.69), (s*0.34, 0.43, 0), azul, 0.08)
        m.caixa((0.13, 0.32, 0.31), (s*0.316, 0.76, -0.16), azul, 0.06, (-12, s*10, 0))
        for y in (0.61, 0.79):
            m.bola(0.023, (s*0.105, y, -0.14-(y-0.61)*0.21), ouro, (1, 1, 0.5), lados=8, aneis=6)
    m.salvar(PROD)

    m = Malha("coisa_cadeira")
    pes(m, 0.195, 0.19, 0.43, madeira)
    m.caixa((0.50, 0.065, 0.50), (0, 0.45, 0), mel)
    m.caixa((0.48, 0.075, 0.45), (0, 0.50, 0.025), "mttecido:#E79139", 0.037)
    for s in (-1, 1):
        m.tubo(0.022, 0.46, (s*0.195, 0.67, -0.215), madeira, (-6, 0, 0))
        m.tubo(0.018, 0.39, (s*0.195, 0.185, 0), mel, frente)
    for x in range(-2, 3):
        m.tubo(0.012, 0.35, (x*0.058, 0.65, -0.218), mel, (-6, 0, 0), lados=8)
    m.caixa((0.50, 0.125, 0.067), (0, 0.86, -0.24), mel)
    m.salvar(PROD)

    m = Malha("coisa_escrivaninha")  # duas gavetas e passa-cabos de latão
    m.caixa((1.38, 0.056, 0.66), (0, 0.143, 0), madeira)
    m.caixa((1.25, 0.122, 0.57), (0, 0.061, 0), mel)
    for s in (-1, 1):
        m.caixa((0.604, 0.096, 0.034), (s*0.31, 0.06, 0.29), verde, 0.01)
        m.tubo(0.022, 0.023, (s*0.31, 0.06, 0.316), ouro, frente)
        m.tubo(0.037, 0.005, (s*0.54, 0.172, -0.23), ouro)
        m.tubo(0.024, 0.007, (s*0.54, 0.172, -0.23), pneu)
    m.salvar(PROD)

    m = Malha("coisa_estante")
    m.caixa((0.87, 1.27, 0.026), (0, 0.66, -0.167), madeira)
    for s in (-1, 1):
        m.caixa((0.048, 1.31, 0.36), (s*0.424, 0.655, 0), madeira)
    for y in (0.06, 0.37, 0.68, 0.99, 1.30):
        m.caixa((0.92 if y == 1.30 else 0.81, 0.044, 0.37), (0, y, 0), mel, 0.011)
    for s in (-1, 1):
        m.caixa((0.39, 0.27, 0.028), (s*0.199, 0.215, 0.178), verde, 0.01)
        m.tubo(0.024, 0.028, (s*0.06, 0.27, 0.20), ouro, frente)
    m.salvar(PROD)

    m = Malha("coisa_freezer")
    pes(m, 0.455, 0.25, 0.075, pneu)
    m.caixa((1.09, 0.70, 0.61), (0, 0.42, 0), marfim, 0.05)
    m.caixa((1.06, 0.025, 0.59), (0, 0.77, 0), pneu)
    m.caixa((1.12, 0.10, 0.63), (0, 0.83, 0), verde, 0.043)
    m.caixa((0.31, 0.036, 0.062), (0, 0.815, 0.323), aco)
    grade(m, 6, 0.35, 0.14, 0.305, 0.23, 0.023)
    m.tubo(0.033, 0.019, (-0.39, 0.15, 0.31), aco, frente)
    for s in (-1, 1):
        m.caixa((0.14, 0.13, 0.035), (s*0.36, 0.76, -0.31), aco)
    m.salvar(PROD)

    m = Malha("coisa_secadora")
    pes(m, 0.255, 0.235, 0.05, pneu)
    m.caixa((0.68, 0.94, 0.57), (0, 0.51, -0.034), "mtesmaltado:#DB7855", 0.055)
    m.caixa((0.63, 0.135, 0.04), (0, 0.88, 0.25), marfim, 0.019)
    m.caixa((0.24, 0.08, 0.026), (-0.13, 0.88, 0.27), visor)
    for x in (0.10, 0.225):
        m.tubo(0.046, 0.04, (x, 0.88, 0.276), aco, frente)
        m.bloco((0.008, 0.025, 0.006), (x, 0.902, 0.297), pneu)
    for r, z, mat in ((0.259, 0.259, pneu), (0.24, 0.279, aco), (0.203, 0.299, visor)):
        m.tubo(r, 0.025, (0, 0.50, z), mat, frente, lados=28)
    grade(m, 4, 0, 0.105, 0.251, 0.47, 0.024)
    m.salvar(PROD)

    m = Malha("coisa_ar_portatil")
    for s in (-1, 1):
        for z in (-0.126, 0.126):
            m.tubo(0.04, 0.045, (s*0.177, 0.04, z), pneu, (0, 0, 90))
    m.caixa((0.49, 0.77, 0.40), (0, 0.445, 0), marfim, 0.085)
    m.caixa((0.40, 0.205, 0.033), (0, 0.64, 0.196), verde)
    grade(m, 5, 0, 0.58, 0.213, 0.34, 0.03)
    m.caixa((0.21, 0.024, 0.09), (0, 0.83, 0.07), visor)
    m.tubo(0.031, 0.021, (0.105, 0.15, 0.20), aco, frente)
    m.tubo(0.104, 0.04, (0, 0.52, -0.207), pneu, frente)
    m.salvar(PROD)

    m = Malha("coisa_microondas")
    pes(m, 0.238, 0.169, 0.035, pneu)
    m.caixa((0.62, 0.34, 0.425), (0, 0.205, -0.023), verde, 0.045)
    m.caixa((0.475, 0.308, 0.047), (-0.064, 0.204, 0.194), aco)
    m.caixa((0.391, 0.244, 0.012), (-0.082, 0.204, 0.219), visor)
    m.caixa((0.03, 0.235, 0.031), (0.145, 0.204, 0.229), marfim)
    m.caixa((0.095, 0.054, 0.02), (0.23, 0.305, 0.193), visor)
    for y in (0.114, 0.212):
        m.tubo(0.035, 0.034, (0.23, y, 0.207), marfim, frente)
    grade(m, 6, 0.17, 0.103, -0.236, 0.13, 0.033)
    m.salvar(PROD)

    m = Malha("coisa_aspirador")
    m.caixa((0.39, 0.12, 0.32), (0, 0.06, 0.028), coral, 0.048)
    for s in (-1, 1):
        m.tubo(0.083, 0.052, (s*0.16, 0.083, -0.108), pneu, (0, 0, 90))
    m.tubo(0.037, 0.95, (0, 0.575, -0.089), aco, (-9, 0, 0))
    m.tubo(0.131, 0.43, (0, 0.425, 0.029), visor, (-9, 0, 0), 0.10)
    for y, z in ((0.225, 0.06), (0.642, -0.007)):
        m.tubo(0.135, 0.069, (0, y, z), coral, (-9, 0, 0))
    m.caixa((0.069, 0.072, 0.218), (0, 1.055, -0.093), pneu)
    m.salvar(PROD)

    m = Malha("coisa_ergometrica")
    for s in (-1, 1):
        m.tubo(0.042, 0.50, (s*0.43, 0.042, 0), pneu, frente)
        m.caixa((0.065, 0.92, 0.07), (s*0.325, 0.49, 0), aco, giro=(0, 0, s*14))
    m.caixa((0.92, 0.084, 0.088), (0, 0.10, 0), pneu)
    m.caixa((0.53, 0.085, 0.08), (0, 0.55, 0), coral)
    for r, z, mat in ((0.265, 0.11, pneu), (0.213, 0.132, coral), (0.085, 0.169, aco)):
        m.tubo(r, z, (0.135, 0.355, 0), mat, frente, lados=24)
    for s in (-1, 1):
        m.caixa((0.029, 0.155, 0.035), (0.135, 0.355+s*0.07, s*0.09), aco)
        m.caixa((0.096, 0.031, 0.14), (0.135, 0.355+s*0.14, s*0.15), pneu)
    m.caixa((0.28, 0.105, 0.224), (-0.24, 0.956, 0), pneu, 0.05)
    m.tubo(0.028, 0.524, (0.21, 0.94, 0), pneu, frente)
    m.caixa((0.14, 0.046, 0.16), (0.211, 0.988, 0), visor, giro=(0, 0, 25))
    m.salvar(PROD)

    m = Malha("coisa_computador")
    m.caixa((0.225, 0.467, 0.45), (0.343, 0.2335, -0.03), pneu)
    for y in (0.122, 0.322):
        m.tubo(0.086, 0.015, (0.343, y, 0.196), verde, frente)
        m.tubo(0.057, 0.018, (0.343, y, 0.198), visor, frente)
    m.caixa((0.30, 0.035, 0.205), (-0.141, 0.0175, -0.122), aco)
    m.tubo(0.04, 0.262, (-0.141, 0.146, -0.152), aco)
    m.caixa((0.621, 0.375, 0.055), (-0.141, 0.321, -0.094), pneu)
    m.caixa((0.59, 0.332, 0.01), (-0.141, 0.326, -0.064), visor)
    m.caixa((0.44, 0.032, 0.154), (-0.219, 0.016, 0.155), pneu)
    for k in range(4):
        m.bloco((0.392, 0.01, 0.022), (-0.219, 0.034, 0.102+k*0.032), aco)
    m.bola(0.043, (0.097, 0.029, 0.146), verde, (1, 0.67, 1.48))
    m.salvar(PROD)

    m = Malha("coisa_impressora")
    m.caixa((0.61, 0.315, 0.46), (0, 0.1575, -0.041), marfim, 0.046)
    m.caixa((0.52, 0.209, 0.413), (0, 0.379, -0.034), pneu)
    m.caixa((0.64, 0.109, 0.52), (0, 0.509, -0.016), verde, 0.04)
    m.caixa((0.60, 0.042, 0.46), (0, 0.582, -0.019), marfim)
    m.caixa((0.28, 0.126, 0.053), (0.115, 0.473, 0.251), aco)
    m.caixa((0.205, 0.091, 0.016), (0.115, 0.473, 0.278), visor)
    for y in (0.092, 0.218):
        m.caixa((0.52, 0.112, 0.041), (0, y, 0.192), aco)
        m.caixa((0.17, 0.036, 0.014), (0, y, 0.214), pneu)
    m.salvar(PROD)

    m = Malha("coisa_cafeteira")
    pes(m, 0.315, 0.193, 0.07, pneu)
    m.caixa((0.74, 0.094, 0.51), (0, 0.10, 0), aco)
    m.caixa((0.71, 0.405, 0.209), (0, 0.321, -0.142), coral, 0.04)
    m.caixa((0.78, 0.181, 0.452), (0, 0.494, -0.016), coral, 0.063)
    m.tubo(0.057, 0.037, (0, 0.493, 0.212), ouro, frente)
    m.tubo(0.046, 0.038, (0, 0.493, 0.218), marfim, frente)
    m.bloco((0.008, 0.045, 0.005), (0.008, 0.505, 0.238), pneu, (0, 0, -35))
    for s in (-1, 1):
        m.tubo(0.069, 0.093, (s*0.164, 0.376, 0.092), aco)
        m.tubo(0.021, 0.233, (s*0.164, 0.349, 0.181), pneu, frente)
        m.tubo(0.012, 0.227, (s*0.293, 0.311, 0.081), aco, (0, 0, -s*17))
        for x in range(3):
            m.tubo(0.019, 0.023, (s*(0.11+x*0.06), 0.50, 0.213), ouro, frente)
    for x in range(-8, 9):
        m.bloco((0.016, 0.005, 0.237), (x*0.036, 0.148, 0.094), pneu)
    m.salvar(PROD)


def volumes2():
    """As outras encomendas grandes (medidas em volumes.py)."""
    pinho, vinho = "mtmadeira:#C98F58", "mtverniz:#8A3B32"
    m = Malha("coisa_cama")  # só o estrado (1,36 x 0,16 x 0,82): cabeceira e peseira são partes
    for s in (-1, 1):
        m.caixa((1.36, 0.13, 0.05), (0, 0.065, s * 0.385), pinho, 0.014)
        m.caixa((0.05, 0.13, 0.76), (s * 0.655, 0.065, 0), pinho, 0.014)
        m.bloco((1.28, 0.03, 0.03), (0, 0.09, s * 0.345), "mtmadeira:" + MAD_E)
    for k in range(9):
        m.caixa((0.085, 0.022, 0.74), (-0.56 + k * 0.14, 0.118, 0), "mtmadeira:#E3BE8B", 0.008)
    m.salvar(PROD)
    for nome, alt in (("parte_cabeceira", 0.80), ("parte_peseira", 0.50)):  # de pé, no plano YZ
        m = Malha(nome)
        for s in (-1, 1):
            m.tubo(0.034, alt - 0.04, (0, (alt - 0.04) / 2, s * 0.385), pinho, lados=12)
            m.bola(0.042, (0, alt - 0.030, s * 0.385), "mtverniz:" + MAD_E, lados=12, aneis=8)
        m.caixa((0.036, 0.10, 0.74), (0, alt - 0.13, 0), pinho, 0.016)
        m.caixa((0.036, 0.08, 0.74), (0, 0.24, 0), pinho, 0.016)
        for k in range(5):
            m.caixa((0.020, alt - 0.40, 0.062), (0, 0.28 + (alt - 0.46) / 2, (k - 2) * 0.14), "mtmadeira:#E3BE8B", 0.008)
        m.bola(0.045, (0.016, alt - 0.13, 0), "mttinta:#D8433B", (0.35, 1, 1), lados=12, aneis=8)
        m.salvar(PROD)

    m = Malha("coisa_colchao")  # 1,46 x 0,30 x 0,84, com listras e botões
    c, c2 = "mttecido:#F6F1E6", "mttecido:#7FB2D9"
    m.caixa((1.44, 0.27, 0.82), (0, 0.15, 0), c, 0.07)
    for y in (0.045, 0.255):
        m.caixa((1.455, 0.022, 0.835), (0, y, 0), c2, 0.011)
    for k in range(7):
        m.caixa((0.055, 0.008, 0.72), (-0.60 + k * 0.20, 0.285, 0), c2, 0.004)
    for x in range(6):
        for z in (-0.20, 0.0, 0.20):
            m.bola(0.016, (-0.50 + x * 0.20, 0.288, z), "mttecido:#F4793B", (1, 0.5, 1), lados=8, aneis=5)
    m.caixa((0.20, 0.10, 0.012), (0.45, 0.15, 0.415), "mttecido:#FFD23F", 0.005)
    m.salvar(PROD)

    m = Malha("coisa_guarda_roupa")  # 0,92 x 1,40 x 0,52, com espelho, duas portas e duas gavetas
    c, c2, ouro = "mtmadeira:#B9794A", "mtmadeira:#8F5A36", "mtmetal:#E2B34A"
    m.caixa((0.86, 1.22, 0.44), (0, 0.72, -0.02), c, 0.02)
    m.caixa((0.92, 0.055, 0.52), (0, 1.345, 0), c2, 0.02)
    m.caixa((0.50, 0.035, 0.06), (0, 1.383, 0.17), c2, 0.014)
    m.caixa((0.90, 0.06, 0.50), (0, 0.105, 0), c2, 0.02)
    for s in (-1, 1):
        m.caixa((0.405, 0.845, 0.03), (s * 0.212, 0.875, 0.212), c, 0.012)
        m.caixa((0.405, 0.20, 0.03), (s * 0.212, 0.255, 0.212), c, 0.012)
        m.caixa((0.34, 0.14, 0.012), (s * 0.212, 0.255, 0.230), c2, 0.006)
        m.bola(0.020, (s * 0.212, 0.255, 0.240), ouro, lados=10, aneis=7)
        m.caixa((0.016, 0.16, 0.022), (s * 0.035, 0.86, 0.238), ouro, 0.007)
        for z in (-0.18, 0.18):
            m.bola(0.045, (s * 0.38, 0.045, z), c2, lados=10, aneis=7)
    m.caixa((0.30, 0.74, 0.012), (-0.225, 0.87, 0.230), ouro, 0.006)
    m.caixa((0.265, 0.705, 0.012), (-0.225, 0.87, 0.235), "mttela:#9CC7D8", 0.005)
    for x, a in ((-0.27, 0.05), (-0.20, 0.02)):
        m.caixa((a, 0.50, 0.002), (x, 0.90, 0.2425), "mttela:#CFE6EE", 0.001, (0, 0, -14))
    for y in (0.66, 1.08):  # almofadas da porta sem espelho
        m.caixa((0.29, 0.34, 0.012), (0.225, y, 0.230), c2, 0.008)
        m.caixa((0.23, 0.28, 0.012), (0.225, y, 0.235), c, 0.008)
    m.salvar(PROD)

    m = Malha("coisa_lavadora")  # 0,64 x 0,90 x 0,64, de porta redonda
    c, c2 = "mtesmaltado:#F4F1EA", "mtesmaltado:#D9D5CB"
    m.caixa((0.62, 0.83, 0.58), (0, 0.465, -0.01), c, 0.045)
    m.caixa((0.64, 0.05, 0.62), (0, 0.868, 0), c2, 0.02)
    m.caixa((0.58, 0.12, 0.03), (0, 0.765, 0.285), "mttinta:" + VERDE, 0.014)
    m.tubo(0.045, 0.04, (0.19, 0.765, 0.305), "mtmetal:#DDE3E6", (90, 0, 0), lados=16)
    m.caixa((0.010, 0.040, 0.008), (0.19, 0.780, 0.326), "mttinta:#F4793B", 0.003)
    m.caixa((0.16, 0.06, 0.010), (-0.02, 0.765, 0.303), "mttela:#22344F", 0.004)
    m.caixa((0.11, 0.07, 0.012), (-0.20, 0.765, 0.303), c, 0.008)
    m.tubo(0.215, 0.035, (0, 0.42, 0.285), "mtmetal:#DDE3E6", (90, 0, 0), lados=28)
    m.tubo(0.165, 0.030, (0, 0.42, 0.296), "mttela:#35507A", (90, 0, 0), lados=24)
    m.bola(0.150, (0, 0.42, 0.296), "mttela:#4D77A3", (1, 1, 0.18), lados=18, aneis=8)
    for x, y, q in ((-0.05, 0.38, "mttecido:#F4793B"), (0.05, 0.36, "mttecido:#FFD23F"), (0.0, 0.345, "mttecido:#E86A92")):  # uma meia esquecida
        m.caixa((0.075, 0.045, 0.014), (x, y, 0.320), q, 0.007, (0, 0, x * 400))
    m.caixa((0.035, 0.10, 0.035), (-0.20, 0.42, 0.315), "mtmetal:" + METAL, 0.012)
    m.caixa((0.54, 0.10, 0.02), (0, 0.10, 0.282), c2, 0.01)
    m.tubo(0.030, 0.030, (0.22, 0.10, 0.300), "mttinta:#3D8FD1", (90, 0, 0), lados=14)
    for s in (-1, 1):
        for z in (-0.22, 0.20):
            m.tubo(0.034, 0.05, (s * 0.24, 0.025, z), "mtborracha:" + ESCURO, lados=10)
    m.salvar(PROD)

    m = Malha("coisa_fogao")  # 0,64 x 0,95 x 0,64, quatro bocas e forno de vidro
    c, c2 = "mtesmaltado:#E6574A", "mtesmaltado:#B93E36"
    m.caixa((0.62, 0.84, 0.58), (0, 0.47, -0.01), c, 0.035)
    m.caixa((0.64, 0.035, 0.62), (0, 0.895, 0), "mtmetal:#DDE3E6", 0.014)
    for x in (-0.15, 0.15):
        for z in (-0.14, 0.14):
            m.tubo(0.060, 0.018, (x, 0.918, z), "mtmetal:" + ESCURO, lados=16)
            m.tubo(0.034, 0.014, (x, 0.930, z), "mtmetal:#E2B34A", lados=14)
            for g in (0, 90):
                m.caixa((0.20, 0.012, 0.014), (x, 0.941, z), "mtmetal:" + ESCURO, 0.005, (0, g + 45, 0))
    m.caixa((0.58, 0.10, 0.03), (0, 0.810, 0.285), c2, 0.014)
    for k in range(5):
        m.tubo(0.028, 0.03, (-0.22 + k * 0.11, 0.810, 0.306), "mttinta:#FFF8EC", (90, 0, 0), lados=12)
        m.bloco((0.006, 0.026, 0.004), (-0.22 + k * 0.11, 0.818, 0.323), "mttinta:" + ESCURO)
    m.caixa((0.56, 0.48, 0.03), (0, 0.495, 0.282), c, 0.016)
    m.caixa((0.42, 0.27, 0.012), (0, 0.47, 0.299), "mtmetal:#DDE3E6", 0.008)
    m.caixa((0.38, 0.23, 0.012), (0, 0.47, 0.303), "mttela:#2B2F3C", 0.006)
    for y in (0.42, 0.50):
        m.bloco((0.36, 0.006, 0.002), (0, y, 0.3095), "mttela:#6B7488")
    m.caixa((0.44, 0.028, 0.028), (0, 0.675, 0.322), "mtmetal:#DDE3E6", 0.012)
    for s in (-1, 1):
        m.caixa((0.024, 0.024, 0.040), (s * 0.19, 0.675, 0.305), "mtmetal:" + METAL, 0.008)
        for z in (-0.22, 0.20):
            m.tubo(0.030, 0.06, (s * 0.25, 0.03, z), "mtborracha:" + ESCURO, lados=10)
    m.caixa((0.56, 0.13, 0.03), (0, 0.155, 0.282), c2, 0.014)
    m.caixa((0.18, 0.020, 0.022), (0, 0.165, 0.303), "mtmetal:#DDE3E6", 0.008)
    m.salvar(PROD)

    m = Malha("coisa_pebolim")  # só a caixa (1,24 x 0,34 x 0,80 com os punhos): as pernas são parte_perna
    c, c2 = "mtmadeira:#B9794A", "mtmadeira:#8F5A36"
    m.caixa((1.16, 0.11, 0.58), (0, 0.065, 0), c, 0.02)
    for s in (-1, 1):
        m.caixa((1.20, 0.20, 0.035), (0, 0.20, s * 0.285), c, 0.014)
        m.caixa((0.035, 0.20, 0.60), (s * 0.585, 0.20, 0), c, 0.014)
        m.caixa((1.24, 0.03, 0.055), (0, 0.305, s * 0.285), c2, 0.012)
        m.caixa((0.055, 0.03, 0.62), (s * 0.592, 0.305, 0), c2, 0.012)
        m.caixa((0.02, 0.08, 0.18), (s * 0.563, 0.165, 0), "mttinta:" + ESCURO, 0.006)
    m.caixa((1.13, 0.012, 0.53), (0, 0.125, 0), "mttecido:#3E9B57", 0.004)
    m.bloco((0.010, 0.002, 0.53), (0, 0.1325, 0), "mttinta:#FFF8EC")
    m.tubo(0.085, 0.002, (0, 0.1325, 0), "mttinta:#FFF8EC", lados=24)
    m.tubo(0.075, 0.003, (0, 0.1327, 0), "mttecido:#3E9B57", lados=24)
    m.bola(0.018, (0.07, 0.15, 0.06), "mttinta:#FFF8EC", lados=10, aneis=7)
    for k, x in enumerate((-0.42, -0.14, 0.14, 0.42)):
        lado, time = (1, LARANJA) if k % 2 == 0 else (-1, "#3D8FD1")
        m.tubo(0.009, 0.72, (x, 0.245, 0), "mtmetal:#DDE3E6", (90, 0, 0), lados=8)
        m.tubo(0.022, 0.07, (x, 0.245, lado * 0.365), "mtborracha:" + ESCURO, (90, 0, 0), lados=10)
        for z in ((-0.14, 0.14) if k in (0, 3) else (-0.18, 0.0, 0.18)):
            m.caixa((0.030, 0.075, 0.042), (x, 0.222, z), "mttinta:" + time, 0.012)
            m.bola(0.019, (x, 0.275, z), "mttinta:#F2C29B", lados=10, aneis=7)
    m.salvar(PROD)

    m = Malha("coisa_aquario")  # 1,10 x 0,92 x 0,48: o vidro e a água o jogo põe por cima (volumes.py)
    c = "mtmadeira:#6E4B37"
    m.caixa((1.08, 0.28, 0.46), (0, 0.17, 0), c, 0.02)
    m.caixa((1.10, 0.03, 0.48), (0, 0.315, 0), "mtmadeira:" + MAD_E, 0.012)
    for s in (-1, 1):
        m.caixa((0.46, 0.20, 0.012), (s * 0.255, 0.17, 0.232), "mtmadeira:" + MAD_E, 0.008)
        m.bola(0.016, (s * 0.05, 0.19, 0.245), "mtmetal:#E2B34A", lados=10, aneis=6)
        for z in (-1, 1):
            m.caixa((0.028, 0.56, 0.028), (s * 0.512, 0.605, z * 0.202), "mttinta:" + ESCURO, 0.008)
        m.caixa((1.05, 0.028, 0.028), (0, 0.890, s * 0.202), "mttinta:" + ESCURO, 0.008)
        m.caixa((0.028, 0.028, 0.43), (s * 0.512, 0.890, 0), "mttinta:" + ESCURO, 0.008)
        for z in (-0.16, 0.16):
            m.bola(0.03, (s * 0.46, 0.03, z), c, lados=10, aneis=6)
    m.caixa((1.00, 0.06, 0.38), (0, 0.36, 0), "mtpedra:#E7C98F", 0.02)
    for x, z, r, q in ((-0.38, 0.05, 0.06, "#8E8A86"), (-0.30, -0.08, 0.045, "#A8A39C"), (0.10, 0.09, 0.035, "#8E8A86"), (0.42, -0.06, 0.055, "#A8A39C")):
        m.bola(r, (x, 0.39, z), "mtpedra:" + q, (1.2, 0.8, 1), lados=10, aneis=7)
    for x, z, a, q in ((-0.18, -0.06, 0.26, "#3E9B57"), (-0.13, 0.0, 0.18, "#5DBB6C"), (0.34, 0.04, 0.22, "#3E9B57"), (0.38, 0.09, 0.15, "#5DBB6C")):  # plantas
        for k in range(3):
            m.caixa((0.022, a, 0.010), (x + (k - 1) * 0.022, 0.38 + a / 2, z), "mttinta:" + q, 0.005, (0, k * 40, (k - 1) * 11))
    for x, a in ((0.08, 0.20), (0.20, 0.15), (0.14, 0.12)):  # o castelinho
        m.tubo(0.045, a, (x, 0.38 + a / 2, -0.07), "mtpedra:#D98C7A", lados=12)
        m.tubo(0.055, 0.07, (x, 0.415 + a, -0.07), "mttinta:#8A5FB0", r2=0.004, lados=12)
    m.caixa((0.035, 0.06, 0.02), (0.14, 0.41, -0.022), "mttinta:" + ESCURO, 0.008)
    m.tubo(0.026, 0.030, (0.38, 0.34, 0.225), "mttinta:#3D8FD1", (90, 0, 0), lados=14)
    m.salvar(PROD)

    m = Malha("coisa_contrabaixo")  # deitado: 1,50 x 0,34 x 0,58, o braço pro +X
    c, c2 = "mtverniz:#B5652F", "mtverniz:#8A4520"
    for y, e, q in ((0.055, 1.0, c2), (0.125, 0.965, c), (0.205, 1.0, c2)):
        a = 0.028 if q == c2 else 0.14
        for x, r, ex in ((-0.47, 0.285, 1.0), (-0.24, 0.185, 1.0), (-0.04, 0.215, 1.0)):
            m.tubo(r * e, a, (x, y, 0), q, lados=30)
    m.caixa((0.50, 0.012, 0.11), (-0.26, 0.222, 0), c, 0.006)
    for s in (-1, 1):  # os efes
        m.caixa((0.15, 0.006, 0.016), (-0.26, 0.222, s * 0.115), "mttinta:#2A1710", 0.006, (0, s * 8, 0))
        for x in (-0.34, -0.18):
            m.tubo(0.014, 0.006, (x, 0.222, s * (0.115 + (0.012 if x < -0.3 else -0.012))), "mttinta:#2A1710", lados=10)
    m.caixa((0.022, 0.075, 0.15), (-0.22, 0.255, 0), "mtmadeira:#E3BE8B", 0.008)
    m.caixa((0.20, 0.020, 0.075), (-0.55, 0.238, 0), "mttinta:#2A1710", 0.010)
    m.caixa((0.74, 0.026, 0.060), (0.24, 0.246, 0), "mttinta:#2A1710", 0.010)
    m.caixa((0.56, 0.055, 0.070), (0.36, 0.205, 0), c2, 0.022)
    m.caixa((0.15, 0.085, 0.075), (0.645, 0.200, 0), c2, 0.020)
    m.tubo(0.050, 0.070, (0.700, 0.170, 0), c2, (90, 0, 0), lados=18)
    m.tubo(0.022, 0.085, (0.700, 0.170, 0), c, (90, 0, 0), lados=14)
    for k in range(4):
        m.tubo(0.0035, 1.08, (0.07, 0.276 - 0.004 * abs(k - 1.5), (k - 1.5) * 0.015), "mtmetal:#F0E6C8", (0, 0, 90), lados=6)
        s = 1 if k % 2 else -1
        m.tubo(0.008, 0.07, (0.60 + 0.035 * (k // 2), 0.215, s * 0.065), "mtmetal:#E2B34A", (90, 0, 0), lados=8)
        m.caixa((0.026, 0.030, 0.012), (0.60 + 0.035 * (k // 2), 0.215, s * 0.105), "mtmetal:#E2B34A", 0.005)
    m.tubo(0.010, 0.05, (-0.755 + 0.01, 0.12, 0), "mtmetal:#DDE3E6", (0, 0, 90), lados=8)
    for x in (-0.50, 0.55):  # dois calços
        m.caixa((0.10, 0.06 if x < 0 else 0.17, 0.30 if x < 0 else 0.16), (x, 0.02 if x < 0 else 0.085, 0), "mtpapelao:" + PAPELAO, 0.008)
    m.salvar(PROD)

    m = Malha("coisa_carrossel")  # cavalinho de parque: 1,06 x 1,26 x 0,42
    b, rosa, azul, ouro = "mttinta:#FFF4E4", "mttinta:#E86A92", "mttinta:#4FA6C9", "mtmetal:#E9BE55"
    m.caixa((1.04, 0.07, 0.40), (0, 0.035, 0), "mttinta:#D8433B", 0.025)
    m.caixa((0.98, 0.03, 0.34), (0, 0.082, 0), ouro, 0.012)
    m.tubo(0.021, 1.15, (-0.02, 0.665, 0), ouro, lados=12)
    m.bola(0.034, (-0.02, 1.226, 0), ouro, lados=12, aneis=8)
    for k in range(7):
        m.tubo(0.026, 0.014, (-0.02, 0.96 + k * 0.035, 0), "mttinta:#FFF4E4" if k % 2 else "mttinta:#D8433B", (0, 0, 18), lados=12)
    m.bola(0.165, (-0.04, 0.66, 0), b, (1.75, 0.92, 0.86), lados=20, aneis=12)
    m.bola(0.135, (0.18, 0.72, 0), b, (1, 1.15, 0.86), lados=16, aneis=10)
    m.tubo(0.105, 0.30, (0.285, 0.86, 0), b, (0, 0, -32), r2=0.070, lados=16)
    m.bola(0.088, (0.385, 1.005, 0), b, (1.15, 0.95, 0.86), lados=16, aneis=10)
    m.bola(0.064, (0.475, 0.945, 0), "mttinta:#FBDCC8", (1.0, 0.86, 0.95), lados=14, aneis=9)
    for s in (-1, 1):
        m.bola(0.030, (0.335, 1.095, s * 0.045), b, (0.7, 1.5, 0.6), (0, 0, 12), lados=10, aneis=7)
        m.bola(0.014, (0.425, 1.020, s * 0.070), "mttinta:" + ESCURO, lados=10, aneis=6)
        m.bola(0.005, (0.430, 1.026, s * 0.083), "#FFFFFF", lados=6, aneis=4)
        m.bola(0.007, (0.525, 0.955, s * 0.030), "mttinta:#C77B62", lados=6, aneis=4)
        # duas patas no galope e duas esticadas
        m.tubo(0.030, 0.24, (0.275, 0.535, s * 0.075), b, (0, 0, 42 if s > 0 else 8), r2=0.042, lados=12)
        m.tubo(0.026, 0.19, (0.360 if s > 0 else 0.275, 0.375 if s > 0 else 0.345, s * 0.075), b, (0, 0, -22 if s > 0 else -12), lados=12)
        m.tubo(0.036, 0.055, (0.322 if s > 0 else 0.255, 0.265 if s > 0 else 0.235, s * 0.075), azul, (0, 0, -22 if s > 0 else -12), lados=12)
        m.tubo(0.032, 0.25, (-0.285, 0.525, s * 0.075), b, (0, 0, -30), r2=0.052, lados=12)
        m.tubo(0.026, 0.20, (-0.325, 0.355, s * 0.075), b, (0, 0, 12), lados=12)
        m.tubo(0.036, 0.055, (-0.302, 0.240, s * 0.075), azul, (0, 0, 12), lados=12)
    for k in range(5):  # crina
        m.bola(0.045, (0.325 - k * 0.042, 1.075 - k * 0.062, 0), rosa, (1, 1, 0.6), lados=10, aneis=7)
    for k in range(4):  # rabo
        m.bola(0.050 - k * 0.006, (-0.335 - k * 0.042, 0.70 - k * 0.062, 0), rosa, (1, 1.2, 0.75), lados=10, aneis=7)
    m.caixa((0.27, 0.10, 0.30), (-0.05, 0.765, 0), azul, 0.045)
    m.caixa((0.20, 0.06, 0.22), (-0.05, 0.820, 0), "mtcouro:#D8433B", 0.028)
    for x in (-0.14, 0.05):
        m.caixa((0.035, 0.085, 0.20), (x, 0.845, 0), "mtcouro:#D8433B", 0.016)
    m.tubo(0.118, 0.022, (0.255, 0.81, 0), ouro, (0, 0, -32), r2=0.110, lados=18)
    for s in (-1, 1):
        m.caixa((0.055, 0.055, 0.012), (-0.05, 0.735, s * 0.155), ouro, 0.005, (0, 0, 45))
    m.salvar(PROD)


def pacotes():
    # pacote fechado: papelão, fita e a etiqueta na cor do destino (detalhe)
    for nome, t in (("pacote_p", (0.26, 0.18, 0.22)), ("pacote_m", (0.36, 0.26, 0.30)), ("pacote_g", (0.48, 0.36, 0.40))):
        m = Malha(nome)
        a, b, c = t
        m.caixa(t, (0, b / 2, 0), "pintura:" + PAPELAO, 0.012)
        m.caixa((a + 0.004, 0.004, c * 0.17), (0, b, 0), FITA, 0.0015)
        for s in (-1, 1):
            m.caixa((0.004, b * 0.36, c * 0.17), (s * a / 2, b * 0.82, 0), FITA, 0.0015)
        m.caixa((a * 0.42, 0.005, c * 0.30), (-a * 0.2, b + 0.001, c * 0.27), BRANCO, 0.0015)
        m.caixa((a * 0.13, 0.007, c * 0.13), (-a * 0.08, b + 0.002, c * 0.33), D, 0.0015)
        m.caixa((a * 0.5, b * 0.3, 0.005), (a * 0.12, b * 0.42, c / 2 + 0.001), BRANCO, 0.0015)
        m.caixa((a * 0.48, b * 0.09, 0.007), (a * 0.12, b * 0.51, c / 2 + 0.002), D, 0.0015)
        m.salvar(PROD)
        # caixa aberta (na mesa): quatro paredes, fundo e abas
        m = Malha(nome.replace("pacote", "aberta"))
        e = 0.012
        m.caixa((a, e, c), (0, e / 2, 0), PAPELAO_E, 0.003)
        for s in (-1, 1):
            m.caixa((a, b, e), (0, b / 2, s * (c / 2 - e / 2)), PAPELAO, 0.004)
            m.caixa((e, b, c), (s * (a / 2 - e / 2), b / 2, 0), PAPELAO, 0.004)
            m.caixa((a * 0.96, e * 0.7, c * 0.42), (0, b + 0.02, s * (c * 0.70)), "#D7AC76", 0.003, (s * -14, 0, 0))
            m.caixa((a * 0.36, e * 0.7, c * 0.94), (s * (a * 0.67), b + 0.012, 0), "#D7AC76", 0.003, (0, 0, s * 12))
        m.salvar(PROD)
    m = Malha("malote")  # saco de lona amarrado, na cor do destino
    m.bola(0.24, (0, 0.21, 0), P, (1.05, 0.92, 0.85), lados=16, aneis=10)
    m.tubo(0.15, 0.12, (0, 0.40, 0), P, r2=0.07)
    m.tubo(0.075, 0.04, (0, 0.47, 0), "#E8D3A4", lados=12)
    m.bola(0.10, (0, 0.53, 0), P, (1.1, 0.6, 1.0), lados=12, aneis=7)
    m.caixa((0.18, 0.12, 0.02), (0, 0.24, 0.205), CREME, 0.006, (-6, 0, 0))
    m.salvar(PROD)
    m = Malha("bolsa_carteiro")
    m.caixa((0.42, 0.30, 0.16), (0, 0.16, 0), "#9A6A3E", 0.05)
    m.caixa((0.43, 0.18, 0.03), (0, 0.25, 0.085), "#7E5330", 0.02, (-6, 0, 0))
    m.caixa((0.07, 0.07, 0.02), (0, 0.18, 0.105), AMARELO, 0.012)
    m.caixa((0.12, 0.10, 0.02), (0.10, 0.34, 0.02), CREME, 0.004, (0, 0, 12))
    m.caixa((0.12, 0.10, 0.02), (-0.06, 0.35, -0.02), "#CFE6F2", 0.004, (0, 0, -8))
    m.salvar(PROD)


def coisas():
    """O que os fregueses despacham."""
    m = Malha("coisa_bule")
    m.bola(0.085, (0, 0.085, 0), "#E8F0F4", (1, 0.95, 1)); m.tubo(0.05, 0.012, (0, 0.165, 0), "#3D7EA6"); m.bola(0.016, (0, 0.182, 0), "#3D7EA6", lados=8, aneis=5)
    m.tubo(0.018, 0.10, (0.10, 0.11, 0), "#E8F0F4", (0, 0, -42), 0.012, 10)
    m.tubo(0.012, 0.10, (-0.10, 0.09, 0), "#3D7EA6", lados=8); m.tubo(0.05, 0.012, (0, 0.006, 0), "#3D7EA6")
    m.salvar(PROD)
    m = Malha("coisa_gnomo")
    m.bola(0.08, (0, 0.08, 0), "#3D7EA6", (1, 1, 0.9)); m.bola(0.055, (0, 0.175, 0.005), "#F0C3A0"); m.bola(0.055, (0, 0.13, 0.045), "#F4F4F0", (1, 1.1, 0.6))
    m.tubo(0.062, 0.15, (0, 0.275, 0), "#D8433B", r2=0.004, lados=14); m.bola(0.014, (0, 0.172, 0.062), "#E8A080", lados=8, aneis=5)
    for s in (-1, 1):
        m.caixa((0.05, 0.03, 0.08), (s * 0.04, 0.015, 0.03), "#5A3B26", 0.012); m.bola(0.008, (s * 0.022, 0.19, 0.052), ESCURO, lados=8, aneis=5)
    m.salvar(PROD)
    m = Malha("coisa_queijo")
    m.tubo(0.12, 0.085, (0, 0.0425, 0), "#F2C14E", lados=20); m.tubo(0.122, 0.02, (0, 0.045, 0), "#D9822B", lados=20)
    m.bola(0.02, (0.05, 0.083, 0.03), "#D9A02E", (1, 0.3, 1), lados=10, aneis=5); m.bola(0.014, (-0.04, 0.084, -0.04), "#D9A02E", (1, 0.3, 1), lados=10, aneis=5)
    m.salvar(PROD)
    m = Malha("coisa_livros")
    for i, (c, g, w) in enumerate((("#C0392B", 0, 0.2), ("#3D7EA6", 9, 0.18), ("#4C9F70", -6, 0.19))):
        m.caixa((w, 0.035, 0.15), (0, 0.0175 + i * 0.036, 0), c, 0.005, (0, g, 0)); m.caixa((w - 0.004, 0.025, 0.145), (0.006, 0.0175 + i * 0.036, 0), "#FBF4E2", 0.002, (0, g, 0))
    m.salvar(PROD)
    m = Malha("coisa_cacto")
    m.tubo(0.055, 0.08, (0, 0.04, 0), "#C8693B", r2=0.072); m.tubo(0.075, 0.02, (0, 0.08, 0), "#B35A30"); m.bola(0.055, (0, 0.17, 0), "#4C9F70", (0.9, 1.6, 0.9))
    for s, y in ((-1, 0.17), (1, 0.2)):
        m.bola(0.026, (s * 0.065, y, 0), "#58B27E", (1.4, 0.9, 0.9), lados=10, aneis=6); m.bola(0.024, (s * 0.085, y + 0.035, 0), "#58B27E", (0.9, 1.6, 0.9), lados=10, aneis=6)
    m.bola(0.02, (0, 0.262, 0), "#E86A9A", (1.2, 0.8, 1.2), lados=8, aneis=5)
    m.salvar(PROD)
    m = Malha("coisa_trompete")
    m.tubo(0.012, 0.30, (0, 0.06, 0), "#E3B23C", (0, 0, 90), lados=10); m.tubo(0.014, 0.10, (0.19, 0.06, 0), "#E3B23C", (0, 0, 90), 0.062, 16); m.tubo(0.012, 0.18, (0, 0.03, 0), "#C99A28", (0, 0, 90), lados=10)
    m.tubo(0.018, 0.03, (-0.16, 0.06, 0), "#C99A28", (0, 0, 90), lados=10)
    for i in range(3):
        m.tubo(0.011, 0.085, (-0.035 + i * 0.035, 0.085, 0), "#F0C95A", lados=8); m.bola(0.012, (-0.035 + i * 0.035, 0.132, 0), BRANCO, (1, 0.5, 1), lados=8, aneis=5)
    m.salvar(PROD)
    m = Malha("coisa_meias")
    for i, c in enumerate(("#D8433B", "#4C9F70", "#8E5BA6")):
        x = -0.07 + i * 0.07
        m.bola(0.045, (x, 0.045, 0.02 * (i % 2)), c, (0.95, 0.95, 1.2), (0, i * 30, 0)); m.bola(0.03, (x, 0.07, 0.02 * (i % 2)), CREME, (1, 0.5, 1.1), (0, i * 30, 0), 10, 6)
    m.salvar(PROD)
    m = Malha("coisa_globo")
    m.tubo(0.08, 0.02, (0, 0.01, 0), MADEIRA_E); m.tubo(0.012, 0.09, (0, 0.06, 0), MADEIRA_E, lados=8); m.bola(0.115, (0, 0.205, 0), "#5DA9D6")
    for x, y, z, r in ((0.05, 0.25, 0.075, 0.05), (-0.06, 0.18, 0.07, 0.045), (0.09, 0.15, -0.03, 0.04), (-0.05, 0.27, -0.06, 0.05), (0.0, 0.13, 0.08, 0.035)):
        m.bola(r, (x, y, z), "#7CC06E", (1, 0.8, 1), lados=10, aneis=6)
    m.tubo(0.13, 0.012, (0, 0.205, 0), AMARELO, (90, 0, 25), lados=20)
    m.salvar(PROD)
    m = Malha("coisa_violao")
    m.caixa((0.40, 0.11, 0.30), (0, 0.055, 0), "#6B4A34", 0.045); m.caixa((0.42, 0.02, 0.31), (0, 0.06, 0), "#4A3222", 0.01); m.caixa((0.11, 0.035, 0.03), (0, 0.055, 0.16), ESCURO, 0.012)
    for s in (-1, 1):
        m.caixa((0.03, 0.04, 0.02), (s * 0.12, 0.062, 0.156), AMARELO, 0.006)
    m.bola(0.03, (-0.1, 0.112, 0.05), "#F2C14E", (1, 0.2, 1), lados=10, aneis=5); m.caixa((0.07, 0.006, 0.05), (0.09, 0.112, -0.04), "#D8433B", 0.002, (0, 20, 0))
    m.salvar(PROD)
    m = Malha("coisa_urso")
    m.bola(0.10, (0, 0.10, 0), "#B9834F", (1, 1.05, 0.9)); m.bola(0.062, (0, 0.10, 0.055), "#E7C79B", (1, 1, 0.6)); m.bola(0.08, (0, 0.245, 0.01), "#B9834F"); m.bola(0.034, (0, 0.23, 0.075), "#E7C79B", (1.1, 0.8, 0.8)); m.bola(0.012, (0, 0.24, 0.103), ESCURO, lados=8, aneis=5)
    for s in (-1, 1):
        m.bola(0.03, (s * 0.06, 0.315, 0), "#B9834F", (1, 1, 0.6), lados=10, aneis=6); m.bola(0.010, (s * 0.03, 0.262, 0.08), ESCURO, lados=8, aneis=5)
        m.bola(0.036, (s * 0.105, 0.13, 0.02), "#A6723F", (0.8, 1.5, 0.8), (0, 0, s * 28), 10, 6); m.bola(0.042, (s * 0.06, 0.03, 0.07), "#A6723F", (0.9, 0.8, 1.5), lados=10, aneis=6)
    m.caixa((0.09, 0.03, 0.02), (0, 0.175, 0.075), "#D8433B", 0.01)
    m.salvar(PROD)
    # --- especiais
    m = Malha("coisa_caracol")  # de corrida: número no casco e óculos
    m.bola(0.035, (0.0, 0.026, 0.0), "#E8C58F", (2.7, 0.75, 1.0)); m.bola(0.03, (0.085, 0.055, 0), "#E8C58F", (0.9, 1.3, 0.9), lados=12, aneis=7)
    m.bola(0.066, (-0.02, 0.09, 0), "#D8433B", (1.05, 1.0, 0.72)); m.tubo(0.045, 0.10, (-0.02, 0.09, 0), CREME, (90, 0, 0), lados=16); m.tubo(0.014, 0.104, (-0.018, 0.094, 0), ESCURO, (90, 0, 0), lados=8); m.caixa((0.012, 0.045, 0.104), (-0.02, 0.09, 0), ESCURO, 0.002)
    m.tubo(0.032, 0.012, (0.092, 0.083, 0), "#3D7EA6", (0, 0, 14), lados=12)
    for s in (-1, 1):
        m.tubo(0.0045, 0.05, (0.10, 0.112, s * 0.016), "#E8C58F", (s * 14, 0, -14), lados=6); m.bola(0.011, (0.107, 0.138, s * 0.022), BRANCO, lados=8, aneis=5); m.bola(0.006, (0.116, 0.139, s * 0.022), ESCURO, lados=6, aneis=4)
    m.salvar(PROD)
    m = Malha("coisa_sorvete")
    m.tubo(0.085, 0.13, (0, 0.065, 0), "#F2A6B8", r2=0.105, lados=18); m.tubo(0.107, 0.022, (0, 0.075, 0), CREME, r2=0.110, lados=18); m.tubo(0.112, 0.014, (0, 0.132, 0), "#D86A86", lados=18)
    for x, z, c in ((-0.045, 0.02, "#F7E4C4"), (0.045, 0.025, "#8A5A3C"), (0.0, -0.045, "#F2A6B8")):
        m.bola(0.05, (x, 0.155, z), c, lados=12, aneis=7)
    m.bola(0.05, (0, 0.195, 0), "#BFE3C8", lados=12, aneis=7); m.bola(0.017, (0.005, 0.25, 0), "#C8303B", lados=10, aneis=6); m.tubo(0.003, 0.03, (0.012, 0.27, 0), "#4C7A3A", (0, 0, -18), lados=5)
    m.salvar(PROD)
    m = Malha("coisa_tapete")  # enrolado, comprido: não cabe em caixa, gaiola nem esteira
    m.tubo(0.105, 0.96, (0, 0.105, 0), "#A83A4A", (0, 0, 90), lados=20)
    for s in (-1, 1):
        for r, e, c in ((0.092, 0.004, "#E9D3A0"), (0.072, 0.007, "#A83A4A"), (0.052, 0.010, "#E9D3A0"), (0.032, 0.013, "#A83A4A"), (0.014, 0.016, ESCURO)):
            m.tubo(r, e * 2, (s * 0.48, 0.105, 0), c, (0, 0, 90), lados=16)
        m.tubo(0.107, 0.05, (s * 0.40, 0.105, 0), AMARELO, (0, 0, 90), lados=20); m.tubo(0.109, 0.03, (s * 0.22, 0.105, 0), PAPELAO_E, (0, 0, 90), lados=20)
        for k in range(5):
            m.caixa((0.05, 0.006, 0.008), (s * 0.505, 0.012, -0.05 + k * 0.025), CREME, 0.002)
    m.caixa((0.17, 0.012, 0.10), (0, 0.208, 0), BRANCO, 0.003); m.caixa((0.05, 0.015, 0.05), (0.05, 0.209, 0.01), D, 0.003)
    m.salvar(PROD)
    m = Malha("coisa_mala")  # diplomática: ninguém abre, ninguém pergunta
    m.caixa((0.34, 0.24, 0.12), (0, 0.125, 0), "#2B3A55", 0.022); m.caixa((0.345, 0.012, 0.124), (0, 0.155, 0), AMARELO, 0.004); m.caixa((0.12, 0.022, 0.03), (0, 0.285, 0), "#6B4A34", 0.008)
    for s in (-1, 1):
        m.caixa((0.02, 0.04, 0.026), (s * 0.052, 0.262, 0), AMARELO, 0.005); m.caixa((0.035, 0.03, 0.016), (s * 0.10, 0.157, 0.062), AMARELO, 0.005)
        for y in (0.022, 0.228):
            m.caixa((0.04, 0.04, 0.127), (s * 0.152, y, 0), AMARELO, 0.008)
    m.caixa((0.04, 0.245, 0.126), (0, 0.126, 0), "#C8303B", 0.004)  # a fita; a cera só entra quando lacram
    m.caixa((0.085, 0.055, 0.008), (0.088, 0.075, 0.064), BRANCO, 0.003); m.caixa((0.03, 0.03, 0.010), (0.106, 0.078, 0.065), D, 0.003)
    m.salvar(PROD)


def papelaria():
    for nome, t in (("caixa_envio_p", (0.17, 0.12, 0.14)), ("caixa_envio_m", (0.23, 0.16, 0.19)), ("caixa_envio_g", (0.30, 0.20, 0.25))):
        m = Malha(nome)
        a, b, c = t
        m.caixa(t, (0, b / 2, 0), P, 0.008); m.caixa((a + 0.003, 0.003, c * 0.2), (0, b, 0), D, 0.001)
        m.caixa((a * 0.5, b * 0.42, 0.003), (0, b * 0.45, c / 2 + 0.001), BRANCO, 0.001); m.caixa((a * 0.3, b * 0.12, 0.004), (0, b * 0.5, c / 2 + 0.002), D, 0.001)
        m.salvar(PROD)
    m = Malha("rolo_bolha")
    m.tubo(0.075, 0.24, (0, 0.12, 0), P, lados=18); m.tubo(0.025, 0.245, (0, 0.1225, 0), PAPELAO_E, lados=10)
    for k in range(3):
        for i in range(9):
            a = math.tau * (i + 0.5 * (k % 2)) / 9
            m.bola(0.013, (math.cos(a) * 0.075, 0.05 + k * 0.07, math.sin(a) * 0.075), D, (1, 1, 1), lados=6, aneis=4)
    m.salvar(PROD)
    m = Malha("rolo_fita")
    m.tubo(0.055, 0.045, (0, 0.056, 0), P, (90, 0, 0), lados=18); m.tubo(0.034, 0.048, (0, 0.056, 0), D, (90, 0, 0), lados=12); m.caixa((0.05, 0.016, 0.044), (0.045, 0.012, 0), D, 0.004)
    m.salvar(PROD)
    m = Malha("rolo_presente")
    m.tubo(0.032, 0.30, (0, 0.15, 0), P, lados=14); m.tubo(0.033, 0.03, (0, 0.10, 0), D, lados=14); m.tubo(0.033, 0.03, (0, 0.20, 0), D, lados=14)
    m.salvar(PROD)
    m = Malha("lata_barbante")
    m.tubo(0.055, 0.09, (0, 0.045, 0), D, lados=14); m.bola(0.055, (0, 0.11, 0), P, (1, 0.9, 1), lados=12, aneis=7)
    m.salvar(PROD)
    # pendurados no gancho: a origem é o gancho, no alto
    m = Malha("bloco_envelopes")
    m.caixa((0.20, 0.13, 0.012), (0, 0.07, 0), P, 0.003)
    for s in (-1, 1):
        m.caixa((0.118, 0.006, 0.003), (s * 0.048, 0.10, 0.0075), D, 0.001, (0, 0, s * 33))
    m.bola(0.011, (0, 0.068, 0.007), "#D8433B", (1, 1, 0.4), lados=8, aneis=5); m.caixa((0.20, 0.035, 0.013), (0, 0.15, 0), D, 0.003)
    m.salvar(PROD)
    m = Malha("cartao_postal")
    m.caixa((0.17, 0.12, 0.006), (0, 0.065, 0), BRANCO, 0.002); m.caixa((0.155, 0.105, 0.003), (0, 0.065, 0.004), P, 0.001)
    m.caixa((0.155, 0.035, 0.003), (0, 0.030, 0.0055), D, 0.001); m.bola(0.016, (0.042, 0.092, 0.005), "#F7E08A", (1, 1, 0.2), lados=10, aneis=5)
    m.salvar(PROD)
    m = Malha("cartela_selos")
    m.caixa((0.14, 0.17, 0.004), (0, 0.09, 0), CREME, 0.001)
    for i in range(3):
        for j in range(3):
            m.caixa((0.036, 0.042, 0.003), (-0.043 + i * 0.043, 0.04 + j * 0.05, 0.003), P if (i + j) % 2 else D, 0.001)
    m.salvar(PROD)
    m = Malha("caneta_pombo")
    m.tubo(0.009, 0.13, (0, 0.075, 0), P, lados=10); m.tubo(0.009, 0.02, (0, 0.0, 0), D, r2=0.009, lados=10); m.bola(0.02, (0, 0.155, 0), "#8FA6B8", lados=10, aneis=6); m.tubo(0.006, 0.014, (0, 0.153, 0.022), AMARELO, (90, 0, 0), 0.001, 8); m.caixa((0.05, 0.03, 0.003), (0, 0.18, -0.01), D, 0.001)
    m.salvar(PROD)


if __name__ == "__main__":
    moveis()
    esteiras()
    van("van_postal", 4.0, 1.52, 1.72, 1.36)
    van("furgao_postal", 5.1, 1.80, 1.90, 1.46)
    van("caminhao_loja", 4.6, 1.62, 1.82, 1.40, P, D, AMARELO, False)
    volumes()
    volumes2()
    volumes3()
    pacotes()
    coisas()
    papelaria()
