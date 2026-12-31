#!/usr/bin/env python3
"""Ícones PNG transparentes (256x256) da empresa de correios. Uso: python3 fontes_dados/correios_icones.py"""
from pathlib import Path
from PIL import Image, ImageDraw

ALVO = Path(__file__).resolve().parent.parent / "assets" / "ui" / "icones"
E = 4  # desenha 4x maior e reduz: borda macia
CONTORNO, VERDE, CREME, LARANJA = "#4A3428", "#159A8C", "#FFF3DC", "#F4793B"
VERM, PAP, PAPE, AZUL, AMAR = "#D8433B", "#D7AC76", "#B98A55", "#3D7EA6", "#F7C548"


class Q:
    def __init__(self, nome):
        self.nome = nome
        self.im = Image.new("RGBA", (256 * E, 256 * E))
        self.d = ImageDraw.Draw(self.im)

    def ret(self, x0, y0, x1, y1, cor, r=16, b=9):
        if b:
            self.d.rounded_rectangle([(x0 - b) * E, (y0 - b) * E, (x1 + b) * E, (y1 + b) * E], (r + b) * E, CONTORNO)
        self.d.rounded_rectangle([x0 * E, y0 * E, x1 * E, y1 * E], r * E, cor)

    def bola(self, x, y, r, cor, b=9, ry=None):
        ry = ry or r
        if b:
            self.d.ellipse([(x - r - b) * E, (y - ry - b) * E, (x + r + b) * E, (y + ry + b) * E], CONTORNO)
        self.d.ellipse([(x - r) * E, (y - ry) * E, (x + r) * E, (y + ry) * E], cor)

    def pol(self, pts, cor, b=9):
        p = [(x * E, y * E) for x, y in pts]
        if b:
            self.d.line(p + p[:2], CONTORNO, 2 * b * E, joint="curve")
            for x, y in p:
                self.d.ellipse([x - b * E, y - b * E, x + b * E, y + b * E], CONTORNO)
        self.d.polygon(p, cor)

    def risco(self, pts, cor, w):
        p = [(x * E, y * E) for x, y in pts]
        self.d.line(p, cor, w * E, joint="curve")
        for x, y in (p[0], p[-1]):
            self.d.ellipse([x - w * E / 2, y - w * E / 2, x + w * E / 2, y + w * E / 2], cor)

    def salvar(self):
        self.im.resize((256, 256), Image.LANCZOS).save(ALVO / (self.nome + ".png"))
        print(self.nome)


def envelope(q, x0, y0, x1, y1, cor=CREME):
    q.ret(x0, y0, x1, y1, cor)
    m = (x0 + x1) / 2
    q.risco([(x0 + 10, y0 + 10), (m, y0 + (y1 - y0) * 0.58), (x1 - 10, y0 + 10)], CONTORNO, 8)
    q.bola(m, y0 + (y1 - y0) * 0.56, 15, VERM, 6)


q = Q("ramo_correios")  # envelope com asa: o Pombo Ligeiro
q.pol([(96, 96), (20, 44), (16, 78), (34, 86), (14, 104), (36, 114), (24, 132), (92, 158)], VERDE)
q.risco([(38, 84), (84, 112)], CREME, 5)
q.risco([(40, 112), (84, 132)], CREME, 5)
envelope(q, 82, 78, 236, 190)
q.salvar()

q = Q("app_correio")
q.ret(34, 104, 176, 178, VERDE, 14)
q.pol([(180, 122), (212, 122), (232, 150), (232, 178), (180, 178)], CREME)
q.ret(54, 116, 122, 160, CREME, 6, 0)
q.risco([(58, 121), (88, 144), (118, 121)], CONTORNO, 5)
q.bola(76, 186, 21, CONTORNO, 0); q.bola(76, 186, 9, CREME, 0)
q.bola(196, 186, 21, CONTORNO, 0); q.bola(196, 186, 9, CREME, 0)
q.pol([(118, 26), (158, 26), (138, 84)], LARANJA, 8); q.bola(138, 42, 28, LARANJA, 8); q.pol([(116, 56), (160, 56), (138, 86)], LARANJA, 0); q.bola(138, 42, 11, CREME, 0)
q.salvar()


def caixa(q, x, y, w, h, cor=PAP, fita=CREME):
    q.ret(x, y, x + w, y + h, cor, 8)
    q.ret(x, y, x + w, y + h * 0.26, PAPE, 8, 0)
    q.ret(x + w * 0.42, y, x + w * 0.58, y + h * 0.62, fita, 2, 0)


q = Q("setor_embalagens")
caixa(q, 96, 34, 100, 82)
caixa(q, 34, 122, 118, 98)
q.bola(196, 172, 42, LARANJA); q.bola(196, 172, 17, CREME, 7)
q.salvar()

q = Q("cor_fragil")  # a taça de sempre, com a rachadura
q.pol([(70, 34), (186, 34), (178, 104), (150, 138), (106, 138), (78, 104)], "#BFE3F2")
q.ret(118, 138, 138, 200, "#BFE3F2", 4)
q.ret(80, 200, 176, 220, "#BFE3F2", 10)
q.risco([(150, 36), (134, 66), (152, 84), (138, 108)], CONTORNO, 8)
q.salvar()

q = Q("setor_papelaria")
envelope(q, 28, 92, 190, 212)
q.pol([(150, 146), (208, 40), (232, 54), (176, 160), (148, 174)], AMAR)
q.pol([(150, 146), (176, 160), (148, 174)], CREME, 0)
q.salvar()

q = Q("setor_cartoes")
q.ret(30, 46, 204, 166, "#BFE3EE")
q.bola(76, 86, 19, AMAR, 0)
q.pol([(34, 162), (92, 104), (128, 138), (158, 112), (200, 162)], "#58B27E", 0)
q.ret(128, 128, 222, 218, CREME, 6)
q.ret(142, 142, 208, 204, VERM, 4, 0); q.bola(175, 172, 18, CREME, 0)
q.salvar()

q = Q("setor_presentes")
q.ret(44, 104, 212, 216, "#D9698A", 12)
q.ret(32, 78, 224, 120, "#E98AA5", 10)
q.ret(112, 78, 144, 216, AMAR, 2, 0)
q.bola(98, 54, 26, AMAR, 9, 19); q.bola(158, 54, 26, AMAR, 9, 19); q.bola(128, 64, 14, LARANJA, 7)
q.salvar()

q = Q("pacote_correio")
caixa(q, 40, 62, 176, 148)
q.ret(58, 144, 124, 194, "#FFFFFF", 4, 5); q.ret(66, 152, 98, 162, VERDE, 2, 0); q.ret(66, 172, 116, 180, "#B9B2A6", 2, 0)
q.salvar()

q = Q("pino_pacote")
q.pol([(74, 146), (182, 146), (128, 240)], LARANJA); q.bola(128, 100, 74, LARANJA); q.pol([(72, 144), (184, 144), (128, 236)], LARANJA, 0)
caixa(q, 88, 66, 80, 68)
q.salvar()

q = Q("grupo_esteiras")  # a esteira de lado, com uma caixa em cima e a seta de pra onde corre
q.ret(24, 150, 232, 196, VERDE, 22)
q.ret(40, 160, 216, 186, "#3B444D", 13, 0)
for x in (62, 106, 150, 194):
    q.bola(x, 173, 9, "#AEB6BD", 0)
for x in (58, 184):
    q.ret(x, 200, x + 14, 232, "#3B444D", 4, 5)
caixa(q, 62, 58, 96, 84)
q.pol([(176, 92), (204, 92), (204, 74), (238, 104), (204, 134), (204, 116), (176, 116)], LARANJA, 7)
q.salvar()
