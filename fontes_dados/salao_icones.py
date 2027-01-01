#!/usr/bin/env python3
"""Ícones PNG transparentes (256x256) do salão: ramo, setores e serviços. Uso: python3 fontes_dados/salao_icones.py"""
import math
from pathlib import Path
from PIL import Image, ImageDraw

ALVO = Path(__file__).resolve().parent.parent / "assets" / "ui" / "icones"
E = 4  # desenha 4x maior e reduz: borda macia
CONT, VINHO, OURO, MENTA, CREME, PESS, PELE, CAB, VERM, AZUL = "#4A2A30", "#8E3349", "#E2AC3C", "#8FCDB0", "#FFF3E6", "#F2A980", "#E9B08A", "#8A4F2E", "#D8433B", "#8FD3DE"


class Q:
    def __init__(self, nome):
        self.nome, self.im = nome, Image.new("RGBA", (256 * E, 256 * E))
        self.d = ImageDraw.Draw(self.im)

    def pol(self, pts, cor, b=9):
        p = [(x * E, y * E) for x, y in pts]
        if b:
            self.d.line(p + p[:2], CONT, 2 * b * E, joint="curve")
            for x, y in p:
                self.d.ellipse([x - b * E, y - b * E, x + b * E, y + b * E], CONT)
        self.d.polygon(p, cor)

    def bola(self, x, y, rx, cor, b=9, ry=None, giro=0):
        ry, g = ry or rx, math.radians(giro)
        self.pol([(x + rx * math.cos(a) * math.cos(g) - ry * math.sin(a) * math.sin(g), y + rx * math.cos(a) * math.sin(g) + ry * math.sin(a) * math.cos(g))
                  for a in (math.tau * k / 48 for k in range(48))], cor, b)

    def ret(self, x0, y0, x1, y1, cor, r=16, b=9):
        if b:
            self.d.rounded_rectangle([(x0 - b) * E, (y0 - b) * E, (x1 + b) * E, (y1 + b) * E], (r + b) * E, CONT)
        self.d.rounded_rectangle([x0 * E, y0 * E, x1 * E, y1 * E], r * E, cor)

    def risco(self, pts, cor, w, b=0):
        for c, l in ((CONT, w + 2 * b), (cor, w)) if b else ((cor, w),):
            p = [(x * E, y * E) for x, y in pts]
            self.d.line(p, c, int(l * E), joint="curve")
            for x, y in p:
                self.d.ellipse([x - l * E / 2, y - l * E / 2, x + l * E / 2, y + l * E / 2], c)

    def brilho(self, x, y, r, cor="#FFFFFF"):
        self.pol([(x + (r if k % 2 == 0 else r * .32) * math.sin(math.tau * k / 8), y - (r if k % 2 == 0 else r * .32) * math.cos(math.tau * k / 8)) for k in range(8)], cor, 5)

    def salvar(self):
        self.im.resize((256, 256), Image.LANCZOS).save(ALVO / (self.nome + ".png"))
        print(self.nome, end=" ")


def girar(pts, a, cx, cy):
    r = math.radians(a)
    return [(cx + (x - cx) * math.cos(r) - (y - cy) * math.sin(r), cy + (x - cx) * math.sin(r) + (y - cy) * math.cos(r)) for x, y in pts]


def tesoura(q, cx=128, cy=128, s=1.0, abre=22):
    for lado in (-1, 1):
        lam = [(cx - 11 * s, cy + 12 * s), (cx + 11 * s, cy + 12 * s), (cx + 9 * s, cy - 88 * s), (cx, cy - 104 * s), (cx - 9 * s, cy - 88 * s)]
        q.pol(girar(lam, lado * abre, cx, cy), "#DCE4EA", 8)
        ax, ay = girar([(cx, cy + 62 * s)], lado * abre, cx, cy)[0]
        q.risco([(cx, cy), (ax, ay)], VINHO, 18 * s, 8)
        q.bola(ax + lado * -6 * s, ay + 14 * s, 31 * s, VINHO, 8, 36 * s, lado * abre)
        q.bola(ax + lado * -6 * s, ay + 14 * s, 15 * s, CREME, 7, 19 * s, lado * abre)
    q.bola(cx, cy, 9 * s, OURO, 6)


def mecha(q, x, cor, liso=True, y0=30, y1=222, w=40):
    if liso:
        q.pol([(x - w / 2, y0), (x + w / 2, y0), (x + w / 2, y1 - 24), (x, y1), (x - w / 2, y1 - 24)], cor)
        q.risco([(x - 6, y0 + 24), (x - 6, y1 - 46)], CREME, 6)
        return
    for k in range(5):
        q.bola(x + (9 if k % 2 else -9), y0 + 22 + k * (y1 - y0 - 40) / 4, w * .62, cor, 8, w * .5, 18 if k % 2 else -18)


def rosto(q, cor=PELE, cy=134, cabelo=CAB):
    q.bola(128, cy - 14, 88, cabelo, 9, 92)
    q.bola(128, cy + 10, 66, cor, 0, 72)
    q.d.pieslice([62 * E, (cy - 76) * E, 194 * E, (cy + 38) * E], 180, 360, fill=cabelo)
    for s in (-1, 1):
        q.risco([(128 + s * 40, cy + 14), (128 + s * 28, cy + 20), (128 + s * 16, cy + 14)], CONT, 7)
        q.bola(128 + s * 42, cy + 38, 11, "#E8806A", 0, 8)
    q.risco([(110, cy + 48), (128, cy + 58), (146, cy + 48)], CONT, 7)


def mao(q, cores):
    q.ret(66, 128, 190, 226, PELE, 34)
    for k, (x, y) in enumerate(((78, 72), (112, 44), (146, 48), (180, 82))):
        q.ret(x - 15, y, x + 15, 170, PELE, 15)
    q.ret(68, 140, 188, 222, PELE, 30, 0)
    for k, (x, y) in enumerate(((78, 72), (112, 44), (146, 48), (180, 82))):
        q.ret(x - 11, y + 5, x + 11, y + 38, cores[k % len(cores)], 11, 5)


def vidro(q, x, y, cor, s=1.0):
    q.ret(x - 17 * s, y - 92 * s, x + 17 * s, y - 8 * s, "#33303A", 8)
    q.ret(x - 40 * s, y, x + 40 * s, y + 84 * s, cor, 20)
    q.risco([(x - 22 * s, y + 20 * s), (x - 22 * s, y + 56 * s)], CREME, 9 * s)


def frasco(q, x, y, cor, s=1.0):
    q.ret(x - 10 * s, y - 40 * s, x + 10 * s, y, CREME, 4)
    q.ret(x - 40 * s, y - 58 * s, x + 14 * s, y - 40 * s, CREME, 8)
    q.ret(x - 42 * s, y, x + 42 * s, y + 124 * s, cor, 20)
    q.ret(x - 42 * s, y + 40 * s, x + 42 * s, y + 88 * s, CREME, 2, 0)


def gota(q, x, y, r, cor=AZUL):
    q.pol([(x, y - r * 1.7), (x + r * .85, y - r * .2), (x + r * .7, y + r * .6), (x, y + r), (x - r * .7, y + r * .6), (x - r * .85, y - r * .2)], cor, 7)


def pedra(q, x, y, rx, ry, cor):
    q.bola(x, y, rx, cor, 8, ry)
    q.risco([(x - rx * .5, y - ry * .35), (x - rx * .1, y - ry * .5)], "#FFFFFF", 6)


def coracao(q, x, y, s, cor, b=9):
    q.pol([(x + s * 16 * math.sin(t) ** 3, y - s * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in (math.tau * k / 48 for k in range(48))], cor, b)


def escova(q, cx, cy, a=-35, s=1.0):
    q.pol(girar([(cx - 13 * s, cy + 20 * s), (cx + 13 * s, cy + 20 * s), (cx + 11 * s, cy + 112 * s), (cx - 11 * s, cy + 112 * s)], a, cx, cy), OURO)
    q.pol(girar([(cx - 38 * s, cy - 78 * s), (cx + 38 * s, cy - 78 * s), (cx + 38 * s, cy + 22 * s), (cx - 38 * s, cy + 22 * s)], a, cx, cy), VINHO)
    for i in range(3):
        for j in range(4):
            x, y = girar([(cx + (i - 1) * 22 * s, cy - 62 * s + j * 23 * s)], a, cx, cy)[0]
            q.bola(x, y, 6 * s, CREME, 0)


def folha(q, x, y, s, a, cor="#4F9379"):
    q.pol(girar([(x, y - 60 * s), (x + 26 * s, y - 26 * s), (x + 24 * s, y + 14 * s), (x, y + 40 * s), (x - 24 * s, y + 14 * s), (x - 26 * s, y - 26 * s)], a, x, y), cor, 7)


def desenhos():
    q = Q("ramo_salao"); q.bola(128, 128, 104, PESS); q.bola(128, 128, 86, CREME, 0); tesoura(q, 128, 122, .82); q.salvar()
    q = Q("setor_cabelo"); frasco(q, 92, 92, MENTA, 1.0); escova(q, 178, 112, 18, .86); q.salvar()
    q = Q("setor_unhas"); vidro(q, 88, 128, VERM); vidro(q, 178, 150, OURO, .84); q.salvar()
    q = Q("setor_bemestar"); folha(q, 82, 92, 1.0, -34); folha(q, 174, 92, 1.0, 34); folha(q, 128, 80, 1.1, 0, MENTA)
    pedra(q, 128, 204, 78, 26, "#6B6572"); pedra(q, 128, 164, 58, 22, "#8A8493"); pedra(q, 128, 130, 38, 17, "#A9A3B1"); q.salvar()
    q = Q("setor_estilo"); q.bola(128, 152, 68, OURO); q.bola(128, 152, 42, CREME, 9); q.pol([(128, 30), (164, 58), (128, 102), (92, 58)], AZUL); q.risco([(108, 58), (128, 44)], "#FFFFFF", 6); q.salvar()
    q = Q("sv_corte_cabelo"); mecha(q, 54, CAB, True, 24, 150); mecha(q, 104, CAB, True, 24, 150); tesoura(q, 156, 146, .84, 30); q.salvar()
    q = Q("sv_penteado"); mecha(q, 66, CAB, False); escova(q, 168, 104, 20); q.salvar()
    q = Q("sv_corte_e_escova"); escova(q, 74, 104, 14, .9); tesoura(q, 170, 134, .80, 20); q.salvar()
    q = Q("sv_lavar_cabelo"); rosto(q, cy=150)
    for x, y, r in ((62, 84, 30), (104, 54, 36), (156, 56, 34), (198, 90, 28), (130, 90, 24)):
        q.bola(x, y, r, "#FFFFFF", 7)
    for x, y, r in ((62, 84, 30), (104, 54, 36), (156, 56, 34), (198, 90, 28), (130, 88, 26)):
        q.bola(x, y, r, "#FFFFFF", 0); q.bola(x - r * .3, y - r * .3, r * .28, AZUL, 0)
    q.salvar()
    q = Q("sv_hidratacao"); q.ret(44, 130, 212, 220, PESS, 26); q.ret(34, 104, 222, 142, CREME, 12); gota(q, 88, 66, 26, OURO); gota(q, 152, 58, 34, OURO); q.salvar()
    q = Q("sv_cachos_capacete"); q.pol([(40, 130), (48, 74), (84, 38), (128, 26), (172, 38), (208, 74), (216, 130)], MENTA); q.ret(30, 118, 226, 146, OURO, 12)
    for k in range(3):
        mecha(q, 76 + k * 52, CAB, False, 146, 236, 34)
    q.salvar()
    q = Q("sv_manicure"); mao(q, [VERM]); q.salvar()
    q = Q("sv_unhas_decoradas"); mao(q, [VERM, OURO, AZUL, "#8E5BA6"]); q.brilho(208, 40, 28); q.salvar()
    q = Q("sv_trancas")
    for k in range(6):
        for s in (-1, 1):
            q.bola(128 + s * 24, 44 + k * 27, 31 - k * 2, CAB if s < 0 else "#A5613A", 8, 20, s * 34)
    for s in (-1, 1):
        q.pol([(128, 206), (128 + s * 52, 184), (128 + s * 52, 230)], VINHO, 7)
    q.bola(128, 207, 13, OURO, 7); q.salvar()
    q = Q("sv_babyliss"); q.pol(girar([(112, 20), (144, 20), (144, 150), (112, 150)], 28, 128, 128), "#E3B7A0"); q.pol(girar([(106, 150), (150, 150), (146, 242), (110, 242)], 28, 128, 128), CONT)
    for k in range(5):
        x, y = girar([(128, 34 + k * 25)], 28, 128, 128)[0]
        q.bola(x, y, 38, CAB if k % 2 else "#A5613A", 7, 15, 8)
    q.salvar()
    q = Q("sv_penteado_festa"); q.bola(128, 62, 42, CAB); q.risco([(104, 66), (122, 44), (148, 50), (150, 72), (130, 78)], "#A5613A", 8); rosto(q, cy=158); q.risco([(150, 30), (206, 20)], OURO, 9, 6); q.bola(210, 19, 12, CREME, 7); q.salvar()
    q = Q("sv_corte_ousado"); q.pol([(64, 100), (52, 40), (92, 64), (104, 14), (134, 56), (168, 12), (172, 64), (210, 44), (192, 104)], VINHO); rosto(q, cy=150, cabelo=VINHO); q.salvar()
    UNHA = [(74, 226), (70, 120), (80, 60), (104, 32), (152, 32), (176, 60), (186, 120), (182, 226)]
    q = Q("sv_francesinha"); q.pol(UNHA, "#F6C4B4"); q.pol([(72, 104), (80, 60), (104, 32), (152, 32), (176, 60), (184, 104), (156, 82), (128, 76), (100, 82)], "#FFFFFF", 5); q.risco([(94, 130), (94, 186)], "#FFFFFF", 9); q.brilho(206, 46, 26); q.salvar()
    q = Q("sv_unha_gel"); q.pol(UNHA, VERM); q.risco([(96, 84), (92, 168)], "#FFFFFF", 13); q.ret(26, 8, 230, 46, "#8E6BFF", 14)
    for x in (52, 128, 204):
        q.risco([(x, 62), (x, 82)], "#B9A4FF", 9)
    q.salvar()
    q = Q("sv_alongamento"); q.pol([(88, 236), (84, 130), (96, 60), (128, 10), (160, 60), (172, 130), (168, 236)], "#E87FA6"); q.risco([(106, 92), (102, 170)], "#FFFFFF", 9)
    q.risco([(208, 40), (208, 216)], CONT, 7); q.pol([(208, 14), (226, 46), (190, 46)], OURO, 6); q.pol([(208, 242), (226, 210), (190, 210)], OURO, 6); q.salvar()
    q = Q("sv_unha_de_noiva"); mao(q, ["#FFFFFF"]); q.bola(112, 142, 21, OURO, 7); q.bola(112, 142, 11, PELE, 5); q.pol([(112, 100), (128, 114), (112, 132), (96, 114)], AZUL, 6); q.brilho(214, 50, 28); q.salvar()
    for nome, c in (("sv_coloracao", ("#C8433B", OURO, VINHO)), ("sv_mechas_fantasia", ("#4FA39A", "#8E5BA6", "#5B7BD0"))):
        q = Q(nome)
        for k in range(3):
            mecha(q, 48 + k * 46, c[k], nome == "sv_coloracao", 26, 224, 38)
        q.pol(girar([(196, 20), (220, 20), (218, 120), (198, 120)], 18, 208, 90), "#C98F63"); q.pol(girar([(188, 124), (228, 124), (222, 176), (208, 190), (194, 176)], 18, 208, 90), c[1]); q.salvar()
    for nome in ("sv_pedicure", "sv_escalda_pes"):
        q = Q(nome); a = nome == "sv_escalda_pes"
        for s in (-1, 1):
            x = 128 + s * 50
            q.bola(x, 150, 40, PELE, 9, 62)
            for k in range(4):
                q.bola(x - s * (24 - k * 17), 72 + k * 7, 14 - k * 1.5, PELE, 8)
            q.bola(x, 144, 38, PELE, 0, 56)
            for k in range(4):
                q.bola(x - s * (24 - k * 17), 70 + k * 7, 7 - k * .8, VERM if not a else "#FFFFFF", 0)
        if a:
            q.pol([(18, 156), (238, 156), (212, 232), (44, 232)], PESS); q.ret(18, 146, 238, 168, AZUL, 11)
            for x in (70, 128, 186):
                q.bola(x, 154, 12, "#FFFFFF", 0)
        q.salvar()
    for nome in ("sv_massagem", "sv_pedras_quentes"):
        q = Q(nome); q.ret(16, 176, 240, 222, MENTA, 16); q.bola(56, 144, 34, CAB); q.ret(84, 112, 236, 178, PELE, 30); q.ret(178, 104, 240, 184, CREME, 14)
        if nome == "sv_massagem":
            for x in (112, 152):
                q.bola(x, 92, 22, PESS, 8, 30, 20); q.risco([(x + 8, 72), (x + 26, 26)], PESS, 22, 8); q.bola(x, 92, 21, PESS, 0, 29, 20)
        else:
            for x in (108, 138, 168):
                pedra(q, x, 108, 17, 12, "#6B6572"); q.risco([(x, 78), (x + 7, 66), (x - 3, 52), (x + 4, 38)], VERM, 7)
        q.salvar()
    q = Q("sv_limpeza_pele"); rosto(q, cabelo=CREME); q.brilho(206, 60, 30); q.brilho(44, 186, 20); q.salvar()
    q = Q("sv_mascara_argila"); rosto(q, "#8FC7AE", cabelo=CREME)
    for s in (-1, 1):
        q.bola(128 + s * 28, 150, 23, "#CFE8A8", 7); q.bola(128 + s * 28, 150, 9, "#F3F8DC", 0)
    q.salvar()
    q = Q("sv_tatuagem"); q.pol([(14, 90), (170, 78), (242, 104), (242, 160), (170, 178), (14, 170)], PELE); coracao(q, 104, 128, 2.2, VERM, 6); q.ret(176, 72, 198, 186, OURO, 8, 6); q.salvar()
    q = Q("sv_tatuagem_flor"); q.pol([(14, 90), (170, 78), (242, 104), (242, 160), (170, 178), (14, 170)], PELE)
    for k in range(5):
        q.bola(96 + 24 * math.sin(math.tau * k / 5), 128 - 24 * math.cos(math.tau * k / 5), 17, "#8E5BA6", 5)
    q.bola(96, 128, 14, OURO, 5); folha(q, 152, 138, .5, 70); q.ret(180, 72, 202, 186, OURO, 8, 6); q.salvar()
    q = Q("sv_piercing"); q.bola(122, 104, 74, PELE, 9, 82); q.bola(108, 178, 40, PELE, 9, 42); q.bola(120, 110, 70, PELE, 0, 78); q.bola(108, 172, 38, PELE, 0, 40)
    q.bola(130, 104, 40, "#C98A66", 0, 50); q.bola(140, 112, 22, "#A86B4C", 0, 30); q.bola(106, 214, 24, OURO, 7); q.bola(106, 214, 11, CREME, 6); q.bola(64, 54, 13, AZUL, 7); q.salvar()
    q = Q("sv_banho_spa"); q.bola(128, 86, 40, PELE); q.d.pieslice([86 * E, 40 * E, 170 * E, 124 * E], 180, 360, fill=CAB); q.ret(20, 128, 236, 158, AZUL, 12)
    for x in (52, 92, 164, 206):
        q.bola(x, 130, 17, "#FFFFFF", 6)
    q.pol([(24, 150), (232, 150), (212, 230), (44, 230)], "#C98F63"); q.ret(26, 176, 230, 192, OURO, 4, 0); q.salvar()


# --- o minijogo do cabelo: ferramentas e penteados (cab_*) ------------------------------------------

CAB_L, CAB_E, ACO, ACO_E, ROSA, VERDE = "#B5713C", "#6B3A22", "#DCE4EA", "#A9B4BE", "#E87FA6", "#5DAE7E"


class QLiso(Q):
    """O mesmo desenho, com o contorno sem ondinhas: o pingo de cada quina fica um tico menor que o traço."""
    def traco(self, p, cor, l):
        self.d.line(p, cor, int(l), joint="curve")
        r = l / 2 - 1.6
        for x, y in p:
            self.d.ellipse([x - r, y - r, x + r, y + r], cor)

    def pol(self, pts, cor, b=9):
        p = [(x * E, y * E) for x, y in pts]
        if b:
            self.traco(p + p[:2], CONT, 2 * b * E)
        self.d.polygon(p, cor)

    def risco(self, pts, cor, w, b=0):
        for c, l in ((CONT, w + 2 * b), (cor, w)) if b else ((cor, w),):
            self.traco([(x * E, y * E) for x, y in pts], c, l * E)


def macio(pts, n=8, fecha=True):
    """Passa uma linha redonda pelos pontos."""
    k, r = len(pts), []
    for i in range(k if fecha else k - 1):
        p = [pts[(i + d) % k] if fecha else pts[max(0, min(k - 1, i + d))] for d in (-1, 0, 1, 2)]
        for j in range(n):
            t = j / n
            r.append(tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*p)))
    return r if fecha else r + [pts[-1]]


def arco(cx, cy, rx, ry, a0, a1, n=30):
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * k / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * k / n))) for k in range(n + 1)]


def gira(pts, a, c=(128, 128)):
    return girar(pts, a, *c)


def cara(q, cy=150, s=1.0, cor=PELE):
    """Rosto de frente, de olhos fechados e contente. O cabelo entra antes (atrás) e depois (franja)."""
    for l in (-1, 1):
        q.bola(128 + l * 62 * s, cy + 6 * s, 13 * s, cor, 8, 15 * s)
    q.bola(128, cy, 60 * s, cor, 9, 62 * s)
    for l in (-1, 1):
        q.bola(128 + l * 62 * s, cy + 6 * s, 9 * s, cor, 0, 11 * s)
        q.risco(arco(128 + l * 26 * s, cy + 2 * s, 11 * s, 9 * s, 20, 160, 10), CONT, 7 * s)
        q.bola(128 + l * 38 * s, cy + 24 * s, 10 * s, "#E8806A", 0, 7 * s)
    q.risco(arco(128, cy + 22 * s, 15 * s, 12 * s, 20, 160, 10), CONT, 7 * s)


def touca(q, cy=150, s=1.0, linha=-26, cor=CAB, fios=True, meio=0):
    """O cabelo no alto da cabeça, com a testa em curva. `linha`: altura da franja; `meio`: onde a risca parte."""
    topo = arco(128, cy - 4 * s, 68 * s, 72 * s, 184, 356, 30)
    baixo = macio([(128 + 66 * s, cy - 2 * s), (128 + 50 * s, cy + (linha + 2) * s), (128 + (28 + meio) * s, cy + (linha - 12) * s), (128 + meio * s, cy + (linha - 22) * s), (128 - (28 - meio) * s, cy + (linha - 12) * s), (128 - 50 * s, cy + (linha + 2) * s), (128 - 66 * s, cy - 2 * s)], 6, False)
    q.pol(topo + baixo, cor)
    if fios:
        for l in (-1, 1):
            q.risco(macio([(128 + (meio + l * 8) * s, cy - 58 * s), (128 + (meio * .5 + l * 30) * s, cy - 50 * s), (128 + l * 50 * s, cy - 28 * s)], 6, False), CAB_L, 6 * s)


def fita(q, x, y, s=1.0, cor=VINHO):
    for l in (-1, 1):
        q.pol([(x, y), (x + l * 24 * s, y - 15 * s), (x + l * 24 * s, y + 15 * s)], cor, 7)
    q.bola(x, y, 8 * s, OURO, 6)


def trancinha(q, pts, w, cor=CAB, claro="#A5613A"):
    """Gomos de trança ao longo de uma linha."""
    k = len(pts)
    for i, (x, y) in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(k - 1, i + 1)]
        d = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])) - 90
        m = w * (1 - .35 * i / k)
        for l in (-1, 1):
            g = math.radians(d)
            q.bola(x + l * m * .45 * math.cos(g), y + l * m * .45 * math.sin(g), m * .62, cor if l < 0 else claro, 7, m * .40, d + l * 34)


def faz_maquina(q, a=32):
    g = lambda p: gira(p, a)
    q.pol(g([(92, 52), (164, 52), (164, 34)] + [(160 - k * 8, 14 if k % 2 == 0 else 32) for k in range(9)] + [(92, 34)]), ACO, 8)
    q.pol(g(macio([(90, 56), (166, 56), (172, 110), (162, 170), (154, 218), (102, 218), (94, 170), (84, 110)], 6)), VINHO)
    q.pol(g([(86, 50), (170, 50), (172, 72), (84, 72)]), OURO, 8)
    q.pol(g(macio([(116, 94), (140, 94), (142, 128), (114, 128)], 5)), CONT, 0)
    q.pol(g(macio([(119, 97), (137, 97), (138, 111), (118, 111)], 5)), OURO, 0)
    for k in range(3):
        q.risco(g([(112, 152 + k * 16), (144, 152 + k * 16)]), "#B5536B", 7)
    q.risco(g(macio([(128, 228), (130, 240), (146, 250)], 5, False)), CONT, 14)


def cabeleireiro():
    def novo(n): return QLiso("cab_" + n)
    q = novo("tesoura"); tesoura(q, 128, 118, 1.06, 20)
    for l in (-1, 1):
        q.risco(girar([(128 - l * 2, 100), (128 - l * 2, 46)], l * 20, 128, 118), "#FFFFFF", 6)
    q.salvar()
    q = novo("tesoura_fio")  # a ponta do cabelo em degraus
    q.pol([(26, 20), (124, 20), (124, 118), (112, 92), (104, 150), (90, 112), (78, 178), (64, 128), (52, 158), (42, 106), (26, 128)], CAB)
    for x, y in ((44, 84), (68, 104), (92, 88)):
        q.risco([(x, 38), (x, y)], CAB_L, 7)
    tesoura(q, 168, 142, .84, 24); q.salvar()
    q = novo("maquina"); faz_maquina(q); q.salvar()
    q = novo("pente"); a = -38
    dentes = []
    for k in range(9):
        x = 48 + k * 17.5
        dentes += [(x - 5, 118), (x - 4, 168), (x, 174), (x + 4, 168), (x + 5, 118)]
    q.pol(gira([(34, 84), (46, 76), (200, 76), (222, 86), (222, 168), (216, 176), (204, 176), (198, 168), (196, 118)] + dentes[::-1] + [(38, 118)], a), OURO, 9)
    q.risco(gira([(52, 94), (196, 94)], a), CREME, 7); q.salvar()
    q = novo("escova"); a = 40
    for k in range(6):
        for l in (-1, 1):
            x, y = gira([(128 + l * 50, 34 + k * 19)], a)[0]
            q.risco([gira([(128, 34 + k * 19)], a)[0], (x, y)], CONT, 6)
            q.bola(x, y, 5, CREME, 5)
    q.pol(gira(macio([(100, 20), (156, 20), (162, 30), (162, 134), (154, 142), (102, 142), (94, 134), (94, 30)], 4), a), "#E3B7A0")
    for k in range(5):
        for j in range(3):
            x, y = gira([(108 + j * 20, 38 + k * 21 + (j % 2) * 8)], a)[0]
            q.bola(x, y, 5, CONT if (k + j) % 2 else CREME, 0)
    q.pol(gira([(108, 146), (148, 146), (148, 162), (108, 162)], a), OURO, 8)
    q.pol(gira(macio([(112, 166), (144, 166), (142, 190), (148, 226), (138, 246), (118, 246), (108, 226), (114, 190)], 6), a), VINHO)
    q.risco(gira(macio([(120, 184), (118, 206), (121, 228)], 5, False), a), "#C46A80", 7); q.salvar()
    q = novo("secador")
    q.pol(macio([(128, 150), (176, 146), (192, 196), (196, 232), (184, 242), (152, 242), (142, 232), (138, 190)], 6), VINHO)
    q.ret(146, 222, 194, 236, OURO, 5, 0)
    q.pol([(62, 64), (100, 74), (100, 130), (62, 140)], "#33303A")
    q.pol(macio([(96, 72), (136, 54), (186, 48), (222, 66), (234, 102), (222, 138), (186, 156), (136, 150), (96, 132)], 8), VINHO)
    q.bola(196, 102, 27, "#33303A", 0); q.bola(196, 102, 18, "#6B6572", 0); q.bola(196, 102, 8, "#33303A", 0)
    q.risco(macio([(114, 82), (136, 74), (158, 69)], 6, False), "#C46A80", 9)
    q.pol([(94, 68), (108, 62), (108, 142), (94, 136)], OURO, 7)
    for k, y in enumerate((72, 102, 132)):
        q.risco(macio([(46, y), (34, y - 7), (22, y + 5), (10, y - 3)], 6, False), AZUL, 8, 5)
    q.salvar()
    q = novo("ducha")
    q.risco(macio([(122, 88), (160, 62), (196, 74), (214, 112), (220, 160), (222, 196)], 8, False), ACO, 26, 9)
    q.risco([(219, 138), (222, 196)], VINHO, 26); q.risco([(214, 150), (216, 186)], "#C46A80", 6); q.risco(macio([(222, 212), (224, 228), (214, 240), (196, 244)], 6, False), ACO_E, 12, 8)
    q.pol(gira(macio([(44, 78), (64, 50), (100, 38), (136, 50), (156, 78)], 8, False) + [(156, 92), (44, 92)], -28, (100, 84)), ACO)
    q.pol(gira([(40, 82), (160, 82), (160, 100), (40, 100)], -28, (100, 84)), OURO, 8)
    for x, y, r in ((50, 158, 15), (94, 150, 15), (132, 132, 15), (64, 206, 14), (108, 198, 14), (146, 180, 14), (88, 242, 9)):
        gota(q, x, y, r)
    q.salvar()
    q = novo("xampu"); q.ret(106, 22, 150, 52, OURO, 8); q.ret(70, 20, 128, 36, OURO, 7); q.ret(108, 24, 148, 50, OURO, 6, 0); q.ret(94, 56, 162, 76, CREME, 8)
    q.pol(macio([(92, 84), (164, 84), (190, 106), (194, 150), (190, 222), (172, 240), (84, 240), (66, 222), (62, 150), (66, 106)], 6), MENTA)
    q.pol(macio([(88, 128), (168, 128), (174, 168), (168, 210), (88, 210), (82, 168)], 5), CREME, 0); folha(q, 112, 176, .44, -32); folha(q, 144, 176, .44, 32)
    for x, y, r in ((40, 92, 17), (222, 118, 21), (210, 64, 13), (34, 196, 12)):
        q.bola(x, y, r, "#FFFFFF", 7); q.bola(x - r * .3, y - r * .3, r * .3, AZUL, 0)
    q.salvar()
    q = novo("spray"); ROXO = "#8E5BA6"
    for x, y, r in ((34, 42, 14), (62, 24, 10), (66, 62, 16), (30, 82, 10), (16, 62, 6), (92, 44, 9), (56, 92, 7)):
        q.bola(x, y, r, ROXO, 6)
    q.ret(120, 28, 160, 62, CREME, 9); q.bola(123, 44, 5, CONT, 0); q.pol(macio([(104, 84), (118, 66), (162, 66), (176, 84)], 5, False), ACO_E); q.ret(92, 84, 188, 236, ROXO, 14)
    q.ret(92, 128, 188, 190, CREME, 0, 0); gota(q, 140, 168, 20, ROXO); q.ret(90, 78, 190, 94, ACO, 7, 7); q.ret(90, 224, 190, 240, ACO, 7, 7); q.risco([(106, 106), (106, 116)], "#C9A3DB", 8); q.risco([(106, 200), (106, 212)], "#C9A3DB", 8); q.salvar()
    q = novo("pincel_mecha")
    q.pol(macio([(38, 20), (104, 20), (108, 90), (98, 160), (84, 226), (68, 238), (52, 222), (44, 150), (34, 90)], 6), CAB)
    q.pol(macio([(38, 116), (70, 104), (108, 112), (98, 160), (84, 226), (68, 238), (52, 222), (44, 160)], 6), ROSA, 0)
    q.risco([(62, 38), (60, 88)], CAB_L, 7); q.risco([(66, 136), (68, 192)], "#F7B8CF", 8)
    a = 36; c = (158, 128)
    q.pol(girar([(144, 20), (172, 20), (170, 116), (146, 116)], a, *c), "#C98F63"); q.pol(girar([(126, 112), (190, 112), (190, 142), (126, 142)], a, *c), OURO)
    q.pol(girar(macio([(130, 146), (186, 146), (188, 180), (176, 204), (140, 196), (128, 178)], 5), a, *c), "#4A3A3F"); q.pol(girar(macio([(130, 172), (187, 176), (184, 200), (160, 212), (136, 204)], 5), a, *c), ROSA, 0); q.salvar()
    q = novo("chapinha")
    for l, r in ((-1, -9), (1, 9)):
        g = lambda p: girar(p, -32 + r, 196, 214)
        q.pol(g(macio([(196 + l * 4, 24), (196 + l * 26, 30), (196 + l * 30, 120), (196 + l * 20, 210), (196 + l * 2, 220)], 5, False)), VINHO)
        q.pol(g([(196 + l * 4, 30), (196 + l * 13, 30), (196 + l * 13, 104), (196 + l * 4, 104)]), "#E3B7A0", 5)
        q.pol(g([(196 + l * 3, 112), (196 + l * 30, 112), (196 + l * 28, 126), (196 + l * 3, 126)]), OURO, 0)
    q.bola(196, 214, 21, "#33303A"); q.bola(196, 214, 9, OURO, 0); q.risco(macio([(212, 228), (226, 240), (244, 238)], 5, False), CONT, 13)
    q.pol([(30, 132), (88, 132), (88, 222), (59, 242), (30, 222)], CAB); q.risco([(47, 148), (47, 212)], CAB_L, 8); q.risco([(69, 148), (69, 204)], CAB_E, 6)
    for x in (184, 211, 238):
        q.risco(macio([(x, 74), (x + 7, 62), (x - 5, 48), (x + 3, 34)], 5, False), VERM, 7)
    q.salvar()
    def ondas(x, w, amp, cor):
        e, d = [], []
        for k in range(75):
            v, m = 18 + k * 3, w / 2 * min(1, (77 - k) / 26) ** .6
            o = amp * math.sin(v / 17.5 + .4)
            e.append((x + o - m, v)); d.append((x + o + m, v))
        q.pol(e + d[::-1], cor)
        q.risco([(a + 13, b) for a, b in e[8:46]], CAB_L if cor == CAB else CAB, 7)
    q = novo("ondas")
    for k, c in enumerate((CAB, "#A5613A", CAB)):
        ondas(54 + k * 74, 42, 15, c)
    q.salvar()
    q = novo("cachos")  # três molinhas
    for j, x in enumerate((50, 128, 206)):
        for k in range(6):
            q.bola(x, 38 + k * 34, 27 - k, CAB_E, 8, 13, 24)
        for k in range(6):
            r = 29 - k
            q.pol(macio([(x - r, 30 + k * 34), (x - r + 4, 22 + k * 34), (x, 30 + k * 34), (x + r, 46 + k * 34), (x + r - 2, 58 + k * 34), (x, 52 + k * 34)], 6), CAB if (k + j) % 2 else "#A5613A", 7)
            q.risco([(x - r * .55, 34 + k * 34), (x + r * .25, 43 + k * 34)], "#D08F5C", 5)
    q.salvar()
    q = novo("crespo"); pts = [(128, 128)] + [(128 + 46 * math.cos(math.tau * k / 6), 128 + 46 * math.sin(math.tau * k / 6)) for k in range(6)] + [(128 + 88 * math.cos(math.tau * (k + .5) / 12), 128 + 88 * math.sin(math.tau * (k + .5) / 12)) for k in range(12)]
    for x, y in pts:
        q.bola(x, y, 29, CAB, 9)
    for x, y in pts:
        q.bola(x, y, 29, CAB, 0)
    for k, (x, y) in enumerate(pts):
        q.risco([(x + (3 + t * 1.25) * math.cos(t * .62 + k), y + (3 + t * 1.25) * math.sin(t * .62 + k)) for t in range(14)], CAB_L if k % 2 else CAB_E, 6)
    q.salvar()
    q = novo("trancado"); trancinha(q, [(76, 34 + k * 27) for k in range(7)], 46); trancinha(q, [(180, 34 + k * 27) for k in range(7)], 46); fita(q, 76, 226, .9); fita(q, 180, 226, .9, MENTA); q.salvar()
    q = novo("elastico")
    for k in range(14):
        a = math.tau * k / 14
        q.bola(128 + 72 * math.cos(a), 138 + 72 * math.sin(a), 30, ROSA, 9, 21, math.degrees(a))
    for k in range(14):
        a = math.tau * k / 14
        q.bola(128 + 72 * math.cos(a), 138 + 72 * math.sin(a), 27, "#F2A3C0" if k % 2 else ROSA, 0, 17, math.degrees(a))
        q.risco([(128 + 54 * math.cos(a + .22), 138 + 54 * math.sin(a + .22)), (128 + 90 * math.cos(a + .22), 138 + 90 * math.sin(a + .22))], "#B9547C", 5)
    for l in (-1, 1):
        q.pol(macio([(128, 62), (128 + l * 30, 30), (128 + l * 62, 34), (128 + l * 60, 84), (128 + l * 30, 88)], 6), CREME)
        q.risco([(128 + l * 20, 60), (128 + l * 42, 58)], "#E3CDB6", 7)
    q.bola(128, 62, 16, OURO); q.salvar()
    q = novo("pomada"); q.pol(gira(macio([(150, 56), (214, 50), (236, 70), (236, 96), (214, 116), (150, 110)], 6), -28, (190, 84)), OURO); q.pol(gira([(158, 72), (224, 72)] + [(224, 92), (158, 92)], -28, (190, 84)), "#F2CD7A", 0)
    q.pol([(34, 142), (34, 212), (56, 236), (176, 236), (198, 212), (198, 142)], VINHO); q.ret(34, 172, 198, 206, CREME, 0, 0); q.bola(116, 189, 11, VINHO, 0)
    q.bola(116, 140, 82, VINHO, 9, 28); q.bola(116, 138, 68, "#FBE3C0", 7, 20)
    q.pol(macio([(66, 138), (78, 118), (104, 112), (112, 90), (132, 78), (128, 96), (146, 112), (166, 124), (164, 140), (116, 152)], 6), "#FBE3C0", 8); q.pol(macio([(70, 138), (82, 122), (106, 116), (146, 116), (162, 128), (160, 140), (116, 149)], 6), "#FBE3C0", 0)
    q.risco(macio([(88, 132), (112, 126), (142, 130)], 6, False), "#E8C08A", 7); q.salvar()
    q = novo("tonico"); q.pol(macio([(88, 24), (116, 24), (122, 46), (114, 66), (90, 66), (82, 46)], 6), VINHO); q.ret(74, 70, 130, 96, OURO, 7); q.ret(84, 100, 120, 118, "#2F7D5B", 4)
    q.pol(macio([(70, 124), (134, 124), (160, 142), (162, 226), (148, 240), (56, 240), (42, 226), (44, 142)], 5), VERDE); q.ret(42, 160, 162, 214, CREME, 0, 0); q.risco([(58, 144), (58, 152)], "#A9E0BD", 8)
    folha(q, 90, 192, .48, -30); folha(q, 116, 192, .48, 30)
    for k, (x, y) in enumerate(((186, 150), (210, 112), (234, 74))):  # o cabelo crescendo
        q.risco(macio([(x, 234), (x - 6, (234 + y) / 2 + 10), (x + 5, y + 20), (x - 2, y)], 8, False), CAB, 13, 7)
    q.pol([(206, 14), (232, 46), (180, 46)], OURO, 7); q.salvar()
    for nome, l in (("girar_esq", -1), ("girar_dir", 1)):  # a seta dando a volta na cadeira
        q = novo(nome); e = lambda p: [(128 + (x - 128) * l, y) for x, y in p]
        volta = arco(128, 128, 98, 98, 118, 402, 60)
        q.risco(e(volta), OURO, 21, 9)
        x, y = 128 + 98 * math.cos(math.radians(44)), 128 + 98 * math.sin(math.radians(44))
        q.pol(e([(x - 42, y - 20), (x + 37, y + 2), (x - 26, y + 46)]), OURO, 9); q.risco(e(volta[-14:]), OURO, 21)
        q.risco(e(volta[6:26]), "#F4D08A", 6)
        q.ret(121, 142, 135, 176, ACO_E, 3, 7); q.ret(98, 172, 158, 184, ACO, 6, 7)
        q.pol(macio([(98, 66), (158, 66), (165, 78), (161, 122), (95, 122), (91, 78)], 5), VINHO, 8); q.ret(86, 118, 170, 142, VINHO, 11, 8); q.risco([(112, 82), (144, 82)], OURO, 7)
        for s in (-1, 1):
            q.ret(128 + s * 47 - 7, 100, 128 + s * 47 + 7, 114, CREME, 6, 6)
        q.salvar()
    q = novo("olho_dica")
    for k in range(7):
        a = math.radians(180 + 30 * k)
        q.risco([(128 + 88 * math.cos(a), 112 + 88 * math.sin(a)), (128 + 99 * math.cos(a), 112 + 99 * math.sin(a))], OURO, 11, 7)
    q.pol(macio([(128, 40), (172, 54), (194, 96), (182, 138), (160, 164), (156, 186), (100, 186), (96, 164), (74, 138), (62, 96), (84, 54)], 8), "#FFD95E")
    q.risco(macio([(112, 184), (110, 146), (96, 118), (112, 108), (128, 124), (144, 108), (160, 118), (146, 146), (144, 184)], 6, False), "#C98A1E", 7); q.risco(macio([(84, 100), (90, 78), (108, 64)], 6, False), "#FFF6CF", 10)
    q.ret(100, 190, 156, 208, ACO, 6); q.ret(104, 212, 152, 226, ACO_E, 6); q.bola(128, 236, 12, CONT, 0); q.salvar()
    q = novo("referencia"); a = -7; g = lambda p: gira(p, a)
    q.pol(g([(38, 24), (218, 24), (218, 240), (38, 240)]), "#FFFFFF"); q.pol(g([(56, 42), (200, 42), (200, 188), (56, 188)]), "#BFE3EA", 5)
    im = q.im; q2 = QLiso("x"); q2.bola(128, 140, 78, CAB, 9, 92); cara(q2, 148, .92); touca(q2, 148, .96, -24, meio=-14)
    foto = q2.im.rotate(-a, center=(128 * E, 128 * E)); janela = Image.new("L", foto.size); ImageDraw.Draw(janela).polygon([(x * E, y * E) for x, y in g([(59, 45), (197, 45), (197, 185), (59, 185)])], 255)
    im.paste(foto, (0, 0), Image.composite(foto.getchannel("A"), Image.new("L", foto.size), janela)); q.risco(g([(84, 214), (150, 214)]), "#D9C7B8", 9); coracao(q, *g([(182, 213)])[0], .85, VERM, 5)
    q.pol(g([(98, 10), (158, 10), (154, 38), (102, 38)]), OURO, 6); q.salvar()

    # penteados
    q = novo("coque"); q.bola(128, 54, 40, CAB); q.risco(arco(128, 54, 22, 20, 150, 400, 20), CAB_L, 7); q.ret(98, 82, 158, 98, VINHO, 7, 7); cara(q); touca(q, linha=-32); q.salvar()
    q = novo("rabo"); q.pol(macio([(150, 62), (196, 36), (232, 70), (236, 130), (220, 190), (196, 226), (190, 170), (192, 116), (172, 92)], 8), CAB); q.risco(macio([(190, 62), (212, 92), (212, 146), (204, 184)], 8, False), CAB_L, 8); q.bola(162, 76, 17, VINHO); cara(q, 156, .96); touca(q, 156, .96, -34); q.salvar()
    q = novo("marias")
    for l in (-1, 1):
        q.pol(macio([(128 + l * 56, 92), (128 + l * 94, 74), (128 + l * 116, 108), (128 + l * 112, 168), (128 + l * 92, 216), (128 + l * 78, 170), (128 + l * 74, 124)], 8), CAB); q.risco(macio([(128 + l * 90, 96), (128 + l * 100, 130), (128 + l * 95, 176)], 6, False), CAB_L, 8)
        q.bola(128 + l * 64, 96, 14, ROSA)
    cara(q, 144, .88); touca(q, 144, .90, -28); q.salvar()
    q = novo("tranca"); cara(q, 118, .92); touca(q, 118, .94, -28, meio=16); trancinha(q, [(190, 92), (200, 116), (203, 141), (201, 166), (196, 190)], 34); fita(q, 192, 218, .95); q.salvar()
    q = novo("duas_trancas"); cara(q, 116, .88); touca(q, 116, .90, -28)
    for l in (-1, 1):
        trancinha(q, [(128 + l * 66, 98), (128 + l * 74, 121), (128 + l * 77, 145), (128 + l * 76, 169), (128 + l * 73, 192)], 32); fita(q, 128 + l * 72, 219, .85, (VINHO, MENTA)[l > 0])
    q.salvar()
    q = novo("nago")  # o couro aparece entre as tranças rasteiras
    cara(q, 152); q.pol(arco(128, 148, 68, 72, 184, 356, 30) + macio([(194, 150), (176, 124), (154, 108), (128, 104), (102, 108), (80, 124), (62, 150)], 6, False), "#D99C76")
    for k in (-2, 2, -1, 1, 0):
        pts = macio([(128 + k * 11, 78 + abs(k) * 5), (128 + k * 19, 92 + abs(k) * 5), (128 + k * 25, 110 + abs(k) * 7)], 8, False)
        q.risco(pts, CAB, 17, 5)
        for t in range(4):
            (x, y), d = pts[2 + t * 4], k * 14
            a = math.radians(d + 90)
            for l in (-1, 1):
                q.risco([(x, y + 4), (x + l * 7 * math.cos(math.radians(k * 12)), y - 3)], CAB_L, 4)
    for l in (-1, 1):
        trancinha(q, [(128 + l * 74, 150), (128 + l * 78, 168), (128 + l * 79, 186), (128 + l * 78, 204)], 22); q.bola(128 + l * 77, 223, 9, OURO, 6)
    q.salvar()
    q = novo("topete"); q.pol(macio([(66, 112), (58, 70), (82, 34), (132, 16), (182, 24), (202, 52), (188, 78), (176, 84), (190, 112)], 8), CAB); cara(q, 158, .96); q.pol(macio([(70, 128), (62, 86), (82, 46), (130, 26), (178, 32), (196, 54), (176, 76), (150, 82), (186, 108), (186, 132), (166, 116), (126, 108), (92, 116)], 8), CAB)
    for k in range(3):
        q.risco(macio([(86 + k * 16, 96 - k * 4), (94 + k * 18, 64 - k * 4), (132 + k * 16, 44 + k * 4)], 6, False), CAB_L, 7)
    q.salvar()
    q = novo("moicano"); cara(q, 158, .96); q.pol(arco(128, 154, 65, 69, 192, 348, 30) + macio([(186, 138), (160, 116), (128, 110), (96, 116), (70, 138)], 6, False), "#C98F63"); 
    q.pol([(104, 122), (92, 60), (108, 74), (106, 24), (124, 56), (134, 8), (146, 56), (164, 26), (156, 76), (172, 64), (152, 122), (128, 114)], VINHO); q.risco([(126, 104), (130, 54)], "#C46A80", 8); q.risco([(146, 100), (152, 66)], "#C46A80", 7); q.risco([(110, 102), (112, 72)], "#C46A80", 6); q.salvar()
    q = novo("soltar"); q.pol(macio([(128, 30), (186, 44), (212, 100), (222, 170), (240, 222), (196, 236), (60, 236), (16, 222), (34, 170), (44, 100), (70, 44)], 8), CAB); cara(q, 138, .94); touca(q, 138, .98, -26, meio=-10)
    for l in (-1, 1):
        q.risco(macio([(128 + l * 76, 120), (128 + l * 84, 170), (128 + l * 82, 214)], 6, False), CAB_L, 8)
    for x, y, d in ((20, 108, -1), (236, 108, 1)):
        q.risco(macio([(x, y), (x + d * 9, y - 18), (x + d * 2, y - 36)], 5, False), OURO, 8, 5)
    q.salvar()
    q = novo("franja"); q.pol(macio([(128, 42), (186, 56), (206, 110), (206, 200), (184, 218), (72, 218), (50, 200), (50, 110), (70, 56)], 8), CAB); cara(q, 148, .94)
    q.pol(arco(128, 142, 66, 74, 184, 356, 30) + [(190, 142), (176, 130)] + [(168, 132), (88, 132), (80, 130), (66, 142)], CAB)
    for k in range(5):
        q.risco([(92 + k * 18, 92 - 8 * (2 - abs(k - 2))), (90 + k * 19, 120)], CAB_L if k % 2 == 0 else CAB_E, 7)
    q.risco([(22, 133), (52, 133)], VERM, 8, 5); q.risco([(204, 133), (234, 133)], VERM, 8, 5); q.salvar()
    q = novo("linha_reta"); q.pol([(30, 20), (160, 20), (160, 158), (30, 158)], CAB)
    for k in range(4):
        q.risco([(50 + k * 30, 38), (50 + k * 30, 138)], CAB_L if k % 2 == 0 else CAB_E, 8)
    for k in range(6):
        q.risco([(20 + k * 29, 182), (34 + k * 29, 182)], VERM, 9, 5)
    for k in range(4):
        q.pol(girar([(44 + k * 30, 210), (62 + k * 30, 210), (56 + k * 30, 234), (48 + k * 30, 234)], k * 37 - 40, 53 + k * 30, 222), CAB, 6)
    tesoura(q, 200, 168, .62, 24); q.salvar()

    # os serviços de cabelo que nasceram com o cabeleireiro
    q = QLiso("sv_degrade"); cara(q, 158, .96); q.pol(arco(128, 154, 66, 70, 186, 354, 30) + [(188, 146), (172, 128), (84, 128), (68, 146)], "#C98F63")
    q.pol(macio([(70, 112), (66, 66), (98, 34), (158, 34), (190, 66), (186, 112), (158, 102), (98, 102)], 8), CAB)
    for k in range(3):
        q.risco([(94 + k * 32, 54), (92 + k * 34, 88)], CAB_L, 7)
    q.pol([(196, 150), (232, 150), (236, 236), (192, 236)], VINHO); q.pol([(194, 150), (196, 126), (232, 126), (234, 150)], "#DCE6F0"); q.risco([(206, 130), (206, 144)], "#4A2A33", 5); q.risco([(222, 130), (222, 144)], "#4A2A33", 5); q.salvar()
    q = QLiso("sv_volume")  # a juba, com vento por baixo
    q.pol(macio([(128, 14), (180, 18), (222, 52), (246, 108), (240, 172), (214, 222), (170, 236), (86, 236), (42, 222), (16, 172), (10, 108), (34, 52), (76, 18)], 8), CAB); cara(q, 148, .84); touca(q, 148, .9, -22)
    for l in (-1, 1):
        q.risco(macio([(128 + l * 74, 64), (128 + l * 98, 116), (128 + l * 90, 176)], 6, False), CAB_L, 8); q.risco(macio([(128 + l * 44, 44), (128 + l * 78, 84), (128 + l * 74, 128)], 6, False), CAB_E, 7)
    q.salvar()
    q = QLiso("sv_surpreenda"); q.pol([(40, 120), (216, 120), (206, 232), (50, 232)], VINHO); q.pol([(112, 120), (144, 120), (144, 232), (112, 232)], OURO)
    tesoura(q, 104, 74, .62, 24); q.pol(girar([(150, 24), (176, 24), (176, 116), (150, 116)], 22, 163, 70), "#DCE6F0")
    for k in range(5):
        q.risco(girar([(178, 36 + k * 16), (196, 36 + k * 16)], 22, 163, 70), "#4A2A33", 7, 0)
    q.pol([(26, 112), (230, 112), (230, 142), (26, 142)], VINHO); q.pol([(112, 112), (144, 112), (144, 142), (112, 142)], OURO); q.salvar()
    q = QLiso("sv_cabelao"); q.pol(macio([(128, 22), (190, 40), (214, 100), (226, 170), (238, 236), (186, 244), (70, 244), (18, 236), (30, 170), (42, 100), (66, 40)], 8), CAB); cara(q, 132, .9); touca(q, 132, .94, -26)
    for l in (-1, 1):
        q.risco(macio([(128 + l * 74, 118), (128 + l * 84, 172), (128 + l * 80, 222)], 6, False), CAB_L, 8)
        q.pol([(128 + l * 40, 206), (128 + l * 62, 178), (128 + l * 84, 206), (128 + l * 70, 206), (128 + l * 70, 234), (128 + l * 54, 234), (128 + l * 54, 206)], OURO, 7)
    q.salvar()
    q = QLiso("sv_transformacao"); q.pol(macio([(128, 30), (186, 44), (208, 104), (212, 190), (128, 200), (44, 190), (48, 104), (70, 44)], 8), "#E87FA6"); cara(q, 142, .94); touca(q, 142, .98, -26, cor="#E87FA6", fios=False)
    for l in (-1, 1):
        q.risco(macio([(128 + l * 72, 112), (128 + l * 78, 150), (128 + l * 74, 180)], 6, False), "#F7B6CC", 8); q.risco(macio([(128 + l * 14, 84), (128 + l * 36, 92), (128 + l * 52, 112)], 6, False), "#F7B6CC", 7)
    for x, y, r in ((36, 50, 26), (222, 40, 30), (226, 218, 24), (34, 220, 20)):
        q.pol([(x, y - r), (x + r * .28, y - r * .28), (x + r, y), (x + r * .28, y + r * .28), (x, y + r), (x - r * .28, y + r * .28), (x - r, y), (x - r * .28, y - r * .28)], OURO, 6)
    q.salvar()


# --- o minijogo das unhas (un_*) ----------------------------------------------------------------------

UNHA_N, GEL = "#F8CBBE", "#F7B6CC"


def contorno(f, a):
    """O mesmo desenho das unhas do jogo (unha_viva.gd)."""
    return {"redonda": 1 - .26 * (1 - math.sqrt(1 - .96 * a * a)), "quadrada": 1.02 - .10 * a ** 7, "amendoada": 1.18 - .40 * a ** 2.1, "bailarina": 1.36 - .05 * a ** 5, "stiletto": 1.50 - .12 * a * a}[f]


def afinado(f, t):
    c = lambda d, w: max(0, min(1, (t - d) / w))
    return {"redonda": 1 - .04 * t ** 3, "quadrada": 1 - .02 * t, "amendoada": 1 - .24 * c(.35, .65) ** 1.8, "bailarina": 1 - .48 * c(.30, .70) ** 1.25, "stiletto": 1 - .90 * c(.22, .78) ** 1.55}[f]


def unha_pts(f, x, y, s, de=0.0):
    """Contorno da unha com a cutícula em y e a ponta pra cima. `de`: começa nessa altura (a francesinha)."""
    lado = [(afinado(f, de + (1 - de) * k / 14) * .5, .30 * (1 - de) * (1 - k / 14) + (de + (1 - de) * k / 14) * contorno(f, 1)) for k in range(15)]
    topo = [(afinado(f, 1) * .5 * (k / 7), contorno(f, abs(k / 7))) for k in range(7, -8, -1)]
    base = [(-.5 * math.cos(a) * afinado(f, de), .30 * (1 - de) + de * contorno(f, 1) + (-.30 if de == 0 else .10) * math.sin(a)) for a in (math.pi * k / 14 for k in range(1, 14))]
    return [(x + a * s, y - b * s) for a, b in lado + topo + [(-a, b) for a, b in lado[::-1]] + base]


def dedo(q, f="redonda", cor=UNHA_N, x=128, y=168, s=104, pele=PELE):
    q.pol(macio([(x - .74 * s, 262), (x - .76 * s, y - .10 * s), (x - .60 * s, y - .62 * s), (x, y - .86 * s), (x + .60 * s, y - .62 * s), (x + .76 * s, y - .10 * s), (x + .74 * s, 262)], 6, False), pele)
    q.pol(unha_pts(f, x, y, s), cor, 7)
    q.risco([(x - .27 * s, y - .30 * s), (x - .27 * s, y - .62 * s)], "#FFFFFF", 8)


def estrela_de(q, x, y, r, cor, n=5, dentro=.45, b=8):
    q.pol([(x + (r if k % 2 == 0 else r * dentro) * math.sin(math.pi * k / n), y - (r if k % 2 == 0 else r * dentro) * math.cos(math.pi * k / n)) for k in range(n * 2)], cor, b)


def manicure():
    def novo(n): return QLiso("un_" + n)
    q = novo("esponja")
    q.pol(gira(macio([(44, 104), (128, 92), (212, 104), (222, 150), (212, 194), (128, 204), (44, 194), (34, 150)], 7), -14), "#F7C95C")
    q.pol(gira(macio([(38, 166), (128, 174), (218, 166), (212, 196), (128, 206), (44, 196)], 6), -14), "#7FBFA6", 0)
    for x, y, r in ((84, 126, 9), (124, 142, 6), (160, 120, 10), (186, 146, 6), (106, 152, 5)):
        q.bola(x, y, r, "#DFA93C", 0)
    for x, y, r in ((60, 66, 20), (104, 44, 14), (206, 62, 17)):
        q.bola(x, y, r, "#E4F6FA", 7); q.bola(x - r * .3, y - r * .3, r * .25, "#FFFFFF", 0)
    q.salvar()
    q = novo("cuticula"); dedo(q, x=104, y=176, s=100); a = 38
    q.pol(gira([(150, 96), (250, 96), (250, 114), (150, 114), (136, 105)], a, (140, 105)), "#D9A065", 8)
    q.risco(macio([(62, 176), (80, 194), (104, 200), (128, 194), (146, 176)], 6, False), "#F6CDB4", 11, 5); q.salvar()
    q = novo("palito"); a = -45
    q.pol(gira(macio([(20, 128), (44, 112), (212, 114), (236, 128), (212, 142), (44, 144)], 6), a), "#D9A065"); q.risco(gira([(60, 124), (190, 124)], a), "#F2CD9C", 7); q.salvar()
    q = novo("alicate")
    for l in (-1, 1):
        q.pol(girar(macio([(128, 104), (150, 116), (164, 168), (158, 224), (142, 232), (136, 184), (118, 128)], 6) if l > 0 else [(256 - x, y) for x, y in macio([(128, 104), (150, 116), (164, 168), (158, 224), (142, 232), (136, 184), (118, 128)], 6)], 0, 128, 128), "#E8705C")
        q.pol([(128, 118), (128 + l * 30, 96), (128 + l * 24, 52), (128 + l * 2, 22), (128, 60)], ACO, 8)
    q.bola(128, 108, 11, OURO, 7); q.salvar()
    q = novo("lixa"); a = -42
    q.pol(gira(arco(46, 128, 30, 30, 90, 270) + arco(210, 128, 30, 30, -90, 90), a), "#F2A0B4")
    q.pol(gira(arco(46, 128, 22, 22, 180, 270, 12) + arco(210, 128, 22, 22, -90, 0, 12), a), "#F9C6D1", 0)
    for k in range(13):
        x, y = gira([(44 + k * 14, 116 + (k * 37 % 30))], a)[0]; q.bola(x, y, 3.4, "#C9657F", 0)
    q.salvar()
    q = novo("lixa_pe"); a = -42
    q.pol(gira(macio([(20, 88), (40, 76), (128, 78), (146, 92), (146, 164), (128, 178), (40, 180), (20, 168)], 6), a), "#8A8493")
    for k in range(12):
        x, y = gira([(38 + k % 4 * 28, 98 + k // 4 * 30)], a)[0]; q.bola(x, y, 6, "#B8B2C1", 0)
    q.pol(gira(macio([(150, 112), (190, 106), (236, 112), (244, 128), (236, 144), (190, 150), (150, 144)], 6), a), "#4FA39A"); q.salvar()
    q = novo("alongar"); dedo(q, "bailarina", UNHA_N, 104, 206, 104)
    q.pol(unha_pts("bailarina", 104, 206, 104, .55), GEL, 6)
    q.pol([(206, 34), (238, 78), (217, 78), (217, 134), (238, 134), (206, 178), (174, 134), (195, 134), (195, 78), (174, 78)], OURO, 7); q.salvar()
    q = novo("esmalte"); vidro(q, 92, 150, VERM, 1.06)
    q.pol(gira(macio([(170, 30), (196, 30), (198, 110), (168, 110)], 4), 24, (184, 110)), CONT, 7); q.pol(gira(macio([(174, 112), (194, 112), (198, 158), (184, 182), (170, 158)], 5), 24, (184, 110)), VERM, 7); q.salvar()
    q = novo("francesa"); dedo(q, "quadrada", "#F3B8AC", 128, 190, 124); q.pol(unha_pts("quadrada", 128, 190, 124, .66), "#FFFFFF", 6); q.salvar()
    q = novo("enfeite"); dedo(q, "redonda", "#B79BD6", 128, 190, 124); coracao(q, 128, 122, 1.5, VERM, 6); estrela_de(q, 210, 58, 32, OURO); q.brilho(44, 70, 24); q.salvar()
    q = novo("gel"); q.pol(macio([(70, 110), (186, 110), (196, 140), (190, 214), (176, 228), (80, 228), (66, 214), (60, 140)], 6), GEL); q.ret(62, 76, 194, 112, CREME, 12)
    gota(q, 128, 170, 26, "#FFFFFF"); q.brilho(208, 44, 26); q.brilho(52, 52, 18); q.salvar()
    q = novo("cabine"); q.pol(macio([(26, 210), (26, 130), (62, 72), (128, 56), (194, 72), (230, 130), (230, 210)], 7, False), CREME)
    q.pol(macio([(62, 210), (64, 150), (90, 118), (128, 110), (166, 118), (192, 150), (194, 210)], 7, False), "#5B3FA8", 7)
    for x, y in ((88, 146), (114, 130), (142, 130), (168, 146)):
        q.bola(x, y, 9, "#D9C8FF", 0)
    q.pol([(84, 210), (100, 166), (156, 166), (172, 210)], "#9C7BEA", 0); q.ret(18, 206, 238, 226, OURO, 8); q.salvar()
    q = novo("algodao")
    for x, y, r in ((92, 168, 40), (160, 172, 42), (126, 136, 46), (78, 128, 30), (172, 126, 32), (126, 182, 40)):
        q.bola(x, y, r, "#FFFFFF", 9)
    for x, y, r in ((92, 168, 40), (160, 172, 42), (126, 136, 46), (78, 128, 30), (172, 126, 32), (126, 182, 40)):
        q.bola(x, y, r, "#FFFFFF", 0)
    q.risco(arco(118, 148, 30, 24, 200, 320), "#E3DCE8", 8); q.risco(arco(156, 176, 24, 20, 10, 120), "#E3DCE8", 8); q.bola(106, 186, 22, VERM, 0, 12, 14); gota(q, 206, 64, 26); q.salvar()
    for f in ("redonda", "quadrada", "amendoada", "bailarina", "stiletto"):
        q = novo("forma_" + f); dedo(q, f, "#F08A7C", 128, {"stiletto": 216, "bailarina": 206, "amendoada": 196}.get(f, 186), 118); q.salvar()
    q = novo("enf_coracao"); coracao(q, 128, 128, 4.2, VERM); q.risco(arco(98, 108, 22, 22, 180, 260, 10), "#FFFFFF", 10); q.salvar()
    q = novo("enf_estrela"); estrela_de(q, 128, 138, 104, OURO, b=10); q.risco([(112, 92), (100, 124)], "#FFF3C4", 10); q.salvar()
    q = novo("enf_florzinha")
    for b in (9, 0):
        for k in range(5):
            q.bola(128 + 54 * math.sin(math.tau * k / 5), 128 - 54 * math.cos(math.tau * k / 5), 38, "#FFFFFF", b)
    q.bola(128, 128, 27, OURO, 7); q.salvar()
    q = novo("enf_laco")
    for l in (-1, 1):
        q.pol(macio([(128, 128), (128 + l * 50, 78), (128 + l * 98, 70), (128 + l * 102, 128), (128 + l * 98, 186), (128 + l * 50, 178)], 6), ROSA); q.risco([(128 + l * 36, 128), (128 + l * 74, 116)], "#B84E78", 8)
    q.bola(128, 128, 24, "#F7B6CC", 8, 28); q.salvar()
    q = novo("enf_pedrinha"); q.pol([(70, 54), (186, 54), (228, 108), (128, 222), (28, 108)], AZUL, 10); q.pol([(70, 54), (100, 108), (28, 108)], "#C9EEF4", 0); q.pol([(100, 108), (156, 108), (128, 222)], "#C9EEF4", 0); q.pol([(186, 54), (228, 108), (156, 108)], "#64B6C6", 0)
    q.risco([(28, 108), (228, 108)], CONT, 5); q.risco([(70, 54), (100, 108), (128, 222), (156, 108), (186, 54)], CONT, 5); q.salvar()
    q = novo("enf_bolinhas")
    for x, y, r, c in ((80, 78, 32, OURO), (176, 72, 24, OURO), (128, 144, 34, OURO), (62, 186, 22, OURO), (194, 190, 32, OURO)):
        q.bola(x, y, r, c, 9)
    q.salvar()
    q = novo("enf_nada"); q.bola(128, 128, 92, CREME, 10); q.risco([(74, 182), (182, 74)], VERM, 24, 7); q.salvar()
    q = novo("mao_inteira"); mao(q, ["#E87FA6"]); q.salvar()
    q = novo("pes_inteiros")
    for l in (-1, 1):
        q.pol(macio([(128 + l * 22, 96), (128 + l * 78, 92), (128 + l * 100, 120), (128 + l * 84, 176), (128 + l * 84, 226), (128 + l * 56, 244), (128 + l * 28, 226), (128 + l * 24, 170)], 7), PELE)
        for x, y, r in ((36, 74, 22), (66, 62, 15), (88, 74, 13), (105, 92, 12)):
            q.bola(128 + l * x, y, r, PELE, 8); q.bola(128 + l * x, y - r * .35, r * .5, ROSA, 0)
    q.salvar()
    for n, l in (("volta", -1), ("vai", 1)):
        q = novo(n); q.pol([(128 + l * 66, 128), (128 - l * 34, 44), (128 - l * 62, 72), (128 - l * 4, 128), (128 - l * 62, 184), (128 - l * 34, 212)], CREME, 11); q.salvar()


def higiene():
    q = QLiso("sv_esterilizar")  # a autoclave com o envelope lacrado na frente
    q.ret(30, 40, 196, 196, CREME, 34)
    q.ret(30, 166, 196, 200, "#6FAE95", 14, 0)
    q.bola(98, 112, 54, "#C9D3DA"); q.bola(98, 112, 40, "#F7FAFB", 5)
    for a in (90, 210, 330):
        x, y = 98 + 26 * math.cos(math.radians(a)), 112 - 26 * math.sin(math.radians(a))
        q.risco([(98, 112), (x, y)], "#9FB0BA", 9, 4); q.bola(x, y, 7, VINHO, 3)
    q.ret(164, 62, 186, 130, CONT, 7, 0); q.bola(175, 78, 7, "#FFFFFF", 0); q.bola(175, 100, 5, "#8FCDB0", 0); q.bola(175, 116, 5, OURO, 0)
    for x in (118, 142):
        q.risco(macio([(x, 26), (x + 9, 16), (x - 2, 6)], 5, False), "#DDF0F4", 7, 3)
    q.ret(146, 118, 232, 236, "#F7FBFD", 9, 8); q.ret(146, 118, 232, 136, "#9CC3E0", 7, 0); q.ret(156, 146, 222, 226, "#D5E8F5", 8, 0)
    for l in (-1, 1):
        q.risco(macio([(189 - l * 3, 168), (189 + l * 14, 190), (189 + l * 9, 216)], 5, False), "#8D9CA6", 7)
        q.pol([(189, 154), (189 + l * 9, 162), (189, 172)], "#8D9CA6", 0)
    q.salvar()


if __name__ == "__main__":
    desenhos()
    cabeleireiro()
    manicure()
    higiene()
