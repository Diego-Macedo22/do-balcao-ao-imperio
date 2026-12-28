"""Os efeitos do jogo. Cada função recebe (r, v): sorteio próprio e número da variação (0, 1, 2...).
SONS diz quantas variações e o volume alvo (LUFS momentâneo) de cada um."""
import base64, pathlib, subprocess
import numpy as np
import scipy.signal as sg
from sintese import *

RAIZ = pathlib.Path(__file__).resolve().parent.parent


# === Sinos e avisos ==================================================================================

def sino_entrada(r, v):
    # sininho de latão na mola da porta: 2 ou 3 batidas desiguais, cada vez mais fracas
    f = (2050, 2090, 2015)[v]
    bate = [[0, 0.17, 0.43], [0, 0.21], [0, 0.13, 0.36]][v]
    forca = [[0.8, 1.0, 0.45], [1.0, 0.5], [1.0, 0.6, 0.35]][v]
    x = soma(1.7, *[(t, sino(r, f, 1.5, g, 1.15), 1.0) for t, g in zip(bate, forca)])
    mola = graos(r, 0.4, 40, 2500, 6000, 0.01, 0.5) * queda(0.4, 0.4)
    return x + soma(1.7, (0.0, mola, 0.05))


def cliente_saindo(r, v):
    # o mesmo sininho, uma batida só e mais fraca, e a porta encostando
    porta = baque(r, 105, 0.3, 0.14) + tabua(r, 190, 0.3, 0.09) * 0.5
    return soma(1.4, (0, sino(r, 2050, 1.2, 0.6, 0.8), 0.5), (0.34 + 0.04 * v, porta, 0.75))


def sino_bancada(r, v):
    # campainha de balcão: o botão desce (clique), o martelinho bate uma vez no copo de metal
    botao = tabua(r, 1300, 0.04, 0.014) * 0.4
    return soma(1.7, (0, botao, 0.5), (0.012, sino(r, 1480, 1.6, 1.0, 1.35), 1.0))


def anotar(r, v):
    # caneta no bloquinho: três ou quatro riscos e o ponto final
    partes, t = [], 0.0
    for i in range(3 + v % 2):
        d = r.uniform(0.045, 0.10)
        risco = ruido(r, d, 1400, 5200, 1) * np.hanning(n_de(d)) ** 0.6
        risco += graos(r, d, 260, 1800, 5200, 0.004, 0.6) * 0.5
        partes.append((t, risco, r.uniform(0.7, 1.0)))
        t += d + r.uniform(0.015, 0.05)
    partes.append((t + 0.03, tabua(r, 700, 0.06, 0.025), 0.35))
    return soma(t + 0.15, *partes)


def apito_pronto(r, v):
    # "tin-tin" da casa: duas notas na barra de metal, sobe de sol pra dó
    return soma(1.1, (0, nota(r, DO["G5"], 0.8, 0.55), 0.8), (0.12, nota(r, DO["C6"], 0.95, 0.75), 1.0))


def erro_pedido(r, v):
    # gentil: duas notas na madeira, descendo; sem susto
    return soma(0.75, (0, nota(r, DO["E4"] * 2, 0.5, 0.34, "madeira"), 0.8),
                (0.15, nota(r, DO["C4"] * 2, 0.6, 0.45, "madeira"), 1.0), (0.15, nota(r, DO["C4"], 0.6, 0.5, "madeira"), 0.4))


def pop_ui(r, v):
    # toque de madeirinha com um "ploc" de bolha: curto e redondo
    d = 0.09
    f = (560, 590, 540)[v] * (1 + 0.35 * np.linspace(0, 1, n_de(d)) ** 0.5)
    ploc = np.sin(2 * np.pi * np.cumsum(f) / SR) * queda(d, 0.05, 0.003)
    return ploc + soma(d, (0, tabua(r, 780, 0.05, 0.018), 0.35))


# === Dinheiro =========================================================================================

def _moedas(r, quantas, dur, caindo=True):
    partes, t = [], 0.0
    f0s = r.uniform(3300, 4700, max(2, quantas // 2 + 1))
    for i in range(quantas):
        f = f0s[i % len(f0s)]
        partes.append((t, moeda(r, f, 0.3, r.uniform(0.09, 0.22)) + tabua(r, 330, 0.3, 0.05) * 0.22, r.uniform(0.45, 1.0)))
        t += r.uniform(0.03, 0.11) * (1.0 if caindo else 0.6)
    return soma(dur, *partes)


def moedas(r, v):
    return _moedas(r, 5 + v, 0.85)


def _nota_de_papel(r):
    d = r.uniform(0.05, 0.08)
    return (ruido(r, d, 900, 5500, 1) + graos(r, d, 500, 1500, 6000, 0.004) * 0.7) * curva(d, (0, 0), (d * 0.2, 1), (d, 0))


def caixa_registradora(r, v):
    # tecla, "tchim", a gaveta corre no trilho, bate no fim e as moedas pulam
    tecla = tabua(r, 620, 0.08, 0.03) + ruido(r, 0.08, 1500, 5000) * queda(0.08, 0.012) * 0.5
    trilho = ruido(r, 0.2, 260, 1900, 1) * curva(0.2, (0, 0), (0.03, 0.5), (0.17, 1), (0.2, 0.2))
    fim = baque(r, 130, 0.25, 0.1) + tabua(r, 310, 0.25, 0.08) * 0.8
    return soma(1.35, (0, tecla, 0.55), (0.07, sino(r, 2350, 1.2, 0.9, 0.95), 0.6), (0.12, trilho, 0.6),
                (0.32, fim, 0.85), (0.34, _moedas(r, 5, 0.5, False), 0.38))


def caixa_dinheiro(r, v):
    # pagou uma compra: três notas contadas e uma moeda em cima do balcão
    t = [0, 0.09, 0.185]
    return soma(0.85, *[(a, _nota_de_papel(r), 0.9) for a in t], (0.32, _moedas(r, 2, 0.5), 0.75),
                (0.30, tabua(r, 260, 0.2, 0.07), 0.4))


# === Corpo a corpo: passo, mão, faca, louça ==============================================================

def passos(r, v):
    # calcanhar (surdo) e ponta do pé (mais leve) no ladrilho
    calc = baque(r, r.uniform(88, 104), 0.16, 0.075) + tabua(r, r.uniform(250, 300), 0.16, 0.035, 0.0011) * 0.4
    sola = ruido(r, 0.05, 700, 2800, 1) * queda(0.05, 0.035, 0.004)
    ponta = tabua(r, r.uniform(330, 390), 0.1, 0.03, 0.0012) * 0.35
    dt = r.uniform(0.055, 0.075)
    return soma(0.24, (0, calc, 1.0), (0.003, sola, 0.25), (dt, ponta, 0.6), (dt, sola, 0.3))


def pegar(r, v):
    # a mão fecha no objeto: paninho rápido e um toque macio
    pano = ruido(r, 0.09, 500, 3200, 1) * curva(0.09, (0, 0), (0.03, 1), (0.09, 0))
    return soma(0.2, (0, pano, 0.5), (0.045, tabua(r, r.uniform(340, 420), 0.12, 0.045, 0.0012), 0.9),
                (0.045, baque(r, 170, 0.1, 0.05), 0.5))


def repor(r, v):
    # guardar/encaixar: potinho apoiado na bancada, com um segundo toque de acomodar
    a = tabua(r, r.uniform(230, 270), 0.18, 0.07, 0.0009) + baque(r, 120, 0.18, 0.07) * 0.6
    b = tabua(r, r.uniform(300, 340), 0.1, 0.04, 0.001)
    return soma(0.3, (0, a, 1.0), (r.uniform(0.07, 0.1), b, 0.4))


def _corte(r, peso=1.0):
    lamina = ruido(r, 0.03, 2600, 7500, 1) * queda(0.03, 0.02, 0.002)
    croc = graos(r, 0.03, 500, 1500, 5000, 0.006, 0.7) * queda(0.03, 0.03)
    return soma(0.2, (0, croc, 0.7), (0.006, lamina, 0.35), (0.012, tabua(r, r.uniform(185, 215), 0.18, 0.085, 0.0005), 1.0 * peso),
                (0.012, baque(r, 110, 0.12, 0.05), 0.45 * peso))


def faca_corte_unico(r, v):
    return _corte(r)


def faca_cortando(r, v):
    ts = np.cumsum([0, r.uniform(0.12, 0.15), r.uniform(0.12, 0.15), r.uniform(0.13, 0.16)])
    return soma(0.65, *[(t, _corte(r, r.uniform(0.75, 1.0)), r.uniform(0.75, 1.0)) for t in ts])


def cortar(r, v):
    # corte puxado: a lâmina desliza e só depois encontra a tábua
    d = 0.12
    puxa = ruido(r, d, 1700, 5600, 1) * curva(d, (0, 0), (0.08, 0.8), (d, 0.1)) + graos(r, d, 240, 1200, 4000, 0.006) * 0.5
    return soma(0.36, (0, puxa, 0.5), (0.105, _corte(r), 1.0))


def ingrediente_prato(r, v):
    # comida pousando: "plap" macio, úmido, com a louça respondendo bem baixinho
    plap = baque(r, r.uniform(150, 190), 0.12, 0.055, 0.5) + ruido(r, 0.12, 400, 2400, 1) * queda(0.12, 0.05, 0.003) * 0.6
    return soma(0.3, (0, plap, 1.0), (0.004, louca(r, r.uniform(820, 960), 0.28, 0.13, 0.0005), 0.22))


def prato_colocado(r, v):
    # prato na mesa: encosta de um lado, acomoda do outro
    f = r.uniform(640, 740)
    a = louca(r, f, 0.4, 0.2, 0.0003) + tabua(r, 170, 0.4, 0.08) * 0.8
    return soma(0.5, (0, a, 1.0), (r.uniform(0.06, 0.085), louca(r, f * 1.02, 0.3, 0.14, 0.0004), 0.45))


def pratos_louca(r, v):
    # pilha de pratos na pia: batidas soltas, cada prato com o seu tom
    ts = np.cumsum(np.concatenate([[0], r.uniform(0.05, 0.12, 3)]))
    return soma(0.75, *[(t, louca(r, r.uniform(700, 1250), 0.4, r.uniform(0.12, 0.24), 0.0002), g)
                        for t, g in zip(ts, (1.0, 0.7, 0.85, 0.45))], (0, tabua(r, 150, 0.2, 0.07), 0.5))


def lixo(r, v):
    # saco plástico amassa, a coisa cai no fundo da lixeira
    saco = graos(r, 0.3, 420, 1800, 7000, 0.006, 0.9) * curva(0.3, (0, 0.1), (0.07, 1), (0.3, 0))
    return soma(0.5, (0, saco, 0.8), (0.1, baque(r, 92, 0.3, 0.13) + tabua(r, 210, 0.3, 0.07, 0.0014) * 0.45, 1.0))


def embrulhar_som(r, v):
    # papel de lanche: três dobras, cada uma um punhado de estalos, e a palmada final
    partes = []
    for i, t in enumerate((0.0, 0.17, 0.33)):
        d = r.uniform(0.15, 0.2)
        e = curva(d, (0, 0.1), (d * r.uniform(0.2, 0.5), 1), (d, 0))
        partes.append((t, graos(r, d, 900, 1300, 7500, 0.005, 1.0, e) + ruido(r, d, 1500, 6000, 1) * e * 0.35, (0.8, 1.0, 0.7)[i]))
    return soma(0.72, *partes, (0.54, baque(r, 160, 0.12, 0.05) + ruido(r, 0.12, 600, 2500, 1) * queda(0.12, 0.04), 0.55))


def cadeira_arrastando(r, v):
    # pé de cadeira no piso: gruda e solta (pulsos irregulares) fazendo a madeira cantar grave
    d = 0.42
    out, t = np.zeros(n_de(d + 0.15)), 0.0
    while t < d:
        x = tabua(r, 235, 0.12, 0.045, 0.0006)
        i = n_de(t)
        out[i:i + len(x)] += x[: len(out) - i] * r.uniform(0.4, 1.0) * np.sin(np.pi * (t / d) ** 0.7) ** 0.6
        t += r.uniform(0.007, 0.019)
    return out + soma(d + 0.15, (0, ruido(r, d, 500, 2600, 1) * curva(d, (0, 0), (0.1, 1), (d, 0)), 0.3),
                      (d, tabua(r, 190, 0.14, 0.06), 0.6))


def vassoura(r, v):
    # duas varridas de piaçava: cerdas (grãos) mais o sopro do pó
    partes = []
    for i, t in enumerate((0.0, 0.31)):
        d = r.uniform(0.24, 0.29)
        e = curva(d, (0, 0), (d * 0.45, 1), (d, 0))
        partes.append((t, graos(r, d, 1100, 1500, 6500, 0.004, 0.7, e) * 0.9 + ruido(r, d, 1100, 5000, 1) * e * 0.7, (1.0, 0.8)[i]))
    return soma(0.65, *partes)


def vassoura_lancou(r, v):
    # a tacada: assobio no ar, pancada e a sujeira indo embora
    d = 0.17
    ar = ruido(r, d, 350, 2200, 1) * curva(d, (0, 0), (0.13, 1), (d, 0.3))
    bate = baque(r, 95, 0.3, 0.13) + tabua(r, 300, 0.3, 0.09)
    return soma(0.75, (0, ar, 0.7), (0.15, bate, 1.1), (0.2, _sopro(r, 0.4, 1500, 500), 0.35))


def _sopro(r, d, de, para, largura=1.2):
    """Ruído com a faixa andando de `de` até `para` Hz: ar passando."""
    x, out = ruido(r, d), np.zeros(n_de(d))
    passos_ = 10
    for i in range(passos_):
        f = de * (para / de) ** (i / (passos_ - 1))
        y = faixa(x, f / largura ** 1.5, f * largura ** 1.5, 1)
        c = np.linspace(0, passos_ - 1, len(x))
        out += y * np.clip(1 - np.abs(c - i), 0, 1)
    return out * np.sin(np.pi * np.linspace(0, 1, len(out)) ** 0.8) ** 1.3


def whoosh(r, v):
    return _sopro(r, (0.28, 0.32, 0.25)[v], 420, 1300) + _sopro(r, (0.28, 0.32, 0.25)[v], 900, 2600) * 0.25


def geladeira_abrindo(r, v):
    # a borracha descola, o ar frio sai e as garrafas da porta se encostam
    cola = baque(r, 85, 0.2, 0.08, 0.6) + ruido(r, 0.2, 200, 1300, 1) * queda(0.2, 0.07, 0.006) * 0.8
    ar = ruido(r, 0.5, 250, 1500, 1) * curva(0.5, (0, 0), (0.08, 1), (0.5, 0))
    vidro = soma(0.4, *[(t, corpo(r, 0.25, [f, f * 2.4, f * 4.1], [1, 0.5, 0.2], [0.13, 0.07, 0.04], 0.0002), g)
                        for t, f, g in ((0, 1750, 1), (0.05, 2080, 0.7), (0.13, 1830, 0.4))])
    return soma(0.8, (0, cola, 1.0), (0.05, ar, 0.28), (0.17 + 0.03 * v, vidro, 0.3))


def porta_enrolar(r, v):
    # porta de aço: as lâminas passam uma a uma pelo tambor, aceleram, e a porta bate no fim
    d, out, t = 1.45, np.zeros(n_de(2.1)), 0.0
    while t < d:
        u = t / d
        x = corpo(r, 0.12, [f * r.uniform(0.96, 1.04) for f in (240, 415, 690, 1130, 1850, 2700)],
                  [0.8, 1, 0.8, 0.55, 0.3, 0.14], [0.09, 0.08, 0.06, 0.045, 0.03, 0.02], 0.0003)
        i = n_de(t)
        out[i:i + len(x)] += x * r.uniform(0.35, 0.8) * (0.55 + 0.45 * np.sin(np.pi * u))
        t += r.uniform(0.85, 1.15) * (0.062 - 0.03 * np.sin(np.pi * min(1, u * 1.1)))
    ronco = ruido(r, d, 90, 480, 1) * curva(d, (0, 0), (0.25, 1), (1.2, 1), (d, 0.2))
    fim = baque(r, 72, 0.5, 0.25) + corpo(r, 0.5, [190, 335, 560, 940], [1, 0.8, 0.5, 0.3], [0.3, 0.2, 0.14, 0.09], 0.0006)
    return out + soma(2.1, (0, ronco, 0.6), (d, fim, 1.0))


def spray(r, v):
    # gatilho e névoa: "psst"
    d = 0.17
    psst = ruido(r, d, 2600, 8500, 1) * curva(d, (0, 0), (0.015, 1), (0.07, 0.6), (d, 0))
    return soma(0.24, (0, tabua(r, 950, 0.05, 0.015), 0.25), (0.012, psst, 0.9))


def caixa_batendo(r, v):
    oco = corpo(r, 0.3, [118, 205, 330, 520], [1, 0.8, 0.45, 0.2], [0.12, 0.09, 0.06, 0.04], 0.0018, 0.05)
    papelao = ruido(r, 0.3, 350, 2200, 1) * queda(0.3, 0.06, 0.002)
    return soma(0.34, (0, oco, 1.0), (0, papelao, 0.55), (r.uniform(0.05, 0.08), oco, 0.22))


def puf(r, v):
    # a caixa abre: fita rasga e o papelão bate
    fita = graos(r, 0.12, 700, 1500, 6000, 0.004, 0.6) + ruido(r, 0.12, 1200, 5000, 1) * 0.5
    return soma(0.4, (0, fita * curva(0.12, (0, 0.2), (0.09, 1), (0.12, 0)), 0.5), (0.1, caixa_batendo(r, 0), 0.8),
                (0.1, _sopro(r, 0.26, 700, 300), 0.5))


def mapa_abrir(r, v):
    d = 0.42
    e = curva(d, (0, 0), (0.06, 1), (0.16, 0.35), (0.25, 1), (d, 0))
    return soma(0.55, (0, graos(r, d, 750, 900, 5500, 0.006, 0.9, e) + ruido(r, d, 700, 4000, 1) * e * 0.4, 1.0),
                (0.4, tabua(r, 280, 0.12, 0.05, 0.001), 0.3))


# === Fogo, óleo e água =====================================================================================

def _fritura(r, d, densidade, e, claro=1.0):
    chia = ruido(r, d, 1600, 7500 * claro, 1) * 0.42 + ruido(r, d, 350, 1500, 1) * 0.12
    return chia * e + graos(r, d, densidade, 1100, 6500, 0.007, 0.8, e) * 0.9


def chapa_chiando(r, v):
    # a carne encosta: "tssss" forte que assenta, com respingos de gordura
    d = 1.5
    e = curva(d, (0, 0), (0.025, 1), (0.25, 0.62), (0.8, 0.3), (d, 0))
    return _fritura(r, d, 160, e) + soma(d, (0, baque(r, 130, 0.12, 0.05), 0.35))


def virar_carne_som(r, v):
    # a espátula raspa o ferro, a carne sai e cai do outro lado
    d = 0.13
    raspa = ruido(r, d, 2200, 6500, 1) * curva(d, (0, 0.2), (0.1, 1), (d, 0)) + \
        corpo(r, d, [980, 1730, 2900, 4300], [0.5, 0.4, 0.3, 0.15], [0.06, 0.05, 0.04, 0.03], 0.0002) * 0.6
    return soma(0.75, (0, raspa, 0.55), (0.3, baque(r, 140, 0.15, 0.06) + ruido(r, 0.15, 500, 2500, 1) * queda(0.15, 0.05), 0.8),
                (0.3, _fritura(r, 0.42, 200, curva(0.42, (0, 0), (0.02, 1), (0.42, 0))), 0.55))


def _bolha(r, f, d=0.05):
    ft = f * (1 + 0.55 * np.linspace(0, 1, n_de(d)) ** 2)  # bolha: o tom sobe um pouco quando estoura
    return np.sin(2 * np.pi * np.cumsum(ft) / SR) * queda(d, d * 0.9, 0.002)


def _bolhas(r, d, por_seg, lo, hi, e):
    out = np.zeros(n_de(d) + 4000)
    for _ in range(r.poisson(por_seg * d)):
        i = int(r.integers(0, n_de(d)))
        if r.random() > e[i]:
            continue
        x = _bolha(r, np.exp(r.uniform(np.log(lo), np.log(hi))), r.uniform(0.015, 0.05))
        out[i:i + len(x)] += x * r.lognormal(0, 0.6) * 0.12
    return out[: n_de(d)]


def fritadeira(r, v):
    # o cesto mergulha: o óleo ferve em volta, forte, e assenta
    d = 2.8
    e = curva(d, (0, 0), (0.12, 1), (0.7, 0.75), (1.9, 0.42), (d, 0))
    return _fritura(r, d, 130, e, 0.8) * 0.8 + _bolhas(r, d, 190, 280, 1100, e) * 1.3


def agua_pia(r, v):
    # torneira na cuba, espuma e um prato esbarrando no outro
    d = 1.35
    e = curva(d, (0, 0), (0.12, 1), (1.05, 0.9), (d, 0))
    agua = ruido(r, d, 500, 5200, 1) * 0.5 + ruido(r, d, 180, 700, 1) * 0.25
    pratos = [(t, louca(r, r.uniform(680, 1050), 0.3, 0.12, 0.0004), 0.24) for t in (0.33 + 0.05 * v, 0.78)]
    return soma(d, (0, agua * e + _bolhas(r, d, 120, 380, 1500, e) * 1.0, 1.0), *pratos)


def servir_bebida(r, v):
    # o copo enche: o borbulho sobe de tom conforme sobra menos ar (2,3 s; a máquina leva 2,5)
    d = 2.3
    e = curva(d, (0, 0), (0.08, 1), (2.0, 0.9), (d, 0))
    x = ruido(r, d, 700, 4800, 1) * 0.3 * e
    y = np.zeros(n_de(d))
    for t in np.arange(0, d - 0.06, 0.011):
        f = (430 + 560 * (t / d) ** 1.6) * r.uniform(0.75, 1.35)
        b = _bolha(r, f, r.uniform(0.02, 0.05)) * r.lognormal(0, 0.5) * 0.13
        i = n_de(t + r.uniform(0, 0.01)); b = b[: len(y) - i]
        y[i:i + len(b)] += b
    gelo = [(0.02, corpo(r, 0.1, [2300, 3900], [1, 0.5], [0.06, 0.03], 0.0002), 0.25)] if v == 0 else []
    return x + y * e + soma(d, *gelo)


def liquidificador(r, v):
    # motorzinho acelerando com o leite rodando dentro (3,6 s; o copo leva 4)
    d = 3.6
    t = tempo(d)
    giro = 60 + 75 * np.clip(t / 0.5, 0, 1) ** 0.6 - 55 * np.clip((t - 3.2) / 0.4, 0, 1)
    marcas = np.arange(0, d + 0.1, 0.05)
    giro = giro * (1 + np.interp(t, marcas, r.normal(0, 0.008, len(marcas))))
    fase = 2 * np.pi * np.cumsum(giro) / SR
    motor_ = sum(np.sin(k * fase + k) / k ** 0.9 for k in (1, 2, 3, 4, 6, 8, 11, 13))
    e = curva(d, (0, 0), (0.25, 1), (3.2, 0.9), (d, 0))
    leite = _bolhas(r, d, 90, 250, 900, e)
    return faixa(motor_, 100, 1500, 1) * 0.16 * e + ruido(r, d, 500, 3200, 1) * 0.35 * e + leite * 0.9


# === Comer e falar ===========================================================================================

def _mastiga(r, molhado=0.6):
    d = r.uniform(0.09, 0.13)
    e = curva(d, (0, 0), (d * 0.3, 1), (d, 0))
    return ruido(r, d, 350, 1900, 1) * e * molhado + graos(r, d, 260, 700, 2800, 0.008, 0.7, e) * 0.6


def comendo(r, v):
    ts = np.cumsum([0, r.uniform(0.2, 0.26), r.uniform(0.2, 0.26)])
    return soma(0.75, *[(t, _mastiga(r), g) for t, g in zip(ts, (1.0, 0.8, 0.6))])


def mordida_crocante(r, v):
    d = 0.11
    croc = graos(r, d, 900, 1100, 5200, 0.007, 1.0, curva(d, (0, 0.6), (0.02, 1), (d, 0)))
    return soma(0.5, (0, croc, 1.0), (0, baque(r, 180, 0.07, 0.03), 0.3), (0.24, _mastiga(r, 0.4), 0.45))


def bebendo(r, v):
    # três goles: "glup" grave que sobe um tico
    partes = []
    for i, t in enumerate(np.cumsum([0.0, r.uniform(0.2, 0.25), r.uniform(0.2, 0.25)])):
        n = n_de(0.09)
        f = r.uniform(210, 250) * (1 + 0.55 * np.linspace(0, 1, n))
        glup = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.hanning(n) + ruido(r, 0.09, 300, 1300, 1)[:n] * np.hanning(n) * 0.5
        partes.append((t, glup, (1.0, 0.85, 0.65)[i]))
    return soma(0.68, *partes)


def canudo_final(r, v):
    # canudo no fundo: ar e bolhinha engasgando, sem assobio
    d = 0.55
    e = curva(d, (0, 0), (0.06, 1), (0.42, 0.8), (d, 0))
    engasga = 0.35 + 0.65 * np.interp(tempo(d), np.linspace(0, d, 16), r.uniform(0, 1, 16))
    return ruido(r, d, 450, 2600, 1) * e * engasga * 0.6 + _bolhas(r, d, 90, 260, 760, e) * 1.6


def _fala(r, base, trato, silabas, sopro=0.05):
    """silabas: [(duração, vogal, tom relativo no começo, no fim, força, pausa depois)]"""
    f0, env, forma, t = [], [], [], 0.0
    for d, vog, a, b, g, pausa in silabas:
        d = d * r.uniform(0.92, 1.08)
        n, p = n_de(d), n_de(pausa) + 1
        f0 += [base * np.geomspace(a, b, n), np.full(p, base * b)]
        u = np.linspace(0, 1, n)
        env += [g * np.minimum(1, u / 0.18) ** 0.8 * np.minimum(1, (1 - u) / 0.35) ** 0.8, np.zeros(p)]
        for k, c in enumerate(vog):
            forma.append((t + d * (0.15 + 0.7 * k / max(1, len(vog) - 1)), c))
        t += (n + p) / SR
    f0, env = np.concatenate(f0), np.concatenate(env)
    f0 = faixa(np.pad(f0, 4000, "edge"), None, 12, 1)[4000:-4000]
    env = faixa(np.pad(env, 4000), None, 38, 1)[4000:-4000].clip(0)
    return voz(r, f0, forma, env, sopro, trato)


def _conversa(base, trato):
    """Resmungo neutro: "hum, hum-mm", "ah, é...", "hmm". Uma frase curtinha sem palavra."""
    def f(r, v):
        s = [[(0.13, "me", 1.0, 1.1, 0.8, 0.03), (0.2, "am", 1.12, 0.92, 1.0, 0.0)],
             [(0.1, "a", 1.1, 1.05, 0.8, 0.02), (0.1, "ie", 1.0, 1.08, 0.7, 0.02), (0.2, "oa", 1.05, 0.88, 1.0, 0.0)],
             [(0.3, "mum", 1.0, 1.12, 0.9, 0.0)]][v]
        return _fala(r, base * r.uniform(0.97, 1.03), trato, s)
    return f


def resmungo_feliz(r, v):
    s = [[(0.13, "ma", 1.0, 1.12, 0.8, 0.03), (0.25, "am", 1.35, 1.12, 1.0, 0.0)],
         [(0.09, "o", 1.0, 1.1, 0.8, 0.03), (0.28, "oai", 1.18, 1.42, 1.0, 0.0)],
         [(0.09, "e", 1.2, 1.2, 0.8, 0.035), (0.09, "e", 1.3, 1.25, 0.9, 0.035), (0.13, "e", 1.25, 1.1, 0.8, 0.0)]][v]
    return _fala(r, 195, 1.08, s, 0.06)


def resmungo_bravo(r, v):
    s = [[(0.12, "h", 1.05, 1.0, 0.7, 0.03), (0.3, "um", 1.05, 0.78, 1.0, 0.0)],
         [(0.1, "a", 1.1, 1.05, 1.0, 0.03), (0.1, "a", 1.05, 0.98, 1.0, 0.03), (0.2, "o", 1.0, 0.78, 1.0, 0.0)],
         [(0.36, "aum", 1.12, 0.75, 1.0, 0.0)]][v]
    x = _fala(r, 128, 0.98, s, 0.09)
    return x + soma(len(x) / SR, (len(x) / SR - 0.1, ruido(r, 0.1, 500, 2600, 1) * np.hanning(n_de(0.1)), 0.12))


def resmungo_surpreso(r, v):
    s = [[(0.24, "uo", 1.0, 1.5, 1.0, 0.0)], [(0.08, "o", 1.0, 1.0, 0.7, 0.03), (0.2, "e", 1.15, 1.55, 1.0, 0.0)],
         [(0.28, "am", 1.45, 1.05, 1.0, 0.0)]][v]
    return _fala(r, 180, 1.06, s, 0.06)


# === Conquistas: mesmo instrumento, dó maior =====================================================================

def _melodia(r, dur, notas, tipo="metal", t60=0.8):
    return soma(dur, *[(t, nota(r, DO[n], min(dur - t, t60 * 1.5), t60 * (523 / DO[n]) ** 0.35, tipo), g) for t, n, g in notas])


def brilho(r, v):
    return _melodia(r, 0.8, [(0, "E5", 0.7), (0.07, "G5", 0.8), (0.14, "C6", 1.0)], t60=0.5)


def estrela_charme(r, v):
    return _melodia(r, 1.1, [(0, "G5", 0.7), (0.09, "C6", 0.9), (0.18, "E6", 1.0)], t60=0.8)


def medalha(r, v):
    return _melodia(r, 1.5, [(0, "C5", 0.8), (0.1, "G5", 0.8), (0.2, "C6", 1.0), (0.2, "E5", 0.5)], t60=1.1) + \
        soma(1.5, (0, nota(r, DO["C4"], 1.0, 0.8, "madeira"), 0.6))


def contratou(r, v):
    # aperto de mão (dois toques macios) e a resposta alegre
    return _melodia(r, 1.2, [(0.12, "C5", 0.8), (0.24, "E5", 0.8), (0.36, "G5", 1.0)], t60=0.85) + \
        soma(1.2, (0, nota(r, DO["C4"], 0.6, 0.4, "madeira"), 0.6), (0.12, nota(r, DO["G4"], 0.6, 0.4, "madeira"), 0.5))


def nivel_subiu(r, v):
    x = _melodia(r, 1.9, [(0, "C5", 0.8), (0.11, "E5", 0.8), (0.22, "G5", 0.85), (0.36, "C6", 1.0), (0.36, "E5", 0.5), (0.36, "G5", 0.5)], t60=1.2)
    return x + soma(1.9, *[(t, nota(r, DO[n], 0.9, 0.6, "madeira"), 0.65) for t, n in ((0, "C4"), (0.22, "G4"), (0.36, "C4"))])


def _palmas(r, d, gente):
    out = np.zeros(n_de(d))
    for _ in range(gente):
        t, passo, f = r.uniform(0, 0.25), r.uniform(0.17, 0.25), r.uniform(800, 1500)
        while t < d - 0.06:
            x = ruido(r, 0.05, f, f * 2.6, 1) * queda(0.05, 0.025, 0.0008) * r.uniform(0.4, 1)
            i = n_de(t); x = x[: len(out) - i]
            out[i:i + len(x)] += x
            t += passo * r.uniform(0.9, 1.12)
    return out * curva(d, (0, 0.4), (0.3, 1), (d * 0.6, 0.8), (d, 0))


def comemoracao(r, v):
    x = _melodia(r, 2.3, [(0, "G4", 0.7), (0.1, "C5", 0.8), (0.2, "E5", 0.8), (0.34, "G5", 0.9), (0.5, "E5", 0.7), (0.62, "C6", 1.0),
                          (0.62, "G5", 0.55), (0.62, "E5", 0.5)], t60=1.25)
    base = soma(2.3, *[(t, nota(r, DO[n], 0.9, 0.6, "madeira"), 0.7) for t, n in ((0, "C4"), (0.34, "G4"), (0.62, "C4"))])
    return x + base + soma(2.3, (0.45, _palmas(r, 1.8, 7), 0.5))


def transicao_dia(r, v):
    # um dia vira o outro: arpejo calmo que abre e pousa em dó
    return _melodia(r, 2.8, [(0, "A4", 0.6), (0.2, "C5", 0.6), (0.4, "E5", 0.7), (0.62, "G5", 0.8), (0.95, "E5", 0.6),
                             (1.25, "C6", 0.9), (1.25, "G5", 0.5), (1.25, "C5", 0.6)], t60=1.4) + \
        soma(2.8, (0, nota(r, DO["A4"] / 2, 1.2, 0.9, "madeira"), 0.6), (1.25, nota(r, DO["C4"], 1.2, 0.9, "madeira"), 0.6))


def pedido_entregue(r, v):
    # o prato chega na mesa e a casa responde baixinho: tum-tim
    return soma(1.0, (0, prato_colocado(r, v), 1.0), (0.13, nota(r, DO["E5"], 0.8, 0.45), 0.35), (0.24, nota(r, DO["G5"], 0.75, 0.55), 0.42))


def pc_liga(r, v):
    # PC de tubo: chave, o HD arranha, o ventilador sobe e um acorde de boas-vindas
    chave = tabua(r, 520, 0.08, 0.03)
    hd = soma(0.4, *[(t, tabua(r, 1050, 0.03, 0.01), r.uniform(0.3, 0.8)) for t in np.sort(r.uniform(0, 0.35, 9))])
    vento = ruido(r, 1.0, 150, 900, 1) * curva(1.0, (0, 0), (0.5, 1), (1.0, 0))
    return soma(1.6, (0, chave, 0.9), (0.15, hd, 0.3), (0.05, vento, 0.35),
                (0.45, _melodia(r, 1.1, [(0, "C5", 0.7), (0.0, "G5", 0.6), (0.13, "E5", 0.6), (0.13, "C6", 0.5)], t60=0.8), 0.7))


def pc_desliga(r, v):
    vento = ruido(r, 0.6, 120, 700, 1) * curva(0.6, (0, 1), (0.6, 0))
    return soma(1.0, (0, _melodia(r, 0.9, [(0, "G5", 0.6), (0.13, "C5", 0.8)], t60=0.55), 0.7), (0.3, tabua(r, 480, 0.08, 0.03), 0.8), (0.32, vento, 0.35))


# === Faxina e luz do Dia 0 ==============================================================================================

def esfregar(r, v):
    # pano molhado no piso: três vaivéns de 0,34 s. A ida é mais longa e clara, a volta mais curta e grave; a água estala junto
    partes = []
    for i in range(3):
        for t, d, lo, hi, g in ((0.0, r.uniform(0.20, 0.215), 300, 1700, 1.0), (0.185, r.uniform(0.165, 0.18), 220, 1150, 0.72)):
            e = curva(d, (0, 0), (d * r.uniform(0.3, 0.45), 1), (d, 0))
            pano = ruido(r, d, lo, hi, 1) * (0.75 + 0.6 * np.abs(ruido(r, d, None, 45, 1)))  # o pano prende e solta: nunca liso
            agua = _bolhas(r, d, 150, 380, 1500, e) * 0.9 + graos(r, d, 200, 800, 3000, 0.006, 0.7, e) * 0.35
            partes.append((max(0.0, i * 0.34 + t + r.uniform(-0.008, 0.008)), pano * e + agua, g * r.uniform(0.85, 1.0)))
    return soma(1.1, *partes)


def _rangido(r, d, de, para):
    """Pano em superfície limpa: gruda e solta centenas de vezes por segundo, sem regularidade (não é um tom)."""
    out, t = np.zeros(n_de(d + 0.03)), 0.0
    while t < d:
        u = t / d
        f = de * (para / de) ** u
        x = corpo(r, 0.02, [f * 2.0, f * 3.1, f * 4.7], [1, 0.6, 0.3], [0.009, 0.006, 0.004], 0.0001, 0.05)
        i = n_de(t)
        out[i:i + len(x)] += x[: len(out) - i] * r.uniform(0.5, 1.0) * np.sin(np.pi * u) ** 0.7
        t += r.uniform(0.86, 1.14) / f
    return out + soma(d + 0.03, (0, ruido(r, d, 900, 4500, 1) * np.hanning(n_de(d)), 0.5))


def limpou(r, v):
    # "ficou limpo": o pano range na superfície já seca e sobra um brilhinho de duas notas, baixo
    a, b = (("E6", "G6"), ("D6", "G6"))[v]
    return soma(0.46, (0, _rangido(r, 0.10, 520 + 40 * v, 760), 0.75), (0.115, _rangido(r, 0.085, 640, 930 + 50 * v), 0.6),
                (0.17, nota(r, DO[a], 0.27, 0.22), 0.34), (0.225, nota(r, DO[b], 0.23, 0.22), 0.4))


def teia(r, v):
    # fios secos que esticam e arrebentam, cada vez mais juntos, e a teia que solta com um pozinho
    d, solta = 0.27, 0.24 + 0.02 * v
    e = curva(d, (0, 0.15), (0.12, 0.45), (0.24, 1), (d, 0.2))
    fios = graos(r, d, 150, 2000, 7500, 0.004, 0.9, e) + ruido(r, d, 1800, 6500, 1) * e * 0.12
    puxao = ruido(r, 0.05, 900, 5000, 1) * queda(0.05, 0.035, 0.002)
    po = ruido(r, 0.15, 500, 2600, 1) * curva(0.15, (0, 0), (0.03, 1), (0.15, 0))
    return soma(0.42, (0, fios, 1.0), (solta, puxao, 0.8), (solta + 0.01, po, 0.32))


def interruptor(r, v):
    # tecla antiga: a mola arma (clique fino) e o contato bate na caixinha da parede (clique cheio)
    arma = corpo(r, 0.04, [1750, 2900, 4600], [1, 0.7, 0.4], [0.014, 0.010, 0.006], 0.00012)
    bate = corpo(r, 0.1, [1180, 2050, 3400, 5200], [1, 0.8, 0.5, 0.25], [0.055, 0.036, 0.02, 0.012], 0.00012)
    caixa = tabua(r, 290, 0.1, 0.045)
    x = soma(0.17, (0, arma, 0.22), (0.058, bate, 0.9), (0.058, caixa, 0.38), (0.098, arma, 0.1))
    return faixa(x, 150, None, 1)


def lampada_acende(r, v):
    # tubo velho: tenta duas vezes (tinido do vidro e um tranco de zumbido), pega na terceira e o zumbido assenta
    d = 0.7
    t = tempo(d)
    rede = sum(a * np.sin(2 * np.pi * 120 * k * t + k) for k, a in ((1, 0.35), (2, 0.7), (3, 0.5), (4, 0.5), (6, 0.35), (9, 0.2)))
    e = curva(d, (0, 0), (0.012, 0.8), (0.045, 0), (0.13, 0), (0.142, 0.9), (0.2, 0), (0.29, 0), (0.305, 1), (0.42, 0.5), (0.58, 0.28), (d, 0))
    zumbe = (rede * 0.22 + ruido(r, d, 1500, 5000, 1) * 0.22) * e
    vidro = [(s, corpo(r, 0.1, [2350, 3900, 5700], [1, 0.5, 0.25], [0.05, 0.03, 0.02], 0.0002), g) for s, g in ((0, 0.16), (0.13, 0.2), (0.29, 0.26))]
    return soma(d, (0, zumbe, 1.0), *vidro)


def camera_troca(r, v):
    # ar macio, sem agudo que chame atenção: sobe e some
    return _sopro(r, 0.36, 300, 950) + _sopro(r, 0.36, 700, 1700) * 0.15


# === Rua ==============================================================================================================

def _motor_ciclo(r, giro, corpo_f, corpo_t, aspero):
    """Motor por explosões: cada estouro excita o escapamento, com força e intervalo um pouco diferentes."""
    n = len(giro)
    pulsos = np.zeros(n + 8000)
    i = 0.0
    while i < n:
        j = int(i)
        k = n_de(0.004)
        pulsos[j:j + k] += (np.hanning(k) + r.standard_normal(k) * aspero * np.hanning(k)) * r.uniform(0.75, 1.0)
        i += SR / giro[j] * r.uniform(0.97, 1.03)
    ir = corpo(r, 0.12, corpo_f, [1.0 / (1 + 0.6 * q) for q in range(len(corpo_f))], corpo_t, 0.0004, 0)
    return sg.fftconvolve(pulsos, ir)[:n]


def motor(r, v):
    # caminhãozinho em laço de 4 s: explosões com intervalo desigual (sem o tremor de 4 e 8 Hz de antes)
    d = 4.0
    n = n_de(d)
    giro = np.full(n * 2, 31.0) * (1 + 0.012 * np.sin(2 * np.pi * np.arange(n * 2) / n))
    x = _motor_ciclo(r, giro, [78, 142, 235, 410, 760], [0.09, 0.07, 0.05, 0.03, 0.02], 0.35)
    x = x / np.abs(x).max() + ruido(r, d * 2, 300, 1800, 1)[: 2 * n] * 0.12
    m = n_de(0.25)  # costura cruzada: o fim do segundo giro entra no começo do primeiro
    y = x[n // 2: n // 2 + n].copy()
    rampa = np.sin(np.linspace(0, np.pi / 2, m)) ** 2
    y[:m] = x[n // 2: n // 2 + m] * np.sqrt(rampa) + x[n // 2 + n: n // 2 + n + m] * np.sqrt(1 - rampa)
    return y


def _moto(r, giro_de, giro_ate, volume, d=2.2):
    giro = np.geomspace(giro_de, giro_ate, n_de(d))
    x = _motor_ciclo(r, giro, [120, 260, 430, 820, 1500], [0.05, 0.04, 0.03, 0.02, 0.012], 0.5)
    return (x / np.abs(x).max() + ruido(r, d, 500, 3000, 1) * 0.12) * curva(d, *volume)


def moto_chegando(r, v):
    return _moto(r, 62, 27, [(0, 0.05), (1.3, 1), (1.9, 0.7), (2.2, 0)])


def moto_saindo(r, v):
    return _moto(r, 30, 74, [(0, 0), (0.12, 1), (0.9, 0.85), (2.2, 0.03)])


def buzina(r, v):
    # "bi-biii" de caminhãozinho: duas cornetas de latão, macias
    t = tempo(0.46)
    x = np.zeros(len(t))
    for f in (392.0, 493.9):
        for k in range(1, 9):
            x += np.sin(2 * np.pi * f * k * t + k) / k ** 1.1 / (1 + (f * k / 1900) ** 2)
    return x * curva(0.46, (0, 0), (0.015, 1), (0.11, 1), (0.13, 0), (0.18, 0), (0.195, 1), (0.42, 0.9), (0.46, 0))


def latido(r, v):
    """Dois "au" de cachorro médio: a garganta sobe e cai depressa, com o sopro por cima."""
    x = np.zeros(n_de(0.62))
    base = (330, 290, 390)[v % 3]
    for t0, g in ((0.0, 1.0), (0.27 + 0.03 * v, 0.8)):
        d = 0.17
        t = tempo(d)
        f = base * (0.72 + 0.62 * np.sin(np.pi * np.clip(t / d, 0, 1) ** 0.6))
        fase = 2 * np.pi * np.cumsum(f) / SR
        voz = sum(np.sin(k * fase) / k ** 0.75 * np.exp(-(((k * base * 1.2) - 950) / 900) ** 2) for k in range(1, 12))
        a = (voz + ruido(r, d, 500, 2600, 1) * 1.1) * curva(d, (0, 0), (0.012, 1), (0.07, 0.8), (d, 0))
        k = n_de(t0)
        x[k:k + len(a)] += a[: len(x) - k] * g
    return x


def miado(r, v):
    """"Miau": a boca abre (o formante sobe) e fecha, com a voz tremendo de leve."""
    d = 0.62 + 0.12 * v
    t = tempo(d)
    u = t / d
    f = (560 + 60 * v) * (0.86 + 0.34 * np.sin(np.pi * u ** 0.7)) * (1 + 0.012 * np.sin(2 * np.pi * 7 * t))
    fase = 2 * np.pi * np.cumsum(f) / SR
    boca = 700 + 1500 * np.sin(np.pi * np.clip(u * 1.1, 0, 1)) ** 1.5
    x = sum(np.sin(k * fase) / k ** 0.5 * np.exp(-((k * f - boca) / 620) ** 2) for k in range(1, 9))
    return (x + ruido(r, d, 900, 4000, 1) * 0.08) * curva(d, (0, 0), (0.07, 0.9), (d * 0.55, 1), (d, 0))


def porta_carro(r, v):
    """Porta de carro fechando: o trinco estala e a lata grave assenta, abafada pela borracha."""
    d = 0.42
    t = tempo(d)
    x = np.sin(2 * np.pi * (92 - 8 * v) * t * (1 - 0.35 * t)) * curva(d, (0, 0), (0.035, 0), (0.042, 1), (0.13, 0.35), (d, 0))
    x += np.sin(2 * np.pi * 213 * t) * 0.3 * curva(d, (0, 0), (0.035, 0), (0.04, 1), (0.1, 0.1), (d, 0))
    x += ruido(r, d, 180, 1400, 1) * 1.3 * curva(d, (0, 0), (0.033, 0), (0.038, 1), (0.08, 0.12), (d, 0))
    return x + ruido(r, d, 1800, 5200, 1) * 0.5 * curva(d, (0, 0), (0.004, 1), (0.014, 0.1), (0.033, 0.4), (0.05, 0), (d, 0))


# === Laços em anel: tudo que passa do fim entra pelo começo, então não existe emenda ==================================

def _anel_ruido(r, dur, lo, hi, ordem=1):
    """Ruído que já nasce circular: a cor é dada no espectro do laço inteiro."""
    n = n_de(dur)
    f = np.fft.rfftfreq(n, 1 / SR)
    f[0] = 1e-6
    cor = 1 / np.sqrt(1 + (lo / f) ** (2 * ordem)) / np.sqrt(1 + (f / hi) ** (2 * ordem))
    cor[0] = 0
    x = np.fft.irfft(np.fft.rfft(r.standard_normal(n)) * cor, n)
    return x / np.sqrt((x ** 2).mean()) * 0.25


def _no_anel(n, partes):
    """[(instante, som, ganho)] somados num laço de `n` amostras, dando a volta."""
    out = np.zeros(n)
    for t0, x, g in partes:
        np.add.at(out, (np.arange(len(x)) + n_de(t0)) % n, x * g)
    return out


def _comeca_quieto(x):
    """Gira o laço pra ele começar no trecho mais calmo, em cima do zero: dar play não estala."""
    w = n_de(0.004)
    e = np.convolve(np.concatenate([x[-w:], x, x[:w]]) ** 2, np.ones(2 * w + 1), "valid")[: len(x)]
    calmo = int(np.argmin(e))
    perto = (calmo + np.arange(-w, w)) % len(x)
    return np.roll(x, -int(perto[np.argmin(np.abs(x[perto]) + np.abs(x[(perto + 1) % len(x)]))]))


def _anel_bolhas(r, dur, por_seg, lo, hi, longa=(0.015, 0.05), espalha=0.6):
    return [(r.uniform(0, dur), _bolha(r, np.exp(r.uniform(np.log(lo), np.log(hi))), r.uniform(*longa)), r.lognormal(0, espalha))
            for _ in range(int(por_seg * dur))]


# === Moto do jogador: 125 de um cilindro ===============================================================================

ESCAPE_125 = [128, 236, 375, 590, 910, 1380]


def _estouro_125(r, abafado=0.0):
    """Uma explosão saindo pelo escapamento fininho. `abafado` 0..1: 0 = girando, 1 = marcha lenta ("pof")."""
    k = n_de(0.0023 + 0.0009 * abafado)  # curto: o timbre vem do escapamento, não só do grave
    pulso = np.hanning(k) * (1 + r.standard_normal(k) * (0.32 - 0.12 * abafado))
    t60 = np.array([0.055, 0.052, 0.045, 0.032, 0.022, 0.014]) * (1 + 0.35 * abafado)
    amps = np.array([0.7, 0.95, 1.0, 0.75, 0.45, 0.2]) * np.array([1, 1, 0.95, 0.8, 0.6, 0.45]) ** abafado
    x = sg.fftconvolve(pulso, corpo(r, 0.13, ESCAPE_125, amps, t60, 0.0004, 0.004)) / k * 8
    bufo = ruido(r, 0.07, 260, 1100, 1) * queda(0.07, 0.05, 0.004)
    return x + soma(len(x) / SR, (0.002, bufo, 0.5 + 0.4 * abafado))


def _motor_125(r, dur, estouros, abafado, solto, forca):
    """Laço com número inteiro de explosões. Força e intervalo variam pouco: motor redondo, sem tremor marcado."""
    passo = dur / estouros
    partes = []
    for i in range(estouros):
        t = (i + r.uniform(-solto, solto)) * passo
        partes.append((t % dur, _estouro_125(r, abafado), r.uniform(1 - forca, 1.0)))
        for meio in (0.27, 0.74):  # válvulas: "tique" de máquina de costura, bem baixinho
            partes.append(((t + (meio + r.uniform(-0.02, 0.02)) * passo) % dur,
                           corpo(r, 0.03, [1150, 1900, 2700], [1, 0.6, 0.25], [0.012, 0.008, 0.005], 0.0002, 0.03), 0.05))
    # tira o grave que caixinha de celular não toca e que só gastaria volume (também em volta do anel)
    X = np.fft.rfft(_no_anel(n_de(dur), partes))
    f = np.fft.rfftfreq(n_de(dur), 1 / SR)
    x = np.fft.irfft(X * (f / 95) ** 2 / (1 + (f / 95) ** 2), n_de(dur))
    return x / np.abs(x).max()


def moto_motor(r, v):
    # 64 explosões em 2 s = 32 por segundo (3.840 rpm). Pitch 0,7 = 2.700 rpm; 2,2 = 8.450 rpm
    d = 2.0
    x = _motor_125(r, d, 64, 0.0, 0.022, 0.12)
    return _comeca_quieto(x + _anel_ruido(r, d, 350, 1500) * 0.10)


def moto_lenta(r, v):
    # 20 explosões em 2 s = 1.200 rpm: "pof-pof-pof" espaçado, cada um um pouco diferente
    d = 2.0
    x = _motor_125(r, d, 20, 1.0, 0.045, 0.2)
    return _comeca_quieto(x + _anel_ruido(r, d, 250, 900) * 0.035)


def moto_vento(r, v):
    # ar no rosto: grave e macio, com lufadas rasas e sorteadas; nada de assobio
    d = 3.0
    lufada = _anel_ruido(r, d, 0.4, 2.2, 2)
    lufada = 1 + 0.16 * lufada / np.abs(lufada).max()
    aberto = _anel_ruido(r, d, 0.4, 2.5, 2)
    aberto = 1 + 0.3 * aberto / np.abs(aberto).max()
    return _comeca_quieto(_anel_ruido(r, d, 150, 620, 2) * lufada + _anel_ruido(r, d, 700, 1500, 2) * 0.24 * aberto)


def moto_freada(r, v):
    # borracha segurando no asfalto: chiado médio e um "ruc" grave que desce; sem guincho
    d = 0.5
    e = curva(d, (0, 0), (0.035, 1), (0.22, 0.75), (d, 0))
    out, t = np.zeros(n_de(d + 0.05)), 0.0
    while t < d - 0.03:
        f = 330 * (190 / 330) ** (t / d)
        x = corpo(r, 0.03, [f * 1.9, f * 3.2, f * 4.6], [1, 0.55, 0.2], [0.014, 0.009, 0.006], 0.0003, 0.05)
        i = n_de(t)
        out[i:i + len(x)] += x[: len(out) - i] * r.uniform(0.4, 1.0) * e[min(i, len(e) - 1)]
        t += r.uniform(0.8, 1.2) / f
    return out[: n_de(d)] * 0.45 + (ruido(r, d, 420, 2100, 1) + ruido(r, d, 180, 600, 1) * 0.6) * e


def moto_ligar(r, v):
    # relê, a partida elétrica gira três vezes ("nhé-nhé-nhé") e o motor pega, sobe um tico e assenta na lenta
    d, pega = 0.95, 0.40
    t = tempo(pega + 0.03)
    carga = np.abs(np.sin(np.pi * t / 0.135)) ** 0.7
    giro = 215 + 55 * carga + 40 * t / pega
    fase = 2 * np.pi * np.cumsum(giro) / SR
    arranque = sum(np.sin(k * fase + k) / k ** 1.2 for k in (1, 2, 3, 4, 5, 6)) * (0.35 + 0.65 * carga)
    arranque = faixa(arranque, 180, 1500, 1) + ruido(r, pega + 0.03, 500, 2400, 1) * (0.3 + 0.7 * carga) * 0.8
    arranque *= curva(pega + 0.03, (0, 0), (0.02, 1), (pega - 0.03, 1), (pega + 0.03, 0))
    partes = [(0, tabua(r, 700, 0.05, 0.018), 0.5), (0.03, arranque, 0.5)]
    s, i = pega, 0
    while s < d - 0.04:
        u = (s - pega) / (d - pega)
        partes.append((s, _estouro_125(r, 0.15 + 0.85 * u), (0.75, 1.0)[i > 0] * r.uniform(0.88, 1.0) * (1 - 0.45 * u) * 0.75))
        s += r.uniform(0.97, 1.03) / (13 + 19 * np.sin(np.pi * min(1.0, u * 1.25 + 0.12)) ** 1.5)
        i += 1
    return faixa(soma(d, *partes), 90, None, 1) * curva(d, (0, 1), (d - 0.12, 1), (d, 0))


# === Pizza e montagem ================================================================================================

def carretilha_corte(r, v):
    # a rodinha anda na tábua por baixo da casca: croc-croc miúdo, cada vez mais cheio, e o toque no fim
    d = (0.30, 0.27, 0.32)[v]
    e = curva(d, (0, 0.15), (d * 0.25, 0.8), (d * 0.75, 1), (d, 0))
    croc = faixa(graos(r, d, 520, 900, 4800, 0.007, 0.9, e), None, 6500, 2)
    rola = ruido(r, d, 180, 750, 1) * e * (0.7 + 0.5 * np.abs(ruido(r, d, None, 60, 1)) * 4)
    disco = corpo(r, 0.12, [1450, 2480, 3900], [1, 0.5, 0.25], [0.06, 0.04, 0.02], 0.0003)
    return soma(0.37, (0, croc, 1.0), (0, rola, 0.45), (0, disco, 0.07), (d - 0.03, tabua(r, r.uniform(200, 240), 0.1, 0.05), 0.5))


def pizza_separa(r, v):
    # a fatia desgruda: casca estala e o queijo solta
    d = 0.13
    estala = faixa(graos(r, d, 420, 900, 3800, 0.008, 0.8, curva(d, (0, 1), (0.03, 0.8), (d, 0))), None, 6000, 2)
    queijo = _rangido(r, 0.09, 260 + 30 * v, 420) * 0.35 + ruido(r, 0.12, 350, 1500, 1) * curva(0.12, (0, 0), (0.05, 1), (0.12, 0))
    return soma(0.21, (0, estala, 1.0), (0, baque(r, 190, 0.08, 0.035), 0.4), (0.04, queijo, 0.6), (0.13, tabua(r, 260, 0.07, 0.035, 0.001), 0.35))


def encaixe_perfeito(r, v):
    # "plim": pão macio pousa e a barra de metal responde numa quinta quente (dó-sol), com madeira embaixo
    macio = baque(r, 175, 0.1, 0.045) + ruido(r, 0.1, 350, 1500, 1) * queda(0.1, 0.03, 0.003) * 0.4
    return soma(0.37, (0, macio, 0.4), (0.0, nota(r, DO["C5"], 0.36, 0.34, "madeira"), 0.55),
                (0.008, nota(r, DO["C6"], 0.35, 0.36), 0.55), (0.06, nota(r, DO["G5"] * 2, 0.31, 0.32), 0.5))


def encaixe_bom(r, v):
    # um toque só de madeira, satisfeito, sem brilho: o "plim" fica guardado pro perfeito
    macio = baque(r, 170, 0.1, 0.045) + ruido(r, 0.1, 350, 1500, 1) * queda(0.1, 0.03, 0.003) * 0.4
    return soma(0.21, (0, macio, 0.5), (0.005, nota(r, DO["G5"], 0.2, 0.17, "madeira"), 0.8))


def encaixe_torto(r, v):
    # "plof": almofada que afunda e balança duas vezes; engraçado e fofo, nada de buzina
    d = 0.25
    t = tempo(d)
    ft = 175 + 190 * np.exp(-t * 26) + 26 * np.sin(2 * np.pi * 15 * t) * np.minimum(1, t / 0.05)
    fase = 2 * np.pi * np.cumsum(ft) / SR
    plof = (np.sin(fase) + 0.35 * np.sin(2 * fase + 0.5) + 0.12 * np.sin(3 * fase)) * queda(d, 0.42, 0.004)
    return soma(d, (0, plof, 0.8), (0, ruido(r, 0.09, 300, 1300, 1) * curva(0.09, (0, 0), (0.012, 1), (0.09, 0)), 1.0))


# === Sopa ==============================================================================================================

def sopa_borbulha(r, v):
    # caldo grosso em fogo baixo: "blub" graves e redondos, bolhinhas miúdas por cima e um fio de vapor
    d = 3.0
    n = n_de(d)
    ts = np.cumsum(r.uniform(0.35, 1.8, 21))  # intervalos soltos: bolha com compasso vira tremor
    grandes = [(ts[i] / ts[-1] * d % d, _bolha(r, np.exp(r.uniform(np.log(130), np.log(330))), r.uniform(0.06, 0.11)),
                r.uniform(0.5, 1.0) * 0.32) for i in range(21)]
    medias = [(t, x, g * 0.075) for t, x, g in _anel_bolhas(r, d, 34, 300, 800, (0.025, 0.055), 0.4)]
    return _comeca_quieto(_no_anel(n, grandes + medias) + _anel_ruido(r, d, 200, 700) * 0.09 + _anel_ruido(r, d, 1200, 3800) * 0.035)


def colher_mexe(r, v):
    # uma volta da colher de pau: o caldo gira e a colher encosta na panela
    d = 0.38
    e = curva(d, (0, 0), (0.14, 1), (0.27, 0.8), (d, 0))
    caldo = ruido(r, d, 220, 1000, 1) * e * 0.7 + _bolhas(r, d, 110, 220, 700, e) * 1.3
    encosta = corpo(r, 0.14, [310, 590, 1020, 1640], [1, 0.7, 0.35, 0.15], [0.07, 0.055, 0.035, 0.02], 0.0009, 0.03)
    return soma(0.4, (0, caldo, 1.0), ((0.2, 0.05, 0.24)[v], encosta, (0.4, 0.32, 0.45)[v]))


def ingrediente_agua(r, v):
    # "plop": a coisa entra, o buraco fecha (tom sobe) e volta uma gotinha
    n = n_de(0.13)
    u = np.linspace(0, 1, n)
    f = (270, 310, 240)[v] * r.uniform(0.96, 1.04) * (1 + 1.25 * u ** 1.6)
    plop = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.minimum(1, u / 0.06) * np.exp(-3.2 * u) * (1 - u) ** 0.5
    entra = ruido(r, 0.07, 450, 2600, 1) * queda(0.07, 0.045, 0.002)
    gotas = [(0.15 + r.uniform(0, 0.05) + 0.055 * i, _bolha(r, r.uniform(650, 1050), 0.035), g) for i, g in enumerate((0.3, 0.17))]
    e = curva(0.25, (0, 0), (0.05, 1), (0.25, 0))
    return soma(0.35, (0, entra, 1.5), (0.022, plop, 0.8), (0.03, _bolhas(r, 0.25, 130, 450, 1300, e), 1.7), *gotas)


def concha_serve(r, v):
    # a concha vira e a tigela enche: caldo grosso, o tom sobe conforme sobra menos espaço; última gota no fim
    d = 0.9
    e = curva(d, (0, 0), (0.05, 1), (0.6, 0.85), (0.78, 0.15), (d, 0))
    y = np.zeros(n_de(d))
    for t in np.arange(0, 0.74, 0.0085):
        f = (230 + 420 * (t / 0.74) ** 1.3) * r.uniform(0.84, 1.2)
        b = _bolha(r, f, r.uniform(0.03, 0.06)) * r.lognormal(0, 0.4) * 0.14
        i = n_de(t + r.uniform(0, 0.007)); b = b[: len(y) - i]
        y[i:i + len(b)] += b
    x = ruido(r, d, 350, 2200, 1) * 0.22 * e + y * e
    return x + soma(d, (0, louca(r, 760, 0.2, 0.09, 0.0006), 0.14), (0.79, _bolha(r, 760, 0.05), 0.2))


# === Fogo e tempero ====================================================================================================

def bacon_fritando(r, v):
    # tira fina: chiado mais leve e mais claro que o da carne, com estalinhos de gordura bem espalhados
    d = 2.5
    n = n_de(d)
    miudos = []
    for i in range(int(60 * d)):
        q = r.uniform(0.004, 0.011)
        f = np.exp(r.uniform(np.log(1500), np.log(6200)))
        t = tempo(q * 1.6)
        g = (np.sin(2 * np.pi * f * t + r.uniform(0, 6.28)) + r.standard_normal(len(t))) * 0.5 * 10 ** (-3 * t / q) * np.minimum(1, t / 0.0003)
        miudos.append((r.uniform(0, d), g, min(r.lognormal(0, 0.9), 4.5) * 0.17))
    chia = _anel_ruido(r, d, 2200, 6500, 2) * 0.27 + _anel_ruido(r, d, 500, 1500) * 0.07
    return _comeca_quieto(chia + _no_anel(n, miudos))


def tira_no_ponto(r, v):
    # tacinha de cristal: uma nota aguda e o eco dela, curtinhos
    return soma(0.27, (0, nota(r, DO["E6"], 0.26, 0.24), 0.8), (0.055, nota(r, DO["G6"], 0.2, 0.22), 0.5))


def sal_polvilha(r, v):
    # duas sacudidinhas de dedos: grão fino caindo
    d = 0.11
    partes = []
    for t, g in ((0.0, 1.0), (0.115 + 0.01 * v, 0.75)):
        e = curva(d, (0, 0), (0.025, 1), (d, 0))
        partes.append((t, graos(r, d, 900, 3200, 8200, 0.0035, 0.5, e) + ruido(r, d, 3000, 8000, 1) * e * 0.18, g))
    return faixa(soma(0.25, *partes), None, 9500, 2)


def sacode_tigela(r, v):
    # asinhas pulando na tigela de inox: três baques molhados, o metal soa abafado pela comida
    partes = []
    for t, g in zip(np.cumsum([0, r.uniform(0.045, 0.065), r.uniform(0.05, 0.07)]), (1.0, 0.65, 0.8)):
        inox = corpo(r, 0.16, [f * r.uniform(0.98, 1.02) for f in (520, 905, 1470, 2280, 3300)], [1, 0.8, 0.5, 0.28, 0.12],
                     [0.10, 0.08, 0.055, 0.035, 0.02], 0.0004, 0.02)
        carne = baque(r, r.uniform(145, 185), 0.16, 0.05, 0.4) + ruido(r, 0.16, 400, 2000, 1) * queda(0.16, 0.045, 0.003) * 0.7
        partes.append((t, inox * 1.0 + carne * 0.65, g * r.uniform(0.85, 1.0)))
    molho = _bolhas(r, 0.2, 90, 350, 1000, curva(0.2, (0, 0.3), (0.08, 1), (0.2, 0)))
    return soma(0.31, *partes, (0.06, molho, 0.8))


def bisnaga_aperta(r, v):
    # o plástico cede e o molho sai num fio: "fssh" molhado e baixinho
    d = 0.36
    e = curva(d, (0, 0), (0.07, 1), (0.25, 0.75), (d, 0))
    fio = (ruido(r, d, 480, 1900, 1) * 0.8 + ruido(r, d, 1800, 4200, 1) * 0.16) * (0.75 + 0.9 * np.abs(ruido(r, d, None, 70, 1)))
    plastico = corpo(r, 0.05, [540 + 40 * v, 980, 1700], [1, 0.6, 0.3], [0.022, 0.016, 0.01], 0.0008, 0.03)
    return soma(0.41, (0, plastico, 0.3), (0.015, fio * e + _bolhas(r, d, 100, 420, 1100, e) * 0.8, 1.0), (0.37, plastico, 0.12))


def colherada_prato(r, v):
    # a colher vira, a comida pousa ("pof" de arroz e feijão) e o metal encosta na louça
    pof = baque(r, r.uniform(140, 170), 0.12, 0.06, 0.4) + ruido(r, 0.12, 300, 1700, 1) * queda(0.12, 0.055, 0.004) * 1.4
    toque = louca(r, r.uniform(980, 1120), 0.12, 0.08, 0.0003) + corpo(r, 0.12, [2350, 3700], [0.4, 0.2], [0.04, 0.025], 0.0002)
    return soma(0.21, (0, pof, 1.0), (0.055 + 0.012 * v, toque, 0.27))


# === Cozinhas do Mundo ===================================================================================================

def espalha_arroz(r, v):
    # dedos úmidos apertando arroz na alga: três toquinhos grudentos, com a tábua por baixo
    partes = []
    for t, g in zip(np.cumsum([0, r.uniform(0.09, 0.12), r.uniform(0.09, 0.12)]), (1.0, 0.8, 0.65)):
        d = 0.085
        e = curva(d, (0, 0), (0.018, 1), (d, 0))
        gruda = ruido(r, d, 380, 1900, 1) * e + graos(r, d, 420, 700, 2600, 0.008, 0.5, e) * 0.7
        partes += [(t, gruda, g), (t + 0.006, baque(r, r.uniform(150, 180), 0.09, 0.045, 0.3), 0.42 * g), (t + 0.008, tabua(r, 310, 0.08, 0.03, 0.0016), 0.16 * g)]
    return faixa(soma(0.36, *partes), None, 5200, 1)


def espalha_goma(r, v):
    # goma seca caindo e sendo puxada na chapa morna: areia fininha em duas passadas e um chiadinho no fundo
    d = 0.46
    e = curva(d, (0, 0), (0.07, 1), (0.19, 0.35), (0.28, 0.85), (d, 0))
    areia = graos(r, d, 1100, 1700, 5200, 0.004, 0.45, e) + ruido(r, d, 900, 4200, 1) * e * 0.55
    morna = _fritura(r, d, 25, curva(d, (0, 0), (0.12, 1), (d, 0)), 0.8)
    return faixa(soma(d, (0, areia, 0.9), (0, morna, 0.22)), None, 7000, 1)


def espalha_crepe(r, v):
    # massa líquida e o rodinho de madeira dando a volta: molhado, redondo, a chapa responde baixinho
    d = 0.56
    e = curva(d, (0, 0), (0.12, 1), (0.36, 0.8), (d, 0))
    gira = 1 + 0.3 * np.sin(2 * np.pi * tempo(d) / 0.33 + v)
    massa = ruido(r, d, 260, 1300, 1) * e * gira + _bolhas(r, d, 70, 240, 700, e) * 0.7
    chia = _fritura(r, d, 40, curva(d, (0, 0), (0.2, 1), (d, 0)), 0.85)
    return soma(d, (0, massa, 1.0), (0, chia, 0.24), (0.01, tabua(r, 340, 0.1, 0.045, 0.0016), 0.28))


def esteira(r, v):
    # varetas de bambu rolando umas nas outras: toque-toque miúdo que acelera, e o aperto no fim
    partes, t, passo = [], 0.0, 0.052
    while t < 0.36:
        f = r.uniform(780, 1250)
        partes.append((t, corpo(r, 0.07, [f, f * 1.9, f * 3.1], [1, 0.45, 0.18], [0.028, 0.018, 0.01], 0.0005, 0.03), r.uniform(0.45, 0.8) * (0.6 + t)))
        t += passo * r.uniform(0.85, 1.15); passo *= 0.94
    d = 0.4
    pano = ruido(r, d, 500, 2200, 1) * curva(d, (0, 0), (0.15, 0.8), (0.32, 1), (d, 0))
    return soma(0.5, *partes, (0, pano, 0.3), (0.37, baque(r, 165, 0.12, 0.05) + tabua(r, 420, 0.12, 0.04, 0.0014) * 0.4, 0.55))


def molda_massa(r, v):
    # duas apertadas de massa macia na palma da mão
    partes = []
    for t, g in ((0, 1.0), (r.uniform(0.15, 0.18), 0.75)):
        d = 0.13
        e = curva(d, (0, 0), (0.045, 1), (d, 0))
        fofo = ruido(r, d, 220, 1100, 1) * e + graos(r, d, 130, 420, 1500, 0.010, 0.5, e) * 0.5
        partes += [(t, fofo, g), (t + 0.012, baque(r, r.uniform(120, 145), 0.12, 0.07, 0.35), 0.5 * g)]
    return soma(0.34, *partes)


def empana(r, v):
    # a peça rola na farinha de rosca: farelo seco e três batidinhas fofas
    d = 0.42
    e = curva(d, (0, 0.2), (0.06, 1), (0.13, 0.45), (0.2, 1), (0.28, 0.45), (0.33, 0.8), (d, 0))
    farelo = graos(r, d, 950, 1300, 4600, 0.0045, 0.55, e) + ruido(r, d, 800, 3600, 1) * e * 0.35
    toques = [(t, baque(r, r.uniform(150, 185), 0.09, 0.045), g) for t, g in ((0.02, 0.45), (0.165, 0.38), (0.30, 0.28))]
    return faixa(soma(0.45, (0, farelo, 1.0), *toques), None, 7000, 1)


def wok_chia(r, v):
    # fogo alto: a comida bate no ferro e sobe um "tsshhh" cheio, que assenta depressa
    d = (1.0, 0.92, 1.08)[v]
    e = curva(d, (0, 0), (0.03, 1), (0.22, 0.75), (0.55, 0.4), (d, 0))
    ferro = corpo(r, 0.3, [340, 610, 985, 1520], [1, 0.7, 0.4, 0.2], [0.14, 0.10, 0.07, 0.04], 0.0008, 0.03)
    ronco = ruido(r, d, 160, 520, 1) * curva(d, (0, 0), (0.12, 1), (d, 0))
    return soma(d, (0, _fritura(r, d, 210, e, 0.85), 1.0), (0, ronco, 0.35), (0, ferro, 0.22), (0, baque(r, 125, 0.14, 0.06), 0.35))


def wok_salto(r, v):
    # o wok empurra e puxa na grelha, a comida voa e cai em cacho com um chiado curto
    d = 0.16
    raspa = ruido(r, d, 700, 2600, 1) * curva(d, (0, 0), (0.09, 1), (d, 0)) + \
        corpo(r, d, [420, 760, 1240, 1900], [0.6, 0.5, 0.3, 0.12], [0.08, 0.06, 0.04, 0.025], 0.0007, 0.03) * 0.5
    ar = _sopro(r, 0.2, 380, 900)
    cai = [(t, baque(r, r.uniform(150, 210), 0.12, 0.05, 0.4) + corpo(r, 0.12, [f * r.uniform(0.97, 1.03) for f in (380, 690, 1120)], [0.5, 0.35, 0.15], [0.07, 0.05, 0.03], 0.0009), g)
           for t, g in zip(0.30 + np.cumsum([0, r.uniform(0.02, 0.035), r.uniform(0.025, 0.04), r.uniform(0.03, 0.045)]), (0.9, 0.55, 0.7, 0.4))]
    chia = _fritura(r, 0.42, 190, curva(0.42, (0, 0), (0.03, 1), (0.42, 0)), 0.85)
    return soma(0.76, (0, raspa, 0.7), (0.1, ar, 0.35), *cai, (0.32, chia, 0.6))


def escorre_massa(r, v):
    # o cesto sai da água: a cortina cai forte, afina e sobram gotas; uma sacudidinha no arame
    d = 1.05
    e = curva(d, (0, 0), (0.06, 1), (0.3, 0.6), (0.62, 0.14), (d, 0))
    agua = ruido(r, d, 480, 3800, 1) * 0.42 * e + _bolhas(r, d, 210, 380, 1500, e) * 1.2
    gotas = [(t, _bolha(r, r.uniform(620, 1150), 0.04), g) for t, g in zip(0.60 + np.cumsum(r.uniform(0.04, 0.11, 5)), (0.26, 0.2, 0.17, 0.12, 0.09))]
    arame = [(t, corpo(r, 0.08, [1250, 2080, 3150], [1, 0.5, 0.2], [0.03, 0.022, 0.014], 0.0005, 0.04), g) for t, g in ((0.40 + 0.03 * v, 0.13), (0.50 + 0.03 * v, 0.10))]
    return soma(d, (0, agua, 1.0), *gotas, *arame)


def tampa_panela(r, v):
    # a tampa de metal pousa na panela: um toque cheio, dois quiques miúdos na borda e o abafado do ar preso
    def toque(g):
        return corpo(r, 0.34, [f * r.uniform(0.98, 1.02) for f in (465, 830, 1370, 2050)], [1, 0.6, 0.3, 0.1], [0.13, 0.09, 0.055, 0.03], 0.0009, 0.03) * g
    quica = [(t, toque(1.0), g) for t, g in ((0.085, 0.4), (0.14, 0.2), (0.175, 0.1))]
    ar = ruido(r, 0.2, 200, 750, 1) * curva(0.2, (0, 0), (0.02, 1), (0.2, 0))
    return soma(0.55, (0, toque(1.0), 0.8), (0, baque(r, 140, 0.14, 0.06), 0.55), (0.0, ar, 0.3), *quica)


def rala_queijo(r, v):
    # duas passadas: o queijo pula de dente em dente e a chapinha do ralador canta abafada
    partes = []
    for t0, dur, g in ((0.0, 0.17, 1.0), (0.225, 0.15, 0.8)):
        t = 0.0
        while t < dur:
            u = t / dur
            dente = corpo(r, 0.035, [f * r.uniform(0.95, 1.05) for f in (720, 1310, 2240)], [1, 0.6, 0.25], [0.016, 0.011, 0.007], 0.0007, 0.03) + \
                ruido(r, 0.035, 700, 3200, 1) * queda(0.035, 0.012, 0.001) * 0.9
            partes.append((t0 + t, dente, g * r.uniform(0.5, 1.0) * np.sin(np.pi * (0.12 + 0.8 * u))))
            t += r.uniform(0.010, 0.0145)
        partes.append((t0, ruido(r, dur, 420, 1700, 1) * curva(dur, (0, 0), (dur * 0.5, 1), (dur, 0)), 0.5 * g))
    return faixa(soma(0.42, *partes), None, 6500, 1)


def macarico(r, v):
    # jato de gás: sopro cheio e parado. Entra e sai em 70 ms na medida de cruzar com o próximo (repetir a cada 0,48 s)
    d, w = 0.55, n_de(0.07)
    x = ruido(r, d, 380, 2300, 1) + ruido(r, d, 140, 480, 1) * 0.55 + ruido(r, d, 2300, 5200, 1) * 0.22
    x *= 1 + 0.10 * np.interp(tempo(d), np.linspace(0, d, 24), r.uniform(-1, 1, 24))      # tremor leve de chama
    e = np.ones(len(x)); e[:w] = np.sin(np.linspace(0, np.pi / 2, w)); e[-w:] = np.cos(np.linspace(0, np.pi / 2, w))
    return x * e


def caramelo_quebra(r, v):
    # a colher bate e a casquinha de açúcar racha: "crec" fino, dois estilhaços e o ramequim embaixo
    d = 0.07
    racha = graos(r, d, 750, 1500, 5200, 0.006, 0.9, curva(d, (0, 1), (0.02, 0.7), (d, 0)))
    placa = corpo(r, 0.12, [f * r.uniform(0.96, 1.04) for f in (1480, 2390, 3700)], [1, 0.6, 0.3], [0.035, 0.024, 0.015], 0.0003, 0.03)
    lascas = [(0.05 + r.uniform(0, 0.02) + 0.045 * i, corpo(r, 0.06, [f, f * 1.7], [1, 0.4], [0.02, 0.012], 0.0003), g)
              for i, (f, g) in enumerate(((r.uniform(1900, 2500), 0.28), (r.uniform(2300, 3000), 0.18)))]
    return faixa(soma(0.3, (0, racha, 1.0), (0, placa, 0.45), *lascas, (0.004, louca(r, 720, 0.26, 0.10, 0.0006), 0.22),
                      (0.004, baque(r, 190, 0.08, 0.035), 0.35)), None, 8000, 1)


def dobra_massa(r, v):
    # a massa levanta, vira no ar e pousa em cima dela mesma: paninho e um "pof" fofo
    d = 0.17
    vira = ruido(r, d, 420, 2000, 1) * curva(d, (0, 0), (0.1, 1), (d, 0.15))
    pousa = baque(r, r.uniform(125, 150), 0.15, 0.075, 0.35)
    fofo = ruido(r, 0.12, 280, 1500, 1) * queda(0.12, 0.06, 0.005)
    return soma(0.36, (0, vira, 0.55), (0.15, pousa, 0.8), (0.15, fofo, 0.9))


# === Obra: madeira afinada, da família do pop_ui ==========================================================================

def obra_confirma(r, v):
    # encaixou no lugar: batidinha e duas notas de madeira subindo (sol-dó)
    return soma(0.27, (0, baque(r, 150, 0.1, 0.05), 0.4), (0, nota(r, DO["G4"] * 1.0, 0.2, 0.15, "madeira"), 0.75),
                (0.075, nota(r, DO["C5"], 0.19, 0.2, "madeira"), 1.0), (0.075, nota(r, DO["C6"], 0.15, 0.12), 0.12))


def obra_cancela(r, v):
    # o mesmo gesto ao contrário: duas notas curtas descendo (ré-lá), mais fracas
    return soma(0.2, (0, nota(r, DO["D5"], 0.12, 0.09, "madeira"), 0.8), (0.065, nota(r, DO["A4"], 0.135, 0.12, "madeira"), 0.9))


def moveis_ocupado(r, v):
    # "não dá agora": dois toques iguais, grossos e abafados, como bater de leve em madeira cheia
    toque = nota(r, DO["E4"], 0.1, 0.07, "madeira") + tabua(r, 210, 0.1, 0.045, 0.0018) * 0.5
    return faixa(soma(0.2, (0, toque, 0.85), (0.09, toque, 1.0)), None, 1800, 1)


# === Gravações que ficam: só mixagem e emenda =========================================================================

def original(caminho):
    """Som da versão anterior (originais/ ou o .b64 em assets_binarios/), pra não perder o que já era bom."""
    aqui = RAIZ / "fontes_audio" / "originais" / pathlib.Path(caminho).name
    dados = aqui.read_bytes() if aqui.exists() else \
        base64.b64decode((RAIZ / "assets_binarios" / (caminho + ".b64")).read_bytes())
    p = subprocess.run(["ffmpeg", "-v", "error", "-i", "-", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], input=dados, capture_output=True)
    return np.frombuffer(p.stdout, np.float32).astype(float)


def carne_chapa(r, v):
    """O chiado que o Diego gosta. Mesmo som: pedaços do original costurados em cruzado num anel de 8 s,
    então some a emenda de 2,5 em 2,5 s e o ouvido não decora a repetição."""
    x = original("assets/audio/sfx/carne_chapa.wav")
    n, bloco = n_de(8.0), n_de(1.0)
    janela = np.sqrt(np.hanning(bloco))  # potência constante: ruído costurado não oscila
    out = np.zeros(n)
    for i in range(0, n, bloco // 2):
        j = int(r.integers(n_de(0.05), len(x) - bloco - n_de(0.05)))
        np.add.at(out, (np.arange(bloco) + i) % n, x[j:j + bloco] * janela)
    return out


def _so_mixagem(caminho):
    return lambda r, v: original(caminho)


# nome: (função, variações, volume alvo, é laço)
SONS = {
    "sino_entrada": (sino_entrada, 3, -20, False),
    "cliente_saindo": (cliente_saindo, 2, -20, False),
    "sino_bancada": (sino_bancada, 1, -18, False),
    "anotar": (anotar, 3, -19, False),
    "apito_pronto": (apito_pronto, 1, -18, False),
    "erro_pedido": (erro_pedido, 1, -18, False),
    "pop_ui": (pop_ui, 3, -20, False),
    "moedas": (moedas, 3, -19, False),
    "caixa_registradora": (caixa_registradora, 1, -17, False),
    "caixa_dinheiro": (caixa_dinheiro, 1, -18, False),
    "passos": (passos, 5, -20, False),
    "pegar": (pegar, 3, -19, False),
    "repor": (repor, 3, -19, False),
    "faca_corte_unico": (faca_corte_unico, 4, -18, False),
    "faca_cortando": (faca_cortando, 3, -18, False),
    "cortar": (cortar, 3, -18, False),
    "ingrediente_prato": (ingrediente_prato, 4, -19, False),
    "prato_colocado": (prato_colocado, 3, -18, False),
    "pratos_louca": (pratos_louca, 3, -19, False),
    "lixo": (lixo, 3, -18, False),
    "embrulhar_som": (embrulhar_som, 3, -18, False),
    "cadeira_arrastando": (cadeira_arrastando, 3, -20, False),
    "vassoura": (vassoura, 3, -19, False),
    "vassoura_lancou": (vassoura_lancou, 2, -17, False),
    "esfregar": (esfregar, 3, -19, False),
    "limpou": (limpou, 2, -20, False),
    "teia": (teia, 2, -20, False),
    "interruptor": (interruptor, 1, -22, False),
    "lampada_acende": (lampada_acende, 1, -25, False),  # de propósito abaixo da faixa: é detalhe, não aviso
    "camera_troca": (camera_troca, 1, -20, False),
    "whoosh": (whoosh, 3, -20, False),
    "geladeira_abrindo": (geladeira_abrindo, 2, -18, False),
    "porta_enrolar": (porta_enrolar, 1, -17, False),
    "spray": (spray, 3, -20, False),
    "caixa_batendo": (caixa_batendo, 3, -18, False),
    "puf": (puf, 1, -18, False),
    "mapa_abrir": (mapa_abrir, 1, -19, False),
    "chapa_chiando": (chapa_chiando, 3, -18, False),
    "virar_carne_som": (virar_carne_som, 2, -18, False),
    "fritadeira": (fritadeira, 2, -18, False),
    "agua_pia": (agua_pia, 2, -19, False),
    "servir_bebida": (servir_bebida, 2, -20, False),
    "liquidificador": (liquidificador, 1, -20, False),
    "comendo": (comendo, 3, -20, False),
    "mordida_crocante": (mordida_crocante, 4, -19, False),
    "bebendo": (bebendo, 2, -20, False),
    "canudo_final": (canudo_final, 2, -20, False),
    "resmungo_grave": (_conversa(112, 0.95), 3, -19, False),
    "resmungo_medio": (_conversa(150, 1.03), 3, -19, False),
    "resmungo_agudo": (_conversa(215, 1.15), 3, -19, False),
    "resmungo_feliz": (resmungo_feliz, 3, -18, False),
    "resmungo_bravo": (resmungo_bravo, 3, -18, False),
    "resmungo_surpreso": (resmungo_surpreso, 3, -18, False),
    "brilho": (brilho, 1, -20, False),
    "estrela_charme": (estrela_charme, 1, -18, False),
    "medalha": (medalha, 1, -17, False),
    "contratou": (contratou, 1, -17, False),
    "nivel_subiu": (nivel_subiu, 1, -16, False),
    "comemoracao": (comemoracao, 1, -16, False),
    "transicao_dia": (transicao_dia, 1, -18, False),
    "pedido_entregue": (pedido_entregue, 2, -18, False),
    "pc_liga": (pc_liga, 1, -19, False),
    "pc_desliga": (pc_desliga, 1, -19, False),
    "motor": (motor, 1, -20, True),
    "moto_chegando": (moto_chegando, 1, -18, False),
    "moto_saindo": (moto_saindo, 1, -18, False),
    "buzina": (buzina, 1, -18, False),
    "latido": (latido, 3, -20, False), "miado": (miado, 2, -22, False), "porta_carro": (porta_carro, 2, -22, False),
    "carne_chapa": (carne_chapa, 1, -19, True),
    "apito_fiscal": (_so_mixagem("assets/audio/sfx/apito_fiscal.mp3"), 1, -18, False),
    "sino_moto": (_so_mixagem("assets/audio/sfx/sino_moto.mp3"), 1, -18, False),
    "moto_motor": (moto_motor, 1, -22, True),
    "moto_lenta": (moto_lenta, 1, -23, True),
    "moto_vento": (moto_vento, 1, -26, True),
    "moto_freada": (moto_freada, 1, -20, False),
    "moto_ligar": (moto_ligar, 1, -19, False),
    "carretilha_corte": (carretilha_corte, 3, -19, False),
    "pizza_separa": (pizza_separa, 2, -20, False),
    "encaixe_perfeito": (encaixe_perfeito, 1, -18, False),
    "encaixe_bom": (encaixe_bom, 1, -20, False),
    "encaixe_torto": (encaixe_torto, 1, -20, False),
    "sopa_borbulha": (sopa_borbulha, 1, -23, True),
    "colher_mexe": (colher_mexe, 3, -21, False),
    "ingrediente_agua": (ingrediente_agua, 3, -19, False),
    "concha_serve": (concha_serve, 1, -20, False),
    "bacon_fritando": (bacon_fritando, 1, -21, True),
    "tira_no_ponto": (tira_no_ponto, 1, -20, False),
    "sal_polvilha": (sal_polvilha, 3, -23, False),
    "sacode_tigela": (sacode_tigela, 3, -19, False),
    "bisnaga_aperta": (bisnaga_aperta, 2, -23, False),
    "colherada_prato": (colherada_prato, 3, -20, False),
    "espalha_arroz": (espalha_arroz, 3, -20, False),
    "espalha_goma": (espalha_goma, 3, -21, False),
    "espalha_crepe": (espalha_crepe, 3, -20, False),
    "esteira": (esteira, 3, -20, False),
    "molda_massa": (molda_massa, 3, -20, False),
    "empana": (empana, 3, -20, False),
    "wok_chia": (wok_chia, 3, -18, False),
    "wok_salto": (wok_salto, 3, -18, False),
    "escorre_massa": (escorre_massa, 2, -20, False),
    "tampa_panela": (tampa_panela, 3, -20, False),
    "rala_queijo": (rala_queijo, 3, -20, False),
    "macarico": (macarico, 3, -21, False),
    "caramelo_quebra": (caramelo_quebra, 3, -19, False),
    "dobra_massa": (dobra_massa, 3, -20, False),
    "obra_confirma": (obra_confirma, 1, -19, False),
    "obra_cancela": (obra_cancela, 1, -21, False),
    "moveis_ocupado": (moveis_ocupado, 1, -21, False),
}
VOZES = ["bia", "bruno", "cabo_nunes", "enzo", "gabi", "seu_otavio"]
