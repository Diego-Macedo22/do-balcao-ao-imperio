"""Peças de síntese do jogo: modos ressonantes, ruído filtrado, grãos, voz sem palavras e medida de volume.
Só numpy/scipy/soundfile. Tudo sai de sementes fixas: rodar de novo dá o mesmo arquivo."""
import os, subprocess, tempfile, zlib
import numpy as np
import scipy.signal as sg
import soundfile as sf

SR = 44100
PICO_MAX = -3.0  # dBFS (DIRECAO_ARTE.md, seção 6)


def rng(nome):
    return np.random.default_rng(zlib.crc32(nome.encode()))


def db(v):
    return 10.0 ** (v / 20.0)


def n_de(s):
    return int(round(s * SR))


def tempo(dur):
    return np.arange(n_de(dur)) / SR


def soma(dur, *partes):
    """Mistura [(instante, som, ganho)] numa faixa de `dur` segundos."""
    out = np.zeros(n_de(dur))
    for t0, x, g in partes:
        i = n_de(t0)
        x = x[: max(0, len(out) - i)]
        out[i:i + len(x)] += x * g
    return out


# --- filtros e ruído ---------------------------------------------------------------------------

def faixa(x, lo=None, hi=None, ordem=2):
    if lo and hi:
        s = sg.butter(ordem, [lo, hi], "band", fs=SR, output="sos")
    elif lo:
        s = sg.butter(ordem, lo, "high", fs=SR, output="sos")
    else:
        s = sg.butter(ordem, hi, "low", fs=SR, output="sos")
    return sg.sosfilt(s, x)


def ruido(r, dur, lo=None, hi=None, ordem=2):
    x = r.standard_normal(n_de(dur) + 2000)
    if lo or hi:
        x = faixa(x, lo, hi, ordem)
    x = x[2000:]
    return x / (np.sqrt((x ** 2).mean()) + 1e-12) * 0.25


def curva(dur, *pontos):
    """Envelope por pontos (segundo, valor), com cantos suaves."""
    t = tempo(dur)
    p, v = zip(*pontos)
    e = np.interp(t, p, v)
    k = n_de(0.004)
    return np.convolve(np.pad(e, k, "edge"), np.hanning(k * 2 + 1) / k, "same")[k:-k][: len(t)]


def queda(dur, t60, ataque=0.001):
    t = tempo(dur)
    return np.minimum(1.0, t / ataque) * 10.0 ** (-3.0 * t / t60)


def graos(r, dur, por_seg, lo, hi, t60=0.012, espalha=0.9, env=None):
    """Estalinhos soltos (gordura, papel, cerdas): instantes de Poisson, força log-normal, cada um com
    a sua cor. `env` (0..1 no tempo) diz onde há mais grãos."""
    n = n_de(dur)
    out = np.zeros(n + n_de(0.08))
    for _ in range(r.poisson(por_seg * dur)):
        i = int(r.integers(0, n))
        if env is not None and r.random() > env[i]:
            continue
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        d = t60 * r.uniform(0.4, 1.8)
        t = tempo(min(0.07, d * 1.2))
        g = np.sin(2 * np.pi * f * t + r.uniform(0, 6.28)) * 0.5 + r.standard_normal(len(t)) * 0.5
        forca = r.lognormal(0, espalha) * (1.0 if env is None else 0.25 + 0.75 * env[i])
        out[i:i + len(t)] += g * 10 ** (-3 * t / d) * min(forca, 4.0) * 0.15
    return out[:n]


# --- corpos que ressoam --------------------------------------------------------------------------

def corpo(r, dur, freqs, amps, t60s, contato=0.0006, solto=0.004):
    """Batida num corpo rígido: cada modo soa na sua frequência e morre no seu tempo. `contato` é quanto dura
    o toque (curto = duro e brilhante; longo = macio, corta o agudo). `solto` desafina um tico cada batida."""
    t = tempo(dur)
    out = np.zeros(len(t))
    for f, a, d in zip(freqs, amps, t60s):
        f = f * (1 + r.uniform(-solto, solto))
        if f > SR * 0.45:
            continue
        maciez = 1.0 / (1.0 + (f * contato * 2.0) ** 2)
        out += a * maciez * np.sin(2 * np.pi * f * t) * 10 ** (-3 * t / d)
    return out * np.minimum(1.0, t / max(contato, 1 / SR))


# razões de parciais: medidas clássicas de cada objeto
SINO = (0.50, 1.0, 1.19, 1.50, 2.0, 2.66, 3.32, 4.18)
BARRA = (1.0, 2.756, 5.404, 8.933)      # barra livre (glockenspiel, talher)
DISCO = (1.0, 1.73, 2.33, 3.91, 4.11)   # moeda, tampa
LOUCA = (1.0, 2.32, 4.25, 6.63, 9.38)   # borda de prato/tigela
TABUA = (1.0, 1.58, 2.41, 3.37, 4.9)


def sino(r, f, dur=1.4, forca=1.0, t60=1.1):
    a = np.array([0.10, 1.0, 0.16, 0.20, 0.52, 0.26, 0.15, 0.07])
    d = t60 * np.array([1.0, 1.0, 0.75, 0.62, 0.55, 0.38, 0.26, 0.18])
    x = corpo(r, dur, [f * k for k in SINO], a, d, 0.00012 / max(forca, 0.3), 0.0)  # sem desafinar entre batidas: senão os toques batem entre si e ondulam
    toque = ruido(r, 0.006, 3000, 9000) * queda(0.006, 0.004) * 0.35
    return (x + soma(dur, (0, toque, 1.0))) * forca


def louca(r, f, dur=0.35, t60=0.22, contato=0.00016):
    return corpo(r, dur, [f * k for k in LOUCA], [1, 0.7, 0.42, 0.22, 0.1],
                 [t60 * k for k in (1, 0.72, 0.5, 0.35, 0.25)], contato, 0.02)


def tabua(r, f, dur=0.2, t60=0.09, contato=0.0007):
    x = corpo(r, dur, [f * k for k in TABUA], [1, 0.75, 0.5, 0.3, 0.18],
              [t60 * k for k in (1.2, 1, 0.75, 0.5, 0.35)], contato, 0.03)
    return x + soma(dur, (0, ruido(r, 0.02, 600, 3500) * queda(0.02, 0.014), 0.5))


def baque(r, f, dur=0.25, t60=0.12, cai=0.25):
    """Pancada surda: o tom cai um pouco enquanto some (fase somada, nunca sin(f(t)*t))."""
    t = tempo(dur)
    ft = f * (1 + cai * np.exp(-t * 45))
    return np.sin(2 * np.pi * np.cumsum(ft) / SR) * queda(dur, t60, 0.0025)


def moeda(r, f, dur=0.35, t60=0.2):
    return corpo(r, dur, [f * k for k in DISCO], [1, 0.8, 0.5, 0.3, 0.2],
                 [t60 * k for k in (1, 0.8, 0.6, 0.4, 0.3)], 0.00005, 0.012)


def nota(r, f, dur=1.0, t60=0.8, tipo="metal"):
    """O instrumento da casa pra tudo que é musical: barra de metal macia (metal) ou de madeira (madeira)."""
    if tipo == "metal":
        x = corpo(r, dur, [f, f * 2, f * 2.756, f * 5.404], [1, 0.10, 0.24, 0.08],
                  [t60, t60 * 0.6, t60 * 0.34, t60 * 0.14], 0.00022, 0.0)
        return x + soma(dur, (0, tabua(r, 900, 0.05, 0.02), 0.10))
    x = corpo(r, dur, [f, f * 3.93, f * 9.2], [1, 0.22, 0.06], [t60, t60 * 0.3, t60 * 0.12], 0.0006, 0.0)
    return x + soma(dur, (0, tabua(r, 420, 0.06, 0.03), 0.14))


# tudo que é musical fica em dó maior pentatônico
DO = {"C4": 261.63, "D4": 293.66, "E4": 329.63, "G4": 392.0, "A4": 440.0, "C5": 523.25, "D5": 587.33, "E5": 659.26,
      "G5": 783.99, "A5": 880.0, "C6": 1046.5, "D6": 1174.7, "E6": 1318.5, "G6": 1568.0}


# --- voz sem palavras ------------------------------------------------------------------------------

VOGAIS = {"a": (760, 1250, 2550), "e": (480, 1850, 2550), "i": (310, 2150, 2900), "o": (470, 900, 2450),
          "u": (330, 780, 2300), "m": (260, 1050, 2200), "h": (560, 1500, 2500)}


def voz(r, f0, forma, env, sopro=0.05, trato=1.0, agudo=4200):
    """Voz por harmônicos: `f0` (Hz por amostra), `forma` lista [(instante, vogal)], `env` por amostra.
    A fase é acumulada: o tom faz exatamente o que f0 manda (era o erro dos resmungos antigos)."""
    n = len(f0)
    t = np.arange(n) / SR
    # voz de gente treme um tiquinho, sem ritmo
    marcas = np.arange(0, t[-1] + 0.06, 0.03)
    treme = np.interp(t, marcas, r.normal(0, 0.006, len(marcas)))
    fase = 2 * np.pi * np.cumsum(f0 * (1 + treme)) / SR
    ts = [p[0] for p in forma]
    fs = np.array([VOGAIS[p[1]] for p in forma]) * trato
    F = [faixa(np.pad(np.interp(t, ts, fs[:, k]), 600, "edge"), None, 25, 1)[600:n + 600] for k in range(3)]
    banda = (90, 110, 170)
    peso = (1.0, 0.55, 0.28)
    out = np.zeros(n)
    k = 1
    while k * f0.min() < agudo and k < 60:
        fh = k * f0
        g = sum(p / np.sqrt(1 + ((fh - Fk) / (b * trato)) ** 2) for Fk, b, p in zip(F, banda, peso))
        g = (g + 0.05) / k ** 0.55 * (fh < agudo)
        out += g * np.sin(k * fase + 0.7 * k)
        k += 1
    ar = ruido(r, n / SR + 0.01, 700, 4500)[:n]
    return (out * 0.35 + ar * sopro) * env


# --- sala, laço e volume ------------------------------------------------------------------------------

def sala(r, x, t60=0.5, mistura=0.3, laco=False, agudo=3500):
    n = n_de(t60 * 1.1)
    ir = r.standard_normal(n) * 10 ** (-3 * np.arange(n) / SR / t60)
    ir = faixa(ir, 180, agudo, 1)
    ir[: n_de(0.006)] = 0
    ir /= np.sqrt((ir ** 2).sum())
    if laco:  # convolução circular: o fim do laço soa por cima do começo, sem emenda
        X = np.fft.rfft(x)
        return x * (1 - mistura) + np.fft.irfft(X * np.fft.rfft(ir, len(x)), len(x)) * mistura
    return x * (1 - mistura) + sg.fftconvolve(x, ir)[: len(x)] * mistura


def laco_faixa(x, lo, hi, ordem=2):
    """Filtro circular (roda o laço 2 vezes e guarda a segunda)."""
    return faixa(np.tile(x, 2), lo, hi, ordem)[len(x):]


def _k(x):
    """Ponderação K da ITU-R BS.1770 em 44,1 kHz."""
    b = [1.5308412300503478, -2.6509799951547297, 1.1690790799215869]
    a = [1.0, -1.66363794709474, 0.712595428073225]
    y = sg.lfilter(b, a, x)
    return sg.lfilter([1.0, -2.0, 1.0], [1.0, -1.9891696736297957, 0.9891990357870394], y)


def lufs_momentaneo(x):
    """Maior volume momentâneo (janela de 400 ms, com silêncio em volta): serve pra efeito curto, que a
    medida integrada não sabe medir."""
    y = _k(np.pad(x, n_de(0.4))) ** 2
    c = np.cumsum(np.insert(y, 0, 0))
    w = n_de(0.4)
    return -0.691 + 10 * np.log10((c[w:] - c[:-w]).max() / w + 1e-12)


def lufs_medio(x):
    return -0.691 + 10 * np.log10((_k(np.tile(x, 2))[len(x):] ** 2).mean() + 1e-12)


def aparar(x, limiar=-58.0, folga=0.02):
    m = np.abs(x)
    ok = np.where(m > m.max() * db(limiar))[0]
    return x[max(0, ok[0] - n_de(0.0005)): ok[-1] + n_de(folga)]


def segurar(x, teto):
    """Limitador com antecipação de 2 ms: abaixa a pancada sem distorcer."""
    w = n_de(0.002)
    g = np.minimum(1.0, teto / (np.abs(x) + 1e-12))
    g = np.minimum.reduce([np.roll(g, s) for s in range(-w, w + 1, 4)] + [g])
    g = np.convolve(np.pad(g, w, "edge"), np.hanning(2 * w + 1) / w, "same")[w:-w][: len(x)]
    return np.clip(x * g, -teto, teto)


def mestre(x, alvo=-18.0, laco=False, reduz_max=5.0):
    """Leva pro volume do padrão. Efeito: volume momentâneo; laço: volume médio. O pico nunca passa de -3 dBFS:
    pancada muito curta fica um pouco abaixo do alvo em vez de ser esmagada (no máximo `reduz_max` dB)."""
    x = x - x.mean()
    if not laco:
        x = aparar(faixa(x, 35, None, 1))
        i, f = n_de(0.0008), min(n_de(0.02), len(x) // 5)
        x[:i] *= np.linspace(0, 1, i)
        x[-f:] *= np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    mede = lufs_medio if laco else lufs_momentaneo
    teto = db(PICO_MAX - 0.15)
    for _ in range(4):
        g = db(alvo - mede(x))
        g = min(g, teto / np.abs(x).max() * db(reduz_max))
        x = segurar(x * g, teto)
    return x


def salvar(pasta, nome, x):
    """.wav de 16 bits; nome terminado em .ogg vira Vorbis (ambiente longo)."""
    os.makedirs(pasta, exist_ok=True)
    c = os.path.join(pasta, nome)
    if nome.endswith(".ogg"):
        with tempfile.NamedTemporaryFile(suffix=".wav") as t:
            sf.write(t.name, x, SR, "PCM_24")
            subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", t.name, "-ac", "1", "-c:a", "libvorbis", "-q:a", "2",
                            "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", c], check=True)
    else:
        sf.write(c, x, SR, "PCM_16")
