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
                    pbr = {"baseColorFactor": lin(cor) + [0.45 if vidro else 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.75}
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


def van(nome, comp, alt):
    """Anda pro +X. As rodas são nós soltos (roda0..3) e giram; a traseira fica aberta pra carregar."""
    m = Malha(nome)
    x0, x1 = -comp / 2, comp / 2
    cab = 1.15
    bau = comp - cab
    cx = x0 + bau / 2
    m.caixa((comp - 0.1, 0.16, 1.36), (0, 0.40, 0), ESCURO, 0.03)
    m.caixa((bau, 0.07, 1.46), (cx, 0.50, 0), VERDE_E, 0.02)  # piso
    m.caixa((bau, 0.06, 1.46), (cx, 0.50 + alt, 0), CREME, 0.025)  # teto
    for z in (-0.71, 0.71):
        m.caixa((bau, alt, 0.05), (cx, 0.50 + alt / 2, z), VERDE, 0.02)
        m.caixa((bau - 0.02, 0.14, 0.02), (cx, 0.74, z + math.copysign(0.03, z)), LARANJA, 0.006)
        m.caixa((0.74, 0.46, 0.02), (cx, 0.60 + alt * 0.52, z + math.copysign(0.03, z)), CREME, 0.012)
        for s in (-1, 1):
            m.caixa((0.43, 0.026, 0.012), (cx + s * 0.175, 0.60 + alt * 0.52 + 0.10, z + math.copysign(0.045, z)), "#D9C7A4", 0.004, (0, 0, s * 31))
        m.bola(0.05, (cx, 0.60 + alt * 0.52 - 0.02, z + math.copysign(0.045, z)), "#D8433B", (1, 1, 0.4), lados=12, aneis=6)
    m.caixa((0.05, alt, 1.46), (x0 + bau, 0.50 + alt / 2, 0), VERDE, 0.02)
    m.caixa((0.62, 0.34, 1.44), (x1 - 0.33, 0.62, 0), VERDE, 0.07)  # frente
    m.caixa((cab - 0.05, 0.42, 1.44), (x1 - cab / 2 - 0.03, 0.66, 0), VERDE, 0.06)
    m.caixa((0.66, 0.07, 1.40), (x1 - cab + 0.30, 1.42, 0), CREME, 0.03)
    for z in (-0.67, 0.67):
        m.caixa((0.06, 0.62, 0.06), (x1 - 0.50, 1.13, z), CREME, 0.02, (0, 0, 14))
        m.caixa((0.06, 0.60, 0.06), (x1 - cab + 0.02, 1.13, z), CREME, 0.02)
        m.caixa((0.50, 0.44, 0.015), (x1 - 0.83, 1.12, z), "vidro:#BFE6EF", 0.004)
        m.caixa((0.05, 0.10, 0.10), (x1 - 0.42, 1.0, z + math.copysign(0.13, z)), ESCURO, 0.02)
    m.caixa((0.015, 0.54, 1.28), (x1 - 0.47, 1.14, 0), "vidro:#BFE6EF", 0.004, (0, 0, 14))
    m.caixa((0.36, 0.40, 0.36), (x1 - 0.90, 0.72, 0.32), "#6B4A34", 0.05)  # banco
    m.caixa((0.10, 0.42, 0.36), (x1 - 1.06, 1.0, 0.32), "#6B4A34", 0.04)
    m.tubo(0.13, 0.025, (x1 - 0.60, 0.98, 0.32), ESCURO, (0, 0, 62), lados=14)
    m.caixa((0.10, 0.14, 1.48), (x1 + 0.0, 0.42, 0), CREME, 0.04)
    m.caixa((0.02, 0.12, 0.62), (x1 - 0.02, 0.60, 0), ESCURO, 0.006)
    for z in (-0.54, 0.54):
        m.tubo(0.085, 0.05, (x1 - 0.015, 0.66, z), "#FFF2B8", (0, 0, 90), lados=14)
        m.caixa((0.03, 0.14, 0.09), (x0 - 0.005, 0.72, z * 1.22), "#D8433B", 0.01)
    m.caixa((0.08, 0.12, 1.46), (x0, 0.42, 0), CREME, 0.03)
    for i, (x, z) in enumerate(((x0 + 0.62, -0.66), (x0 + 0.62, 0.66), (x1 - 0.58, -0.66), (x1 - 0.58, 0.66))):
        s = math.copysign(1, z)
        m.no("roda%d" % i, (x, 0.30, z))
        m.tubo(0.30, 0.20, (0, 0, 0), "#2B2F36", (90, 0, 0), lados=18)
        m.tubo(0.17, 0.02, (0, 0, s * 0.105), CREME, (90, 0, 0), lados=14)
        for k in range(3):
            m.caixa((0.26, 0.045, 0.02), (0, 0, s * 0.118), LARANJA, 0.006, (0, 0, k * 60))
    m.salvar(LOJA)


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
    van("van_postal", 3.3, 1.12)
    van("furgao_postal", 4.1, 1.42)
    pacotes()
    coisas()
    papelaria()
