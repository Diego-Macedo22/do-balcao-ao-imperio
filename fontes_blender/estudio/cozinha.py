"""Cozinha e balcão: chapa, fritadeira, fogão, lixeira. Mesmos ids, medidas, nós e Empties de antes.
Uso: /root/ferr/bl/bin/python fontes_blender/estudio/cozinha.py [ids...]"""
import sys
import numpy as np
from base import Modelo, contorno, elipse, curva, INOX, CROMADO, FERRO

LOJA = "assets/modelos/loja/lanchonete/"
COZ = "assets/modelos/cozinha/"
TOMATE, CREME, CAFE = "#E4572E", "#F3E2C7", "#4A3428"
BORRACHA = "#34302E"


def pes(m, xs, zs, h=.09, r=.021, comp="metal"):
    """Pezinho de rosca com sapata."""
    for x in xs:
        for z in zs:
            m.cilindro("atlas", r * 1.45, .018, (x, 0, z), lados=10, ch=.004, seg=1, cor=BORRACHA, tampas=(False, True))
            m.cilindro(comp, r, h - .012, (x, .016, z), lados=8, ch=0, tampas=(False, False))


def botao(m, x, y, z, r=.03, rot=0.0, incl=0.0, comp="pintura"):
    """Botão de gás: espelho cromado, corpo cônico, pega em barra e risquinho de posição. incl: graus do painel."""
    from base import giro
    R = giro(90 - incl, 0, 0)
    G = R @ giro(0, rot, 0)
    p = np.array([x, y, z])
    m.cilindro("puxador", r * 1.32, .008, p, lados=12, ch=.003, seg=1, tampas=(False, True), rot=(90 - incl, 0, 0))
    m.cilindro(comp, r, .024, p + R @ [0, .007, 0], r2=r * .88, lados=12, ch=.005, seg=1, tampas=(False, True), rot=(90 - incl, 0, 0))
    m.caixa(comp, (r * .52, .016, r * 1.7), p + R @ [0, .036, 0], ch=.004, seg=1, rot=G, fora=("y-",))
    m.caixa("atlas", (r * .13, .003, r * .7), p + G @ np.array([0, .0445, -r * .42]), ch=0, rot=G, cor="#FFF6E8", fora=("y-",))


def puxador_barra(m, a, b, sai=.042, r=.0105, comp="puxador"):
    """Barra com duas bases, de a até b, afastada `sai` da porta (no +Z)."""
    a, b = np.array(a, float), np.array(b, float)
    d = (b - a) / np.linalg.norm(b - a)
    o = np.array([0, 0, sai])
    m.cilindro(comp, r, np.linalg.norm(b - a), a + o, lados=10, ch=.003, seg=1, eixo="x" if abs(d[0]) > .5 else "y")
    for p in (a, b):
        q = p + d * (.03 if p is a else -.03)
        m.cilindro(comp, r * .8, sai, q, eixo="z", lados=8, ch=0, tampas=(False, False))
        m.cilindro(comp, r * 1.6, .006, q, eixo="z", lados=10, ch=0, tampas=(False, True))


def porta(m, x, y, z, w, h, comp="metal", esp=.02, puxa=None, almofada=True):
    """Porta de armário com vão em volta e almofada. (x, y) é o centro; z, o plano do corpo."""
    m.caixa(comp, (w, h, esp), (x, y, z + esp / 2), ch=.006, malha=.3, fora=("z-",))
    if almofada:
        m.caixa(comp, (w - .085, h - .085, .008), (x, y, z + esp + .003), ch=.004, seg=1, malha=.3, fora=("z-",))
    if puxa:
        ox, oy, alto = puxa
        if alto:
            puxador_barra(m, (x + ox, y + oy - .075, z + esp), (x + ox, y + oy + .075, z + esp))
        else:
            puxador_barra(m, (x + ox - .09, y + oy, z + esp), (x + ox + .09, y + oy, z + esp))


def _chapa(id, caminho, W, slots, n_botoes, alto=.0):
    """Chapa profissional: placa grossa curada, respingo atrás e dos lados, calha, gaveta de gordura."""
    m = Modelo(id, caminho, {
        "pintura": (TOMATE, 0.0, .42, None), "puxador": CROMADO,
        "placa": ("#4B4A4C", .55, .26, "chapa_usada"), "metal": INOX})
    H, D = .85 + alto, .75
    x0 = W / 2
    pes(m, (-x0 + .07, x0 - .07), (-.29, .29))
    # gabinete recuado embaixo, painel de comando avançado em cima
    m.caixa("metal", (W - .02, H - .85 + .49, D - .06), base=(0, .085, -.02), ch=.012, malha=.32)
    y1 = H - .285
    m.perfil("metal", [(-.375, y1), (.335, y1), (.372, y1 + .035), (.352, H - .085), (.352, H - .055), (-.375, H - .055)], W, ch=.007, malha=.3)
    # portas e gaveta de gordura
    vao = (W - .02) / 2
    zc = .335
    yb = .115
    hp = y1 - .02 - yb
    larg_g = vao * .92
    porta(m, -vao / 2 + .004, yb + hp / 2, zc, vao - .05, hp, puxa=(vao / 2 - .06, .06, True))
    porta(m, vao / 2 - .004, yb + hp / 2 - .075, zc, vao - .05, hp - .15, puxa=(-vao / 2 + .06, .03, True))
    porta(m, vao / 2 - .004, yb + hp - .062, zc, vao - .05, .124, puxa=(0, 0, False), almofada=False)
    # mesa de inox em volta da placa: respingo atrás mais alto, laterais que descem pra frente
    zt, zf = -.36, .30
    m.caixa("metal", (W, .016, .06), (0, H - .047, .345), ch=.004, seg=1)
    m.perfil("metal", [(-.375, H - .055), (-.345, H - .055), (-.345, H + .115), (-.352, H + .125), (-.375, H + .125)], W, ch=.004, malha=.35)
    for s in (-1, 1):
        m.perfil("metal", [(-.36, H - .06), (.315, H - .06), (.315, H + .012), (.27, H + .03), (-.30, H + .115), (-.36, H + .115)],
                 .022, x=s * (x0 - .011), ch=.005)
    # a placa: 4 cm de aço, com folga em volta, e a calha funda na frente
    pw = W - .066
    m.caixa("placa", (pw, .05, .60), base=(0, H - .035, -.037), ch=.006, malha=.2, fora=("y-",))
    zc0 = .300
    m.perfil("atlas", [(zc0 - .03, H - .052), (zc0 - .03, H - .044), (zc0 + .055, H - .044), (zc0 + .055, H - .052)], pw, ch=0, cor="#2B2624")
    m.perfil("metal", [(.350, H - .055), (.374, H - .055), (.374, H - .008), (.366, H), (.350, H - .004)], W, ch=.004)
    m.caixa("placa", (pw * .985, .012, .012), (0, H - .02, .268), ch=.004, seg=1)  # beiço que pinga na calha
    m.cilindro("metal", .022, .004, (x0 * .5, H - .044, .315), lados=14, ch=0)  # ralo da gordura
    m.cilindro("atlas", .015, .005, (x0 * .5, H - .0435, .315), lados=12, ch=0, cor="#171412", tampas=(False, True))
    # botões no painel inclinado
    inc = np.degrees(np.arctan2(.02, .165))
    for i in range(n_botoes):
        x = (i - (n_botoes - 1) / 2) * (W * .8 / n_botoes)
        botao(m, x, H - .165, .3625, r=.031, rot=[0, -35, 0, 60, 0, -20][i], incl=-inc)
        m.cilindro("atlas", .006, .004, (x + .055, H - .165, .3625), lados=8, ch=0, eixo="z", cor="#F2B33D", tampas=(False, True))
    m.caixa("atlas", (.12, .022, .004), (0, H - .105, .3565), ch=.002, seg=1, cor=CREME, rot=(-inc, 0, 0))
    m.caixa("atlas", (.085, .006, .002), (0, H - .105, .3592), ch=0, cor=TOMATE, rot=(-inc, 0, 0))
    for i, (x, z) in enumerate(slots):
        m.vazio(f"slot_{i + 1}", (x, H + .02, z))
    m.vazio("ponto_uso", (0, 0, .65))
    return m


def chapa():
    _chapa("chapa", LOJA + "chapa.glb", 1.2, [(-.36, 0), (-.12, 0), (.12, 0), (.36, 0)], 4).exportar('pesos')


def chapa_grande():
    _chapa("chapa_grande", COZ + "chapa_grande.glb", 1.5, [(-.48, -.17), (.48, -.17), (-.48, .11), (.48, .11)], 5, alto=.045).exportar('pesos')


def fritadeira():
    m = Modelo("fritadeira", LOJA + "fritadeira.glb", {
        "pintura": (TOMATE, 0.0, .42, None), "puxador": CROMADO, "oleo": ("#D9962A", 0.0, .12, None),
        "metal": INOX, "arame": ("#C9CED1", .6, .25, None)}, alcance=.22)
    m.alfa["oleo"] = .82
    W, D, H = .70, .65, .86  # corpo; a coluna de trás vai a 1,0
    pes(m, (-.27, .27), (-.25, .25))
    m.caixa("metal", (W - .02, .50, D - .06), base=(0, .085, -.02), ch=.012, malha=.32)
    m.perfil("metal", [(-.325, .575), (.285, .575), (.322, .61), (.304, H - .03), (.304, H - .02), (-.325, H - .02)], W, ch=.007, malha=.25, fora=("x-",))  # aberto em cima: o vão desce por dentro
    porta(m, 0, .335, .285, W - .07, .42, puxa=(-.24, .09, True))
    for y in (.20, .235, .27):  # respiro
        m.caixa("atlas", (.20, .012, .003), (.10, y, .3145), ch=0, cor="#3A3634", fora=("z-",))
    # mesa com o vão: moldura, borda dobrada pra cima e cuba funda
    vz = .01
    m.moldura("metal", (W, D), (.50, .43), .024, (0, H - .024, 0), ch=.005, desloca=(0, vz))
    m.moldura("metal", (.532, .462), (.496, .426), .016, (0, H - .004, vz), ch=.004)
    m.cuba("atlas", (.50, .262, .43), (0, H - .267, vz), ch=.03, cor="#6E6660", malha=.16)
    m.pivo("oleo", (0, .77, vz))
    m.caixa("oleo", (.496, .02, .426), (0, .79, vz), ch=0, no="oleo", malha=.12, fora=("y-", "x+", "x-", "z+", "z-"))
    # coluna de trás com o trilho onde o cesto descansa
    m.perfil("metal", [(-.325, H - .02), (-.262, H - .02), (-.262, H + .10), (-.272, H + .135), (-.325, H + .14)], W, ch=.007, malha=.3)
    m.tubo("puxador", curva([(-.21, H + .055, -.262), (-.21, H + .055, -.232), (.21, H + .055, -.232), (.21, H + .055, -.262)], .02, 3), .007, lados=8)
    # painel: termostato e luz piloto (nó `luz`: o código pinta)
    inc = np.degrees(np.arctan2(.018, .22))
    botao(m, .17, .715, .3135, r=.036, rot=40, incl=-inc)
    for a in range(-120, 121, 40):  # escala do termostato
        t = np.radians(a)
        m.caixa("atlas", (.005, .013, .002), (.17 + .062 * np.sin(t), .715 + .062 * np.cos(t), .3135 - .0012 - .018 / .22 * .062 * np.cos(t)),
                ch=0, cor=CAFE, rot=(-inc, 0, -a))
    m.cilindro("puxador", .036, .010, (-.18, .715, .3095), eixo="z", lados=16, ch=.003, seg=1)
    m.pivo("luz", (-.18, .715, .318))
    m.torno("atlas", [(.026, 0), (.024, .008), (.016, .014), (0, .017)], (-.18, .715, .3175), lados=14, eixo="z", no="luz", cor="#5A5A5A")
    m.caixa("atlas", (.13, .034, .004), (-.02, .715, .3125), ch=.002, seg=1, cor=CREME, rot=(-inc, 0, 0))
    m.caixa("atlas", (.095, .009, .002), (-.02, .718, .3152), ch=0, cor=TOMATE, rot=(-inc, 0, 0))
    # cesto de arame (sobe e desce no código: cesto, grade0 e cabo_cesto)
    cw, cd, fy, ry = .41, .345, .86, .968
    fio = .0034
    aro = lambda y, k, r: m.tubo("arame", [(x * k, y, z * k + vz) for x, z in contorno(cw, cd, .035, 2)], r, lados=5, fechado=True, no="cesto")
    m.pivo("cesto", (0, fy, vz))
    m.pivo("grade0", (0, fy, vz))
    m.pivo("cabo_cesto", (0, ry, vz + cd / 2))
    aro(ry, 1.0, .0062); aro((ry + fy) / 2 + .01, .975, fio); aro(fy + .006, .95, fio)
    for k in range(9):
        x = (k / 8 - .5) * (cw - .05)
        for s in (-1, 1):
            m.tubo("arame", [(x, ry, vz + s * cd / 2), (x * .95, fy, vz + s * cd / 2 * .95)], fio, lados=4, no="cesto")
    for k in range(7):
        z = (k / 6 - .5) * (cd - .05)
        for s in (-1, 1):
            m.tubo("arame", [(s * cw / 2, ry, vz + z), (s * cw / 2 * .95, fy, vz + z * .95)], fio, lados=4, no="cesto")
    for k in range(9):
        x = (k / 8 - .5) * (cw - .05) * .95
        m.tubo("arame", [(x, fy, vz - cd / 2 * .95), (x, fy, vz + cd / 2 * .95)], fio, lados=4, no="grade0")
    for k in range(7):
        z = (k / 6 - .5) * (cd - .05) * .95
        m.tubo("arame", [(-cw / 2 * .95, fy, vz + z), (cw / 2 * .95, fy, vz + z)], fio, lados=4, no="grade0")
    zf = vz + cd / 2
    for s in (-1, 1):  # duas hastes que viram o cabo
        m.tubo("arame", curva([(s * .055, ry - .03, zf), (s * .055, ry + .012, zf + .004), (s * .016, ry + .055, zf + .11), (s * .010, ry + .068, zf + .17)], .03, 3),
               .0055, lados=6, no="cabo_cesto")
    m.tubo("pintura", [(0, ry + .064, zf + .145), (0, ry + .068, zf + .165), (0, ry + .078, zf + .235), (0, ry + .083, zf + .275), (0, ry + .084, zf + .285)],
           [.015, .0185, .0195, .0175, .010], lados=10, no="cabo_cesto")
    m.vazio("ponto_uso", (0, 0, .75))
    m.exportar('pesos')


def fogao():
    m = Modelo("fogao", LOJA + "fogao.glb", {
        "pintura": ("#7FA287", 0.0, .38, None), "detalhe": (CREME, 0.0, .45, None), "puxador": CROMADO, "metal": INOX,
        "ferro": ("#3B3A3C", .25, .6, None), "visor": ("#3A2C24", .1, .12, None)})
    W, D = 1.0, .70
    H = .85
    pes(m, (-.42, .42), (-.28, .28), h=.08)
    # rodapé recuado, corpo esmaltado
    m.caixa("pintura", (W, .715, D), base=(0, .075, 0), ch=.02, seg=2, malha=.33, fora=("y+",))
    # painel de botões inclinado + tampo de inox com beiço
    m.perfil("detalhe", [(.30, .655), (.362, .655), (.372, .675), (.352, .79), (.30, .79)], W, ch=.006, seg=1, malha=.4)
    m.prisma("metal", contorno(1.04, .74, .03, 2), .045, (0, .785, 0), ch=.008, malha=.5)
    m.caixa("atlas", (.94, .003, .62), (0, H - .0185, -.005), ch=0, cor="#5B5A5B", fora=("y-",), malha=.2)
    # queimadores e trempes de ferro (o topo da trempe fica em 0,885, onde a frigideira assenta)
    for i, (x, z) in enumerate([(-.26, .17), (.26, .17), (-.26, -.17), (.26, -.17)]):
        y = H - .017
        m.cilindro("metal", .062, .010, (x, y, z), lados=14, ch=.003, seg=1, tampas=(False, True))
        m.cilindro("ferro", .044, .014, (x, y + .009, z), lados=12, ch=.004, seg=1, tampas=(False, True))
        m.cilindro("puxador", .018, .004, (x, y + .022, z), lados=10, ch=0, tampas=(False, True))
        m.vazio(f"anel{i}", (x, .885, z))
    for s in (-1, 1):
        cx = s * .26
        m.tubo("ferro", [(cx + a, .866, b - .0) for a, b in contorno(.47, .66, .04, 2)], .0085, lados=5, fechado=True)
        for z in (-.17, .17):
            for k in range(4):
                a = np.pi / 4 + k * np.pi / 2
                dx, dz = np.cos(a), np.sin(a)
                fim = (.225 / abs(dx) if abs(dx) * .150 > abs(dz) * .225 else .150 / abs(dz))
                fim = min(fim, .222)
                m.caixa("ferro", (fim - .035, .017, .012), (cx + dx * (fim + .035) / 2, .8765, z + dz * (fim + .035) / 2), ch=0, fora=("x+", "x-", "y-"),
                        rot=(0, -np.degrees(a), 0), topo=(1, .72))
        m.caixa("ferro", (.46, .017, .012), (cx, .8755, 0), ch=.004, seg=1, topo=(1, .8))
        for a, b in ((-.2, -.3), (.2, -.3), (-.2, .3), (.2, .3)):
            m.caixa("ferro", (.018, .03, .018), (cx + a, .848, b), ch=0, fora=("y-", "y+"))
    # forno: porta com moldura, vidro fundo e puxador de barra
    zf = D / 2
    m.moldura("detalhe", (.84, .42), (.58, .23), .028, (0, .40, zf), eixo="z", ch=.008, malha=.25)
    m.caixa("visor", (.60, .25, .006), (0, .40, zf + .010), ch=0, fora=("z-",))
    m.moldura("metal", (.60, .25), (.565, .215), .006, (0, .40, zf + .026), eixo="z", ch=0)
    for y in (.34, .43):  # grelhas lá dentro, sugeridas atrás do vidro
        m.caixa("atlas", (.55, .006, .002), (0, y, zf + .0142), ch=0, cor="#7A6A5C", fora=("z-",))
    puxador_barra(m, (-.34, .575, zf + .028), (.34, .575, zf + .028), sai=.045, r=.013)
    # gaveta de baixo
    m.caixa("pintura", (.84, .075, .016), (0, .135, zf + .008), ch=.006, fora=("z-",))
    m.caixa("puxador", (.16, .012, .016), (0, .148, zf + .022), ch=.004, seg=1)
    # botões
    inc = np.degrees(np.arctan2(.02, .115))
    for i, x in enumerate((-.38, -.23, .23, .38)):
        botao(m, x, .725, .364, r=.029, rot=[0, 45, 0, -50][i], incl=-inc, comp="pintura2")
    botao(m, 0, .725, .364, r=.034, rot=0, incl=-inc, comp="pintura2")
    m.acab["pintura2"] = (TOMATE, 0.0, .4, None)
    # encosto com prateleirinha
    m.perfil("pintura", [(-.37, .80), (-.325, .80), (-.325, 1.09), (-.335, 1.105), (-.37, 1.105)], W, ch=.01, malha=.3)
    m.perfil("metal", [(-.372, 1.10), (-.245, 1.10), (-.235, 1.106), (-.235, 1.132), (-.247, 1.132), (-.25, 1.118), (-.372, 1.118)], W + .01, ch=.003, seg=1)
    for s in (-1, 1):
        m.malha("metal", [(s * .40 + d, y, z) for d in (-.009, .009) for z, y in ((-.327, 1.10), (-.327, 1.02), (-.255, 1.10))],
                [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)] , ch=.002, seg=1)
    m.exportar('pesos')


def _corpo_oval(m, comp, secoes, lados=28, expo=3.4, **kw):
    """Corpo de seção arredondada (superelipse): lista de (y, largura, fundo[, quanto é quadrada])."""
    P, F = [], []
    for y, w, d, *e in secoes:
        P += [(x, y, z) for x, z in elipse(w, d, lados, e[0] if e else expo)]
    for s in range(len(secoes) - 1):
        for i in range(lados):
            j = (i + 1) % lados
            F.append((s * lados + j, s * lados + i, (s + 1) * lados + i, (s + 1) * lados + j))
    return m.malha(comp, P, F, **kw)


def lixeira():
    m = Modelo("lixeira", COZ + "lixeira.glb", {"pintura": ("#7FA287", 0.0, .42, None), "metal": INOX, "puxador": CROMADO}, alcance=.2)
    # base de borracha, corpo que abre pra cima, frisos e aro
    _corpo_oval(m, "atlas", [(0, .40, .40), (.004, .415, .415), (.035, .418, .418), (.04, .41, .41)], cor=BORRACHA)
    _corpo_oval(m, "pintura", [(.035, .398, .398), (.045, .404, .404), (.16, .414, .414), (.165, .422, .422), (.18, .424, .424), (.185, .417, .417),
                               (.44, .440, .440), (.445, .448, .448), (.46, .449, .449), (.465, .442, .442), (.585, .452, .452)])
    _corpo_oval(m, "metal", [(.578, .452, .452), (.582, .468, .468), (.606, .470, .470), (.612, .462, .462), (.612, .43, .43), (.57, .425, .425)])
    # boca escura com o saco dobrado por cima do aro
    _corpo_oval(m, "atlas", [(.60, .432, .432), (.35, .40, .40)], cor="#241F1D")
    m.malha("atlas", [(x, .36, z) for x, z in elipse(.402, .402, 28, 3.4)], [tuple(range(28))[::-1]], cor="#1C1816")
    _corpo_oval(m, "atlas", [(.560, .474, .474), (.592, .478, .478), (.616, .470, .470), (.619, .452, .452), (.60, .425, .425)], cor="#3A3532")
    # tampa em cúpula (nó `tampa`, pivô na dobradiça de trás)
    zb = -.235
    m.pivo("tampa", (0, .622, zb))
    n = 28
    sec = [(.640, .488, 3.4), (.652, .474, 3.3), (.676, .425, 3.0), (.698, .35, 2.7), (.715, .25, 2.4), (.724, .13, 2.1)]
    _corpo_oval(m, "pintura", [(y, w, w, e) for y, w, e in sec], no="tampa")
    m.malha("pintura", [(x, .724, z) for x, z in elipse(.13, .13, n, 2.1)], [tuple(range(n))[::-1]], no="tampa")
    _corpo_oval(m, "metal", [(y, w, w) for y, w in [(.618, .46), (.618, .484), (.624, .492), (.638, .492), (.643, .486)]], no="tampa")
    m.malha("atlas", [(x, .6185, z) for x, z in elipse(.462, .462, n, 3.2)], [tuple(range(n))], no="tampa", cor="#3A3532")
    # puxador da tampa
    m.tubo("puxador", curva([(-.065, .712, .055), (-.055, .748, .055), (.055, .748, .055), (.065, .712, .055)], .02, 3), .009, lados=8, no="tampa")
    # dobradiça e pedal
    m.cilindro("metal", .013, .16, (-.08, .622, zb - .008), eixo="x", lados=10, ch=.003, seg=1)
    m.caixa("metal", (.12, .07, .012), (0, .585, -.232), ch=.004, seg=1)
    m.pivo("pedal", (0, .045, .20))
    m.caixa("metal", (.030, .014, .09), (0, .045, .225), ch=.003, seg=1, no="pedal")
    m.prisma("atlas", contorno(.15, .055, .02, 4), .018, (0, .038, .268), ch=.005, no="pedal", cor=BORRACHA)
    for dz in (-.012, 0, .012):
        m.caixa("atlas", (.10, .004, .004), (0, .057, .268 + dz), ch=0, no="pedal", cor="#5A5552", fora=("y-",))
    # etiqueta de reciclar o jeito: plaquinha creme com faixa
    m.prisma("detalhe", contorno(.15, .10, .018, 4), .006, (0, .33, .2125), eixo="z", ch=.002, seg=1)
    m.exportar('pesos')


TODOS = [chapa, chapa_grande, fritadeira, fogao, lixeira]
if __name__ == "__main__":
    for f in TODOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
