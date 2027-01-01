#!/usr/bin/env python3
"""Ícones novos da manicure: brocas, materiais do alongamento, botões da cabine e o escalda-pés. Uso: python3 fontes_dados/salao_unhas_icones.py"""
import math
from salao_icones import (QLiso, macio, gira, arco, dedo, unha_pts, gota, estrela_de, CONT, CREME, OURO, VERM, ROSA, AZUL, PELE, UNHA_N, GEL)

ACO, VERDE, LILAS = "#C9D1D6", "#6FAE95", "#B79BD6"


def termo(q, cor, sobe):
    q.pol(arco(128, 66, 30, 30, 180, 360) + arco(128, 190, 46, 46, -50, 230), "#FFFFFF")
    q.bola(128, 190, 32, cor, 0); q.pol([(114, 190), (114, sobe), (142, sobe), (142, 190)], cor, 0)


def torneira(q, cor, gelo=False):
    q.pol(macio([(40, 96), (150, 92), (206, 104), (222, 150), (186, 152), (176, 138), (150, 132), (40, 136)], 5), ACO)
    q.ret(26, 78, 62, 152, ACO, 10); q.ret(92, 44, 116, 100, ACO, 6)
    q.ret(62, 26, 146, 54, cor, 14)
    if gelo:
        q.pol(gira([(182, 176), (224, 176), (224, 218), (182, 218)], 14, (203, 197)), "#BFE3F7"); q.risco([(192, 188), (200, 206)], "#FFFFFF", 7)
    else:
        for x in (182, 204, 226):
            q.risco(macio([(x, 176), (x + 10, 196), (x - 8, 214), (x + 4, 236)], 5, False), cor, 9, 4)


def brocas():
    def novo(n): return QLiso("un_" + n)
    def haste(q): q.ret(114, 142, 142, 236, ACO, 6)
    q = novo("lixadeira"); a = -44
    q.pol(gira(macio([(112, 104), (196, 94), (238, 112), (240, 146), (196, 162), (112, 152)], 6), a), ROSA)
    for x in (126, 142, 158):
        q.risco(gira([(x, 106), (x, 150)], a), "#C9657F", 7)
    q.pol(gira([(80, 114), (112, 110), (112, 146), (80, 142)], a), ACO, 8); q.ret(0, 0, 0, 0, ACO, 0, 0)
    q.pol(gira(macio([(24, 128), (40, 112), (80, 108), (80, 148), (40, 144)], 5), a), "#D9A25E")
    q.brilho(66, 62, 24); q.salvar()
    q = novo("broca_cone"); haste(q); q.pol(macio([(128, 18), (146, 34), (172, 140), (128, 152), (84, 140), (110, 34)], 5), "#D9A25E")
    for k in range(4):
        q.risco([(112 - k * 7, 54 + k * 22), (144 + k * 7, 62 + k * 22)], "#A8692E", 7)
    q.salvar()
    q = novo("broca_bola"); haste(q); q.bola(128, 98, 56, AZUL); q.bola(108, 78, 13, "#E8F7FA", 0); q.salvar()
    q = novo("broca_lixa"); haste(q); q.ret(76, 30, 180, 148, "#9A6650", 14)
    for k in range(14):
        q.bola(94 + k * 31 % 72, 50 + k * 47 % 84, 5, "#D2A488", 0)
    q.salvar()
    q = novo("broca_feltro"); haste(q); q.pol(macio([(128, 22), (172, 62), (180, 130), (128, 152), (76, 130), (84, 62)], 6), "#FFFDF6"); q.brilho(204, 56, 30, OURO); q.salvar()


def materiais():
    def novo(n): return QLiso("un_" + n)
    q = novo("mat_construtor"); dedo(q, "bailarina", GEL, 128, 206, 112); gota(q, 206, 66, 30, GEL); q.salvar()
    q = novo("mat_polygel"); q.pol(gira(macio([(60, 84), (196, 84), (206, 128), (196, 172), (60, 172), (52, 128)], 5), -32), "#F3B6C6")
    q.pol(gira([(196, 104), (226, 112), (226, 144), (196, 152)], -32), CREME); q.pol(gira([(40, 76), (60, 76), (60, 180), (40, 180)], -32), "#C9657F"); q.risco(gira([(84, 110), (168, 110)], -32), "#FFFFFF", 10); q.salvar()
    q = novo("mat_fibra")
    for k in range(7):
        x = 74 + k * 18
        q.risco(macio([(x + (k - 3) * 7, 26), (x, 110), (128 + (k - 3) * 7, 150), (x - (k - 3) * 2, 228)], 6, False), "#FFFFFF" if k % 2 == 0 else "#E6DCC8", 11, 5)
    q.ret(92, 132, 164, 166, OURO, 10); q.salvar()
    q = novo("tec_molde"); q.pol(macio([(24, 170), (30, 90), (74, 34), (128, 20), (182, 34), (226, 90), (232, 170), (178, 186), (168, 130), (128, 110), (88, 130), (78, 186)], 4), "#F7E3B2")
    for k in range(4):
        q.risco([(104 + k * 5, 92 - k * 17), (152 - k * 5, 92 - k * 17)], "#C78E2E", 6)
    q.pol(unha_pts("redonda", 128, 226, 92), UNHA_N, 8); q.salvar()
    q = novo("tec_tip"); q.pol(unha_pts("redonda", 128, 232, 96), UNHA_N, 8)
    q.pol(macio([(84, 128), (88, 30), (168, 30), (172, 128), (128, 142)], 4), "#FFF6EA"); q.risco([(106, 54), (104, 110)], "#FFFFFF", 10); q.risco([(64, 138), (192, 138)], VERM, 7); q.salvar()
    for n, t in ((30, .30), (60, .60), (99, .99)):  # o relógio com a fatia de tempo
        q = novo("luz_%d" % n); q.bola(128, 128, 104, CREME, 10); q.pol([(128, 128)] + arco(128, 128, 84, 84, -90, -90 + 360 * t, 40), LILAS, 0)
        q.bola(128, 128, 15, CONT, 0); q.risco([(128, 128), (128 + 74 * math.sin(math.tau * t), 128 - 74 * math.cos(math.tau * t))], CONT, 12)
        for k in range(12):
            q.bola(128 + 92 * math.sin(math.tau * k / 12), 128 - 92 * math.cos(math.tau * k / 12), 5, CONT, 0)
        q.salvar()


def spa():
    def novo(n): return QLiso("spa_" + n)
    q = novo("quente"); torneira(q, VERM); q.salvar()
    q = novo("fria"); torneira(q, "#4B86B8", True); q.salvar()
    q = novo("sais"); q.pol(macio([(62, 96), (194, 96), (206, 130), (202, 214), (184, 232), (72, 232), (54, 214), (50, 130)], 6), "#E4F1F2"); q.pol(macio([(70, 140), (186, 140), (190, 210), (176, 220), (80, 220), (66, 210)], 5), LILAS, 0)
    for x, y in ((92, 152), (126, 142), (160, 154), (108, 176), (146, 178)):
        q.pol(gira([(x - 12, y - 12), (x + 12, y - 12), (x + 12, y + 12), (x - 12, y + 12)], x, (x, y)), "#DCCBF0", 4)
    q.ret(64, 62, 192, 100, "#C98F63", 12); q.brilho(214, 46, 24); q.salvar()
    q = novo("pes")
    q.pol(macio([(22, 148), (234, 148), (222, 206), (190, 236), (66, 236), (34, 206)], 5), CREME)
    for l in (-1, 1):
        q.pol(macio([(128 + l * 22, 62), (128 + l * 72, 58), (128 + l * 84, 92), (128 + l * 74, 160), (128 + l * 30, 160)], 6), PELE)
        for x, y, r in ((34, 48, 17), (60, 40, 12), (80, 52, 10)):
            q.bola(128 + l * x, y, r, PELE, 7)
    q.pol(macio([(36, 160), (82, 150), (128, 164), (174, 150), (220, 160), (210, 184), (46, 184)], 5), "#8FD3DE", 6); q.salvar()
    q = novo("hidro")
    q.pol(macio([(20, 150), (236, 150), (222, 208), (190, 236), (66, 236), (34, 208)], 5), CREME); q.pol(macio([(34, 160), (80, 148), (128, 162), (176, 148), (222, 160), (212, 186), (44, 186)], 5), "#8FD3DE", 6)
    for x, y, r in ((70, 110, 22), (116, 74, 28), (172, 104, 24), (196, 54, 15), (64, 50, 14), (138, 128, 13)):
        q.bola(x, y, r, "#E4F6FA", 8); q.bola(x - r * .3, y - r * .35, r * .26, "#FFFFFF", 0)
    q.salvar()
    q = novo("toalha")
    for k, c in enumerate(("#FFFFFF", VERDE, "#FFFFFF")):
        q.pol(macio([(36, 92 + k * 46), (128, 84 + k * 46), (222, 92 + k * 46), (232, 114 + k * 46), (222, 138 + k * 46), (128, 132 + k * 46), (36, 138 + k * 46), (26, 114 + k * 46)], 5), c)
    q.risco([(60, 112), (110, 108)], "#E3DCE8", 8); gota(q, 196, 52, 28); q.salvar()


if __name__ == "__main__":
    brocas(); materiais(); spa()
