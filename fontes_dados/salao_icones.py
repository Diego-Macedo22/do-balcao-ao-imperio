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


if __name__ == "__main__":
    desenhos()
