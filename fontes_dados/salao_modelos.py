#!/usr/bin/env python3
"""Modelos do salão de beleza (estações, expositores, enfeites e produtos), feitos só com código pela classe Malha dos correios.

Uso: python3 fontes_dados/salao_modelos.py   (depois: godot --headless --import)

Estação: o minijogo acontece num tampo a 0,765 m, em volta de (0, 0.765, 0.06), com 1,0 x 0,6 livres; o que é alto fica atrás
(z < -0,22) e as cadeiras do freguês, dos lados (x = +-0,80). Metros, Y pra cima, frente pro +Z, pé no zero.
"""
import json, math, struct
from correios_modelos import Malha, RAIZ

PESSEGO, PESSEGO_E, VINHO, VINHO_E, OURO, MENTA, MENTA_E, CREME, BRANCO = "#F4BE98", "#E59E74", "#5F2A42", "#451D31", "#D9A441", "#A9D8C2", "#6FAE95", "#FFF3E6", "#FFFFFF"
MADEIRA, MADEIRA_E, METAL, ESCURO, ESPELHO, AGUA = "#C98F63", "#94603F", "#C3C9CF", "#33303A", "#CFE6EC", "#8FD3DE"
LOJA, PROD = "loja/salao", "produtos/salao"
P, D = "pintura:" + BRANCO, "detalhe:" + BRANCO  # produto: o jogo tinge
TOPO = 0.765


# --- formas mais ricas ------------------------------------------------------------------------------

def _menos(a, b): return tuple(a[i] - b[i] for i in range(3))
def _mais(a, b, k=1.0): return tuple(a[i] + b[i] * k for i in range(3))
def _vet(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def _esc(a, b): return sum(x * y for x, y in zip(a, b))
def _uni(a):
    n = math.sqrt(_esc(a, a)) or 1.0
    return tuple(x / n for x in a)


def curva(pts, n=6, fecha=False):
    """Pontos no meio do caminho (Catmull-Rom): transforma poucos pontos numa linha macia."""
    k, r = len(pts), []
    for i in range(k if fecha else k - 1):
        p = [pts[(i + d) % k] if fecha else pts[max(0, min(k - 1, i + d))] for d in (-1, 0, 1, 2)]
        for j in range(n):
            t = j / n
            r.append(tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*p)))
    return r if fecha else r + [tuple(pts[-1])]


def _orelhas(p):
    """Corta um contorno (anti-horário) em triângulos."""
    idx, ts = list(range(len(p))), []
    def lado(a, b, c): return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(idx) > 3:
        for k in range(len(idx)):
            i, j, l = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
            if lado(p[i], p[j], p[l]) <= 1e-12:
                continue
            if any(lado(p[i], p[j], p[q]) >= 0 and lado(p[j], p[l], p[q]) >= 0 and lado(p[l], p[i], p[q]) >= 0 for q in idx if q not in (i, j, l)):
                continue
            ts.append((i, j, l))
            idx.pop(k)
            break
        else:
            idx.pop(0)  # contorno com nó: segue sem travar
    return ts + [tuple(idx)]


class Peca(Malha):
    """Malha com estofado, torno, tubo curvo e chapa recortada. Cor "cromado:#..." ou "brilho:#..." sai com metal/verniz de verdade."""
    ACABA = {"cromado": (0.25, 0.28), "dourado": (0.2, 0.32), "brilho": (0.0, 0.30)}

    def __init__(self, nome, base=None, esc=1.0, em_pe=()):
        super().__init__(nome)
        # base: (x, y, z), pra onde apontam os eixos da ferramenta dentro do arquivo; em_pe: os nós que não giram com ela
        self.base, self.esc, self.em_pe = base, esc, em_pe

    def liso(self, cor, vs, ts, em=(0, 0, 0), giro=(0, 0, 0), quina=40):
        """Solda o que está no mesmo ponto e amacia a luz, menos nas quinas mais vivas que `quina`."""
        faces, em_volta = [], {}
        vol = 0.0
        for t in zip(ts[::3], ts[1::3], ts[2::3]):
            a, b, c = (vs[i] for i in t)
            n = _vet(_menos(b, a), _menos(c, a))
            if _esc(n, n) < 1e-18:
                continue
            vol += _esc(a, _vet(b, c))
            faces.append((t, n, _uni(n)))
        if vol < 0:
            faces = [((t[0], t[2], t[1]), tuple(-x for x in n), tuple(-x for x in u)) for t, n, u in faces]
        chave = [tuple(round(x, 5) for x in v) for v in vs]
        for f, (t, n, u) in enumerate(faces):
            for i in t:
                em_volta.setdefault(chave[i], []).append(f)
        lim, sai, nv, nn, nt = math.cos(math.radians(quina)), {}, [], [], []
        for t, n, u in faces:
            for i in t:
                s = (0, 0, 0)
                for f in em_volta[chave[i]]:
                    if _esc(faces[f][2], u) >= lim:
                        s = _mais(s, faces[f][1])
                s = _uni(s)
                k = (chave[i], tuple(round(x, 2) for x in s))
                if k not in sai:
                    sai[k] = len(nv)
                    nv.append(vs[i]); nn.append(s)
                nt.append(sai[k])
        self._por(cor, nv, nn, nt, giro, em)
        return self

    def almofada(self, t, em, cor, q=0.03, giro=(0, 0, 0), dobra=None, m=(1, 1, 1), k=2, quina=60):
        """Caixa bem redonda, com `m` divisões em cada lado pra poder dobrar: dobra(x, y, z) -> (x, y, z)."""
        h = [x / 2 for x in t]
        q = min(q, min(h) * 0.98)
        vs, ts = [], []
        def regua(i):
            c = [q * (1 - math.tan(math.radians(45 * j / k))) for j in range(k, 0, -1)]
            d = h[i] - q
            meio = [-d + 2 * d * j / m[i] for j in range(m[i] + 1)]
            return [-h[i] + x for x in c] + meio + [h[i] - x for x in reversed(c)]
        for eixo in range(3):
            a, b = [(1, 2), (2, 0), (0, 1)][eixo]
            la, lb = regua(a), regua(b)
            for s in (1, -1):
                k0 = len(vs)
                for u in la:
                    for v in lb:
                        p = [0, 0, 0]
                        p[eixo], p[a], p[b] = s * h[eixo], u, v
                        d = [max(-(h[i] - q), min(h[i] - q, p[i])) for i in range(3)]
                        n = _uni([p[i] - d[i] for i in range(3)])
                        p = tuple(d[i] + n[i] * q for i in range(3))
                        vs.append(tuple(dobra(*p)) if dobra else p)
                w = len(lb)
                for i in range(len(la) - 1):
                    for j in range(w - 1):
                        c = k0 + i * w + j
                        f = [c, c + w, c + w + 1, c, c + w + 1, c + 1]
                        ts += f if s > 0 else f[::-1]
        return self.liso(cor, vs, ts, em, giro, quina)

    def torno(self, perfil, em, cor, giro=(0, 0, 0), lados=24, quina=34, esc=(1, 1)):
        """Gira o perfil [(raio, altura), ...] em volta do Y. `esc`: achata em x e z."""
        vs, ts = [], []
        for r, y in perfil:
            for i in range(lados):
                a = math.tau * i / lados
                vs.append((math.cos(a) * r * esc[0], y, math.sin(a) * r * esc[1]))
        for j in range(len(perfil) - 1):
            for i in range(lados):
                a, b = j * lados + i, j * lados + (i + 1) % lados
                ts += [a, a + lados, b + lados, a, b + lados, b]
        for j, s in ((0, 1), (len(perfil) - 1, -1)):  # tampas
            if perfil[j][0] > 1e-5:
                vs.append((0, perfil[j][1], 0))
                for i in range(lados):
                    f = [len(vs) - 1, j * lados + i, j * lados + (i + 1) % lados]
                    ts += f[::s]
        return self.liso(cor, vs, ts, em, giro, quina)

    def varrer(self, pts, r, cor, lados=10, n=6, fecha=False, em=(0, 0, 0), giro=(0, 0, 0), achata=1.0, quina=50):
        """Tubo que segue uma linha macia. `r`: raio, ou função de 0 a 1."""
        p = curva(pts, n, fecha)
        raio = r if callable(r) else (lambda t: r)
        k = len(p)
        tang = [_uni(_menos(p[(i + 1) % k], p[i - 1])) if fecha else _uni(_menos(p[min(i + 1, k - 1)], p[max(i - 1, 0)])) for i in range(k)]
        lado = _uni(_vet(tang[0], (0, 1, 0) if abs(tang[0][1]) < .9 else (1, 0, 0)))
        aneis = []
        for i in range(k):
            lado = _uni(_menos(lado, tuple(x * _esc(lado, tang[i]) for x in tang[i])))
            aneis.append((p[i], lado, _vet(tang[i], lado), raio(i / (k - 1)), tang[i]))
        if not fecha:  # pontas redondas
            a, z = aneis[0], aneis[-1]
            ini = [(_mais(a[0], a[4], -a[3] * math.sin(g)), a[1], a[2], a[3] * max(math.cos(g), .02), a[4]) for g in (1.5, 1.0, .5)]
            fim = [(_mais(z[0], z[4], z[3] * math.sin(g)), z[1], z[2], z[3] * max(math.cos(g), .02), z[4]) for g in (.5, 1.0, 1.5)]
            aneis = ini + aneis + fim
        vs, ts = [], []
        for c, u, w, q, _t in aneis:
            for i in range(lados):
                a = math.tau * i / lados
                vs.append(_mais(_mais(c, u, math.cos(a) * q), w, math.sin(a) * q * achata))
        k = len(aneis)
        for j in range(k if fecha else k - 1):
            for i in range(lados):
                a, b = j * lados + i, j * lados + (i + 1) % lados
                c, d = (j + 1) % k * lados + i, (j + 1) % k * lados + (i + 1) % lados
                ts += [a, c, d, a, d, b]
        if not fecha:
            for c, s in ((0, -1), ((k - 1) * lados, 1)):
                for i in range(1, lados - 1):
                    ts += [c, c + i, c + i + 1][::s]
        return self.liso(cor, vs, ts, em, giro, quina)

    def chapa(self, cont, esp, cor, em=(0, 0, 0), giro=(0, 0, 0), q=0.0015, quina=34):
        """Recorte de contorno [(x, y), ...] com espessura em z e a beirada chanfrada em `q`."""
        if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(cont, cont[1:] + cont[:1])) < 0:
            cont = cont[::-1]
        k, den = len(cont), []
        for i in range(k):
            a, b, c = cont[i - 1], cont[i], cont[(i + 1) % k]
            n1, n2 = _uni((b[1] - a[1], a[0] - b[0], 0)), _uni((c[1] - b[1], b[0] - c[0], 0))
            n = _uni(_mais(n1, n2))
            f = q / max(_esc(n, n1), .5)
            den.append((b[0] - n[0] * f, b[1] - n[1] * f))
        h = esp / 2
        niveis = [(den, -h), (cont, -h + q), (cont, h - q), (den, h)]
        vs = [(x, y, z) for c, z in niveis for x, y in c]
        ts = []
        for j in range(3):
            for i in range(k):
                a, b = j * k + i, j * k + (i + 1) % k
                ts += [a, b, b + k, a, b + k, a + k]
        for t in _orelhas(den):
            ts += [3 * k + i for i in t] + [i for i in t[::-1]]
        return self.liso(cor, vs, ts, em, giro, quina)

    def salvar(self, pasta):
        for no in self.nos.values() if self.esc != 1 else ():
            no["pos"] = tuple(x * self.esc for x in no["pos"])
            for g in no["mats"].values():
                g[0][:] = [tuple(x * self.esc for x in v) for v in g[0]]
        super().salvar(pasta)
        alvo = RAIZ / pasta / (self.nome + ".glb")
        b = alvo.read_bytes()
        n = struct.unpack("<I", b[12:16])[0]
        g, resto = json.loads(b[20:20 + n]), b[20 + n:]
        for mat in g["materials"]:
            fim = mat["name"].rsplit("_", 1)[-1]
            if fim in self.ACABA:
                mat["pbrMetallicRoughness"].update(zip(("metallicFactor", "roughnessFactor"), self.ACABA[fim]))
        if self.base:
            x, y, z = self.base
            w = math.sqrt(max(0, 1 + x[0] + y[1] + z[2])) / 2
            quat = [math.copysign(math.sqrt(max(0, 1 + s)) / 2, d) for s, d in ((x[0] - y[1] - z[2], y[2] - z[1]), (y[1] - x[0] - z[2], z[0] - x[2]), (z[2] - x[0] - y[1], x[1] - y[0]))] + [w]
            for no in g["nodes"]:
                if no["name"] in self.em_pe:
                    continue
                p = no["translation"]
                no["translation"] = [p[0] * x[i] + p[1] * y[i] + p[2] * z[i] for i in range(3)]
                no["rotation"] = quat
        j = json.dumps(g, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        alvo.write_bytes(struct.pack("<4sII", b"glTF", 2, 20 + len(j) + len(resto)) + struct.pack("<I4s", len(j), b"JSON") + j + resto)


# --- pedaços que se repetem ------------------------------------------------------------------------

def painel(m, larg, alt, cor, z=-0.42, borda=OURO):
    m.caixa((larg, alt, 0.05), (0, alt / 2, z), cor, 0.02)
    m.caixa((larg + 0.02, 0.05, 0.075), (0, alt, z), borda, 0.018)
    m.caixa((larg + 0.01, 0.10, 0.07), (0, 0.05, z), VINHO_E, 0.012)


def tampo(m, larg=1.06, cor=CREME, corpo=PESSEGO, gavetas=True, z=0.0, prof=0.78):
    """A bancada do meio: o minijogo acontece em cima dela."""
    m.caixa((larg, 0.045, prof), (0, TOPO - 0.0225, z), cor, 0.016)
    m.caixa((larg - 0.08, TOPO - 0.13, prof - 0.14), (0, (TOPO - 0.045) / 2 + 0.035, z - 0.02), "pintura:" + corpo, 0.03)
    m.caixa((larg - 0.14, 0.07, prof - 0.20), (0, 0.035, z - 0.02), VINHO_E, 0.01)
    if gavetas:
        for k in range(2):
            for s in (-1, 1):
                w = (larg - 0.20) / 2
                m.caixa((w, 0.25, 0.022), (s * (w / 2 + 0.012), 0.27 + k * 0.28, z + prof / 2 - 0.085), CREME, 0.012)
                m.bola(0.018, (s * (w / 2 + 0.012), 0.27 + k * 0.28, z + prof / 2 - 0.065), OURO, lados=8, aneis=5)


def _mais_escuro(h, k=0.72):
    return "#%02X%02X%02X" % tuple(int(int(h[i:i + 2], 16) * k) for i in (1, 3, 5))


def cadeira(m, x, z=0.08, cor=VINHO, alto=0.86, perto=False):
    """Cadeira de salão com pé cromado: a pessoa olha pro -Z, o assento fica a 0,50 e a origem é o eixo do pé. `perto`: a do minijogo, com mais voltas."""
    L, N, K = (32, 4, 3) if perto else (18, 2, 1)
    CROMO, VIVO, escuro = "cromado:" + METAL, "cromado:#E4E8EC", _mais_escuro(cor)
    def p(dx, y, dz): return (x + dx, y, z + dz)
    # pé: disco com borracha, camisa, anel e pistão
    m.torno([(0.250, 0), (0.250, 0.010), (0.244, 0.013)], p(0, 0, 0), ESCURO, lados=L)
    m.torno([(0.243, 0.008), (0.238, 0.020), (0.215, 0.029), (0.150, 0.037), (0.085, 0.048), (0.062, 0.064), (0.054, 0.088), (0.052, 0.235)], p(0, 0, 0), CROMO, lados=L, quina=50)
    m.torno([(0.050, 0.228), (0.060, 0.232), (0.060, 0.250), (0.050, 0.254)], p(0, 0, 0), "dourado:" + OURO, lados=L // 2 + 2)
    m.torno([(0.033, 0.24), (0.033, 0.375)], p(0, 0, 0), VIVO, lados=L // 2)
    m.varrer([p(0.045, 0.205, 0.02), p(0.11, 0.205, 0.06), p(0.175, 0.170, 0.10), p(0.200, 0.165, 0.115)], 0.010, CROMO, lados=8 if perto else 5, n=N)  # pedal da bomba
    m.almofada((0.060, 0.022, 0.038), p(0.212, 0.168, 0.122), ESCURO, 0.010, (0, -30, 0), k=1)
    # assento: bandeja, estofado e o vivo claro entre os dois
    m.almofada((0.26, 0.05, 0.30), p(0, 0.372, 0.03), ESCURO, 0.016, k=1)
    m.almofada((0.545, 0.050, 0.535), p(0, 0.407, 0.045), escuro, 0.022, k=K and 1)
    m.almofada((0.560, 0.095, 0.550), p(0, 0.4525, 0.045), "pintura:" + cor, 0.045, k=K + (not perto))
    a, b, r = 0.274, 0.269, 0.045
    vivo = [p(sx * (a - r) + r * math.cos(g), 0.418, 0.045 + sz * (b - r) + r * math.sin(g)) for q, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1)))
            for g in (math.radians(q * 90 + k * 30) for k in range(4))]
    m.varrer(vivo, 0.0065, CREME, lados=5, n=1, fecha=True)
    # encosto: gomos em pé na frente, casco escuro atrás, puxador dourado
    h, y0 = alto - 0.455, 0.455 + (alto - 0.455) / 2
    def deita(px, py, pz): return py * 0.13 - px * px * 0.34  # cai pra trás e abraça dos lados
    def gomos(px, py, pz):
        g = 0.022 * (math.sqrt(abs(math.sin(math.pi * (px / 0.56 + 0.5) * 5))) - 0.5) * min(1, max(0, (h / 2 - abs(py)) / 0.05)) if pz < 0 else 0
        return (px * (1 - 0.10 * max(0, py / h + 0.1)), py, pz + deita(px, py, pz) - g)
    m.almofada((0.56, h, 0.075), p(0, y0, 0.338), "pintura:" + cor, 0.036, dobra=gomos, m=(20, 3, 1) if perto else (10, 1, 1), k=2 if perto else 1)
    m.almofada((0.50, h - 0.05, 0.030), p(0, y0 - 0.002, 0.372), escuro, 0.014, dobra=lambda px, py, pz: (px * (1 - 0.10 * max(0, py / h + 0.1)), py, pz + deita(px, py, pz)), m=(6, 1, 1), k=1)
    t = h / 2 - 0.085
    zc = 0.390 + t * 0.13
    m.varrer([p(-0.125, y0 + t, zc - 0.03), p(-0.118, y0 + t, zc + 0.014), p(-0.08, y0 + t, zc + 0.026), p(0.08, y0 + t, zc + 0.026), p(0.118, y0 + t, zc + 0.014), p(0.125, y0 + t, zc - 0.03)], 0.0095, "dourado:" + OURO, lados=8 if perto else 5, n=N)
    for s in (-1, 1):  # hastes do encosto, braços em arco com apoio macio
        m.varrer([p(s * 0.10, 0.372, 0.14), p(s * 0.10, 0.375, 0.32), p(s * 0.10, 0.40, 0.375), p(s * 0.10, 0.50, 0.398)], 0.013, CROMO, lados=8 if perto else 5, n=N)
        m.varrer([p(s * 0.20, 0.385, 0.13), p(s * 0.268, 0.395, 0.135), p(s * 0.281, 0.45, 0.14), p(s * 0.281, 0.60, 0.13), p(s * 0.279, 0.640, 0.09), p(s * 0.278, 0.645, -0.03),
                  p(s * 0.279, 0.640, -0.13), p(s * 0.281, 0.60, -0.165), p(s * 0.281, 0.45, -0.165), p(s * 0.268, 0.395, -0.16), p(s * 0.20, 0.385, -0.155)], 0.0115, CROMO, lados=8 if perto else 5, n=N - 1 or 1)
        m.almofada((0.050, 0.034, 0.27), p(s * 0.277, 0.664, -0.015), CREME, 0.016, dobra=lambda px, py, pz: (px, py - 1.1 * max(0, -pz - 0.07) ** 2, pz), m=(1, 1, 5 if perto else 2), k=2 if perto else 1)
        m.varrer([p(s * 0.085, 0.365, -0.06), p(s * 0.095, 0.345, -0.20), p(s * 0.11, 0.24, -0.285), p(s * 0.12, 0.155, -0.305)], 0.0115, CROMO, lados=8 if perto else 5, n=N)  # apoio de pé
    m.almofada((0.34, 0.022, 0.105), p(0, 0.150, -0.318), CROMO, 0.010, (14, 0, 0), k=1)
    for k in range(3):
        m.bloco((0.28, 0.008, 0.013), p(0, 0.164 - 0.0075 * (k - 1), -0.321 + 0.030 * (k - 1)), ESCURO, (14, 0, 0))


def cadeiras(m, z=0.08, cor=VINHO, alto=0.86):
    """As duas da estação, cada uma no seu nó ("cadeira_0" e "cadeira_1") com o pivô no eixo do pé: dá pra girar."""
    for i, x in enumerate((-0.80, 0.80)):
        m.no("cadeira_%d" % i, (x, 0, z))
        cadeira(m, 0, 0, cor, alto)
    m.no("corpo")


def frasco(m, x, y, z, cor, alt=0.13, r=0.028, tampa=CREME):
    m.tubo(r, alt, (x, y + alt / 2, z), cor, lados=10)
    m.tubo(r * 0.55, alt * 0.28, (x, y + alt * 1.13, z), tampa, lados=8)


def espelho(m, x, y, larg, alt, z=-0.385):
    m.caixa((larg, alt, 0.03), (x, y, z), OURO, 0.06)
    m.caixa((larg - 0.07, alt - 0.07, 0.012), (x, y, z + 0.016), ESPELHO, 0.005)
    m.caixa((0.035, alt * 0.55, 0.004), (x - larg * 0.22, y + alt * 0.04, z + 0.024), BRANCO, 0.002, (0, 0, -24))
    m.caixa((0.016, alt * 0.45, 0.004), (x - larg * 0.12, y + alt * 0.02, z + 0.024), BRANCO, 0.002, (0, 0, -24))


def lampadas(m, x0, x1, y, n, z=-0.365):
    for i in range(n):
        m.bola(0.027, (x0 + (x1 - x0) * i / (n - 1), y, z), "#FFF0C2", lados=8, aneis=6)


def folhagem(m, x, y, z, e=1.0, vaso=CREME, n=7):
    m.tubo(0.05 * e, 0.09 * e, (x, y + 0.045 * e, z), vaso, r2=0.062 * e, lados=12)
    for k in range(n):
        a = k * 2.4
        inc = 0 if k == 0 else 18 + 9 * (k % 4)
        m.bola(0.075 * e, (x + math.cos(a) * 0.055 * e, y + (0.16 + 0.022 * (k % 3)) * e, z + math.sin(a) * 0.055 * e), MENTA_E if k % 2 else "#4F9379",
               (0.34, 1.0, 0.16), (inc * math.sin(a), 0, -inc * math.cos(a)), 8, 5)


def vela(m, x, y, z, cor=CREME, e=1.0):
    m.tubo(0.03 * e, 0.06 * e, (x, y + 0.03 * e, z), cor, lados=10)
    m.bola(0.011 * e, (x, y + 0.076 * e, z), "#FFB547", (0.8, 1.6, 0.8), lados=6, aneis=5)


def toalha(m, x, y, z, cor, comp=0.22, r=0.042):
    m.tubo(r, comp, (x, y + r, z), cor, (90, 0, 0), lados=12)
    m.tubo(r * 0.55, comp + 0.004, (x, y + r, z), CREME, (90, 0, 0), lados=8)


def bambu(m, larg, alt, z, n=9):
    for i in range(n):
        x = -larg / 2 + larg * (i + 0.5) / n
        m.tubo(larg / n * 0.42, alt, (x, alt / 2, z), "#D9B877" if i % 2 else "#CBA663", lados=8)
    for y in (alt * 0.24, alt * 0.78):
        m.caixa((larg, 0.05, 0.075), (0, y, z), MADEIRA_E, 0.015)


# --- estações --------------------------------------------------------------------------------------

def estacoes():
    m = Peca("cadeira_corte")  # 2,2 x 1,95 x 0,90: penteadeira de camarim com duas cadeiras
    painel(m, 2.16, 1.86, PESSEGO)
    espelho(m, 0, 1.36, 1.86, 0.82)
    lampadas(m, -0.86, 0.86, 1.80, 9)
    tampo(m)
    for x, c, h in ((-0.42, MENTA, 0.13), (-0.34, OURO, 0.10), (0.30, VINHO, 0.12), (0.38, PESSEGO_E, 0.15)):
        frasco(m, x, TOPO, -0.33, c, h)
    m.tubo(0.045, 0.10, (0.0, TOPO + 0.05, -0.33), CREME, lados=12)  # copo dos pentes
    for k, c in enumerate((VINHO, ESCURO, OURO)):
        m.caixa((0.018, 0.16, 0.010), (-0.02 + k * 0.02, TOPO + 0.13, -0.33), c, 0.004, (0, 0, 10 - k * 10))
    cadeiras(m)
    m.salvar(LOJA)

    m = Peca("lavatorio")  # cuba atrás da nuca, água e toalhas
    painel(m, 2.16, 1.30, MENTA)
    for i in range(7):  # azulejos em onda
        m.bola(0.13, (-0.93 + i * 0.31, 1.30, -0.415), MENTA_E if i % 2 else MENTA, (1, 0.62, 0.22), lados=12, aneis=6)
    tampo(m, cor=BRANCO, corpo=MENTA)
    m.caixa((1.02, 0.04, 0.18), (0, 1.02, -0.32), MADEIRA, 0.012)
    for i in range(4):
        toalha(m, -0.40 + i * 0.10, 1.04, -0.32, (CREME, PESSEGO, CREME, PESSEGO_E)[i], 0.16)
    for x, c in ((0.12, VINHO), (0.21, PESSEGO_E), (0.30, OURO), (0.39, MENTA_E)):
        frasco(m, x, 1.04, -0.32, c, 0.14)
    cadeiras(m, -0.10, PESSEGO_E, 0.735)  # baixinha: cabe debaixo da cuba
    for x in (-0.80, 0.80):
        m.tubo(0.07, 0.74, (x, 0.37, 0.31), "pintura:" + MENTA, lados=14)
        m.tubo(0.13, 0.13, (x, 0.80, 0.29), BRANCO, r2=0.215, lados=20)
        m.tubo(0.18, 0.008, (x, 0.862, 0.29), AGUA, lados=18)
        m.tubo(0.014, 0.17, (x, 0.93, 0.455), OURO, lados=8)
        m.caixa((0.026, 0.026, 0.13), (x, 1.01, 0.40), OURO, 0.01)
    m.salvar(LOJA)

    m = Peca("secador_capacete")  # os capacetes de calor, clássicos de salão
    painel(m, 2.16, 0.95, VINHO)
    tampo(m, corpo=VINHO)
    m.tubo(0.13, 0.05, (0, 1.16, -0.38), OURO, (90, 0, 0), lados=20)  # relógio do tempo
    m.tubo(0.11, 0.056, (0, 1.16, -0.38), CREME, (90, 0, 0), lados=20)
    m.caixa((0.012, 0.075, 0.01), (0, 1.19, -0.347), VINHO, 0.003)
    m.caixa((0.055, 0.012, 0.01), (0.024, 1.16, -0.347), VINHO, 0.003)
    for k, c in enumerate((PESSEGO, MENTA, CREME)):  # revistas
        m.caixa((0.20, 0.012, 0.15), (-0.36, TOPO + 0.008 + k * 0.012, -0.29), c, 0.003, (0, 8 * k - 6, 0))
    frasco(m, 0.32, TOPO, -0.32, MENTA, 0.14)
    frasco(m, 0.41, TOPO, -0.32, PESSEGO, 0.11)
    cadeiras(m, 0.06, PESSEGO_E)
    for x in (-0.80, 0.80):
        m.tubo(0.025, 1.76, (x, 0.88, -0.37), METAL, lados=10)
        m.caixa((0.05, 0.05, 0.36), (x, 1.76, -0.21), METAL, 0.015)
        m.bola(0.325, (x, 1.53, 0.04), "pintura:" + MENTA, (1, 0.86, 1.02), lados=18, aneis=10)  # cabe a cabeça grande dos fregueses
        m.tubo(0.329, 0.05, (x, 1.47, 0.04), OURO, lados=20)
        m.tubo(0.312, 0.09, (x, 1.41, 0.04), CREME, r2=0.326, lados=20)
        m.bola(0.035, (x, 1.815, 0.04), OURO, lados=8, aneis=6)
    m.salvar(LOJA)

    m = Peca("bancada_cor")  # o laboratório da cor: parede de tubos e potes de mistura
    painel(m, 2.16, 1.80, CREME)
    tubos = ("#5B3A29", "#8A4F2E", "#B5713C", "#D9A441", "#F0C96A", "#E07B4C", "#B8402F", "#7A2A3F", "#8E5BA6", "#5B7BD0", "#4FA39A", "#6FAE7A")
    for j, y in enumerate((1.04, 1.32, 1.60)):
        m.caixa((2.00, 0.03, 0.15), (0, y - 0.015, -0.34), MADEIRA, 0.01)
        for i in range(12):
            m.caixa((0.075, 0.17, 0.075), (-0.91 + i * 0.165, y + 0.085, -0.34), tubos[(i + j * 5) % 12], 0.014)
            m.bloco((0.055, 0.05, 0.002), (-0.91 + i * 0.165, y + 0.09, -0.3015), CREME)
    tampo(m, corpo=PESSEGO)
    for x, c in ((-0.40, "#B8402F"), (0.0, "#D9A441"), (0.40, "#8E5BA6")):
        m.tubo(0.055, 0.05, (x, TOPO + 0.025, -0.31), BRANCO, r2=0.08, lados=14)
        m.tubo(0.068, 0.006, (x, TOPO + 0.048, -0.31), c, lados=14)
    cadeiras(m)
    m.salvar(LOJA)

    m = Malha("mesa_manicure")  # 1,5 x 1,3 x 0,8: usa as banquetas da bancada
    m.caixa((1.5, 0.045, 0.78), (0, TOPO - 0.0225, 0), CREME, 0.02)
    for x in (-0.60, 0.60):
        m.caixa((0.24, 0.70, 0.60), (x, 0.36, -0.03), "pintura:" + PESSEGO, 0.03)
        for k in range(3):
            m.caixa((0.19, 0.17, 0.02), (x, 0.17 + k * 0.20, 0.272), CREME, 0.012)
            m.bola(0.014, (x, 0.17 + k * 0.20, 0.288), OURO, lados=8, aneis=5)
    m.caixa((0.98, 0.36, 0.03), (0, 0.55, -0.28), "pintura:" + PESSEGO, 0.012)
    m.caixa((1.30, 0.42, 0.02), (0, 0.97, -0.375), VINHO, 0.006)
    for y in (0.80, 1.02):
        m.caixa((1.30, 0.03, 0.12), (0, y, -0.32), MADEIRA, 0.01)
    for s in (-1, 1):
        m.caixa((0.03, 0.42, 0.12), (s * 0.65, 0.97, -0.32), MADEIRA, 0.01)
    esmaltes = ("#C8433B", "#F2B33D", "#E8896B", "#7A2A3F", "#A9D8C2", "#8E5BA6", "#FFF3E6", "#4FA39A", "#D9698A", "#5B7BD0", "#D9A441")
    for j, y in enumerate((0.815, 1.035)):
        for i in range(11):
            m.tubo(0.024, 0.055, (-0.55 + i * 0.11, y + 0.0275, -0.315), esmaltes[(i + j * 4) % 11], lados=8)
            m.tubo(0.011, 0.055, (-0.55 + i * 0.11, y + 0.08, -0.315), ESCURO, lados=6)
    m.tubo(0.045, 0.02, (0.66, TOPO + 0.01, -0.12), OURO, lados=12)  # luminária
    m.tubo(0.011, 0.36, (0.66, TOPO + 0.19, -0.12), OURO, lados=8)
    m.caixa((0.02, 0.02, 0.17), (0.66, TOPO + 0.36, -0.05), OURO, 0.006)
    m.tubo(0.075, 0.06, (0.66, TOPO + 0.33, 0.04), "pintura:" + PESSEGO, r2=0.035, lados=14)
    m.bola(0.03, (0.66, TOPO + 0.30, 0.04), "#FFF0C2", lados=8, aneis=5)
    m.salvar(LOJA)

    m = Malha("trono_pedicure")  # dois tronos com bacia de pé, de frente pra loja
    painel(m, 2.16, 0.90, PESSEGO, -0.46)
    tampo(m, corpo=MENTA)
    m.caixa((2.16, 0.07, 0.98), (0, 0.035, 0.0), MADEIRA, 0.02)
    for x in (-0.80, 0.80):
        m.caixa((0.54, 0.30, 0.44), (x, 0.28, -0.17), VINHO_E, 0.04)
        m.caixa((0.50, 0.13, 0.46), (x, 0.47, -0.15), "pintura:" + VINHO, 0.05)
        m.caixa((0.52, 0.78, 0.13), (x, 0.86, -0.36), "pintura:" + VINHO, 0.06)
        m.bola(0.26, (x, 1.24, -0.36), "pintura:" + VINHO, (1, 0.55, 0.26), lados=16, aneis=8)
        m.bola(0.04, (x, 1.41, -0.36), OURO, lados=10, aneis=6)
        for i in range(3):
            for j in range(2):
                m.bola(0.016, (x - 0.13 + i * 0.13, 0.80 + j * 0.20, -0.292), OURO, lados=6, aneis=4)
        for s in (-1, 1):
            m.caixa((0.075, 0.09, 0.42), (x + s * 0.27, 0.62, -0.14), "pintura:" + VINHO, 0.035)
            m.bola(0.035, (x + s * 0.27, 0.62, 0.075), OURO, lados=8, aneis=6)
        m.caixa((0.46, 0.17, 0.32), (x, 0.155, 0.29), BRANCO, 0.05)
        m.caixa((0.36, 0.012, 0.23), (x, 0.237, 0.29), AGUA, 0.004)
        for k in range(5):
            m.bola(0.018 + 0.006 * (k % 3), (x - 0.12 + k * 0.06, 0.245, 0.24 + 0.05 * (k % 3)), BRANCO, lados=7, aneis=5)
    toalha(m, -0.36, TOPO, -0.32, PESSEGO, 0.14)
    toalha(m, -0.26, TOPO, -0.32, CREME, 0.14)
    frasco(m, 0.26, TOPO, -0.32, MENTA_E, 0.12)
    vela(m, 0.38, TOPO, -0.32, PESSEGO)
    m.salvar(LOJA)

    m = Malha("maca_massagem")
    bambu(m, 2.16, 1.45, -0.40, 13)
    m.caixa((2.04, 0.10, 0.70), (0, TOPO - 0.05, 0.06), "pintura:" + CREME, 0.045)
    m.caixa((2.00, 0.05, 0.62), (0, TOPO - 0.125, 0.06), MADEIRA_E, 0.015)
    for x in (-0.86, 0.86):
        for z in (-0.18, 0.30):
            m.caixa((0.08, 0.64, 0.08), (x, 0.32, z), MADEIRA, 0.02)
    m.caixa((1.76, 0.03, 0.46), (0, 0.18, 0.06), MADEIRA, 0.01)
    for i in range(4):
        toalha(m, -0.60 + i * 0.11, 0.195, 0.06, (PESSEGO, CREME)[i % 2], 0.34, 0.05)
    m.caixa((0.34, 0.20, 0.30), (0.45, 0.295, 0.06), "#B98A55", 0.03)
    m.caixa((0.30, 0.085, 0.46), (-0.84, TOPO + 0.042, 0.06), "pintura:" + PESSEGO, 0.04)  # travesseiro
    m.caixa((0.26, 0.018, 0.71), (0.72, TOPO + 0.006, 0.06), VINHO, 0.008)
    m.caixa((1.7, 0.03, 0.12), (0, 1.02, -0.30), MADEIRA, 0.01)
    for x in (-0.62, 0.62):
        folhagem(m, x, 1.035, -0.30, 1.25)
    for x, c in ((-0.25, PESSEGO), (-0.15, CREME), (0.36, MENTA)):
        vela(m, x, 1.035, -0.30, c)
    for k, r in enumerate((0.055, 0.042, 0.030)):  # pedrinhas empilhadas
        m.bola(r, (0.12, 1.055 + k * 0.035, -0.30), ("#6B6570", "#8A8490", "#A9A3AE")[k], (1, 0.45, 0.8), lados=10, aneis=6)
    m.salvar(LOJA)

    m = Malha("ofuro_spa")  # 2,2 x 1,5 x 1,3: tina de madeira com tábua de banho
    bambu(m, 2.10, 1.45, -0.60, 13)
    for s in (-1, 1):
        for i in range(12):  # ripas da frente e de trás
            m.caixa((0.166, 0.66, 0.055), (-0.935 + i * 0.17, 0.35, s * 0.47), MADEIRA if i % 2 else "#B97F55", 0.016)
        for i in range(5):
            m.caixa((0.055, 0.66, 0.178), (s * 1.02, 0.35, -0.36 + i * 0.18), MADEIRA if i % 2 else "#B97F55", 0.016)
        for y in (0.17, 0.55):
            m.caixa((2.12, 0.045, 0.02), (0, y, s * 0.503), OURO, 0.008)
            m.caixa((0.02, 0.045, 1.0), (s * 1.053, y, 0), OURO, 0.008)
    m.caixa((1.96, 0.02, 0.88), (0, 0.55, 0), AGUA, 0.006)
    for k in range(16):  # espuma
        a = k * 2.4
        m.bola(0.05 + 0.02 * (k % 3), (math.cos(a) * 0.86, 0.565, math.sin(a) * 0.34), BRANCO, (1, 0.6, 1), lados=8, aneis=5)
    m.caixa((1.06, 0.045, 1.02), (0, TOPO - 0.0225, 0.0), "pintura:" + MADEIRA, 0.015)  # a tábua: é nela que se prepara
    for s in (-1, 1):
        m.caixa((0.05, 0.10, 1.0), (s * 0.44, TOPO - 0.09, 0.0), MADEIRA_E, 0.012)
    vela(m, -0.42, TOPO, -0.38, PESSEGO)
    vela(m, -0.33, TOPO, -0.40, CREME)
    folhagem(m, 0.42, TOPO, -0.38, 0.9)
    m.caixa((0.50, 0.16, 0.14), (0.0, 0.08, 0.57), MADEIRA_E, 0.02)  # degrau
    m.salvar(LOJA)

    m = Peca("cabine_estetica")  # poltrona, lupa de luz e vapor de ervas
    painel(m, 2.16, 1.40, CREME, borda=MENTA_E)
    for x, y, r, c in ((-0.72, 1.12, 0.16, MENTA), (-0.42, 1.00, 0.10, PESSEGO), (0.42, 1.12, 0.12, MENTA)):
        m.tubo(r, 0.03, (x, y, -0.39), c, (90, 0, 0), lados=20)
    tampo(m, cor=BRANCO, corpo=MENTA)
    for x, c in ((-0.38, MENTA_E), (-0.22, PESSEGO), (-0.06, "#E8D9A8")):
        m.tubo(0.045, 0.045, (x, TOPO + 0.022, -0.31), BRANCO, r2=0.066, lados=14)
        m.tubo(0.056, 0.006, (x, TOPO + 0.044, -0.31), c, lados=12)
    toalha(m, 0.18, TOPO, -0.31, CREME, 0.14)
    toalha(m, 0.28, TOPO, -0.31, PESSEGO, 0.14)
    frasco(m, 0.41, TOPO, -0.32, MENTA_E, 0.13)
    cadeira(m, 0.80, 0.08, MENTA_E)
    m.tubo(0.02, 1.44, (0.50, 0.72, -0.35), METAL, lados=8)
    m.caixa((0.42, 0.025, 0.025), (0.64, 1.43, -0.21), METAL, 0.008, (0, -45, 0))
    m.tubo(0.13, 0.035, (0.79, 1.42, -0.06), BRANCO, (20, 0, 0), lados=20)
    m.tubo(0.10, 0.038, (0.79, 1.42, -0.06), "#FFF0C2", (20, 0, 0), lados=20)
    m.caixa((0.34, 0.62, 0.34), (-0.80, 0.36, 0.02), "pintura:" + MENTA, 0.05)
    m.tubo(0.10, 0.16, (-0.80, 0.75, 0.02), BRANCO, r2=0.07, lados=14)
    m.tubo(0.03, 0.26, (-0.80, 0.93, 0.04), OURO, (18, 0, 0), lados=10)
    for k in range(4):
        m.bola(0.045 + 0.018 * k, (-0.80 + 0.03 * (-1) ** k, 1.10 + k * 0.085, 0.10 + 0.02 * k), BRANCO, lados=8, aneis=6)
    m.salvar(LOJA)

    m = Peca("estacao_tatuagem")  # vinho e dourado, desenhos na parede, apoio de braço
    painel(m, 2.16, 1.86, VINHO)
    for i, (x, y) in enumerate(((-0.86, 1.52), (-0.50, 1.52), (0.50, 1.52), (0.86, 1.52), (-0.86, 1.08), (0.86, 1.08))):
        m.caixa((0.30, 0.36, 0.025), (x, y, -0.385), OURO, 0.01)
        m.caixa((0.25, 0.31, 0.012), (x, y, -0.37), CREME, 0.004)
        z = -0.362
        c = (VINHO, MENTA_E, "#C8433B", "#3D6E8C", ESCURO, OURO)[i]
        if i % 3 == 0:  # estrela
            for k in range(5):
                m.caixa((0.035, 0.15, 0.006), (x + 0.035 * math.sin(math.tau * k / 5), y + 0.035 * math.cos(math.tau * k / 5), z), c, 0.002, (0, 0, -72 * k))
        elif i % 3 == 1:  # folha
            m.bola(0.09, (x, y, z), c, (0.5, 1.05, 0.06), (0, 0, -24), 12, 6)
            m.caixa((0.010, 0.22, 0.008), (x, y - 0.01, z + 0.004), ESCURO, 0.002, (0, 0, -24))
        else:  # coração
            for s in (-1, 1):
                m.bola(0.048, (x + s * 0.034, y + 0.025, z), c, (1, 1, 0.12), lados=12, aneis=6)
            m.caixa((0.094, 0.094, 0.010), (x, y - 0.012, z), c, 0.004, (0, 0, 45))
    for k in range(5):  # neon de estrela no meio
        a, b = math.tau * (k * 2) / 5, math.tau * (k * 2 + 2) / 5
        p, q = (0.23 * math.sin(a), 0.23 * math.cos(a)), (0.23 * math.sin(b), 0.23 * math.cos(b))
        m.caixa((math.dist(p, q), 0.022, 0.022), ((p[0] + q[0]) / 2, 1.42 + (p[1] + q[1]) / 2, -0.375), "#FFE2A0", 0.008,
                (0, 0, math.degrees(math.atan2(q[1] - p[1], q[0] - p[0]))))
    tampo(m, cor="#4A3A3F", corpo=VINHO)
    for i, c in enumerate((ESCURO, "#C8433B", "#E8896B", OURO, MENTA_E, "#3D6E8C", "#8E5BA6", CREME)):
        frasco(m, -0.42 + i * 0.075, TOPO, -0.33, c, 0.075, 0.021, ESCURO)
    m.caixa((0.20, 0.09, 0.13), (0.36, TOPO + 0.045, -0.31), METAL, 0.02)
    cadeira(m, 0.80, 0.08, "#4A3A3F")
    m.caixa((0.42, 0.70, 0.50), (-0.80, 0.36, 0.0), "pintura:" + VINHO_E, 0.03)
    for k in range(3):
        m.caixa((0.36, 0.18, 0.02), (-0.80, 0.18 + k * 0.21, 0.255), CREME, 0.01)
        m.caixa((0.12, 0.02, 0.02), (-0.80, 0.21 + k * 0.21, 0.272), OURO, 0.006)
    folhagem(m, -0.80, 0.71, 0.0, 1.8, OURO)
    m.salvar(LOJA)

    m = Malha("balcao_piercing")  # 1,5 x 1,6 x 0,8: joalheria pequena; usa as banquetas da bancada
    m.caixa((1.5, 0.04, 0.78), (0, TOPO - 0.02, 0), CREME, 0.018)
    m.caixa((1.42, 0.40, 0.64), (0, 0.24, -0.03), "pintura:" + VINHO, 0.03)
    m.caixa((1.36, 0.02, 0.58), (0, 0.45, -0.03), "#F0D9C0", 0.006)
    m.caixa((1.42, 0.28, 0.02), (0, 0.59, 0.28), "vidro:#DDF1F2", 0.006)
    for s in (-1, 1):
        m.caixa((0.035, 0.30, 0.64), (s * 0.70, 0.59, -0.03), OURO, 0.012)
    for i in range(9):  # joias na vitrine
        x, c = -0.56 + i * 0.14, (OURO, METAL, "#C8433B", MENTA_E)[i % 4]
        m.tubo(0.03, 0.03, (x, 0.475, 0.12), CREME, lados=10)
        m.bola(0.022, (x, 0.51, 0.12), c, lados=8, aneis=6)
    m.caixa((1.42, 0.74, 0.04), (0, 1.17, -0.36), "pintura:" + VINHO, 0.02)
    m.tubo(0.27, 0.03, (0, 1.20, -0.335), OURO, (90, 0, 0), lados=24)
    m.tubo(0.235, 0.036, (0, 1.20, -0.335), ESPELHO, (90, 0, 0), lados=24)
    m.caixa((0.03, 0.26, 0.004), (-0.07, 1.22, -0.314), BRANCO, 0.002, (0, 0, -24))
    for s in (-1, 1):
        for i in range(3):
            for j in range(3):
                x, y = s * (0.42 + i * 0.11), 1.02 + j * 0.16
                m.tubo(0.030, 0.012, (x, y, -0.335), (OURO, METAL, OURO)[(i + j) % 3], (90, 0, 0), lados=12)
                m.tubo(0.019, 0.014, (x, y, -0.335), VINHO_E, (90, 0, 0), lados=10)
    m.salvar(LOJA)


# --- balcão, expositores, enfeites -----------------------------------------------------------------

def moveis():
    m = Malha("balcao_salao")  # 2,1 x 0,70 x 0,80; o freguês fica no +Z
    m.caixa((2.1, 0.05, 0.80), (0, 0.675, 0), CREME, 0.018)
    m.caixa((2.0, 0.60, 0.62), (0, 0.35, -0.02), "pintura:" + PESSEGO, 0.05)
    m.caixa((2.04, 0.07, 0.64), (0, 0.035, -0.02), VINHO, 0.02)
    for i in range(13):  # frisos
        m.tubo(0.055, 0.50, (-0.93 + i * 0.155, 0.36, 0.285), "detalhe:" + (PESSEGO_E if i % 2 else PESSEGO), lados=10)
    m.caixa((2.04, 0.03, 0.03), (0, 0.635, 0.325), OURO, 0.01)
    folhagem(m, -0.90, 0.70, -0.20, 1.2, VINHO)
    m.salvar(LOJA)

    m = Malha("prateleira_beleza")  # 1,6 x 1,75 x 0,42: três prateleiras de frascos
    m.caixa((1.6, 1.62, 0.04), (0, 0.83, -0.19), "pintura:" + PESSEGO, 0.02)
    for s in (-1, 1):
        m.caixa((0.05, 1.62, 0.40), (s * 0.775, 0.83, 0), CREME, 0.016)
    for y in (0.18, 0.66, 1.14):
        m.caixa((1.52, 0.035, 0.39), (0, y - 0.0175, 0), CREME, 0.01)
        m.caixa((1.52, 0.03, 0.015), (0, y - 0.015, 0.197), OURO, 0.005)
    m.caixa((1.64, 0.06, 0.42), (0, 1.665, 0), VINHO, 0.02)
    m.caixa((1.56, 0.12, 0.36), (0, 0.07, 0), VINHO, 0.02)
    lampadas(m, -0.66, 0.66, 1.66, 7, 0.215)
    m.salvar(LOJA)

    m = Malha("torre_esmaltes")  # 1,1 x 1,55 x 0,34: escadinha de vidrinhos
    for s in (-1, 1):
        m.caixa((0.045, 1.50, 0.32), (s * 0.53, 0.75, 0), VINHO, 0.016)
    m.caixa((1.06, 1.46, 0.03), (0, 0.75, -0.14), CREME, 0.012)
    for y in (0.40, 0.68, 0.96, 1.24):
        m.caixa((1.02, 0.03, 0.27), (0, y - 0.015, 0), "pintura:" + PESSEGO, 0.01)
    m.caixa((1.02, 0.30, 0.29), (0, 0.17, 0), VINHO, 0.02)
    m.tubo(0.13, 0.05, (0, 1.47, 0), OURO, (90, 0, 0), lados=20)
    m.tubo(0.05, 0.03, (0, 1.455, 0.04), "#C8433B", lados=10)
    m.tubo(0.022, 0.06, (0, 1.50, 0.04), ESCURO, lados=8)
    m.salvar(LOJA)

    m = Malha("sofa_espera")  # 1,5 x 0,85 x 0,75
    m.caixa((1.44, 0.26, 0.66), (0, 0.24, 0.02), "pintura:" + PESSEGO, 0.06)
    m.caixa((1.46, 0.46, 0.18), (0, 0.52, -0.26), "pintura:" + PESSEGO, 0.08)
    for i in range(5):
        m.bola(0.17, (-0.56 + i * 0.28, 0.72, -0.26), "pintura:" + PESSEGO, (0.95, 0.62, 0.55), lados=12, aneis=8)
    for s in (-1, 1):
        m.caixa((0.15, 0.22, 0.60), (s * 0.67, 0.44, 0.02), "pintura:" + PESSEGO, 0.07)
        m.caixa((0.24, 0.24, 0.10), (s * 0.40, 0.48, -0.10), (VINHO, MENTA)[s > 0], 0.045, (-14, 0, s * 8))
        for z in (-0.22, 0.26):
            m.tubo(0.025, 0.12, (s * 0.62, 0.06, z), OURO, r2=0.032, lados=8)
    m.salvar(LOJA)

    m = Malha("carrinho_beleza")  # 0,5 x 0,9 x 0,42
    for y in (0.14, 0.44, 0.74):
        m.caixa((0.46, 0.05, 0.36), (0, y, 0), "pintura:" + MENTA, 0.02)
    for x in (-0.20, 0.20):
        for z in (-0.15, 0.15):
            m.tubo(0.013, 0.72, (x, 0.42, z), OURO, lados=8)
            m.bola(0.035, (x, 0.035, z), ESCURO, lados=8, aneis=6)
    for i, c in enumerate((VINHO, PESSEGO_E, OURO)):
        frasco(m, -0.13 + i * 0.09, 0.765, -0.06, c, 0.11)
    m.tubo(0.02, 0.20, (0.04, 0.79, 0.09), ESCURO, (0, 0, 90), lados=8)
    m.tubo(0.04, 0.13, (-0.09, 0.79, 0.09), VINHO, (0, 0, 90), 0.032, 12)
    toalha(m, -0.08, 0.465, 0, CREME, 0.28, 0.05)
    toalha(m, 0.05, 0.465, 0, PESSEGO, 0.28, 0.05)
    m.caixa((0.30, 0.13, 0.22), (0, 0.23, 0), CREME, 0.02)
    m.salvar(LOJA)

    m = Malha("fonte_zen")  # 0,7 x 1,0 x 0,7: três bacias, água descendo
    m.tubo(0.32, 0.14, (0, 0.07, 0), MADEIRA_E, r2=0.34, lados=20)
    m.tubo(0.30, 0.012, (0, 0.146, 0), AGUA, lados=20)
    for y, r in ((0.40, 0.21), (0.66, 0.15), (0.88, 0.10)):
        m.tubo(r * 0.45, 0.10, (0, y, 0), CREME, r2=r, lados=18)
        m.tubo(r * 0.88, 0.010, (0, y + 0.052, 0), AGUA, lados=16)
        m.tubo(0.022, 0.28, (0.0, y - 0.10, 0), "#BFE9EF", lados=8)
    for k in range(9):
        a = k * 0.70
        m.bola(0.05, (math.cos(a) * 0.27, 0.15, math.sin(a) * 0.27), ("#A9A3AE", "#8A8490", CREME)[k % 3], (1, 0.6, 1), lados=8, aneis=5)
    m.salvar(LOJA)

    m = Malha("tapete_flor")  # 1,9 x 0,02 x 1,9
    for k in range(8):
        a = math.tau * k / 8
        m.tubo(0.36, 0.014, (math.cos(a) * 0.56, 0.007 + 0.0006 * (k % 2), math.sin(a) * 0.56), "pintura:" + PESSEGO, lados=20)
    m.tubo(0.66, 0.017, (0, 0.0085, 0), CREME, lados=28)
    m.tubo(0.44, 0.019, (0, 0.0095, 0), VINHO, lados=26)
    m.tubo(0.36, 0.021, (0, 0.0105, 0), "detalhe:" + PESSEGO, lados=26)
    m.salvar(LOJA)

    m = Malha("quadro_penteados")  # 1,1 x 0,8 x 0,05: três cabelos
    m.caixa((1.1, 0.8, 0.04), (0, 0.4, 0), OURO, 0.014)
    m.caixa((1.02, 0.72, 0.012), (0, 0.4, 0.018), CREME, 0.004)
    for x, c, tipo in ((-0.33, "#8A4F2E", 0), (0.0, VINHO, 1), (0.33, "#D9A441", 2)):
        m.bola(0.085, (x, 0.42, 0.024), "#EBB48F", (0.85, 1.1, 0.06), lados=14, aneis=8)
        m.caixa((0.05, 0.12, 0.006), (x, 0.31, 0.026), "#EBB48F", 0.002)
        if tipo == 2:
            for k in range(7):
                a = math.pi * k / 6
                m.bola(0.05, (x + math.cos(a) * 0.09, 0.45 + math.sin(a) * 0.09, 0.028), c, (1, 1, 0.14), lados=10, aneis=6)
            continue
        m.bola(0.11, (x, 0.49, 0.026), c, (1, 0.70, 0.08), lados=14, aneis=6)
        if tipo == 0:
            m.bola(0.055, (x, 0.60, 0.026), c, (1, 1, 0.12), lados=12, aneis=6)
        else:
            for s in (-1, 1):
                m.bola(0.06, (x + s * 0.085, 0.37, 0.026), c, (0.6, 1.9, 0.12), lados=10, aneis=6)
    m.salvar(LOJA)

    m = Malha("neon_tesoura")  # 1,0 x 0,7 x 0,07
    luz, luz2 = "#FFD9A8", "#A9F0D2"
    for s in (-1, 1):
        m.caixa((0.60, 0.030, 0.030), (0.14, 0.35, 0), luz, 0.01, (0, 0, s * 17))
        for k in range(12):  # argolas
            a = math.tau * k / 12
            m.caixa((0.062, 0.030, 0.030), (-0.24 + 0.11 * math.cos(a), 0.35 - s * 0.155 + 0.11 * math.sin(a), 0), luz2, 0.01, (0, 0, math.degrees(a) + 90))
    m.bola(0.022, (0.02, 0.35, 0.01), OURO, lados=8, aneis=6)
    m.salvar(LOJA)

    m = Malha("letreiro_salao")
    m.caixa((5.0, 0.72, 0.10), (0, 0.38, 0), "pintura:" + PESSEGO, 0.05)
    for y in (0.10, 0.66):
        m.caixa((4.8, 0.05, 0.03), (0, y, 0.05), OURO, 0.01)
    m.tubo(0.24, 0.05, (-2.05, 0.38, 0.06), VINHO, (90, 0, 0), lados=24)
    m.bola(0.10, (-2.05, 0.38, 0.09), CREME, (0.5, 1.4, 0.2), lados=12, aneis=8)
    m.salvar(LOJA)


# --- o que se vende --------------------------------------------------------------------------------

def cartela(m, alt=0.17, larg=0.12):
    """Pendurado: a origem é o gancho, no alto, e a peça desce."""
    m.caixa((larg, alt, 0.006), (0, -alt / 2 - 0.01, 0), CREME, 0.003)
    m.caixa((larg, 0.035, 0.008), (0, -0.0275, 0), D, 0.003)


def produtos():
    m = Malha("frasco_xampu")
    m.caixa((0.075, 0.15, 0.05), (0, 0.078, 0), P, 0.02)
    m.caixa((0.055, 0.07, 0.003), (0, 0.075, 0.026), D, 0.001)
    m.tubo(0.012, 0.035, (0, 0.168, 0), CREME, lados=8)
    m.caixa((0.055, 0.016, 0.022), (0.012, 0.192, 0), CREME, 0.007)
    m.salvar(PROD)
    m = Malha("pote_creme")
    m.tubo(0.055, 0.06, (0, 0.03, 0), P, lados=16)
    m.tubo(0.058, 0.028, (0, 0.074, 0), D, lados=16)
    m.bola(0.014, (0, 0.09, 0), OURO, (1, 0.6, 1), lados=8, aneis=5)
    m.salvar(PROD)
    m = Malha("oleo_capilar")
    m.tubo(0.034, 0.085, (0, 0.0425, 0), P, lados=12)
    m.tubo(0.034, 0.02, (0, 0.095, 0), P, r2=0.014, lados=12)
    m.tubo(0.013, 0.05, (0, 0.125, 0), D, lados=8)
    m.bola(0.017, (0, 0.155, 0), D, (1, 1.2, 1), lados=8, aneis=6)
    m.salvar(PROD)
    m = Malha("caixa_tintura")
    m.caixa((0.085, 0.16, 0.055), (0, 0.08, 0), CREME, 0.006)
    m.caixa((0.087, 0.05, 0.057), (0, 0.028, 0), P, 0.006)
    m.bola(0.028, (0, 0.105, 0.027), P, (1, 1.25, 0.2), lados=12, aneis=6)
    m.caixa((0.03, 0.008, 0.002), (0, 0.062, 0.029), D, 0.001)
    m.salvar(PROD)
    m = Malha("secador_mao")
    m.tubo(0.045, 0.13, (0.0, 0.17, 0), P, (0, 0, 90), 0.038, 14)
    m.tubo(0.032, 0.05, (-0.088, 0.17, 0), D, (0, 0, 90), 0.036, 12)
    m.caixa((0.036, 0.13, 0.036), (0.03, 0.085, 0), P, 0.014, (0, 0, 8))
    m.caixa((0.09, 0.02, 0.07), (0.025, 0.01, 0), D, 0.008)
    m.salvar(PROD)
    m = Malha("vela_aroma")
    m.tubo(0.045, 0.075, (0, 0.0375, 0), P, lados=14)
    m.tubo(0.038, 0.004, (0, 0.077, 0), CREME, lados=12)
    m.tubo(0.003, 0.016, (0, 0.086, 0), ESCURO, lados=5)
    m.caixa((0.05, 0.03, 0.004), (0, 0.036, 0.044), D, 0.001)
    m.salvar(PROD)
    m = Malha("sais_banho")
    m.tubo(0.045, 0.10, (0, 0.05, 0), P, lados=14)
    m.tubo(0.03, 0.022, (0, 0.111, 0), MADEIRA, lados=10)
    m.caixa((0.06, 0.045, 0.004), (0, 0.05, 0.045), D, 0.001)
    m.salvar(PROD)
    m = Malha("roupao_rolo")
    m.tubo(0.062, 0.19, (0, 0.062, 0), P, (0, 0, 90), lados=16)
    m.tubo(0.034, 0.194, (0, 0.062, 0), D, (0, 0, 90), lados=12)
    m.tubo(0.0645, 0.022, (0, 0.062, 0), D, (0, 0, 90), lados=16)
    m.salvar(PROD)
    m = Malha("esmalte_vidro")
    m.tubo(0.026, 0.045, (0, 0.0225, 0), P, lados=12)
    m.tubo(0.026, 0.008, (0, 0.049, 0), P, r2=0.012, lados=12)
    m.tubo(0.012, 0.055, (0, 0.08, 0), D, r2=0.010, lados=10)
    m.salvar(PROD)
    m = Malha("escova_cabelo")
    cartela(m, 0.22, 0.11)
    m.caixa((0.058, 0.095, 0.022), (0, -0.095, 0.013), P, 0.01)
    m.caixa((0.020, 0.085, 0.018), (0, -0.18, 0.013), P, 0.008)
    for i in range(3):
        for j in range(4):
            m.bola(0.006, (-0.016 + i * 0.016, -0.065 - j * 0.02, 0.026), D, lados=5, aneis=4)
    m.salvar(PROD)
    m = Malha("kit_pentes")
    cartela(m, 0.18, 0.13)
    for k in range(2):
        x = -0.03 + k * 0.06
        m.caixa((0.012, 0.125, 0.008), (x - 0.014, -0.115, 0.009), P if k else D, 0.003)
        for j in range(8):
            m.bloco((0.022, 0.006, 0.005), (x + 0.002, -0.062 - j * 0.015, 0.009), P if k else D)
    m.salvar(PROD)
    m = Malha("kit_lixas")
    cartela(m, 0.18, 0.11)
    for k in range(3):
        m.caixa((0.022, 0.12, 0.006), (-0.032 + k * 0.032, -0.115, 0.008), (P, D, P)[k], 0.003)
    m.salvar(PROD)
    m = Malha("unhas_postica")
    cartela(m, 0.16, 0.14)
    for i in range(5):
        for j in range(2):
            m.bola(0.011, (-0.048 + i * 0.024, -0.075 - j * 0.045, 0.006), P if (i + j) % 2 else D, (1, 1.6, 0.4), lados=8, aneis=5)
    m.salvar(PROD)
    m = Malha("presilhas")
    cartela(m, 0.15, 0.13)
    for k in range(3):
        y = -0.065 - k * 0.032
        m.caixa((0.07, 0.012, 0.010), (0, y, 0.008), P, 0.004)
        for s in (-1, 1):
            m.bola(0.013, (s * 0.012, y, 0.016), D, (1.2, 1, 0.5), lados=8, aneis=5)
    m.salvar(PROD)
    m = Malha("mascara_sache")
    m.caixa((0.11, 0.15, 0.014), (0, -0.085, 0), P, 0.006)
    m.bola(0.036, (0, -0.085, 0.006), D, (0.85, 1.15, 0.15), lados=12, aneis=6)
    for s in (-1, 1):
        m.caixa((0.016, 0.004, 0.002), (s * 0.013, -0.078, 0.0125), P, 0.001)
    m.salvar(PROD)
    m = Malha("tatuagem_adesiva")
    m.caixa((0.12, 0.16, 0.005), (0, -0.09, 0), CREME, 0.002)
    m.caixa((0.12, 0.03, 0.007), (0, -0.025, 0), D, 0.002)
    for k in range(5):
        a = math.tau * k / 5
        m.caixa((0.014, 0.05, 0.003), (-0.025 + 0.012 * math.sin(a), -0.07 + 0.012 * math.cos(a), 0.004), P, 0.001, (0, 0, -72 * k))
    m.bola(0.018, (0.028, -0.125, 0.003), P, (0.6, 1.2, 0.1), (0, 0, -24), 8, 5)
    m.salvar(PROD)
    m = Malha("touca_cetim")
    m.bola(0.065, (0, -0.075, 0), P, (1, 0.9, 0.42), lados=14, aneis=8)
    m.tubo(0.058, 0.014, (0, -0.125, 0), D, lados=14)
    m.bola(0.012, (0, -0.012, 0), D, lados=6, aneis=5)
    m.salvar(PROD)
    m = Malha("joia_argola")
    m.caixa((0.075, 0.03, 0.06), (0, 0.015, 0), D, 0.008)
    for k in range(12):
        a = math.tau * k / 12
        m.bola(0.0075, (0.024 * math.cos(a), 0.056 + 0.024 * math.sin(a), 0), P, lados=6, aneis=4)
    m.bola(0.010, (0, 0.032, 0), "#BFE6EE", lados=8, aneis=5)
    m.salvar(PROD)


def bonecos():
    """O que o minijogo põe no tampo, visto de cima (fundo = -Z): mão, pés, rosto, costas, braço, bobes, bacia e pedras. A pele é `pintura`."""
    m = Malha("boneco_mao")
    m.caixa((0.20, 0.045, 0.15), (0, 0.0225, 0.04), P, 0.022)
    m.caixa((0.17, 0.052, 0.040), (0, 0.026, 0.125), VINHO, 0.015)
    for x, comp, a in ((-0.075, 0.125, 9), (-0.026, 0.155, 3), (0.026, 0.150, -3), (0.074, 0.115, -10)):
        r = math.radians(a)
        m.caixa((0.047, 0.038, comp), (x - math.sin(r) * comp / 2, 0.020, -0.03 - math.cos(r) * comp / 2), P, 0.017, (0, a, 0))
        m.bola(0.018, (x - math.sin(r) * (comp - 0.020), 0.038, -0.03 - math.cos(r) * (comp - 0.020)), D, (0.88, 0.32, 1.2), (0, a, 0), 10, 6)
    m.caixa((0.048, 0.040, 0.12), (0.125, 0.020, 0.035), P, 0.018, (0, -38, 0))
    m.bola(0.018, (0.150, 0.039, -0.002), D, (0.9, 0.35, 1.2), (0, -38, 0), 10, 6)
    m.salvar("oficina")
    m = Malha("boneco_cabeca")  # de frente, com a capa: as mechas da tinta caem por cima dela
    m.bola(0.155, (0, 0.0, 0.10), VINHO, (1.35, 0.06, 1.0), lados=26, aneis=7)
    m.bola(0.112, (0, 0.012, -0.12), D, (1.18, 0.24, 0.90), lados=24, aneis=9)
    m.bola(0.080, (0, 0.026, -0.105), P, (0.98, 0.34, 1.08), lados=20, aneis=10)
    m.bola(0.088, (0, 0.036, -0.170), D, (1.05, 0.34, 0.50), lados=18, aneis=9)
    for s in (-1, 1):
        for k in range(3):
            m.caixa((0.011, 0.004, 0.005), (s * 0.032 + (k - 1) * 0.009, 0.052 - 0.001 * abs(k - 1), -0.100 - 0.004 * abs(k - 1)), "#3A2A2A", 0.0015, (0, -(k - 1) * 30, 0))
        m.bola(0.014, (s * 0.045, 0.046, -0.074), "#E8806A", (1, 0.22, 0.7), lados=8, aneis=5)
    for k in range(5):
        m.caixa((0.009, 0.004, 0.005), ((k - 2) * 0.0075, 0.047, -0.058 - 0.002 * (k - 2) ** 2), "#9E3D3D", 0.0015, (0, (k - 2) * 18, 0))
    m.salvar("oficina")
    m = Malha("boneco_pes")
    for s in (-1, 1):
        x = s * 0.095
        m.caixa((0.120, 0.060, 0.13), (x, 0.030, -0.04), P, 0.028)
        m.caixa((0.098, 0.074, 0.10), (x, 0.037, 0.045), P, 0.034)
        m.caixa((0.112, 0.080, 0.035), (x, 0.040, 0.092), VINHO, 0.015)
        m.bola(0.021, (x - s * 0.036, 0.036, -0.112), P, (1.05, 1, 1.2), lados=10, aneis=7)
        m.bola(0.011, (x - s * 0.036, 0.055, -0.118), D, (1, 0.35, 1), lados=8, aneis=5)
        for k in range(4):
            q = 0.0155 - k * 0.0014
            m.bola(q, (x - s * (0.006 - k * 0.0225), 0.032, -0.112 + 0.004 * k * k), P, (0.95, 1, 1.2), lados=8, aneis=6)
            m.bola(q * 0.5, (x - s * (0.006 - k * 0.0225), 0.032 + q * 0.88, -0.117 + 0.004 * k * k), D, (1, 0.4, 1), lados=8, aneis=5)
    m.salvar("oficina")
    m = Malha("boneco_rosto")
    m.bola(0.13, (0, 0.022, 0), P, (0.92, 0.32, 1.08), lados=22, aneis=11)
    m.bola(0.135, (0, 0.018, -0.105), D, (0.98, 0.30, 0.42), lados=18, aneis=9)
    m.caixa((0.215, 0.05, 0.03), (0, 0.035, -0.075), CREME, 0.014)
    for s in (-1, 1):
        m.bola(0.025, (s * 0.122, 0.020, 0.010), P, (0.7, 0.6, 1.1), lados=10, aneis=6)
        for k in range(3):
            m.caixa((0.014, 0.004, 0.006), (s * 0.048 + (k - 1) * 0.012, 0.0610 - 0.0012 * abs(k - 1), -0.002 - 0.005 * abs(k - 1)), "#3A2A2A", 0.0015, (0, -(k - 1) * 30, 0))
        m.bola(0.020, (s * 0.066, 0.053, 0.040), "#E8806A", (1, 0.22, 0.7), lados=10, aneis=5)
    m.bola(0.012, (0, 0.062, 0.030), P, (1, 0.8, 1.3), lados=8, aneis=6)
    for k in range(5):
        m.caixa((0.013, 0.004, 0.006), ((k - 2) * 0.011, 0.0580 - 0.0008 * abs(k - 2), 0.073 - 0.003 * (k - 2) ** 2), "#9E3D3D", 0.0015, (0, (k - 2) * 18, 0))
    m.salvar("oficina")
    m = Malha("boneco_costas")
    m.caixa((0.52, 0.020, 0.30), (0, 0.010, 0), CREME, 0.009)
    m.caixa((0.25, 0.055, 0.23), (-0.01, 0.040, 0), P, 0.026)
    m.caixa((0.075, 0.050, 0.27), (-0.105, 0.040, 0), P, 0.024)
    m.bola(0.055, (-0.195, 0.045, 0), ESCURO, (1, 0.75, 1), lados=14, aneis=8)
    m.caixa((0.15, 0.064, 0.25), (0.165, 0.042, 0), D, 0.022)
    m.salvar("oficina")
    m = Malha("boneco_braco")
    m.caixa((0.70, 0.022, 0.30), (0, 0.011, 0), VINHO, 0.010)
    m.caixa((0.52, 0.055, 0.235), (-0.04, 0.0495, 0), P, 0.026)
    m.caixa((0.13, 0.066, 0.265), (-0.29, 0.052, 0), D, 0.026)
    m.caixa((0.13, 0.044, 0.150), (0.265, 0.044, 0), P, 0.021)
    for k in range(4):
        m.caixa((0.065, 0.026, 0.028), (0.345, 0.040, -0.052 + k * 0.034), P, 0.012)
    m.caixa((0.026, 0.060, 0.175), (0.205, 0.050, 0), OURO, 0.012)
    m.salvar("oficina")
    m = Malha("boneco_bobes")
    m.bola(0.15, (0, 0.012, 0), P, (1.1, 0.26, 0.85), lados=20, aneis=10)
    for i in range(3):
        for j in range(3):
            x, z = (i - 1) * 0.092, (j - 1) * 0.070
            m.tubo(0.027, 0.080, (x, 0.050 - 0.012 * abs(i - 1), z), D, (0, 0, 90), lados=12)
            m.tubo(0.030, 0.012, (x, 0.050 - 0.012 * abs(i - 1), z), P, (0, 0, 90), lados=12)
    m.salvar("oficina")
    m = Malha("boneco_bacia")
    m.tubo(0.17, 0.070, (0, 0.035, 0), P, r2=0.20, lados=24)
    m.tubo(0.180, 0.006, (0, 0.069, 0), D, lados=24)
    for k in range(9):
        a = k * 2.4
        m.bola(0.017, (0.045 * math.sqrt(k + 0.5) * math.cos(a), 0.073, 0.045 * math.sqrt(k + 0.5) * math.sin(a)), ("#C8433B", BRANCO, "#F4BE98")[k % 3], (1.2, 0.25, 0.8), (0, k * 40, 0), 8, 5)
    m.salvar("oficina")
    m = Malha("boneco_pedras")
    m.caixa((0.34, 0.018, 0.24), (0, 0.009, 0), "#C98F63", 0.008)
    m.caixa((0.29, 0.010, 0.19), (0, 0.021, 0), D, 0.005)
    for x, z, r in ((-0.09, -0.035, 0.042), (0.005, -0.045, 0.036), (0.09, -0.025, 0.045), (-0.045, 0.045, 0.038), (0.050, 0.050, 0.040)):
        m.bola(r, (x, 0.040, z), P, (1.1, 0.5, 0.85), (0, x * 400, 0), 14, 8)
    m.salvar("oficina")


# --- o minijogo do cabelo: cadeira solta e ferramentas -----------------------------------------------

def olhando(d, sobe=0.0):
    """Eixos de uma ferramenta com o cabo indo pra `d`: a cara (+Y dela) fica virada pra quem joga (+Z), rodada `sobe` graus no cabo."""
    z = _uni(d)
    y = _uni(_menos((0, 0, 1), tuple(c * z[2] for c in z)))
    x = _vet(y, z)
    c, s = math.cos(math.radians(sobe)), math.sin(math.radians(sobe))
    return tuple(x[i] * c + y[i] * s for i in range(3)), tuple(y[i] * c - x[i] * s for i in range(3)), z


NA_MAO = (0.45, 0.50, 0.74)  # o cabo vem pra quem joga, subindo pra direita


def argola(m, cx, cz, rx, rz, r, cor, giro=0.0, y=0.0):
    g = math.radians(giro)
    pts = [(cx + rx * math.cos(a) * math.cos(g) - rz * math.sin(a) * math.sin(g), y, cz + rx * math.cos(a) * math.sin(g) + rz * math.sin(a) * math.cos(g)) for a in (math.tau * k / 10 for k in range(10))]
    m.varrer(pts, r, cor, lados=10, n=3, fecha=True, achata=1.15)


def ferramentas():
    """Origem = ponta que trabalha; o cabo sai pro +Z, subindo pra direita. Cada nó já vem girado: o que se mexe roda no Y dele."""
    m = Peca("salao_cadeira")
    cadeira(m, 0, 0, perto=True)
    m.salvar("oficina")
    ACO, VIVO, OURO_B, VINHO_B, PRETO = "cromado:#DCE4EA", "cromado:#F6F9FB", "dourado:" + OURO, "brilho:#8E3A58", "brilho:" + ESCURO  # vinho mais vivo: aparece em cima de cabelo escuro
    Z = (90, 0, 0)  # deita o torno e a chapa: o comprimento corre no Z

    m = Peca("salao_tesoura", olhando(NA_MAO), 1.45)  # fechada no zero; abre com rotação em Y: lamina_a pra +, lamina_b pra -
    for lado, nome in ((1, "lamina_a"), (-1, "lamina_b")):
        m.no(nome, (0, 0, 0.135))
        y = lado * 0.0022
        lam = curva([(-0.0012, -0.1350), (0.0055, -0.115), (0.0115, -0.075), (0.0135, -0.035), (0.0120, -0.008)], 4) + curva([(0.0120, -0.008), (0.006, 0.012), (-0.006, 0.030), (-0.016, 0.050), (-0.022, 0.066)], 4)[1:] \
            + curva([(-0.030, 0.062), (-0.022, 0.040), (-0.013, 0.016), (-0.0105, 0.0), (-0.0050, -0.012), (-0.0012, -0.020)], 4)
        m.chapa([(lado * a, b) for a, b in lam], 0.0040, ACO, (0, y, 0), Z, 0.0011)
        fio = curva([(-0.0010, -0.128), (0.0022, -0.108), (0.0042, -0.070), (0.0048, -0.028)], 4) + [(-0.0010, -0.024)]
        m.chapa([(lado * a, b) for a, b in fio], 0.0046, VIVO, (0, y, 0), Z, 0.0006)
        argola(m, lado * -0.036, 0.094, 0.0215, 0.0290, 0.0066, VINHO_B, lado * 14, y)
        argola(m, lado * -0.036, 0.094, 0.0150, 0.0225, 0.0030, OURO_B, lado * 14, y)
        if lado < 0:  # o apoio do mindinho
            m.varrer([(0.040, y, 0.120), (0.050, y + 0.001, 0.133), (0.064, y + 0.004, 0.140)], lambda t: 0.0046 - 0.001 * t, VINHO_B, lados=8, n=4)
        else:
            m.torno([(0.0085, 0.0015), (0.0085, 0.0040), (0.0070, 0.0058), (0.0001, 0.0066)], (0, y, 0), OURO_B, lados=18)
            m.bloco((0.011, 0.0010, 0.0020), (0, y + 0.0066, 0), "#8A6420", (0, 35, 0))
            m.torno([(0.0075, -0.0095), (0.0085, -0.0080), (0.0085, -0.006)], (0, y, 0), OURO_B, lados=18)
    m.salvar("oficina")

    m = Peca("salao_maquina", olhando(NA_MAO), 1.4)  # "pente" solto: some quando é pra raspar
    corpo = lambda x, y, z: (x * (1 - 0.16 * math.sin(max(0, z + 0.02) * 16)), y * (1 - 0.10 * math.sin(max(0, z + 0.02) * 16)) + 0.10 * max(0, z) ** 1.5, z)
    m.almofada((0.056, 0.046, 0.155), (0, 0, 0.115), VINHO_B, 0.021, dobra=corpo, m=(1, 1, 8), k=3)
    m.almofada((0.050, 0.040, 0.030), (0, 0, 0.036), ACO, 0.010, m=(1, 1, 1))
    m.almofada((0.0585, 0.0485, 0.008), (0, 0, 0.054), OURO_B, 0.0038, k=2)
    m.chapa([(-0.023, 0.026), (0.023, 0.026), (0.023, 0.014)] + [(0.0215 - k * 0.00307, 0.006 if k % 2 == 0 else 0.0135) for k in range(15)] + [(-0.023, 0.014)], 0.0042, VIVO, (0, -0.0105, 0), Z, 0.0006)
    m.chapa([(-0.021, 0.026), (0.021, 0.026), (0.021, 0.017)] + [(0.0195 - k * 0.00279, 0.0095 if k % 2 == 0 else 0.0155) for k in range(15)] + [(-0.021, 0.017)], 0.0034, "cromado:#9AA4AE", (0, -0.0062, 0), Z, 0.0005)
    m.almofada((0.014, 0.006, 0.030), (0, 0.0225, 0.105), ESCURO, 0.0028, k=1)
    m.almofada((0.011, 0.006, 0.012), (0, 0.0252, 0.099), OURO_B, 0.0028, k=1)
    for k in range(4):
        m.almofada((0.026, 0.0035, 0.0045), (0, 0.0218 + 0.0012 * k, 0.140 + k * 0.011), "brilho:" + VINHO, 0.0016, k=1)
    m.torno([(0.011, 0), (0.011, 0.010), (0.008, 0.016), (0.0055, 0.032)], (0, 0.008, 0.190), ESCURO, Z, 14)
    m.varrer([(0, 0.008, 0.215), (0.002, 0.008, 0.245), (0.018, 0.004, 0.268), (0.040, -0.006, 0.272), (0.058, -0.020, 0.262)], 0.0042, ESCURO, lados=8, n=4)
    m.no("pente")
    m.almofada((0.058, 0.010, 0.030), (0, -0.0155, 0.026), ESCURO, 0.004, k=1)
    for k in range(9):
        x = -0.0248 + k * 0.0062
        m.chapa([(0.040, 0.000), (0.014, 0.0085), (0.001, 0.0035), (0.000, 0.000), (0.004, -0.0035), (0.040, -0.004)], 0.0026, ESCURO, (x, -0.0155, 0), (0, -90, 0), 0.0006)
    for s in (-1, 1):
        m.almofada((0.0045, 0.030, 0.016), (s * 0.0275, -0.002, 0.036), ESCURO, 0.002, k=1)
    m.salvar("oficina")

    DEITADO = (0.80, 0.30, 0.52)  # pente e escovas passam de lado: o meio dos dentes é que toca o cabelo
    m = Peca("salao_pente", olhando(DEITADO, -50), 1.2)  # origem na ponta dos dentes, no meio deles; dentes pro -Y
    y = 0.030
    m.chapa(curva([(-0.088, y - 0.004), (-0.082, y + 0.014), (-0.04, y + 0.021), (0.03, y + 0.021), (0.078, y + 0.016), (0.094, y + 0.008)], 5)
            + curva([(0.110, y + 0.010), (0.150, y + 0.014), (0.196, y + 0.012), (0.206, y + 0.002), (0.196, y - 0.007), (0.150, y - 0.006), (0.110, y - 0.003)], 5) + [(0.088, y - 0.004)], 0.0095, VINHO_B, (0, 0, 0), (0, -90, 0), 0.003)
    for k in range(25):
        z, larga = -0.0845 + k * 0.0068, k < 11
        if larga and k % 2:
            continue
        w = 0.0024 if larga else 0.0015
        m.chapa([(z - w, y), (z - w * .9, 0.006), (z, 0.0), (z + w * .9, 0.006), (z + w, y)], 0.0052, VINHO_B, (0, 0, 0), (0, -90, 0), 0.0008)
    for s in (-1, 1):
        m.almofada((0.0012, 0.0045, 0.13), (s * 0.0050, y + 0.010, -0.006), OURO_B, 0.0005, k=1)
        m.torno([(0.0052, 0), (0.0052, 0.0006)], (s * 0.0048, y + 0.003, 0.188), OURO_B, (0, 0, -90 * s), 14)
    m.salvar("oficina")

    m = Peca("salao_escova", olhando(DEITADO, -50), 1.4)  # redonda; origem na beira das cerdas, no meio do rolo
    eixo = 0.036  # do meio do rolo até a ponta das cerdas
    m.torno([(0.0001, -0.062), (0.012, -0.060), (0.020, -0.054), (0.0225, -0.048), (0.0225, 0.048), (0.020, 0.054), (0.013, 0.060)], (0, eixo, 0), "cromado:#D9B3A0", Z, 22)
    for anel in range(8):
        for k in range(13):
            a = math.tau * (k + 0.5 * (anel % 2)) / 13
            z = -0.0435 + anel * 0.0124
            d = (math.cos(a), math.sin(a))
            m.tubo(0.0011, 0.0140, (d[0] * 0.0288, eixo + d[1] * 0.0288, z), ESCURO, (0, 0, math.degrees(a) - 90), 0.0008, 3)
            m.bola(0.0020, (d[0] * 0.0358, eixo + d[1] * 0.0358, z), CREME, lados=4, aneis=3)
    m.torno([(0.0135, 0), (0.0150, 0.003), (0.0150, 0.010), (0.0125, 0.013)], (0, eixo, 0.056), OURO_B, Z, 20)
    m.torno([(0.0105, 0.0), (0.0125, 0.012), (0.0105, 0.030), (0.0118, 0.060), (0.0145, 0.090), (0.0135, 0.110), (0.0085, 0.120), (0.0001, 0.122)], (0, eixo, 0.067), VINHO_B, Z, 20, 60)
    for k in range(3):
        m.torno([(0.0118, 0), (0.0132, 0.0018), (0.0118, 0.0036)], (0, eixo, 0.094 + k * 0.009), VINHO_E, Z, 16)
    m.salvar("oficina")

    SOPRO = (0.45, 0.32, 0.83)  # quase reto: o ar e a água saem pro -Z
    m = Peca("salao_secador", olhando(SOPRO, -100), 1.35)
    m.torno([(0.0190, 0.0), (0.0215, 0.0), (0.0215, 0.004), (0.0235, 0.030), (0.0275, 0.040), (0.0275, 0.046)], (0, 0, 0), PRETO, Z, 26, esc=(1.35, 0.70))
    m.torno([(0.0001, 0.0), (0.017, 0.0)], (0, 0, 0.0025), "#17141C", Z, 20, esc=(1.35, 0.62))
    m.torno([(0.0250, 0.040), (0.0285, 0.043), (0.0290, 0.052)], (0, 0, 0), OURO_B, Z, 28)
    m.torno([(0.0275, 0.050), (0.0310, 0.062), (0.0375, 0.092), (0.0425, 0.125), (0.0430, 0.150), (0.0405, 0.166)], (0, 0, 0), VINHO_B, Z, 30, 60)
    m.torno([(0.0415, 0.160), (0.0435, 0.164), (0.0435, 0.172), (0.0400, 0.178)], (0, 0, 0), OURO_B, Z, 30)
    m.torno([(0.0400, 0.172), (0.0380, 0.186), (0.0300, 0.196), (0.0001, 0.200)], (0, 0, 0), PRETO, Z, 26, 60)
    for k in range(3):
        m.torno([(0.0300 - k * 0.0085, 0.1950 + k * 0.0016), (0.0300 - k * 0.0085, 0.1985 + k * 0.0016), (0.0275 - k * 0.0085, 0.1995 + k * 0.0016)], (0, 0, 0), "#6B6572", Z, 22)
    m.almofada((0.030, 0.120, 0.036), (0, -0.088, 0.128), VINHO_B, 0.0145, (-10, 0, 0), dobra=lambda x, y, z: (x, y, z + 2.2 * y * y), m=(1, 6, 1), k=3)
    m.almofada((0.033, 0.010, 0.039), (0, -0.139, 0.147), OURO_B, 0.0045, (-16, 0, 0), k=1)
    for k, c in enumerate((OURO_B, CREME)):
        m.almofada((0.012, 0.018, 0.008), (0, -0.064 - k * 0.026, 0.1085 + k * 0.0015), c, 0.0034, (-12, 0, 0), k=1)
    m.varrer([(0, -0.142, 0.149), (0, -0.160, 0.152), (0.004, -0.178, 0.166), (0.014, -0.190, 0.186)], 0.0050, ESCURO, lados=8, n=4)
    m.salvar("oficina")

    m = Peca("salao_ducha", olhando(SOPRO, -100), 1.35)
    m.torno([(0.0001, 0.0015), (0.030, 0.0015), (0.0335, 0.0)], (0, 0, 0), "brilho:#F4F7F8", Z, 26)
    m.torno([(0.0335, 0.0), (0.0385, 0.0015), (0.0405, 0.008), (0.0385, 0.016), (0.030, 0.027), (0.019, 0.034), (0.0001, 0.037)], (0, 0, 0), ACO, Z, 30, 60)
    m.torno([(0.0400, 0.0060), (0.0418, 0.0085), (0.0400, 0.011)], (0, 0, 0), OURO_B, Z, 30)
    for r, n in ((0.0, 1), (0.010, 6), (0.019, 11), (0.0275, 16)):
        for k in range(n):
            a = math.tau * k / n
            m.bola(0.0019, (r * math.cos(a), r * math.sin(a), 0.0008), "#5FA9B5", (1, 1, 0.8), lados=5, aneis=2)
    m.varrer([(0, -0.004, 0.026), (0, -0.022, 0.040), (0, -0.050, 0.060), (0, -0.088, 0.084), (0, -0.126, 0.106)], lambda t: 0.0135 - 0.0020 * math.sin(t * math.pi), ACO, lados=14, n=5)
    m.varrer([(0, -0.050, 0.060), (0, -0.088, 0.084), (0, -0.116, 0.100)], lambda t: 0.0142 - 0.0016 * math.sin(t * math.pi), VINHO_B, lados=14, n=5)
    m.varrer([(0, -0.124, 0.105), (0, -0.131, 0.109)], 0.0135, OURO_B, lados=14, n=2)
    mang = curva([(0, -0.132, 0.110), (0, -0.152, 0.122), (0.006, -0.172, 0.142), (0.020, -0.182, 0.168), (0.040, -0.180, 0.190)], 5)
    m.varrer(mang, 0.0068, ACO, lados=8, n=1)
    for p0 in mang[3:-1:2]:
        m.bola(0.0079, p0, "cromado:#9AA4AE", (1, 1, 1), lados=8, aneis=5)
    m.salvar("oficina")

    m = Peca("salao_xampu", olhando((0.50, 0.62, 0.60)), 1.4)  # virado: o bico pinga na origem
    m.torno([(0.0030, 0.0), (0.0045, 0.0008), (0.0062, 0.010), (0.0095, 0.018), (0.0165, 0.020), (0.0185, 0.023), (0.0185, 0.038), (0.0170, 0.041)], (0, 0, 0), OURO_B, Z, 22)
    frente = [(0.0150, 0.040), (0.0165, 0.046), (0.0270, 0.058), (0.0335, 0.074), (0.0350, 0.100), (0.0330, 0.130), (0.0335, 0.160), (0.0330, 0.182), (0.0290, 0.190), (0.0001, 0.191)]
    m.torno(frente, (0, 0, 0), "pintura:" + MENTA, Z, 26, 60, esc=(1, 0.70))
    rot = curva([(-0.019, 0.092), (-0.021, 0.125), (-0.019, 0.160), (0, 0.168), (0.019, 0.160), (0.021, 0.125), (0.019, 0.092), (0, 0.084)], 4, True)
    for s in (1, -1):
        m.chapa(rot, 0.004, CREME, (0, s * 0.0228, 0), Z, 0.0012)
        for k in range(3):  # folhinhas
            m.bola(0.0105, ((k - 1) * 0.0085, s * 0.0252, 0.128 + 0.006 * abs(k - 1)), MENTA_E, (0.42, 0.14, 1.0), (0, (k - 1) * 38, 0), 8, 5)
        m.bloco((0.024, 0.0012, 0.0034), (0, s * 0.0252, 0.104), VINHO)
        m.bloco((0.016, 0.0012, 0.0026), (0, s * 0.0252, 0.098), OURO)
    m.salvar("oficina")

    m = Peca("salao_spray", esc=1.35)  # lata em pé e inclinada: o jato sai da origem pro -Z; a tinta é "pintura"
    g = (-24, 0, -20)
    def na_lata(x, y, z):  # da lata em pé pro lugar dela na mão
        a, c = math.radians(g[0]), math.radians(g[2])
        y, z = y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)
        return (x * math.cos(c) - y * math.sin(c), x * math.sin(c) + y * math.cos(c), z)
    bico = na_lata(0, 0.0, -0.0125)
    def lata(perfil, y, cor, **k):
        m.torno([(r, h + y) for r, h in perfil], tuple(-t for t in bico), cor, g, **k)
    def solto(x, y, z): return _menos(na_lata(x, y, z), bico)
    m.no("lata")
    lata([(0.0115, 0), (0.0125, 0.002), (0.0125, 0.013), (0.0105, 0.017), (0.0001, 0.018)], -0.008, "brilho:" + CREME, lados=18, quina=50)
    m.torno([(0.0035, 0), (0.0035, 0.0015), (0.0018, 0.0016)], solto(0, 0, -0.0118), ESCURO, (-90 + g[0], 0, g[2]), 10)
    lata([(0.0085, 0), (0.0085, 0.010)], -0.016, ACO, lados=14)
    lata([(0.0300, 0), (0.0310, 0.004), (0.0265, 0.011), (0.0160, 0.017), (0.0100, 0.018)], -0.034, ACO, lados=28, quina=50)
    lata([(0.0300, 0), (0.0322, 0.0025), (0.0322, 0.006), (0.0300, 0.0085)], -0.0405, VIVO, lados=28)
    lata([(0.0300, 0), (0.0318, 0.002), (0.0318, 0.007), (0.0295, 0.009)], -0.186, ACO, lados=28)
    m.no("tinta")
    lata([(0.0308, 0), (0.0308, 0.140)], -0.179, "pintura:#8E5BA6", lados=32)
    m.no("lata")
    lata([(0.0312, 0), (0.0312, 0.040)], -0.139, CREME, lados=32)
    for dy, r in ((0, 0.0105), (0.0100, 0.0055)):  # a gota do rótulo
        m.bola(r, solto(0, -0.1215 + dy, 0.0305), VINHO, (1, 1.12 if dy == 0 else 1.5, 0.22), g, 14, 7)
    m.salvar("oficina")

    m = Peca("salao_babyliss", olhando(NA_MAO), 1.35)  # origem na ponta fria; o cilindro tem 0,10
    m.torno([(0.0001, 0.0), (0.0070, 0.0010), (0.0105, 0.005), (0.0115, 0.011), (0.0115, 0.014)], (0, 0, 0), PRETO, Z, 20, 60)
    m.torno([(0.0135, 0.014), (0.0140, 0.016), (0.0140, 0.118), (0.0130, 0.121)], (0, 0, 0), "cromado:#E0A58E", Z, 24)
    m.no("presilha", (0, 0.0100, 0.128))  # abre com rotação em X
    m.almofada((0.0190, 0.0050, 0.098), (0, 0.0050, -0.058), ACO, 0.0022, dobra=lambda x, y, z: (x * (1 - 0.3 * max(0, -z / 0.049) ** 3), y - x * x * 32, z), m=(4, 1, 4), k=1)
    m.varrer([(0, 0.006, -0.012), (0, 0.010, 0.004), (0, 0.022, 0.020), (0, 0.024, 0.030)], 0.0042, ACO, lados=8, n=4)
    m.almofada((0.016, 0.006, 0.020), (0, 0.0265, 0.032), PRETO, 0.0028, (-8, 0, 0), k=1)
    m.no("corpo")
    m.torno([(0.0150, 0.119), (0.0175, 0.121), (0.0175, 0.129), (0.0150, 0.131)], (0, 0, 0), OURO_B, Z, 22)
    m.torno([(0.0150, 0.130), (0.0165, 0.145), (0.0150, 0.175), (0.0152, 0.215), (0.0170, 0.245), (0.0150, 0.262), (0.0085, 0.268)], (0, 0, 0), VINHO_B, Z, 24, 60)
    m.almofada((0.0110, 0.0050, 0.0110), (0, 0.0158, 0.190), OURO_B, 0.0024, k=1)
    for k in range(3):
        m.bola(0.0022, (0, 0.0156, 0.206 + k * 0.008), ("#F2A33C", CREME, CREME)[k], lados=8, aneis=5)
    m.varrer([(0, 0, 0.264), (0.001, -0.001, 0.284), (0.014, -0.006, 0.304), (0.034, -0.014, 0.308)], 0.0046, ESCURO, lados=8, n=4)
    m.salvar("oficina")

    m = Peca("salao_chapinha", olhando(NA_MAO, 52), 1.35)  # quase fechada; "braco_a" e "braco_b" giram em X no fundo do cabo
    for lado, nome in ((1, "braco_a"), (-1, "braco_b")):
        m.no(nome, (0, 0, 0.235))
        y = lado * 0.0115
        def arco(x, yy, z, l=lado): return (x * (1 - 0.18 * max(0, (z + 0.02) / 0.12)), yy + l * 0.0045 * math.sin(math.pi * max(0, min(1, (z + 0.06) / 0.16))), z)
        m.almofada((0.030, 0.0165, 0.236), (0, y, -0.117), VINHO_B, 0.0075, dobra=arco, m=(1, 1, 9), k=2)
        m.almofada((0.0255, 0.0045, 0.092), (0, lado * 0.0030, -0.186), "cromado:#E0A58E", 0.0018, k=1)
        m.almofada((0.0312, 0.0172, 0.006), (0, y, -0.132), OURO_B, 0.003, k=1)
        if lado > 0:
            for k in range(3):
                m.bola(0.0024, (0, y + 0.0132, -0.100 + k * 0.010), ("#F2A33C", CREME, CREME)[k], lados=8, aneis=5)
    m.no("corpo")
    m.torno([(0.0125, -0.0165), (0.0140, -0.0145), (0.0140, 0.0145), (0.0125, 0.0165)], (0, 0, 0.238), PRETO, (0, 0, 90), 22)
    m.torno([(0.0070, -0.0180), (0.0080, -0.0172), (0.0080, 0.0172), (0.0070, 0.0180)], (0, 0, 0.238), OURO_B, (0, 0, 90), 16)
    m.varrer([(0, 0, 0.248), (0.001, -0.002, 0.270), (0.014, -0.006, 0.288), (0.034, -0.012, 0.290)], 0.0046, ESCURO, lados=8, n=4)
    m.salvar("oficina")

    m = Peca("salao_elastico", olhando(NA_MAO), 1.45)  # fofinho, de pano franzido, com pingente; origem no meio do furo
    vs, ts, A, B = [], [], 72, 12
    for i in range(A):
        a = math.tau * i / A
        r = 0.0165 * (1 + 0.16 * math.cos(a * 12) + 0.07 * math.cos(a * 19 + 1))
        for j in range(B):
            b = math.tau * j / B + 0.25 * math.sin(a * 12)
            vs.append((math.cos(a) * (0.040 + r * math.cos(b)), r * 0.95 * math.sin(b), math.sin(a) * (0.040 + r * math.cos(b))))
            p, q = i * B + j, (i + 1) % A * B + j
            ts += [p, q, i * B + (j + 1) % B, q, (i + 1) % A * B + (j + 1) % B, i * B + (j + 1) % B]
    m.liso("pintura:#D9698A", vs, ts, quina=75)
    m.torno([(0.0001, 0), (0.008, 0.0005), (0.0095, 0.003), (0.008, 0.0055), (0.0001, 0.006)], (0, 0.014, 0.040), OURO_B, lados=18, quina=60)
    m.bola(0.0048, (0, 0.0205, 0.040), "brilho:#FFF7EA", lados=12, aneis=8)
    for s in (-1, 1):  # lacinho
        m.bola(0.0165, (s * 0.0195, 0.0150, 0.0440), "detalhe:" + CREME, (1.0, 0.42, 0.72), (0, s * 20, s * 8), 14, 8)
        m.varrer([(s * 0.004, 0.014, 0.046), (s * 0.010, 0.013, 0.060), (s * 0.017, 0.011, 0.073)], lambda t: 0.0032 + 0.0028 * t, "detalhe:" + CREME, lados=8, n=4, achata=0.5)
    m.salvar("oficina")

    m = Peca("salao_pomada", esc=1.35)  # aberto, mostrando o creme pra quem joga; encosta no cabelo pela beira do fundo (origem)
    g = (50, 0, -10)
    def no_pote(x, y, z):  # do pote em pé (boca em y = 0) pro lugar dele na mão
        a, c = math.radians(g[0]), math.radians(g[2])
        y, z = y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)
        return (x * math.cos(c) - y * math.sin(c) + 0.012, x * math.sin(c) + y * math.cos(c) - 0.030, z + 0.045)
    pote = no_pote(0, 0, 0)
    m.torno([(0.0001, -0.056), (0.0420, -0.056), (0.0450, -0.053), (0.0455, -0.046), (0.0440, -0.008), (0.0445, -0.002), (0.0420, 0), (0.0395, -0.002), (0.0395, -0.010)], pote, VINHO_B, g, 32, 50)
    m.torno([(0.0452, -0.042), (0.0464, -0.040), (0.0466, -0.020), (0.0454, -0.018)], pote, OURO_B, g, 32)
    m.torno([(0.0400, -0.010), (0.0360, -0.0045), (0.0280, -0.0020), (0.0001, 0.0)], pote, "brilho:#F7DDB8", g, 28, 70)
    m.varrer([no_pote(0.0235 * (1 - t) * math.cos(t * 9), 0.001 + 0.016 * t, 0.0235 * (1 - t) * math.sin(t * 9)) for t in (k / 12 for k in range(13))], lambda t: 0.0078 * (1 - t * 0.62), "brilho:#FFEBCF", lados=9, n=3)
    m.torno([(0.0470, -0.019), (0.0485, -0.017), (0.0485, -0.005), (0.0455, -0.001), (0.0340, 0.0), (0.0330, 0.0012), (0.0001, 0.0015)], (0.086, -0.050, 0.030), OURO_B, (62, 0, -30), 32, 40)  # a tampa, do lado
    m.salvar("oficina")

    m = Peca("salao_tonico", olhando(NA_MAO), 1.65, ("frasco",))  # "gota" e "conta_gotas" na origem; o "frasco" vem atrás
    m.no("gota")
    m.torno([(0.0001, -0.0015), (0.0042, 0.0006), (0.0052, 0.0040), (0.0042, 0.0080), (0.0018, 0.0120), (0.0001, 0.0140)], (0, 0, 0), "brilho:#5DBB7E", Z, 14, 70)
    m.no("conta_gotas")
    m.torno([(0.0014, 0.012), (0.0022, 0.014), (0.0034, 0.026), (0.0048, 0.032), (0.0048, 0.070)], (0, 0, 0), "vidro:#DDF1F2", Z, 14)
    m.torno([(0.0010, 0.014), (0.0024, 0.026), (0.0036, 0.033), (0.0036, 0.060), (0.0001, 0.0605)], (0, 0, 0), "brilho:#5DBB7E", Z, 12)
    m.torno([(0.0125, 0.068), (0.0140, 0.070), (0.0140, 0.086), (0.0120, 0.089)], (0, 0, 0), OURO_B, Z, 22)
    for k in range(14):
        a = math.tau * k / 14
        m.bloco((0.0016, 0.0016, 0.013), (math.cos(a) * 0.0142, math.sin(a) * 0.0142, 0.078), "dourado:#B98A30", (0, 0, math.degrees(a)))
    m.torno([(0.0080, 0.088), (0.0095, 0.092), (0.0085, 0.102), (0.0125, 0.116), (0.0130, 0.128), (0.0095, 0.139), (0.0001, 0.143)], (0, 0, 0), VINHO_B, Z, 20, 60)
    m.no("frasco", (0.052, -0.078, 0.050))
    m.torno([(0.0001, 0.0), (0.0270, 0.0), (0.0295, 0.003), (0.0295, 0.060), (0.0270, 0.070), (0.0170, 0.078), (0.0115, 0.081), (0.0115, 0.090), (0.0125, 0.0905), (0.0125, 0.0935), (0.0090, 0.0935), (0.0090, 0.086)], (0, 0, 0), "brilho:#2F7D5B", (6, 0, -8), 26, 50)
    m.torno([(0.0299, 0.014), (0.0299, 0.052)], (0, 0, 0), CREME, (6, 0, -8), 26)
    m.bola(0.0115, (-0.004, 0.0290, 0.0330), MENTA_E, (0.50, 1.1, 0.16), (0, 0, 24), 10, 6)
    m.bola(0.0115, (0.0100, 0.0330, 0.0320), "#4F9379", (0.42, 0.9, 0.16), (0, 8, -40), 10, 6)
    m.salvar("oficina")

    m = Peca("salao_pincel", olhando(NA_MAO), 1.4)  # o pincel das mechas; a tinta das cerdas é "pintura"
    m.chapa([(-0.015, 0.0035), (-0.011, 0.0), (0.011, 0.002), (0.015, 0.0055), (0.0185, 0.030), (-0.0185, 0.030)], 0.0085, "pintura:#8E5BA6", (0, 0, 0), Z, 0.0026)
    m.chapa([(-0.0185, 0.0285), (0.0185, 0.0285), (0.0195, 0.046), (-0.0195, 0.046)], 0.0092, "#4A3A3F", (0, 0, 0), Z, 0.0020)
    for k in range(7):
        m.bloco((0.0009, 0.0098, 0.016), (-0.0150 + k * 0.0050, 0, 0.038), "#6B5860")
    m.chapa([(-0.0215, 0.045), (0.0215, 0.045), (0.0215, 0.060), (0.013, 0.070), (-0.013, 0.070), (-0.0215, 0.060)], 0.0120, OURO_B, (0, 0, 0), Z, 0.0028)
    m.chapa(curva([(0.0100, 0.068), (0.0085, 0.100), (0.0105, 0.150), (0.0090, 0.190), (0.0030, 0.222)], 5) + curva([(-0.0030, 0.222), (-0.0090, 0.190), (-0.0105, 0.150), (-0.0085, 0.100), (-0.0100, 0.068)], 5), 0.0100, VINHO_B, (0, 0, 0), Z, 0.0034)
    m.salvar("oficina")


if __name__ == "__main__":
    bonecos()
    ferramentas()
    estacoes()
    moveis()
    produtos()
