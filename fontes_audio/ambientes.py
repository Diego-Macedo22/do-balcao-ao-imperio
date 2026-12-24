"""Ambientes em laço: salão conversando (2 densidades), rua de dia e rua de noite.
Tudo é escrito num anel (o que passa do fim continua no começo), então o laço não tem emenda."""
import numpy as np
from sintese import *

DUR = 26.0


def _no_anel(out, i, x, g=1.0):
    np.add.at(out, (np.arange(len(x)) + int(i)) % len(out), x * g)


def _frase(r, base, trato):
    """Uma frase de mentira: sílabas de tamanho sorteado, entonação que desce, sem palavra nenhuma."""
    sil = int(r.integers(4, 13))
    f0, env, forma, chiado, t = [], [], [], [], 0.0
    alto = r.uniform(1.0, 1.18)
    for s in range(sil):
        d = r.uniform(0.09, 0.21) * (1.6 if s == sil - 1 else 1.0)
        n = n_de(d)
        u = np.linspace(0, 1, n)
        alvo = base * alto * (1.12 - 0.24 * s / sil) * 2 ** (r.normal(0, 1.6) / 12)
        f0.append(np.linspace(f0[-1][-1] if f0 else alvo, alvo, n))
        forte = r.uniform(0.45, 1.0)
        env.append(forte * np.sin(np.pi * np.clip(u * 0.94 + 0.03, 0, 1)) ** r.uniform(0.35, 0.8))
        forma.append((t + d * 0.45, r.choice(list("aeiouaeoam"))))
        if r.random() < 0.3:
            chiado.append((t, r.uniform(0.04, 0.09)))
        t += d
        if r.random() < 0.18:  # pausinha de consoante
            p = n_de(r.uniform(0.03, 0.09))
            f0.append(np.full(p, alvo)); env.append(np.zeros(p)); t += p / SR
    f0, env = np.concatenate(f0), np.concatenate(env)
    f0 = faixa(np.pad(f0, 3000, "edge"), None, 9, 1)[3000:-3000]
    env = faixa(np.pad(env, 3000), None, 30, 1)[3000:-3000].clip(0)
    x = voz(r, f0, forma, env, 0.05, trato, 5200)
    for t0, d in chiado:
        c = ruido(r, d, 2800, 6500) * np.hanning(n_de(d)) * 0.09
        i = n_de(t0); c = c[: max(0, len(x) - i)]
        x[i:i + len(c)] += c
    return x


def _talher(r):
    """Garfo no prato, copo na mesa, prato no prato: curto e longe."""
    k = r.random()
    if k < 0.55:
        x = soma(0.5, *[(t, corpo(r, 0.3, [f * b for b in BARRA[:3]], [1, 0.5, 0.2], [0.16, 0.08, 0.05], 0.0001)
                         + louca(r, r.uniform(900, 1300), 0.3, 0.12) * 0.7, g)
                        for t, f, g in zip(np.cumsum(r.uniform(0.0, 0.13, int(r.integers(1, 4)))),
                                           r.uniform(1500, 2600, 3), (1, 0.6, 0.4))])
    elif k < 0.8:
        x = tabua(r, r.uniform(210, 300), 0.4, 0.09) + louca(r, r.uniform(1500, 2000), 0.4, 0.14) * 0.4
    else:
        x = louca(r, r.uniform(620, 900), 0.5, 0.25) + soma(0.5, (r.uniform(0.05, 0.1), louca(r, r.uniform(700, 950), 0.3, 0.2), 0.5))
    return x


def salao(nome, conversas, fala, talheres, fundo):
    r = rng(nome)
    n = n_de(DUR)
    vozes, coisas = np.zeros(n), np.zeros(n)
    for v in range(conversas):
        homem = v % 2 == 0
        base = r.uniform(95, 138) if homem else r.uniform(172, 235)
        trato = r.uniform(0.95, 1.05) if homem else r.uniform(1.12, 1.22)
        longe = r.uniform(0, 1)
        faixa_v = np.zeros(n)
        t = r.uniform(0, DUR)
        fim = t + DUR
        while t < fim - 1.2:
            x = _frase(r, base, trato)
            for _ in range(6):  # a última frase tem que caber no que sobra: não deixa buraco no laço
                if t + len(x) / SR <= fim:
                    break
                x = _frase(r, base, trato)
            if t + len(x) / SR > fim:
                break
            _no_anel(faixa_v, n_de(t), x, r.uniform(0.6, 1.0))
            t += len(x) / SR + r.exponential(1.0) * (1 - fala) / fala * 1.6 + 0.12
        faixa_v = laco_faixa(faixa_v, 140, 3800 - 1900 * longe, 1)
        vozes += faixa_v / (np.sqrt((faixa_v ** 2).mean()) + 1e-9) * (1.0 - 0.5 * longe) * 0.1
    vozes = sala(r, vozes, 0.65, 0.5, True, 3200)
    for t in np.sort(r.uniform(0, DUR, talheres)):
        _no_anel(coisas, n_de(t), _talher(r), r.uniform(0.3, 0.9) * 0.22)
    coisas = sala(r, laco_faixa(coisas, 250, 4200, 1), 0.6, 0.45, True, 4000)
    # o ar do salão: ruído grave e parado (exaustor, geladeira), pra nunca cair em silêncio total
    ar = np.fft.irfft(np.fft.rfft(r.standard_normal(n)) / np.maximum(1, np.sqrt(np.fft.rfftfreq(n, 1 / SR) / 60)), n)
    ar = laco_faixa(ar, 70, 900, 1)
    ar *= fundo / np.sqrt((ar ** 2).mean())
    return mestre(vozes + coisas + ar, -30, True)


def _passarinho(r, tipo):
    """Pio com fase acumulada; cada espécie tem o seu desenho."""
    notas = []
    if tipo == 0:    # bem-te-vi: três notas
        notas = [(2500, 2900, 0.13), (3100, 2700, 0.10), (2400, 3000, 0.22)]
    elif tipo == 1:  # pardal: pios curtos repetidos
        notas = [(3900 + r.uniform(-250, 250), 3300, r.uniform(0.05, 0.08)) for _ in range(int(r.integers(2, 6)))]
    else:            # sabiá: assobio redondo
        notas = [(r.choice([1900, 2150, 2400, 2700]), r.choice([1900, 2150, 2400, 2700]), r.uniform(0.12, 0.22)) for _ in range(int(r.integers(3, 6)))]
    partes, t = [], 0.0
    for a, b, d in notas:
        m = n_de(d)
        f = a + (b - a) * np.linspace(0, 1, m) ** 0.8
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.hanning(m) ** 0.7
        partes.append((t, x, r.uniform(0.6, 1)))
        t += d + r.uniform(0.03, 0.09)
    return soma(t + 0.05, *partes)


def _ar_da_rua(r, n, grave):
    X = np.fft.rfft(r.standard_normal(n)) / np.maximum(1, np.fft.rfftfreq(n, 1 / SR) / 90)
    x = laco_faixa(np.fft.irfft(X, n), 60, grave, 1)
    return x / np.sqrt((x ** 2).mean())


def rua_dia():
    r = rng("rua_dia")
    n = n_de(DUR)
    out = np.zeros(n)
    # três cantos de árvore, cada um com o seu passarinho e a sua distância; intervalos sorteados
    for tipo, g, quantos in ((0, 0.055, 4), (1, 0.05, 9), (2, 0.04, 6), (1, 0.02, 8)):
        for t in r.uniform(0, DUR, quantos):
            _no_anel(out, n_de(t), _passarinho(r, tipo), g * r.uniform(0.4, 1.0))
    out = sala(r, laco_faixa(out, 900, 5200, 1), 0.8, 0.4, True, 5000)
    # carro passando longe: sopro grave que cresce e some
    for t, d in ((3.0, 7.0), (15.5, 8.5)):
        m = n_de(d)
        _no_anel(out, n_de(t), ruido(r, d, 90, 420, 1)[:m] * np.hanning(m) ** 1.5, 0.05)
    return mestre(out + _ar_da_rua(r, n, 700) * 0.012, -30, True)


def rua_noite():
    r = rng("rua_noite")
    n = n_de(DUR)
    out = np.zeros(n)
    # grilos: cada um canta em trincas, no seu tom e no seu ritmo, e descansa. Ritmos sem múltiplo comum.
    for f, ritmo, g, dorme in ((4150, 0.61, 0.05, 0.25), (4480, 0.83, 0.03, 0.35), (3820, 1.07, 0.022, 0.45)):
        t = r.uniform(0, 1)
        while t < DUR - 0.5:
            if r.random() > dorme:
                for p in range(3):
                    d = 0.028
                    x = np.sin(2 * np.pi * f * (1 + r.normal(0, 0.002)) * tempo(d)) * np.hanning(n_de(d))
                    _no_anel(out, n_de(t + p * 0.043), x, g * r.uniform(0.6, 1))
            t += ritmo * r.uniform(0.85, 1.2)
    out = sala(r, out, 0.7, 0.45, True, 5000)
    return mestre(out + _ar_da_rua(r, n, 500) * 0.013, -30, True)


AMBIENTES = {
    "salao_leve": lambda: salao("salao_leve", 8, 0.42, 9, 0.022),
    "salao_cheio": lambda: salao("salao_cheio", 15, 0.55, 20, 0.022),
    "rua_dia": rua_dia,
    "rua_noite": rua_noite,
}
