"""Sons da loja de artigos esportivos, sintetizados só com numpy: assets/audio/sfx/<nome>.wav (44,1 kHz, mono, 16 bits).
Mesmo alvo dos vizinhos (fontes_audio): efeito curto entre -16 e -20 LUFS, pico até -3 dBFS, sala pequena e seca.
Uso: python3 fontes_dados/sons_esportes.py [nomes...]"""
import pathlib, sys, wave, zlib
import numpy as np

SR = 44100
SAIDA = pathlib.Path(__file__).resolve().parents[1] / "assets/audio/sfx"
tempo = lambda d: np.arange(int(d * SR)) / SR


def filtra(x, lo=0.0, hi=SR / 2, ordem=3):
    """Passa-faixa no espectro, com a queda de um Butterworth (sem ringir)."""
    n = len(x) * 2
    f = np.fft.rfftfreq(n, 1 / SR) + 1e-9
    g = 1 / np.sqrt(1 + (f / hi) ** (2 * ordem)) if hi < SR / 2 else 1.0
    if lo:
        g = g / np.sqrt(1 + (lo / f) ** (2 * ordem))
    return np.fft.irfft(np.fft.rfft(x, n) * g, n)[:len(x)]


def curva(d, *pontos):
    """Envelope por pontos (segundo, valor), com passagem macia."""
    t = tempo(d)
    p, v = zip(*pontos)
    i = np.clip(np.searchsorted(p, t, "right") - 1, 0, len(p) - 2)
    a, b = np.array(p)[i], np.array(p)[i + 1]
    k = np.clip((t - a) / (b - a), 0, 1)
    k = k * k * (3 - 2 * k)
    return np.array(v)[i] * (1 - k) + np.array(v)[i + 1] * k


def poe(x, y, onde, ganho=1.0):
    """Soma y em x a partir do segundo `onde`."""
    i = int(onde * SR)
    y = y[:max(0, len(x) - i)]
    x[i:i + len(y)] += y * ganho


def modos(d, freqs, t60, ganhos=None, ataque=.0006):
    """Corpo que ressoa: uma senoide amortecida por modo."""
    t = tempo(d)
    t60 = np.broadcast_to(t60, len(freqs))
    ganhos = ganhos if ganhos is not None else 1 / np.sqrt(np.arange(1, len(freqs) + 1))
    return sum(g * np.sin(2 * np.pi * f * t + k) * np.exp(-6.9 * t / q) for k, (f, q, g) in enumerate(zip(freqs, t60, ganhos))) * np.minimum(t / ataque, 1)


def graos(r, d, env, taxa, lo, hi, dur=(.001, .006)):
    """Estalinhos ao acaso (papel, tecido): a densidade e a força seguem o envelope."""
    x = np.zeros(int(d * SR))
    for t in np.sort(r.uniform(0, d, r.poisson(taxa * d))):
        e = env[min(int(t * SR), len(env) - 1)]
        if r.random() < e ** .7:
            n = r.uniform(*dur)
            y = r.standard_normal(int(n * SR * 4)) * np.exp(-6.9 * tempo(n * 4)[:int(n * SR * 4)] / (n * 3))
            poe(x, y, t, e * r.lognormal(0, .65))
    return filtra(x, lo, hi)


def sala(x, r, quanto=.10, t60=.16):
    """Um tiquinho de sala, pra não soar colado no ouvido."""
    d = tempo(t60 * 1.1)
    h = filtra(r.standard_normal(len(d)) * np.exp(-6.9 * d / t60), 250, 5200)
    h[:int(.006 * SR)] = 0
    n = len(x) + len(h)
    return x + quanto * np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(h / np.sqrt((h ** 2).sum()), n), n)[:len(x)]


# --- medida e acabamento --------------------------------------------------------------------------
def lufs(x):
    """Volume momentâneo máximo (BS.1770, janela de 400 ms), com o filtro K aplicado no espectro."""
    x = np.concatenate([x, np.zeros(int(.4 * SR))])
    n = len(x) * 2
    z = np.exp(-2j * np.pi * np.fft.rfftfreq(n, 1 / SR) / 48000)
    H = np.ones(len(z), complex)
    for b, a in (([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, .73248077421585]), ([1, -2, 1], [1, -1.99004745483398, .99007225036621])):
        H *= (b[0] + b[1] * z + b[2] * z * z) / (a[0] + a[1] * z + a[2] * z * z)
    y = np.concatenate([[0], np.cumsum(np.fft.irfft(np.fft.rfft(x, n) * H, n)[:len(x)] ** 2)])
    j = int(.4 * SR)
    return -.691 + 10 * np.log10((y[j:] - y[:-j]).max() / j + 1e-12)


def mestre(x, alvo, teto=-3.2):
    """Tira o grave parado, fecha as pontas, leva ao volume e segura o pico num joelho macio."""
    x = filtra(x, 45, 15500, 2)
    n = int(.004 * SR)
    x[:n // 4] *= np.linspace(0, 1, n // 4)
    x[-3 * n:] *= np.linspace(1, 0, 3 * n) ** 2
    c = 10 ** (teto / 20)
    for _ in range(6):
        x = x * 10 ** ((alvo - lufs(x)) / 20)
        a = np.abs(x)
        x = np.where(a > c * .6, np.sign(x) * (c * .6 + c * .4 * np.tanh((a - c * .6) / (c * .4))), x)
    return x


# --- os sons ---------------------------------------------------------------------------------------
def bip_caixa(r):
    """Leitor de código de barras: um tom curto de cápsula piezo, com a caixinha de plástico em volta."""
    d = .12
    t = tempo(d)
    env = curva(d, (0, 0), (.004, 1), (.080, .92), (.100, 0), (d, 0))
    f = 2150
    tom = np.sin(2 * np.pi * f * t) + .22 * np.sin(2 * np.pi * 2 * f * t + .4) + .13 * np.sin(2 * np.pi * 3 * f * t + 1.1)
    x = filtra(tom * env, 900, 7000, 2)
    poe(x, modos(.03, [780, 1430], .02), 0, .12)
    return sala(x, r, .10, .09), -20


def sacola_papel(r):
    """Sacola de papel sendo aberta e ajeitada: dois amassos e o corpo oco do saco."""
    d = .40
    e = curva(d, (0, 0), (.035, 1), (.12, .35), (.19, .85), (.29, .30), (d, 0))
    x = graos(r, d, e, 900, 1400, 11000, (.0006, .004)) + .55 * graos(r, d, e, 260, 380, 2600, (.003, .010))
    x += .10 * filtra(r.standard_normal(len(x)), 2200, 9000) * e * (1 + .6 * filtra(r.standard_normal(len(x)), 0, 40) * 25)
    return sala(x, r, .12, .12), -20


def cabide_arara(r):
    """Gancho de metal correndo no cano e encostando no cabide do lado."""
    d = .30
    t = tempo(d)
    vai = curva(d, (0, 0), (.03, .8), (.12, 1), (.185, .25), (.20, 0), (d, 0))
    atrito = filtra(r.standard_normal(len(t)), 1800, 7500) * (.6 + .4 * np.sin(2 * np.pi * np.cumsum(60 + 90 * vai) / SR)) * vai
    cano = [1240, 2115, 3180, 4460, 5930]
    x = .30 * atrito
    for k in np.cumsum(r.uniform(.006, .016, 16)):  # o gancho trepida enquanto corre
        poe(x, modos(.06, np.array(cano) * r.uniform(.985, 1.015), [.05, .045, .035, .03, .02]), k, .16 * vai[min(int(k * SR), len(t) - 1)] * r.uniform(.5, 1))
    poe(x, modos(.12, cano + [7350], [.11, .10, .075, .05, .04, .03], [.7, 1, .7, .5, .35, .2]), .186, .62)
    poe(x, modos(.09, [1390, 2380, 3710, 5120], .06), .213, .28)
    poe(x, modos(.05, [310, 540], .035), .186, .35)  # madeira do cabide
    return sala(x, r, .12, .14), -19


def caixa_abre(r):
    """Tampa de papelão que raspa, solta e bate de leve."""
    d = .35
    raspa = curva(d, (0, 0), (.05, .6), (.13, 1), (.150, .12), (.22, 0), (d, 0))
    x = .5 * filtra(r.standard_normal(int(d * SR)), 500, 3800, 2) * raspa * (1 + .8 * np.sin(2 * np.pi * np.cumsum(55 + 70 * raspa) / SR))
    x += .5 * graos(r, d, raspa, 420, 700, 6000, (.001, .005))
    poe(x, modos(.10, [165, 262, 415, 640, 980], [.07, .06, .045, .03, .02]), .142, 1.1)          # solta: puf do ar na caixa
    poe(x, filtra(r.standard_normal(int(.05 * SR)) * np.exp(-tempo(.05) / .010), 300, 4200), .142, .55)
    poe(x, modos(.10, [205, 335, 520, 810], [.05, .045, .03, .02]), .245, .55)                    # a tampa encosta
    poe(x, filtra(r.standard_normal(int(.03 * SR)) * np.exp(-tempo(.03) / .005), 500, 5000), .245, .30)
    return sala(x, r, .14, .13), -19


def cortina_provador(r):
    """Argolas correndo no varão, com o pano indo atrás."""
    d = .50
    e = curva(d, (0, 0), (.06, .7), (.22, 1), (.38, .55), (d, 0))
    pano = filtra(r.standard_normal(int(d * SR)), 250, 2400, 2) * e * (1 + .35 * np.sin(2 * np.pi * 11 * tempo(d)))
    x = .34 * pano + .05 * filtra(r.standard_normal(len(pano)), 2500, 7500) * e
    t = .02
    while t < .40:  # cada argola tem um tantinho de afinação própria
        base = 2350 * r.uniform(.86, 1.16)
        poe(x, modos(.08, [base, base * 1.72, base * 2.61, base * 3.4], [.055, .045, .03, .02]), t, r.uniform(.30, .75) * e[int(t * SR)])
        t += r.uniform(.012, .030) * (1 if t < .28 else 1.5)
    poe(x, modos(.08, [210, 390], .05), .385, .30)
    return sala(x, r, .13, .17), -20


def quique(r, forca):
    """Bola cheia na quadra: a batida grave, o couro e o ar que canta dentro."""
    d = .26
    t = tempo(d)
    f = 92 + 58 * np.exp(-t / .018)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-6.9 * t / .15) * np.minimum(t / .0015, 1)
    x += modos(d, [212, 348, 505, 742], [.13, .10, .07, .05], [.50, .34, .22, .14])
    x += .10 * modos(d, [1010, 1480], [.09, .06])  # anel metálico do ar
    x += .55 * filtra(r.standard_normal(len(t)) * np.exp(-t / .006), 350, 2600 + 1800 * forca, 2)
    return x * forca


def bola_quica(r):
    x = np.zeros(int(.60 * SR))
    poe(x, quique(r, 1.0), .002)
    poe(x, quique(r, .58), .345)
    return sala(x, r, .16, .22), -18


def torcida_curta(r):
    """Uma arquibancada pequena vibrando: muitas vozes em 'ê', palmas soltas e o abafado do ginásio."""
    d = 1.2
    n = int(d * SR)
    t = tempo(d)
    e = curva(d, (0, 0), (.16, .85), (.42, 1), (.75, .72), (d, 0))
    x = np.zeros(n)
    F = np.fft.rfftfreq(2 * n, 1 / SR)
    formantes = ((470, 90, 1.0), (1850, 170, .95), (2600, 240, .60), (3500, 350, .28))
    for v in range(46):
        aguda = r.random() < .5
        f0 = r.uniform(230, 390) if aguda else r.uniform(125, 215)
        a, b = r.uniform(0, .20), r.uniform(.70, 1.12)
        sobe = 1 + .20 * np.exp(-((t - a - .22) / .20) ** 2) - .10 * t + .016 * np.sin(2 * np.pi * r.uniform(4.5, 6.5) * t + r.uniform(0, 6))
        treme = 1 + .015 * filtra(r.standard_normal(n), 0, 35) * 30
        fase = np.cumsum(f0 * sobe * treme) / SR + r.random()
        fonte = 2 * (fase % 1) - 1 + .16 * r.standard_normal(n)  # corda vocal rouca + sopro
        k = (1.13 if aguda else 1.0) * r.uniform(.92, 1.08)
        G = sum(g / (1 + ((F - c * k) / (w * 1.3)) ** 2) for c, w, g in formantes)
        voz = np.fft.irfft(np.fft.rfft(fonte, 2 * n) * G, 2 * n)[:n]
        env = np.clip((t - a) / .07, 0, 1) * np.clip((b + .12 - t) / .20, 0, 1)
        x += voz / (np.std(voz) + 1e-9) * env * r.lognormal(-.2, .45)
    x = x / np.std(x) * .22 * (.35 + .65 * e)
    x += .10 * filtra(r.standard_normal(n), 400, 3200, 2) * e / .35  # o chiado de gente longe
    for _ in range(26):  # palmas
        q = r.uniform(.10, 1.05)
        c = filtra(r.standard_normal(int(.035 * SR)) * np.exp(-tempo(.035) / r.uniform(.004, .008)), r.uniform(700, 1100), r.uniform(2400, 4200), 2)
        poe(x, c / (np.abs(c).max() + 1e-9), q, r.uniform(.10, .34) * e[int(q * SR)])
    x = sala(filtra(x, 140, 6500, 2), r, .45, .55)
    return x * np.clip((d - t) / .22, 0, 1) ** 1.3, -20


SONS = (bip_caixa, sacola_papel, cabide_arara, caixa_abre, cortina_provador, bola_quica, torcida_curta)

if __name__ == "__main__":
    for f in SONS:
        if sys.argv[1:] and f.__name__ not in sys.argv[1:]:
            continue
        x, alvo = f(np.random.default_rng(zlib.crc32(f.__name__.encode())))
        x = mestre(x, alvo)
        with wave.open(str(SAIDA / f"{f.__name__}.wav"), "wb") as w:
            w.setnchannels(1), w.setsampwidth(2), w.setframerate(SR)
            w.writeframes((np.clip(x, -1, 1) * 32767).round().astype("<i2").tobytes())
        print(f"{f.__name__}: {len(x) / SR:.2f} s, pico {20 * np.log10(np.abs(x).max()):.1f} dBFS, rms {20 * np.log10(np.std(x)):.1f}, {lufs(x):.1f} LUFS")
