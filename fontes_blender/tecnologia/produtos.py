"""Os produtos da loja de tecnologia, um por tipo de fontes_dados/tecnologia.py. Aumentados pra ler de longe (celular de 20 cm).
`pintura` é a cor principal, `detalhe` a segunda; o resto é `atlas`. Base em y=0, ou topo em y=0 no que pendura em gancho.
Uso: /opt/bpyenv/bin/python fontes_blender/tecnologia/produtos.py [ids...]"""
from kit import *  # noqa: F403

PASTA = "assets/modelos/produtos/tecnologia/"
FEITOS = {}
AZUL_T, ROXO_T, NOITE = "#3D6FE0", "#6A4BD8", "#1B2350"  # telas acesas


def produto(teto=700, gancho=False, alcance=.05):
    def deco(f):
        def faz():
            m = Tec(f.__name__, PASTA + f.__name__ + ".glb", {"pintura": LISO, "detalhe": LISO}, sombra=.5, alcance=alcance, chao=not gancho)
            f(m)
            T = np.concatenate([p["P"] for p in m.pecas])
            a, b = T.min(0), T.max(0)
            c = np.array([(a[0] + b[0]) / 2, b[1] if gancho else a[1], a[2] if gancho else (a[2] + b[2]) / 2])
            for p in m.pecas:
                p["P"] = p["P"] - c
            if m.exportar() > teto:
                print("   !!! teto", teto)
            if gancho and b[2] - a[2] > .061:
                print("   !!! fundo demais pro gancho", b[2] - a[2])
        FEITOS[f.__name__] = faz
        return f
    return deco


# --- o que se repete ---------------------------------------------------------------------------------
def raio(m, x, y, h, z, cor=AMARELO, comp="atlas"):
    """O raiozinho de energia, com altura h."""
    p = [(.10, .5), (-.32, -.06), (-.04, -.06), (-.14, -.5), (.32, .10), (.04, .10)]
    P = [(x + a * h, y + b * h) for a, b in p]
    m.malha(comp, [(a, b, z) for a, b in P], [(0, 1, 2, 5), (2, 3, 4, 5)], cor=cor if comp == "atlas" else None, faz_sombra=False)


def paisagem(m, x, y, z, estilo=0):
    """Papel de parede da tela acesa: céu, sol e morro. x, y: (menor, maior)."""
    (a, b), (c, d) = x, y
    w, h = b - a, d - c
    ceu, morro, sol = ((AZUL_T, ROXO_T, AMARELO), (ROSA, ROXO_T, "#FFE9A8"), (NOITE, "#2FA79B", "#F6F1E7"), ("#36B7C9", "#2F8F5B", AMARELO))[estilo % 4]
    ch_frente(m, "atlas", x, y, z, ceu)
    poli(m, "atlas", bola(min(w, h) * .15, a + w * .68, c + h * .68, 10), z + .001, sol)
    m.malha("atlas", [(a, c, z + .0015), (b, c, z + .0015), (b, c + h * .30, z + .0015), (a + w * .62, c + h * .20, z + .0015), (a + w * .36, c + h * .48, z + .0015), (a, c + h * .26, z + .0015)],
            [(0, 1, 2, 3), (0, 3, 4, 5)], cor=morro, faz_sombra=False)


def jogo_na_tela(m, x, y, z):
    """Um joguinho rodando: nave, inimigos e placar."""
    (a, b), (c, d) = x, y
    w, h = b - a, d - c
    ch_frente(m, "atlas", x, y, z, NOITE)
    q = lambda u, v, l, t, cor: ch_frente(m, "atlas", (a + w * u - l * w / 2, a + w * u + l * w / 2), (c + h * v - t * h / 2, c + h * v + t * h / 2), z + .001, cor)
    for i in range(4):
        q(.23 + i * .18, .72, .10, .10, (ROSA, CIANO, AMARELO, VERDE)[i])
        q(.23 + i * .18, .63, .05, .05, (ROSA, CIANO, AMARELO, VERDE)[i])
    q(.45, .40, .02, .12, BRANCO)
    poli(m, "atlas", [(a + w * .38, c + h * .12), (a + w * .52, c + h * .12), (a + w * .45, c + h * .28)], z + .001, LARANJA)
    q(.16, .90, .20, .06, AMARELO)
    q(.86, .90, .14, .06, VERMELHO)


def apoio(m, ini, graus=-14):
    """Deita as peças desde `ini` pra trás e põe o cavalete."""
    move(m, ini, rot=(graus, 0, 0))


def telefone(m, w, h, e=.012, r=.014, estilo=0, comp="pintura"):
    i = len(m.pecas)
    em_pe(m, comp, w, h, e, r, (0, h / 2 + .012, -e), ch=.003)
    ch_frente(m, "atlas", (-w / 2 + .004, w / 2 - .004), (.016, h + .008), .001, PRETO, r=r - .003)
    paisagem(m, (-w / 2 + .009, w / 2 - .009), (.026, h - .004), .002, estilo)
    for k in range(3):
        for j in range(2):
            q = w * .22
            ch_frente(m, "atlas", ((k - 1) * q - q * .32, (k - 1) * q + q * .32), (.034 + j * q, .034 + j * q + q * .64), .0045, (VERDE, LARANJA, BRANCO, CIANO, AMARELO, VERMELHO)[k + 3 * j])
    ch_frente(m, "atlas", (-w * .14, w * .14), (h - .004, h + .001), .003, PRETO)
    apoio(m, i)
    m.perfil("detalhe", [(.030, 0), (.026, .016), (-.004, .016), (-.020, .060), (-.028, .060), (-.050, 0)], w * .62, ch=.002, seg=1)


def monitor(m, w, h, y0, conteudo, comp="pintura", r=.010, borda=.010, z=0.0):
    """Tela em pé com moldura fina: devolve os limites da imagem."""
    em_pe(m, comp, w, h, .024, r, (0, y0 + h / 2, z - .024), ch=.004)
    X, Y = (-w / 2 + borda, w / 2 - borda), (y0 + borda * 1.5, y0 + h - borda)
    ch_frente(m, "atlas", (X[0] - .003, X[1] + .003), (Y[0] - .003, Y[1] + .003), z + .001, PRETO)
    conteudo(m, X, Y, z + .002)
    return X, Y


def pe_de_monitor(m, y0, comp="detalhe", w=.19, z=-.03):
    redonda(m, "pintura", w, .012, .13, .03, (0, 0, z + .01), ch=.003)
    cx(m, comp, (-.020, .020), (.008, y0 + .06), (z - .022, z - .002), ch=.004)


def teclas(m, x, z, y, linhas, colunas, cor=BRANCO, destaque=None, folga=.14):
    """Teclado deitado: uma face por tecla (as do canto e as setas podem ter outra cor)."""
    (a, b), (c, d) = x, z
    dx, dz = (b - a) / colunas, (d - c) / linhas
    grupos = {}
    for j in range(linhas):
        for i in range(colunas):
            if j == linhas - 1 and 3 <= i < colunas - 3:
                if i > 3:
                    continue
                u = (a + 3 * dx, a + (colunas - 3) * dx)
            else:
                u = (a + i * dx, a + (i + 1) * dx)
            k = destaque if (i, j) in ((0, 0), (1, 2), (2, 1), (2, 2), (3, 2)) and destaque else "atlas"
            f, g = dx * folga / 2, dz * folga / 2
            P, F = grupos.setdefault(k, ([], []))
            n = len(P)
            P += [(u[0] + f, y, c + j * dz + g), (u[1] - f, y, c + j * dz + g), (u[1] - f, y, c + (j + 1) * dz - g), (u[0] + f, y, c + (j + 1) * dz - g)]
            F.append((n + 3, n + 2, n + 1, n))
    for k, (P, F) in grupos.items():
        m.malha(k, P, F, cor=cor if k == "atlas" else None, faz_sombra=False)


def cartela(m, w, h, comp="pintura", janela=True):
    """Embalagem de gancho: cartão com furo no alto e nome embaixo. O produto vai na frente, entre y -.05 e -h+.05."""
    em_pe(m, comp, w, h, .004, .008, (0, -h / 2, 0), ch=0, cs=1)
    ch_frente(m, "atlas", (-.018, .018), (-.020, -.011), .005, PRETO, r=.003)
    if janela:
        ch_frente(m, "atlas", (-w / 2 + .010, w / 2 - .010), (-h + .046, -.030), .005, BRANCO, r=.006)
    ch_frente(m, "detalhe", (-w / 2 + .010, w / 2 - .010), (-h + .010, -h + .036), .005, r=.004)
    ch_frente(m, "atlas", (-w / 2 + .020, w * .12), (-h + .020, -h + .026), .006, BRANCO)


# --- celulares ---------------------------------------------------------------------------------------
@produto()
def celular_basico(m):
    telefone(m, .096, .176, .016, .018, 3)


@produto()
def celular_top(m):
    telefone(m, .104, .204, .010, .014, 0)
    for k in range(3):  # câmeras aparecendo por cima
        m.cilindro("detalhe", .008, .006, (-.030, .150 + k * .020, -.062 - k * .0045), "z", lados=8, ch=.001)


@produto()
def celular_dobravel(m):
    i = len(m.pecas)
    em_pe(m, "pintura", .110, .100, .012, .012, (0, .050, -.012), ch=.003)
    ch_frente(m, "atlas", (-.051, .051), (.002, .094), .001, PRETO, r=.008)
    paisagem(m, (-.046, .046), (.004, .089), .002, 1)
    move(m, i, (0, .016, -.030), (-24, 0, 0))
    redonda(m, "pintura", .110, .012, .100, .012, (0, 0, .024), ch=.003)
    ch_topo(m, "atlas", (-.051, .051), (-.022, .070), .013, PRETO, r=.008)
    ch_topo(m, "atlas", (-.046, .046), (-.018, .065), .014, ROXO_T)
    for k in range(8):
        x, z = -.033 + (k % 4) * .022, .012 + (k // 4) * .026
        ch_topo(m, "atlas", (x - .008, x + .008), (z - .008, z + .008), .015, (VERDE, LARANJA, ROSA, CIANO, AMARELO, VERMELHO, BRANCO, "#8FD14F")[k])
    m.cilindro("detalhe", .008, .106, (-.053, .010, -.028), "x", lados=8, ch=.001)


@produto()
def celular_tijolo(m):
    i = len(m.pecas)
    em_pe(m, "pintura", .080, .180, .034, .016, (0, .102, -.034), ch=.008, seg=2)
    m.cilindro("atlas", .008, .044, (.026, .186, -.018), lados=8, ch=.002, cor=PRETO)
    ch_frente(m, "atlas", (-.030, .030), (.126, .172), .001, PRETO, r=.004)
    ch_frente(m, "detalhe", (-.025, .025), (.131, .167), .002)
    for k in range(4):  # a cobrinha
        ch_frente(m, "atlas", (-.016 + k * .007, -.010 + k * .007), (.146, .152), .003, PRETO)
    ch_frente(m, "atlas", (.016, .021), (.156, .161), .003, PRETO)
    em_pe(m, "detalhe", .030, .012, .003, .005, (0, .112, 0), ch=.001)
    for j in range(4):
        for k in range(3):
            ch_frente(m, "atlas", (-.029 + k * .021, -.013 + k * .021), (.086 - j * .018, .098 - j * .018), .001, BRANCO, r=.004)
    apoio(m, i, -8)
    cx(m, "detalhe", (-.034, .034), (0, .014), (-.050, .016), ch=.003)


@produto()
def relogio_smart(m):
    m.perfil("detalhe", [(.050, 0), (.044, .020), (-.010, .100), (-.030, .100), (-.050, 0)], .070, ch=.006, seg=2)
    i = len(m.pecas)
    em_pe(m, "pintura", .042, .150, .010, .008, (0, 0, -.010), ch=.002)
    em_pe(m, "atlas", .074, .078, .018, .016, (0, 0, -.004), ch=.004, seg=2, cs=3, cor=GRAFITE)
    ch_frente(m, "atlas", (-.032, .032), (-.034, .034), .015, PRETO, r=.012)
    for k, c in enumerate((ROSA, VERDE, CIANO)):  # os anéis do dia
        r = .025 - k * .006
        t = np.linspace(np.pi / 2, np.pi / 2 - 2 * np.pi * (.82 - k * .1), 14)
        P = [(q * np.cos(a), q * np.sin(a), .016) for q in (r, r - .004) for a in t]
        m.malha("atlas", P, [(14 + j, 15 + j, j + 1, j) for j in range(13)], cor=c, faz_sombra=False)
    m.cilindro("detalhe", .005, .006, (.036, .010, .005), "x", lados=6, ch=.001)
    move(m, i, (0, .068, .018), (-40, 0, 0))


# --- acessórios ----------------------------------------------------------------------------------------
@produto(gancho=True)
def capinha(m):
    em_pe(m, "pintura", .100, .196, .012, .018, (0, -.118, 0), ch=.004)
    em_pe(m, "atlas", .040, .046, .004, .010, (-.022, -.054, .011), ch=.001, cor=PRETO)
    for y in (-.044, -.064):
        poli(m, "atlas", bola(.007, -.022, y, 8), .016, CINZA)
    for k in range(3):  # listras na diagonal
        a = -.200 + k * .036
        m.malha("detalhe", [(-.048, a, .013), (-.048, a + .017, .013), (.048, a + .055, .013), (.048, a + .038, .013)], [(0, 3, 2, 1)], faz_sombra=False)
    m.tubo("atlas", curva([(-.012, -.020, .006), (-.012, -.004, .006), (.012, -.004, .006), (.012, -.020, .006)], .01, 2), .0025, 4, cor=PRETO)


@produto(gancho=True)
def pelicula(m):
    cartela(m, .120, .230)
    em_pe(m, "atlas", .070, .130, .004, .008, (0, -.108, .006), ch=.001, cor="#A9E6F2")
    poli(m, "atlas", [(-.030, -.140), (-.030, -.110), (.026, -.054), (.026, -.084)], .011, BRANCO)
    poli(m, "detalhe", [(.022, -.108), (.044, -.116), (.044, -.138), (.022, -.156), (.0, -.138), (.0, -.116)], .012)
    poli(m, "atlas", [(.010, -.130), (.018, -.142), (.036, -.120), (.032, -.116), (.019, -.132), (.014, -.126)], .013, "#1F8A6B")


@produto(gancho=True)
def cabo_usb(m):
    cartela(m, .120, .230, "detalhe")
    for k in range(3):
        r = .040 - k * .009
        t = np.arange(14) * 2 * np.pi / 14
        m.tubo("pintura", [(r * np.cos(a), -.104 + r * np.sin(a), .010 + k * .003) for a in t], .0042, 5, fechado=True)
    for s in (-1, 1):
        m.tubo("pintura", [(s * .034, -.118, .014), (s * .030, -.144, .014)], .0042, 5)
        cx(m, "atlas", (s * .030 - .008, s * .030 + .008), (-.168, -.144), (.007, .021), ch=.002, cor=PRETO)
        cx(m, "atlas", (s * .030 - .006, s * .030 + .006), (-.180, -.168), (.010, .018), ch=0, cor=PRATA)
    cx(m, "atlas", (-.014, .014), (-.074, -.058), (.006, .022), ch=.002, cor=PRETO)


@produto(gancho=True)
def carregador(m):
    cartela(m, .120, .220, "detalhe")
    em_pe(m, "pintura", .070, .076, .034, .012, (0, -.112, .005), ch=.006, seg=2)
    raio(m, 0, -.112, .044, .0402, comp="detalhe")
    for x in (-.013, .013):
        m.cilindro("atlas", .0045, .024, (x, -.076, .020), lados=6, ch=.001, cor=PRATA)
    at(m, PRETO, (-.012, .012), (-.152, -.149), (.014, .026), ch=0)


@produto(900, gancho=True)
def fone_bluetooth(m):
    cartela(m, .130, .220, "detalhe")
    em_pe(m, "pintura", .080, .050, .034, .022, (0, -.146, .005), ch=.008, seg=2, cs=3)
    ch_frente(m, "atlas", (-.006, .006), (-.152, -.147), .0402, VERDE)
    for s in (-1, 1):
        i = len(m.pecas)
        m.torno("pintura", [(0, .016), (.012, .010), (.015, 0), (.012, -.010), (0, -.014)], lados=10, eixo="z")
        m.torno("atlas", [(.008, .012), (.007, .020), (0, .022)], lados=8, eixo="z", cor=PRETO)
        cx(m, "pintura", (-.006, .006), (-.044, -.004), (-.008, .004), ch=.003)
        cx(m, "detalhe", (-.0062, .0062), (-.047, -.041), (-.0082, .0042), ch=.001)
        move(m, i, (s * .026, -.064, .024), (0, 0, s * 10))


@produto(gancho=True)
def pen_drive(m):
    cartela(m, .110, .200, "detalhe")
    i = len(m.pecas)
    em_pe(m, "pintura", .036, .070, .018, .010, (0, -.018, .005), ch=.004)
    cx(m, "atlas", (-.013, .013), (.017, .044), (.008, .020), ch=.001, cor=PRATA)
    for x in (-.006, .006):
        ch_frente(m, "atlas", (x - .003, x + .003), (.029, .036), .0205, PRETO)
    ch_frente(m, "detalhe", (-.011, .011), (-.030, .004), .024, r=.004)
    move(m, i, (0, -.100, 0), (0, 0, -24))


@produto(gancho=True)
def bateria_portatil(m):
    cartela(m, .130, .240, "detalhe")
    em_pe(m, "pintura", .078, .140, .026, .012, (0, -.116, .005), ch=.005, seg=2)
    raio(m, 0, -.122, .060, .032, comp="detalhe")
    for k in range(4):
        poli(m, "atlas", bola(.0045, -.021 + k * .014, -.062, 6), .032, VERDE if k < 3 else CINZA)


@produto(1300, alcance=.10)
def mochila_notebook(m):
    em_pe(m, "pintura", .280, .360, .110, .070, (0, .182, -.055), ch=.022, seg=2, cs=3)
    em_pe(m, "pintura", .220, .170, .045, .030, (0, .110, .045), ch=.014, seg=2)
    em_pe(m, "detalhe", .224, .016, .010, .006, (0, .176, .083), ch=.003)
    em_pe(m, "detalhe", .236, .014, .010, .006, (0, .262, .050), ch=.003)
    em_pe(m, "atlas", .060, .030, .006, .008, (0, .100, .087), ch=.001, cor=BRANCO)
    raio(m, 0, .100, .022, .0942, GRAFITE)
    m.tubo("atlas", curva([(-.040, .350, 0), (-.034, .386, 0), (.034, .386, 0), (.040, .350, 0)], .02, 3), .008, 6, cor=PRETO)
    for s in (-1, 1):
        m.tubo("detalhe", curva([(s * .070, .336, -.060), (s * .085, .230, -.095), (s * .095, .060, -.060)], .08, 4), .013, 6, achata=.5)
        em_pe(m, "atlas", .010, .022, .006, .003, (s * .098, .164, .090), ch=.001, cor=PRATA)


@produto(700)
def roteador(m):
    redonda(m, "pintura", .200, .036, .130, .024, (0, .006, 0), ch=.010, seg=2, cs=3)
    redonda(m, "detalhe", .160, .010, .096, .018, ch=.002)
    for k, x in enumerate((-.084, -.030, .030, .084)):
        i = len(m.pecas)
        m.caixa("atlas", (.016, .170, .010), (0, .085, 0), ch=.004, seg=1, topo=(.7, 1), cor=PRETO)
        move(m, i, (x, .024, -.066), (6, 0, (1.5 - k) * 9))
    for k in range(4):
        ch_frente(m, "atlas", (-.045 + k * .026, -.033 + k * .026), (.020, .026), .0656, VERDE if k < 3 else LARANJA)
    e = [(.028 * np.cos(a), .028 * np.sin(a)) for a in np.linspace(.6, np.pi - .6, 8)]
    for q in (.5, .85, 1.2):  # as ondas do sinal
        P = [(x * f, .0425, -y * f + .020) for f in (q, q - .14) for x, y in e]
        m.malha("detalhe", P, [(j, j + 1, 9 + j, 8 + j) for j in range(7)], faz_sombra=False)


# --- periféricos ------------------------------------------------------------------------------------
def teclado(m, w, d, comp="pintura", destaque="detalhe", linhas=5, col=14, cor=BRANCO):
    i = len(m.pecas)
    redonda(m, comp, w, .020, d, .008, ch=.004)
    ch_topo(m, "atlas", (-w / 2 + .008, w / 2 - .008), (-d / 2 + .010, d / 2 - .008), .0206, PRETO)
    teclas(m, (-w / 2 + .012, w / 2 - .012), (-d / 2 + .014, d / 2 - .012), .027, linhas, col, cor, destaque)
    return i


@produto(700)
def teclado_mecanico(m):
    i = teclado(m, .420, .150)
    ch_frente(m, "atlas", (-.200, .200), (.004, .009), .0752, CIANO)
    move(m, i, (0, 0, .03), (30, 0, 0))
    cx(m, "atlas", (-.110, .110), (-.036, .046), (-.050, -.034), ch=.004, cor=GRAFITE)


@produto(900)
def kit_teclado_mouse(m):
    i = teclado(m, .340, .130)
    move(m, i, (-.050, 0, .01), (26, 0, 0))
    cx(m, "atlas", (-.150, .050), (-.028, .036), (-.056, -.040), ch=.004, cor=GRAFITE)
    j = len(m.pecas)
    rato(m, .8)
    move(m, j, (.176, -.028, .026))


def rato(m, e=1.0):
    """Mouse: corpo boleado, dois botões, rodinha e o filete de luz."""
    i = len(m.pecas)
    S = []
    for z, w, h in ((-.062, .036, .020), (-.050, .060, .034), (-.020, .070, .046), (.015, .066, .044), (.045, .060, .032), (.060, .044, .018)):
        S.append([(w / 2 * x, y * h, z) for x, y in ((-1, 0), (-1.02, .45), (-.72, .85), (-.28, 1), (.28, 1), (.72, .85), (1.02, .45), (1, 0))])
    m.loft("pintura", S)
    P = [(-.0014, .0455, .016), (.0014, .0455, .016), (.0014, .0205, .0605), (-.0014, .0205, .0605)]
    m.malha("atlas", P, [(3, 2, 1, 0)], cor=PRETO, faz_sombra=False)
    m.cilindro("detalhe", .010, .010, (-.005, .036, .034), "x", lados=10, ch=.002)
    m.tubo("detalhe", [(s * .5 * w, .012, z) for s, w, z in ((-1, .068, -.044), (-1, .073, -.016), (-1, .070, .018), (-1, .062, .044))], .0032, 4)
    m.tubo("detalhe", [(.5 * w, .012, z) for w, z in ((.068, -.044), (.073, -.016), (.070, .018), (.062, .044))], .0032, 4)
    move(m, i, esc=e)


@produto(500)
def mouse_gamer(m):
    rato(m, 1.05)


@produto(gancho=True)
def mousepad(m):
    em_pe(m, "pintura", .200, .240, .006, .014, (0, -.140, 0), ch=.001)
    m.malha("detalhe", [(-.098, -.250, .007), (.040, -.250, .007), (.096, -.150, .007), (.096, -.060, .007), (-.098, -.200, .007)], [(0, 1, 2, 3, 4)], faz_sombra=False)
    for k, (x, y, r) in enumerate(((-.050, -.070, .020), (-.050, -.070, .010), (.046, -.196, .024))):
        poli(m, "atlas", bola(r, x, y, 12), .008 + k * .0005, (AMARELO, BRANCO, BRANCO)[k])
    raio(m, .046, -.196, .034, .010, LARANJA)
    cx(m, "atlas", (-.050, .050), (-.024, .0), (-.002, .010), ch=.002, cor=PRETO)


@produto(1100, alcance=.08)
def headset(m):
    a = np.linspace(-.12, np.pi + .12, 13)
    m.tubo("pintura", [(.092 * np.cos(t), .150 + .100 * np.sin(t), 0) for t in a], .013, 6, achata=1.5)
    m.tubo("atlas", [(.080 * np.cos(t), .152 + .084 * np.sin(t), 0) for t in np.linspace(.5, np.pi - .5, 7)], .010, 6, achata=1.4, cor=PRETO)
    for s in (-1, 1):
        i = len(m.pecas)
        m.torno("pintura", [(.030, 0), (.044, .006), (.046, .022), (.036, .030), (0, .030)], lados=14)
        m.torno("detalhe", [(.030, .0305), (.024, .034), (0, .034)], lados=14)
        m.torno("atlas", [(0, -.020), (.034, -.020), (.043, -.012), (.043, 0), (.030, .001)], lados=14, cor=PRETO)
        move(m, i, (s * .096, .124, 0), (0, 0, -s * 90))
    m.tubo("atlas", curva([(-.112, .096, .016), (-.106, .070, .050), (-.050, .066, .096)], .05, 4), .0042, 5, cor=PRETO)
    m.torno("detalhe", [(0, -.012), (.009, -.008), (.009, .008), (0, .012)], (-.042, .066, .100), 8, eixo="x")
    # cabeça de apoio
    m.torno("atlas", [(.055, 0), (.055, .008), (.012, .014), (.011, .222), (.030, .230), (0, .232)], lados=12, cor=CINZA)


@produto(600)
def webcam(m):
    cx(m, "pintura", (-.030, .030), (0, .012), (-.040, .030), ch=.004)
    cx(m, "atlas", (-.010, .010), (.010, .044), (-.012, .008), ch=.002, cor=PRETO)
    i = len(m.pecas)
    em_pe(m, "pintura", .150, .054, .036, .026, (0, 0, -.018), ch=.007, seg=1, cs=3)
    m.cilindro("detalhe", .024, .008, (0, 0, .016), "z", lados=12, ch=.002, seg=1)
    m.cilindro("atlas", .018, .004, (0, 0, .024), "z", lados=10, ch=0, cor=PRETO)
    poli(m, "atlas", bola(.010, 0, 0, 10), .029, NOITE)
    poli(m, "atlas", bola(.0035, -.004, .004, 6), .030, "#BFE3FF")
    poli(m, "atlas", bola(.004, .050, 0, 6), .0185, VERDE)
    move(m, i, (0, .068, 0), (-6, 0, 0))


@produto(700)
def microfone(m):
    m.torno("atlas", [(.056, 0), (.056, .010), (.012, .018), (.010, .060), (0, .060)], lados=12, cor=GRAFITE)
    m.tubo("atlas", curva([(-.046, .150, 0), (-.046, .062, 0), (.046, .062, 0), (.046, .150, 0)], .03, 3), .006, 6, cor=GRAFITE)
    m.torno("pintura", [(0, .072), (.026, .074), (.032, .084), (.032, .152)], lados=10)
    m.torno("detalhe", [(.032, .152), (.0345, .154), (.0345, .164), (.032, .166)], lados=10)
    m.torno("atlas", [(.032, .166), (.034, .200), (.028, .222), (.014, .234), (0, .236)], lados=10, cor=PRATA)
    for y in (.178, .192, .206):
        r = .0350 if y < .2 else .0335
        m.torno("atlas", [(r - .002, y - .0016), (r, y), (r - .002, y + .0016)], lados=10, cor=CINZA)
    poli(m, "atlas", bola(.006, 0, .112, 8), .0325, VERDE)
    for s in (-1, 1):
        m.cilindro("detalhe", .010, .010, (s * .046 - .005, .150, 0), "x", lados=8, ch=.002)


@produto(700, alcance=.08)
def caixa_som(m):
    for s in (-1, 1):
        x = s * .082
        cx(m, "pintura", (x - .062, x + .062), (0, .200), (-.060, .050), ch=.010, seg=2)
        for y, r in ((.070, .046), (.152, .026)):
            m.torno("detalhe", [(r, 0), (r, .005), (r * .84, .006), (r * .80, .001)], (x, y, .049), 14, eixo="z")
            poli(m, "atlas", bola(r * .82, x, y, 14), .0510, PRETO)
            poli(m, "atlas", bola(r * .34, x, y, 8), .0525, CINZA)
    poli(m, "atlas", bola(.005, .128, .188, 6), .0508, VERDE)


@produto(900, alcance=.08)
def luz_anel(m):
    n = 20
    t = np.arange(n) * 2 * np.pi / n
    m.tubo("pintura", [(.092 * np.cos(a), .220 + .092 * np.sin(a), 0) for a in t], .020, 6, fechado=True)
    P = [(r * np.cos(a), .220 + r * np.sin(a), .0195) for r in (.106, .078) for a in t]
    m.malha("atlas", P, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], cor="#FFF9E0", faz_sombra=False)
    m.cilindro("detalhe", .007, .120, (0, .012, -.006), lados=8, ch=0)
    for k in range(3):
        a = np.radians(90 + 120 * k)
        m.tubo("detalhe", [(0, .040, -.006), (.075 * np.cos(a), .006, -.006 + .075 * np.sin(a))], .006, 5)
    em_pe(m, "atlas", .052, .096, .008, .008, (0, .220, -.010), ch=.002, cor=PRETO)  # o celular no meio
    paisagem(m, (-.021, .021), (.180, .260), .001, 1)


@produto(1800, alcance=.2)
def cadeira_gamer(m):
    for k in range(5):
        a = np.radians(90 + 72 * k)
        c, s = np.cos(a), np.sin(a)
        m.tubo("atlas", [(0, .080, 0), (.215 * c, .052, .215 * s)], [.022, .013], 5, cor=PRETO)
        m.cilindro("detalhe", .024, .030, (.215 * c - .015, .024, .215 * s), "x", lados=8, ch=.004)
    m.cilindro("atlas", .022, .230, (0, .070, 0), lados=8, ch=0, cor=GRAFITE)
    cx(m, "atlas", (-.110, .110), (.295, .325), (-.110, .110), ch=.004, cor=PRETO)
    redonda(m, "pintura", .400, .090, .400, .050, (0, .325, .010), ch=.026, seg=2, cs=2)
    for s in (-1, 1):
        cx(m, "detalhe", (s * .172 - .034, s * .172 + .034), (.350, .440), (-.170, .200), ch=.018, seg=2)
        cx(m, "atlas", (s * .235 - .012, s * .235 + .012), (.350, .560), (-.030, .010), ch=.004, cor=PRETO)
        cx(m, "atlas", (s * .235 - .030, s * .235 + .030), (.555, .582), (-.110, .110), ch=.010, cor=GRAFITE)
    i = len(m.pecas)
    f = [(-.150, 0), (.150, 0), (.190, .16), (.205, .36), (.150, .44), (.165, .54), (.120, .640), (-.120, .640), (-.165, .54), (-.150, .44), (-.205, .36), (-.190, .16)]
    m.prisma("pintura", [(x, -y) for x, y in f], .070, (0, 0, -.035), ch=.018, seg=2, eixo="z")
    for s in (-1, 1):
        P = [(s * x, y, .0362) for x, y in ((.092, .02), (.140, .02), (.172, .17), (.184, .35), (.120, .40), (.100, .22))]
        poli(m, "detalhe", [(x, y) for x, y, _ in P], .0362)
        ch_frente(m, "atlas", (s * .080 - .036, s * .080 + .036), (.470, .500), .0362, PRETO, r=.010)
    em_pe(m, "detalhe", .190, .080, .036, .030, (0, .560, .030), ch=.012, seg=1)
    em_pe(m, "detalhe", .240, .090, .040, .030, (0, .110, .026), ch=.014, seg=1)
    raio(m, 0, .300, .110, .0366, comp="detalhe")
    move(m, i, (0, .400, -.165), (-9, 0, 0))


# --- consoles ---------------------------------------------------------------------------------------
def controle_moderno(m, comp="pintura"):
    """Controle deitado, frente (gatilhos) pra -Z."""
    c = [(-.052, -.036), (.052, -.036), (.082, -.020), (.098, .034), (.088, .058), (.070, .052), (.044, .020), (-.044, .020), (-.070, .052), (-.088, .058), (-.098, .034), (-.082, -.020)]
    m.prisma(comp, c, .032, ch=.009, seg=1)
    ch_topo(m, "detalhe", (-.022, .022), (-.030, -.006), .0326, r=.004)
    for x, z in ((-.030, .006), (.030, .006)):
        m.torno("atlas", [(.013, .030), (.011, .040), (.014, .044), (.012, .047), (0, .045)], (x, 0, z), 8, cor=PRETO)
    for k, (x, z) in enumerate(((.062, -.018), (.074, -.006), (.062, .006), (.050, -.006))):
        m.cilindro("atlas", .0058, .006, (x, .030, z), lados=6, ch=0, cor=(AMARELO, VERMELHO, VERDE, CIANO)[k])
    at(m, PRETO, (-.074, -.050), (.030, .036), (-.010, -.002), ch=.001)
    at(m, PRETO, (-.066, -.058), (.030, .036), (-.018, .006), ch=.001)
    for s in (-1, 1):
        cx(m, "detalhe", (s * .062 - .020, s * .062 + .020), (.012, .026), (-.042, -.028), ch=.004)


@produto(1000, alcance=.08)
def console_moderno(m):
    """Órbita One: torre em pé, com o anel aceso, e o controle na frente."""
    redonda(m, "detalhe", .150, .014, .130, .030, (-.060, 0, -.040), ch=.004)
    em_pe(m, "pintura", .110, .260, .110, .040, (-.060, .142, -.095), ch=.010, seg=1, cs=3)
    ch_frente(m, "atlas", (-.064, -.056), (.040, .180), .0155, PRETO)
    t = np.arange(16) * 2 * np.pi / 16
    P = [(-.060 + r * np.cos(a), .216 + r * .62 * np.sin(a) + .3 * r * np.cos(a), .0160) for r in (.034, .027) for a in t]
    m.malha("detalhe", P, [(i, (i + 1) % 16, 16 + (i + 1) % 16, 16 + i) for i in range(16)], faz_sombra=False)
    poli(m, "atlas", bola(.013, -.060, .216, 10), .0165, CIANO)
    i = len(m.pecas)
    controle_moderno(m)
    move(m, i, (.066, .030, .046), (38, -14, 0), .95)


@produto(1000, alcance=.08)
def console_fliper(m):
    """Fliper 64K: caixa bege com cartucho na fenda, faixas coloridas e botão vermelho."""
    i = len(m.pecas)
    redonda(m, "detalhe", .270, .018, .180, .014, ch=.003)
    m.caixa("pintura", (.266, .040, .176), base=(0, .018, 0), ch=.008, seg=2, topo=(.95, .92))
    at(m, PRETO, (-.060, .060), (.056, .062), (-.050, -.014), ch=.002)
    cx(m, "detalhe", (-.046, .046), (.058, .116), (-.040, -.024), ch=.004)
    ch_frente(m, "atlas", (-.034, .034), (.076, .108), -.0232, AMARELO, r=.003)
    ch_frente(m, "atlas", (-.022, .010), (.086, .098), -.0222, VERMELHO)
    m.cilindro("atlas", .013, .010, (.092, .057, .048), lados=12, ch=.003, cor=VERMELHO)
    for k, c in enumerate((VERMELHO, LARANJA, AMARELO, VERDE, CIANO)):
        ch_topo(m, "atlas", (-.112 + k * .018, -.098 + k * .018), (.016, .066), .0592, c)
    for x in (-.050, .010):
        at(m, PRETO, (x - .020, x + .020), (.004, .014), (.089, .092), ch=.001)
    move(m, i, rot=(9, 0, 0))
    cx(m, "atlas", (-.110, .110), (-.014, .012), (-.080, -.060), ch=.003, cor=PRETO)


@produto(800)
def console_portatil(m):
    i = len(m.pecas)
    em_pe(m, "pintura", .260, .112, .022, .036, (0, 0, -.022), ch=.005, seg=1, cs=3)
    ch_frente(m, "atlas", (-.074, .074), (-.046, .046), .001, PRETO, r=.006)
    jogo_na_tela(m, (-.068, .068), (-.040, .040), .002)
    at(m, PRETO, (-.114, -.086), (.010, .018), (-.002, .005), ch=.001)
    at(m, PRETO, (-.104, -.096), (.000, .028), (-.002, .005), ch=.001)
    for k, (x, y) in enumerate(((.100, .028), (.112, .014), (.100, 0), (.088, .014))):
        m.cilindro("detalhe", .0062, .006, (x, y, -.001), "z", lados=8, ch=.001, seg=1)
    for s in (-1, 1):
        m.cilindro("atlas", .010, .008, (s * .100, -.028, -.001), "z", lados=10, ch=.002, cor=GRAFITE)
        cx(m, "detalhe", (s * .092 - .024, s * .092 + .024), (.050, .058), (-.018, -.004), ch=.003)
    move(m, i, (0, .064, 0), (-16, 0, 0))
    m.perfil("atlas", [(.030, 0), (.026, .012), (-.010, .012), (-.026, .070), (-.034, .070), (-.060, 0)], .110, ch=.002, seg=1, cor=PRETO)


@produto(900)
def controle(m):
    i = len(m.pecas)
    controle_moderno(m)
    move(m, i, (0, .056, .014), (52, 0, 0), 1.05)
    m.perfil("atlas", [(.050, 0), (.050, .020), (.040, .022), (.034, .010), (-.004, .012), (-.040, .072), (-.050, .072), (-.056, 0)], .080, ch=.002, seg=1, cor=GRAFITE)


@produto(700)
def controle_fliper(m):
    """Manche de fliperama: base, bolinha e dois botões."""
    cx(m, "pintura", (-.090, .090), (.004, .054), (-.070, .070), ch=.010, seg=2)
    ch_topo(m, "detalhe", (-.080, .080), (-.060, .060), .0546, r=.010)
    m.torno("atlas", [(.024, .0550), (.018, .062), (.007, .064), (.006, .120), (0, .120)], (-.036, 0, 0), 12, cor=PRETO)
    m.torno("atlas", [(0, .110), (.013, .114), (.019, .126), (.013, .139), (0, .143)], (-.036, 0, 0), 12, cor=VERMELHO)
    for x, z, c in ((.022, .018, AMARELO), (.056, -.004, CIANO)):
        m.cilindro("atlas", .016, .014, (x, .054, z), lados=12, ch=.004, cor=c)
    for s in (-1, 1):
        for z in (-.050, .050):
            m.cilindro("atlas", .010, .006, (s * .070, 0, z), lados=6, ch=0, cor=PRETO)


@produto(1200, alcance=.10)
def volante_corrida(m):
    cx(m, "atlas", (-.100, .100), (0, .030), (-.110, .030), ch=.008, cor=PRETO)
    cx(m, "pintura", (-.070, .070), (.026, .170), (-.110, -.020), ch=.016, seg=2)
    i = len(m.pecas)
    t = np.arange(18) * 2 * np.pi / 18
    m.tubo("pintura", [(.130 * np.cos(a), .118 * np.sin(a), 0) for a in t], .0135, 6, fechado=True)
    m.tubo("detalhe", [(.130 * np.cos(a), .118 * np.sin(a), 0) for a in np.linspace(1.25, 1.89, 5)], .0150, 6)
    for a in (0, np.pi, -np.pi / 2):
        c, s = np.cos(a), np.sin(a)
        m.tubo("atlas", [(.02 * c, .02 * s, -.004), (.124 * c, .112 * s, 0)], .013, 5, achata=.5, cor=PRATA)
    m.cilindro("atlas", .044, .020, (0, 0, -.012), "z", lados=14, ch=.004, cor=PRETO)
    poli(m, "detalhe", bola(.028, 0, 0, 12), .0086)
    raio(m, 0, 0, .038, .0096, BRANCO)
    for s in (-1, 1):
        for y, k in ((.022, VERMELHO if s > 0 else CIANO), (-.022, AMARELO)):
            m.cilindro("atlas", .008, .006, (s * .060, y * .7, .004), "z", lados=8, ch=.001, seg=1, cor=k)
    m.cilindro("atlas", .022, .040, (0, 0, -.050), "z", lados=10, ch=0, cor=GRAFITE)
    move(m, i, (0, .150, .034), (-18, 0, 0))


# --- jogos -------------------------------------------------------------------------------------------
def capa(m, w=.150, h=.212, e=.018):
    """Caixa de jogo em pé: plástico em `detalhe`, encarte em `pintura`. Devolve a altura da frente (z)."""
    cx(m, "detalhe", (-w / 2, w / 2), (0, h), (-e / 2, e / 2), ch=.003)
    ch_frente(m, "pintura", (-w / 2 + .005, w / 2 - .005), (.005, h - .030), e / 2 + .001)
    ch_frente(m, "atlas", (-w / 2 + .005, w / 2 - .005), (h - .026, h - .006), e / 2 + .001, "#22283A")
    poli(m, "atlas", bola(.006, -w / 2 + .018, h - .016, 8), e / 2 + .002, CIANO)
    ch_frente(m, "atlas", (-w / 2 + .030, w / 2 - .040), (h - .019, h - .013), e / 2 + .002, BRANCO)
    return e / 2 + .002


def titulo(m, y, w, z, cor=BRANCO):
    ch_frente(m, "atlas", (-w / 2, w / 2), (y, y + .011), z, cor)
    ch_frente(m, "atlas", (-w * .34, w * .34), (y - .014, y - .006), z, cor)


@produto(300)
def jogo_aventura(m):  # espada na frente da lua
    z = capa(m)
    poli(m, "atlas", bola(.044, 0, .112, 16), z, CREME)
    m.malha("atlas", [(-.070, .006, z + .001), (.070, .006, z + .001), (.070, .056, z + .001), (.034, .084, z + .001), (0, .048, z + .001), (-.036, .090, z + .001), (-.070, .050, z + .001)],
            [(0, 1, 4), (1, 2, 3, 4), (0, 4, 5, 6)], cor="#22283A", faz_sombra=False)
    poli(m, "atlas", [(-.006, .070), (.006, .070), (.006, .150), (0, .164), (-.006, .150)], z + .002, PRATA)
    ch_frente(m, "atlas", (-.022, .022), (.062, .070), z + .002, OURO)
    ch_frente(m, "atlas", (-.005, .005), (.040, .062), z + .002, "#8A5230")
    titulo(m, .026, .100, z + .002)


@produto(300)
def jogo_corrida(m):  # carrinho na estrada
    z = capa(m)
    poli(m, "atlas", [(-.068, .006), (.068, .006), (.014, .110), (-.014, .110)], z, "#4A4F5C")
    for y, w in ((.020, .010), (.052, .007), (.082, .004)):
        ch_frente(m, "atlas", (-w / 2, w / 2), (y, y + .016), z + .001, BRANCO)
    ch_frente(m, "detalhe", (-.040, .040), (.044, .074), z + .002, r=.008)
    poli(m, "detalhe", [(-.026, .074), (.026, .074), (.018, .098), (-.018, .098)], z + .002)
    poli(m, "atlas", [(-.020, .076), (.020, .076), (.014, .093), (-.014, .093)], z + .003, "#BFE3FF")
    for s in (-1, 1):
        ch_frente(m, "atlas", (s * .032 - .008, s * .032 + .008), (.034, .046), z + .002, PRETO)
        poli(m, "atlas", bola(.006, s * .028, .060, 8), z + .003, AMARELO)
    titulo(m, .142, .110, z)


@produto(300)
def jogo_esporte(m):  # bola e troféu
    z = capa(m)
    poli(m, "atlas", bola(.042, 0, .090, 16), z, BRANCO)
    poli(m, "atlas", bola(.014, 0, .090, 5), z + .001, PRETO)
    for k in range(5):
        a = 2 * np.pi * k / 5 + .63
        poli(m, "atlas", bola(.009, .031 * np.cos(a), .090 + .031 * np.sin(a), 5), z + .001, PRETO)
    for k in range(3):
        ch_frente(m, "detalhe", (-.066, -.046 + k * .006), (.052 + k * .026, .058 + k * .026), z)
    titulo(m, .150, .110, z)
    ch_frente(m, "atlas", (-.068, .068), (.006, .026), z, "#1F8A4C")


@produto(300)
def jogo_terror(m):  # olhos no escuro
    z = capa(m)
    ch_frente(m, "atlas", (-.034, .034), (.006, .124), z, "#14101C", r=.003)
    for s in (-1, 1):
        poli(m, "detalhe", [(s * .022, .094), (s * .006, .084), (s * .018, .076)], z + .001)
    poli(m, "detalhe", [(-.020, .060), (-.012, .054), (-.006, .060), (0, .054), (.006, .060), (.012, .054), (.020, .060), (.010, .044), (-.010, .044)], z + .001)
    poli(m, "atlas", bola(.004, .026, .050, 6), z + .001, AMARELO)
    titulo(m, .150, .096, z, "#D9C9F0")
    for x in (-.034, .010, .034):
        poli(m, "atlas", [(x - .003, .144), (x + .003, .144), (x, .128)], z, "#D9C9F0")


@produto(400)
def jogo_fofo(m):  # gatinho
    z = capa(m)
    poli(m, "atlas", bola(.040, 0, .080, 16, ry=.034), z, CREME)
    for s in (-1, 1):
        poli(m, "atlas", [(s * .038, .086), (s * .012, .108), (s * .036, .126)], z, CREME)
        poli(m, "atlas", [(s * .033, .098), (s * .020, .107), (s * .033, .117)], z + .001, ROSA)
        poli(m, "atlas", bola(.0055, s * .016, .084, 8), z + .001, PRETO)
        poli(m, "atlas", bola(.0060, s * .027, .070, 8), z + .001, ROSA)
    poli(m, "atlas", [(-.005, .076), (.005, .076), (0, .070)], z + .001, VERMELHO)
    ch_frente(m, "detalhe", (-.068, .068), (.006, .036), z)
    titulo(m, .150, .104, z)
    for x, y in ((-.052, .130), (.054, .058), (-.056, .050)):
        poli(m, "atlas", bola(.006, x, y, 5), z, AMARELO)


@produto(300)
def jogo_luta(m):  # soco e estouro
    z = capa(m)
    P = [((.062 if k % 2 == 0 else .036) * np.cos(k * np.pi / 8), .088 + (.062 if k % 2 == 0 else .036) * np.sin(k * np.pi / 8)) for k in range(16)]
    m.malha("detalhe", [(x, y, z) for x, y in P] + [(0, .088, z)], [(16, i, (i + 1) % 16) for i in range(16)], faz_sombra=False)
    ch_frente(m, "atlas", (-.022, .024), (.072, .112), z + .001, VERMELHO, r=.012)
    ch_frente(m, "atlas", (-.030, -.012), (.084, .098), z + .002, VERMELHO, r=.005)
    ch_frente(m, "atlas", (-.016, .018), (.056, .070), z + .001, BRANCO)
    for k in range(3):
        ch_frente(m, "atlas", (-.006 + k * .010, -.004 + k * .010), (.096, .110), z + .002, "#8E1F22")
    titulo(m, .158, .110, z)


@produto(400)
def cartucho(m):
    c = [(-.060, 0), (.060, 0), (.060, .012), (.070, .012), (.070, .140), (.056, .154), (-.056, .154), (-.070, .140), (-.070, .012), (-.060, .012)]
    m.prisma("atlas", [(x, -y) for x, y in c], .024, (0, 0, -.012), ch=.003, seg=1, eixo="z", cor="#5A5F6B")
    ch_frente(m, "pintura", (-.054, .054), (.034, .132), .013, r=.005)
    poli(m, "detalhe", bola(.026, 0, .078, 12), .014)
    for s in (-1, 1):
        ch_frente(m, "atlas", (s * .010 - .004, s * .010 + .004), (.080, .092), .015, PRETO)
    ch_frente(m, "atlas", (-.012, .012), (.064, .070), .015, PRETO)
    ch_frente(m, "atlas", (-.044, .044), (.112, .124), .014, BRANCO)
    for k in range(5):
        ch_frente(m, "atlas", (-.050, .050), (.008 + k * .0045, .010 + k * .0045), .0128, GRAFITE)
    for x in (-.055, .055):
        at(m, OURO, (x * .5 - .02, x * .5 + .02), (-.004, .002), (-.004, .004), ch=0)


@produto(700, alcance=.08)
def jogo_colecionador(m):
    """Caixa grande com a janela mostrando o bonequinho."""
    cx(m, "pintura", (-.110, .110), (0, .220), (-.050, .050), ch=.004)
    ch_frente(m, "atlas", (-.098, .002), (.030, .196), .051, "#22283A", r=.006)
    ch_frente(m, "detalhe", (.012, .100), (.140, .196), .051, r=.004)
    ch_frente(m, "atlas", (.022, .090), (.170, .180), .052, BRANCO)
    ch_frente(m, "atlas", (.022, .070), (.154, .161), .052, BRANCO)
    ch_frente(m, "detalhe", (-.098, .100), (.010, .022), .051)
    # boneco
    m.torno("detalhe", [(.030, .030), (.028, .040), (0, .040)], (-.048, 0, .050), 10)
    cx(m, "atlas", (-.064, -.032), (.040, .096), (.044, .066), ch=.006, cor=VERMELHO)
    m.torno("atlas", [(0, .092), (.020, .098), (.028, .118), (.022, .140), (0, .148)], (-.048, 0, .054), 10, cor=CREME)
    for x in (-.057, -.039):
        poli(m, "atlas", bola(.0035, x, .118, 6), .0830, PRETO)
    m.tubo("atlas", [(-.026, .070, .060), (-.014, .150, .062)], .0035, 4, cor=PRATA)
    poli(m, "atlas", [(.056 + .030 * r * np.sin(a), .090 + .030 * r * np.cos(a)) for k in range(8) for r, a in ((1, k * np.pi / 4), (.72, (k + .5) * np.pi / 4))], .051, OURO)
    poli(m, "atlas", bola(.014, .056, .090, 8), .052, "#FFF1C2")


# --- computadores e telas -------------------------------------------------------------------------------
def note(m, w, d, conteudo, comp="pintura", destaque=None, esp=.014):
    redonda(m, comp, w, esp, d, .012, ch=.003)
    ch_topo(m, "atlas", (-w * .44, w * .44), (-d * .40, d * .10), esp + .001, PRETO, r=.004)
    teclas(m, (-w * .43, w * .43), (-d * .385, d * .085), esp + .002, 5, 12, BRANCO, destaque)
    ch_topo(m, "atlas", (-w * .13, w * .13), (d * .17, d * .42), esp + .001, "#A9B1BC", r=.005)
    i = len(m.pecas)
    h = d * .98
    X, Y = monitor(m, w, h, 0, conteudo, comp, .012, .010)
    move(m, i, (0, esp + .004, -d / 2 + .006), (-16, 0, 0))
    m.cilindro("detalhe", .008, w * .7, (-w * .35, esp + .002, -d / 2 + .002), "x", lados=8, ch=.001)


@produto(500)
def notebook(m):
    note(m, .340, .230, lambda m, x, y, z: paisagem(m, x, y, z, 0))
    ch_topo(m, "detalhe", (.110, .150), (.060, .090), .0165, r=.004)


@produto(600)
def notebook_gamer(m):
    note(m, .400, .270, jogo_na_tela, destaque="detalhe", esp=.022)
    ch_frente(m, "detalhe", (-.180, .180), (.007, .014), .1358)
    for s in (-1, 1):
        ch_topo(m, "atlas", (s * .180 - .008, s * .180 + .008), (-.090, .060), .0235, CIANO)


@produto(400)
def tablet(m):
    i = len(m.pecas)
    em_pe(m, "pintura", .290, .204, .012, .018, (0, .114, -.012), ch=.003)
    ch_frente(m, "atlas", (-.141, .141), (.016, .212), .001, PRETO, r=.014)
    paisagem(m, (-.130, .130), (.028, .200), .002, 1)
    for k in range(5):
        ch_frente(m, "atlas", (-.074 + k * .032, -.052 + k * .032), (.036, .058), .005, (VERDE, LARANJA, BRANCO, CIANO, AMARELO)[k], r=.005)
    m.cilindro("detalhe", .0045, .150, (.156, .030, -.004), lados=6, ch=.001)
    move(m, i, rot=(-20, 0, 0))
    m.perfil("detalhe", [(.030, 0), (.028, .020), (.012, .020), (-.004, .012), (-.044, .090), (-.054, .090), (-.090, 0)], .130, ch=.003, seg=1)


@produto(700)
def tablet_infantil(m):
    i = len(m.pecas)
    em_pe(m, "pintura", .270, .200, .036, .046, (0, .120, -.030), ch=.014, seg=2, cs=3)
    ch_frente(m, "atlas", (-.100, .100), (.056, .186), .0065, PRETO, r=.010)
    ch_frente(m, "atlas", (-.093, .093), (.063, .179), .0075, "#6FD0F0")
    poli(m, "atlas", bola(.034, -.036, .108, 14), .0085, AMARELO)  # um pintinho na tela
    for x in (-.046, -.028):
        poli(m, "atlas", bola(.004, x, .114, 6), .0095, PRETO)
    poli(m, "atlas", [(-.044, .104), (-.030, .104), (-.037, .094)], .0095, LARANJA)
    ch_frente(m, "atlas", (-.093, .093), (.063, .080), .0090, VERDE)
    for k, c in enumerate((VERMELHO, ROXO)):
        ch_frente(m, "atlas", (.030 + k * .030, .052 + k * .030), (.090, .112), .0085, c, r=.004)
    m.tubo("detalhe", curva([(-.060, .212, -.014), (-.050, .254, -.014), (.050, .254, -.014), (.060, .212, -.014)], .03, 3), .012, 6)
    for s in (-1, 1):
        poli(m, "detalhe", bola(.010, s * .117, .120, 8), .0066)
    move(m, i, rot=(-14, 0, 0))
    cx(m, "detalhe", (-.070, .070), (0, .030), (-.090, -.030), ch=.008)


def torre(m, w=.210, h=.440, d=.430):
    """Gabinete com a lateral de vidro virada pra direita (+X) e a frente em +Z."""
    x = w / 2
    for z in (-.150, .150):
        for s in (-1, 1):
            m.cilindro("atlas", .016, .014, (s * .070, 0, z), lados=8, ch=.002, seg=1, cor=PRETO)
    cx(m, "pintura", (-x, -x + .014), (.012, h), (-d / 2, d / 2), ch=.004)   # lateral fechada
    cx(m, "pintura", (-x, x), (h - .016, h), (-d / 2, d / 2), ch=.004)
    cx(m, "pintura", (-x, x), (.012, .030), (-d / 2, d / 2), ch=.004)
    cx(m, "pintura", (-x, x), (.012, h), (-d / 2, -d / 2 + .016), ch=.004)
    cx(m, "pintura", (-x, x), (.012, h), (d / 2 - .040, d / 2), ch=.006)
    ch_frente(m, "atlas", (-x + .030, x - .030), (.050, h - .040), d / 2 + .001, PRETO, r=.012)
    return x


@produto(1700, alcance=.12)
def pc_gamer(m):
    x = torre(m)
    y0, y1, z0, z1 = .030, .424, -.199, .175
    F = lambda z, y, dx, cor: m.malha("atlas", [(dx, y[0], z[1]), (dx, y[0], z[0]), (dx, y[1], z[0]), (dx, y[1], z[1])], [(0, 1, 2, 3)], cor=cor, faz_sombra=False)
    F((z0, z1), (y0, y1), -x + .0155, "#1D1F29")
    # placa-mãe, cooler, memória e placa de vídeo atrás do vidro
    F((-.180, .060), (.150, .400), -x + .017, PLACA)
    cx(m, "atlas", (-x + .017, .020), (.270, .360), (-.130, -.040), ch=.004, cor=PRATA)
    for z in (.000, .018, .036):
        cx(m, "detalhe", (-x + .017, -.030), (.250, .390), (z - .005, z + .005), ch=.001)
    cx(m, "atlas", (-x + .017, .060), (.150, .196), (-.185, .080), ch=.005, cor=GRAFITE)
    cx(m, "detalhe", (.060, .063), (.166, .180), (-.170, .060), ch=0)
    cx(m, "atlas", (-x + .017, .080), (.030, .120), (-.195, .170), ch=.004, cor="#2A2D38")
    raio3 = [(.0805, .070 + b * .05, -.010 - a * .05) for a, b in ((.10, .5), (-.32, -.06), (-.04, -.06), (-.14, -.5), (.32, .10), (.04, .10))]
    m.malha("detalhe", raio3, [(0, 1, 2, 5), (2, 3, 4, 5)], faz_sombra=False)
    # ventoinhas acesas: três na frente e a do cooler
    n = 14
    for k in range(3):
        y = .112 + k * .110
        anel(m, 0, y, .2165, .044)
    t = np.arange(n) * 2 * np.pi / n
    for c, r0, r1 in (("detalhe", .040, .031), ("atlas", .031, .0)):
        P = [(.0208, .315 + r * np.sin(a), -.085 + r * np.cos(a)) for r in (r0, max(r1, .001)) for a in t]
        m.malha(c, P, [(n + i, n + (i + 1) % n, (i + 1) % n, i) for i in range(n)], cor=PRETO if c == "atlas" else None, faz_sombra=False)
    # moldura do vidro
    for a, b, c, d in ((.012, .030, -.215, .215), (.424, .440, -.215, .215)):
        cx(m, "pintura", (x - .006, x), (a, b), (c, d), ch=0)
    ch_topo(m, "detalhe", (-.030, .030), (.160, .176), .441)
    move(m, 0, rot=(0, -52, 0))


def anel(m, x, y, z, r, luz="detalhe"):
    """Ventoinha em pé, acesa: anel na segunda cor e pás escuras."""
    n = 14
    t = np.arange(n) * 2 * np.pi / n
    P = [(x + q * np.cos(a), y + q * np.sin(a), z) for q in (r, r * .82) for a in t]
    m.malha(luz, P, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], faz_sombra=False)
    V, F = [], []
    for k in range(6):
        a = k * np.pi / 3
        V += [(x + r * q * np.cos(a + d), y + r * q * np.sin(a + d), z) for d, q in ((0, .22), (.05, .74), (.75, .74))]
        F.append((3 * k, 3 * k + 1, 3 * k + 2))
    m.malha("atlas", V, F, cor=CINZA, faz_sombra=False)
    poli(m, "atlas", bola(r * .24, x, y, 8), z + .001, PRATA)


@produto(1000, alcance=.12)
def gabinete_vazio(m):
    x = torre(m)
    F = lambda z, y, dx, comp, cor=None: m.malha(comp, [(dx, y[0], z[1]), (dx, y[0], z[0]), (dx, y[1], z[0]), (dx, y[1], z[1])], [(0, 1, 2, 3)], cor=cor, faz_sombra=False)
    F((-.199, .175), (.030, .424), -x + .0155, "atlas", "#3A3F4B")
    F((-.180, .060), (.150, .400), -x + .017, "atlas", "#5B6270")
    for z in (-.165, -.060, .045):
        for y in (.165, .275, .385):
            m.cilindro("atlas", .006, .006, (-x + .017, y, z), "x", lados=6, ch=0, cor=OURO)
    cx(m, "detalhe", (-x + .017, .085), (.030, .120), (-.195, .170), ch=.004)
    for k in range(3):
        anel(m, 0, .112 + k * .110, .2165, .044)
    for a, b in ((.012, .030), (.424, .440)):
        cx(m, "pintura", (x - .006, x), (a, b), (-.215, .215), ch=0)
    # etiqueta "vazio" pendurada
    ch_frente(m, "atlas", (.040, .088), (.360, .410), .2180, AMARELO, r=.004)
    move(m, 0, rot=(0, -52, 0))


@produto(900, alcance=.12)
def pc_escritorio(m):
    cx(m, "pintura", (-.100, .100), (.012, .370), (-.170, .170), ch=.008, seg=1)
    for z in (-.120, .120):
        cx(m, "atlas", (-.090, .090), (0, .014), (z - .015, z + .015), ch=.002, cor=PRETO)
    for y in (.310, .272):
        ch_frente(m, "atlas", (-.080, .080), (y - .015, y + .015), .171, GRAFITE, r=.003)
    ch_frente(m, "atlas", (.050, .070), (.306, .312), .172, PRATA)
    m.cilindro("detalhe", .014, .006, (.060, .210, .169), "z", lados=10, ch=.002)
    ch_frente(m, "detalhe", (-.080, .020), (.202, .218), .171, r=.003)
    for x in (-.070, -.045):
        ch_frente(m, "atlas", (x - .008, x + .008), (.166, .172), .171, PRETO)
    for k in range(6):
        ch_frente(m, "atlas", (-.070, .070), (.040 + k * .016, .047 + k * .016), .171, PRETO)
    poli(m, "atlas", bola(.005, .060, .180, 6), .172, VERDE)


@produto(1000, alcance=.10)
def pc_tudo_junto(m):
    pe_de_monitor(m, .070, "detalhe", .170, -.02)
    em_pe(m, "pintura", .480, .330, .030, .016, (0, .070 + .165, -.030), ch=.006, seg=2)
    ch_frente(m, "atlas", (-.230, .230), (.120, .390), .001, PRETO, r=.006)
    paisagem(m, (-.222, .222), (.128, .382), .002, 3)
    poli(m, "detalhe", bola(.012, 0, .096, 10), .001)
    for k in range(6):
        ch_frente(m, "atlas", (-.108 + k * .037, -.082 + k * .037), (.136, .162), .005, (VERDE, LARANJA, BRANCO, CIANO, ROSA, AMARELO)[k], r=.006)
    i = teclado(m, .300, .100, "pintura", "detalhe", 4, 12)
    move(m, i, (-.040, 0, .110), esc=1)
    j = len(m.pecas)
    rato(m, .55)
    move(m, j, (.160, 0, .110), (0, 180, 0))


@produto(400)
def mini_pc(m):
    redonda(m, "pintura", .150, .060, .150, .030, (0, .006, 0), ch=.010, seg=2, cs=3)
    redonda(m, "atlas", .120, .010, .120, .020, ch=0, cor=PRETO)
    ch_topo(m, "detalhe", (-.044, .044), (-.044, .044), .0666, r=.014)
    for x in (-.046, -.018):
        ch_frente(m, "atlas", (x - .009, x + .009), (.026, .036), .0756, PRETO)
    poli(m, "atlas", bola(.007, .046, .031, 8), .0756, CIANO)
    # o saco de lancheira vira alça
    m.tubo("detalhe", curva([(-.040, .064, 0), (-.034, .100, 0), (.034, .100, 0), (.040, .064, 0)], .02, 3), .006, 6)


@produto(300, alcance=.10)
def monitor_basico(m):
    pe_de_monitor(m, .100)
    X, Y = monitor(m, .440, .290, .100, lambda m, x, y, z: ch_frente(m, "atlas", x, y, z, "#E9EEF6"))
    z = .003
    ch_frente(m, "atlas", X, (Y[1] - .024, Y[1]), z, "#2F8F5B")  # planilha
    for k in range(5):
        w = (.30, .22, .34, .16, .26)[k]
        ch_frente(m, "atlas", (X[0] + .020, X[0] + .020 + w * .6), (Y[1] - .062 - k * .032, Y[1] - .048 - k * .032), z, "#B9C3D3")
    for k, h in enumerate((.05, .09, .07, .13)):
        ch_frente(m, "atlas", (.070 + k * .032, .092 + k * .032), (Y[0] + .020, Y[0] + .020 + h), z, (CIANO, LARANJA, VERDE, ROSA)[k])


@produto(500, alcance=.10)
def monitor_gamer(m):
    for s in (-1, 1):
        m.tubo("detalhe", [(0, .030, -.050), (s * .130, .008, .050)], [.014, .008], 5)
    m.tubo("detalhe", [(0, .030, -.050), (0, .008, -.100)], [.014, .008], 5)
    cx(m, "pintura", (-.018, .018), (.022, .200), (-.062, -.040), ch=.004)
    monitor(m, .500, .300, .110, jogo_na_tela, borda=.008)
    poli(m, "detalhe", [(-.040, .110), (.040, .110), (.026, .096), (-.026, .096)], -.002)
    m.torno("detalhe", [(.046, 0), (.046, .004), (.034, .005)], (0, .250, -.026), 14, rot=(-90, 0, 0))


@produto(700, alcance=.10)
def monitor_curvo(m):
    pe_de_monitor(m, .110, w=.230, z=-.05)
    W, H, y0, C = .580, .270, .110, .060
    f = lambda e, z: (lambda u, v: (-W / 2 + e + (W - 2 * e) * u, y0 + e + (H - 2 * e) * v, z + C * ((2 * u - 1) * (1 - 2 * e / W)) ** 2 - C / 2))
    m.grade("pintura", f(0, 0), 8, 1, esp=.026)
    m.grade("atlas", f(.008, .0012), 8, 1, cor="#2A4FD0", faz_sombra=False)
    m.grade("atlas", lambda u, v: (lambda p: (p[0], y0 + .010 + v * (.060 + .040 * np.sin(u * 9)), p[2]))(f(.008, .0024)(u, .5)), 12, 1, cor=ROXO, faz_sombra=False)
    for u, r, c in ((.70, .034, AMARELO), (.30, .010, BRANCO), (.42, .007, BRANCO), (.18, .007, BRANCO)):
        x, y, z = f(.008, .0036)(u, .68)
        poli(m, "atlas", bola(r, x, y, 12), z + .004, c)
    cx(m, "detalhe", (-.040, .040), (.100, .112), (-.050, -.028), ch=.002)


@produto(400, alcance=.10)
def tv_smart(m):
    for s in (-1, 1):
        m.tubo("detalhe", [(s * .190, .034, -.014), (s * .220, .004, .060)], .008, 5)
        m.tubo("detalhe", [(s * .190, .034, -.014), (s * .220, .004, -.070)], .008, 5)
    monitor(m, .600, .370, .030, lambda m, x, y, z: ch_frente(m, "atlas", x, y, z, NOITE), r=.006, borda=.007)
    for j, cs in enumerate(((VERMELHO, AMARELO, CIANO, ROXO), (VERDE, ROSA, LARANJA, AZUL_T))):  # os filmes
        for k, c in enumerate(cs):
            x, y = -.268 + k * .138, .062 + j * .096
            ch_frente(m, "atlas", (x, x + .122), (y, y + .078), .003, c, r=.005)
            poli(m, "atlas", [(x + .050, y + .024), (x + .050, y + .054), (x + .076, y + .039)], .004, BRANCO)
    ch_frente(m, "atlas", (-.268, .010), (.340, .362), .003, BRANCO, r=.004)
    ch_frente(m, "atlas", (-.268, -.080), (.300, .314), .003, "#8E9AD0", r=.004)
    ch_frente(m, "atlas", (-.268, .268), (.268, .276), .003, ROXO_T)


# --- componentes --------------------------------------------------------------------------------------
def caixa_loja(m, w, h, d):
    """Embalagem em pé: caixa na cor da marca, faixa de baixo em `detalhe`. Devolve z da frente."""
    cx(m, "pintura", (-w / 2, w / 2), (0, h), (-d / 2, d / 2), ch=.004)
    ch_frente(m, "detalhe", (-w / 2 + .004, w / 2 - .004), (.012, .040), d / 2 + .001)
    ch_frente(m, "atlas", (-w / 2 + .016, w * .10), (.021, .030), d / 2 + .002, BRANCO)
    return d / 2 + .001


@produto(500)
def processador(m):
    """O chip gigante em cima da caixinha."""
    z = caixa_loja(m, .120, .120, .070)
    ch_frente(m, "atlas", (-.040, .040), (.046, .110), z, "#2F8F5B", r=.004)
    ch_frente(m, "atlas", (-.030, .030), (.052, .104), z + .001, PRATA, r=.006)
    ch_frente(m, "atlas", (-.018, .018), (.080, .086), z + .002, CINZA)
    ch_frente(m, "atlas", (-.018, .006), (.068, .074), z + .002, CINZA)
    i = len(m.pecas)
    redonda(m, "atlas", .086, .007, .086, .004, ch=.001, cor="#2F8F5B")
    redonda(m, "atlas", .068, .010, .068, .010, (0, .007, 0), ch=.003, cor=PRATA)
    poli_topo(m, "detalhe", [(.004, -.020), (-.013, .003), (-.002, .003), (-.006, .020), (.013, -.004), (.002, -.004)], .018)
    move(m, i, (0, .124, .008), (28, 0, 0))


@produto(900)
def placa_mae(m):
    """Placa em pé num suporte, com soquete, memórias e dissipadores."""
    cx(m, "detalhe", (-.100, .100), (0, .018), (-.040, .040), ch=.004)
    i = len(m.pecas)
    em_pe(m, "atlas", .220, .220, .006, .005, (0, .128, -.006), ch=.001, cs=1, cor=PLACA)
    for a, b, c, d in ((-.050, -.020, .110, .034), (.0, .086, .060, .006), (-.050, -.012, .096, .006)):
        ch_frente(m, "atlas", (a, b + .002), (d + .02, d + .023), .001, "#3FA38D")
    m.moldura("atlas", (.070, .070), (.050, .050), .008, (-.020, .166, 0), ch=.001, seg=1, eixo="z", cor=BRANCO)
    ch_frente(m, "atlas", (-.045, .005), (.141, .191), .0012, OURO)
    for x in (.050, .068, .086):
        cx(m, "pintura", (x - .006, x + .006), (.110, .226), (0, .020), ch=.001)
    cx(m, "pintura", (-.104, -.066), (.120, .230), (0, .026), ch=.005)
    cx(m, "pintura", (-.060, .024), (.212, .232), (0, .020), ch=.004)
    cx(m, "pintura", (.020, .100), (.034, .084), (0, .014), ch=.005)
    raio(m, .060, .059, .036, .015, comp="detalhe")
    for y in (.092, .060, .036):
        at(m, PRETO if y != .060 else BRANCO, (-.096, .006), (y - .006, y + .006), (0, .012), ch=.001)
        ch_frente(m, "atlas", (-.090, 0), (y - .0015, y + .0015), .0128, AMARELO if y != .060 else PRETO)
    move(m, i, rot=(-10, 0, 0))


@produto(400, gancho=True)
def memoria_ram(m):
    cartela(m, .200, .170, "detalhe")
    for y in (-.066, -.108):
        cx(m, "atlas", (-.080, .080), (y - .020, y - .010), (.006, .010), ch=0, cor=PLACA)
        ch_frente(m, "atlas", (-.074, .074), (y - .020, y - .014), .0108, OURO)
        cx(m, "pintura", (-.082, .082), (y - .011, y + .010), (.005, .017), ch=.002)
        cx(m, "atlas", (-.078, .078), (y + .010, y + .016), (.007, .015), ch=.001, cor=CIANO)
        raio(m, 0, y, .016, .0176, BRANCO)


@produto(400, gancho=True)
def ssd(m):
    cartela(m, .150, .200, "detalhe")
    em_pe(m, "atlas", .104, .080, .014, .006, (0, -.096, .005), ch=.003, cor=PRETO)
    ch_frente(m, "pintura", (-.044, .044), (-.128, -.066), .0196, r=.004)
    raio(m, -.018, -.097, .044, .0206, BRANCO)
    for k in range(3):
        ch_frente(m, "atlas", (.004, .034 - k * .006), (-.086 - k * .014, -.080 - k * .014), .0206, BRANCO)


@produto(750)
def fonte_pc(m):
    cx(m, "pintura", (-.090, .090), (0, .110), (-.080, .070), ch=.005)
    ch_frente(m, "atlas", (-.082, .082), (.008, .102), .071, PRETO, r=.006)
    anel(m, -.026, .055, .072, .044)
    n = 12
    for r in (.040, .028, .016):
        m.tubo("atlas", [(-.026 + r * np.cos(a), .055 + r * np.sin(a), .076) for a in np.arange(n) * 2 * np.pi / n], .0014, 3, fechado=True, cor=PRATA)
    ch_frente(m, "detalhe", (.030, .076), (.060, .096), .072, r=.003)
    raio(m, .053, .078, .030, .073, BRANCO)
    at(m, "#101116", (.034, .072), (.016, .046), (.070, .074), ch=.001)
    for k, c in enumerate((AMARELO, VERMELHO, PRETO, LARANJA)):
        m.tubo("atlas", curva([(-.030 + k * .018, .104, -.050), (-.030 + k * .018, .140, -.050), (-.026 + k * .018, .140, .010), (-.026 + k * .018, .112, .016)], .02, 2), .0052, 5, cor=c)
    cx(m, "atlas", (-.036, .038), (.110, .124), (.010, .026), ch=.002, cor=PRETO)


@produto(700)
def cooler_torre(m):
    for s in (-1, 1):
        m.cilindro("atlas", .006, .150, (s * .030, .006, -.010), lados=6, ch=.001, cor=COBRE)
    cx(m, "atlas", (-.034, .034), (0, .014), (-.036, .020), ch=.002, cor=COBRE)
    for k in range(9):
        cx(m, "atlas", (-.056, .056), (.026 + k * .014, .032 + k * .014), (-.042, .022), ch=0, cor=PRATA if k % 2 else "#AEB6C0")
    cx(m, "pintura", (-.060, .060), (.024, .148), (.022, .046), ch=.006)
    ch_frente(m, "atlas", (-.055, .055), (.030, .142), .047, PRETO, r=.012)
    anel(m, 0, .086, .048, .052)
    cx(m, "pintura", (-.056, .056), (.150, .158), (-.044, .024), ch=.002)
    ch_topo(m, "detalhe", (-.020, .020), (-.030, .010), .159, r=.004)


@produto(1100, alcance=.08)
def water_cooler(m):
    """Radiador com duas ventoinhas, mangueiras e a bombinha acesa."""
    cx(m, "atlas", (-.140, .140), (0, .014), (-.040, .050), ch=.003, cor=GRAFITE)
    cx(m, "pintura", (-.136, .136), (.014, .150), (-.032, -.008), ch=.004)
    for x in (-.066, .066):
        cx(m, "pintura", (x - .063, x + .063), (.018, .146), (-.008, .012), ch=.005)
        ch_frente(m, "atlas", (x - .058, x + .058), (.022, .142), .013, PRETO, r=.012)
        anel(m, x, .082, .014, .054)
    for s in (0, 1):
        m.tubo("atlas", curva([(.110 - s * .020, .146, -.020), (.110 - s * .020, .200 - s * .016, -.010), (.010, .200 - s * .016, .040), (.004 + s * .016, .060, .046)], .05, 3), .0068, 6, cor=PRETO)
    m.cilindro("pintura", .034, .026, (.012, .048, .028), "z", lados=16, ch=.004)
    poli(m, "atlas", bola(.028, .012, .048, 16), .0546, PRETO)
    poli(m, "atlas", [(.012, .070), (.026, .046), (.022, .034), (.012, .030), (.002, .034), (-.002, .046)], .0556, CIANO)


@produto(400, gancho=True)
def pasta_termica(m):
    cartela(m, .100, .230, "detalhe")
    m.cilindro("pintura", .014, .084, (0, -.150, .020), lados=10, ch=.002)
    m.torno("atlas", [(.014, 0), (.006, .010), (.004, .030), (0, .032)], (0, -.066, .020), 8, cor=PRETO)
    m.cilindro("atlas", .007, .026, (0, -.176, .020), lados=8, ch=0, cor=PRATA)
    m.cilindro("atlas", .015, .006, (0, -.180, .020), lados=10, ch=.001, cor=PRATA)
    ch_frente(m, "atlas", (-.008, .008), (-.140, -.092), .0350, BRANCO)


def placa_de_video(m, w, n, h=.118):
    """Placa em pé, ventoinhas pra frente, num suportezinho."""
    cx(m, "atlas", (-w * .40, w * .40), (0, .016), (-.036, .034), ch=.004, cor=GRAFITE)
    at(m, OURO, (-w * .30, w * .10), (.012, .022), (-.014, -.010), ch=0)
    at(m, PLACA, (-w / 2, w / 2 - .008), (.020, .020 + h), (-.018, -.010), ch=.001)
    em_pe(m, "pintura", w, h, .040, .012, (0, .020 + h / 2, -.010), ch=.008, seg=2)
    at(m, PRATA, (-w / 2 - .007, -w / 2), (.010, .024 + h), (-.022, .034), ch=.001)
    p = w / n
    for k in range(n):
        x = -w / 2 + p * (k + .5)
        poli(m, "atlas", bola(min(p, h) * .46, x, .020 + h / 2, 16), .031, PRETO)
        anel(m, x, .020 + h / 2, .032, min(p, h) * .43)
    cx(m, "detalhe", (-w * .36, w * .36), (.020 + h - .001, .024 + h), (0, .016), ch=.001)
    at(m, AMARELO, (w * .28, w * .40), (.018 + h, .030 + h), (-.012, -.002), ch=.001)


@produto(800)
def placa_video(m):
    placa_de_video(m, .230, 2)


@produto(1000)
def placa_video_tripla(m):
    placa_de_video(m, .310, 3)


@produto(400)
def placa_captura(m):
    cx(m, "pintura", (-.070, .070), (.012, .056), (-.045, .045), ch=.010, seg=2)
    cx(m, "atlas", (-.056, .056), (0, .014), (-.034, .034), ch=0, cor=PRETO)
    poli(m, "detalhe", bola(.013, -.036, .034, 12), .0456)
    poli(m, "atlas", bola(.006, -.036, .034, 8), .0466, BRANCO)
    for x in (.004, .040):
        ch_frente(m, "atlas", (x - .014, x + .014), (.028, .040), .0456, PRETO)
    ch_topo(m, "detalhe", (-.050, .050), (-.028, .028), .0566, r=.008)
    poli_topo(m, "atlas", [(-.012, -.016), (.018, 0), (-.012, .016)], .0576, BRANCO)
    m.tubo("atlas", curva([(-.030, .034, -.042), (-.030, .034, -.080), (.040, .008, -.080), (.060, .006, -.060)], .03, 3), .005, 5, cor=PRETO)


if __name__ == "__main__":
    for i in sys.argv[1:] or FEITOS:
        FEITOS[i]()
