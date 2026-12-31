"""Sons de desenho animado da vassourada, sintetizados só com numpy: assets/audio/sfx/<nome>.wav.
Usa a mesma bancada de som dos esportes (volume, sala e acabamento). Uso: python3 fontes_dados/sons_pastelao.py [nomes...]"""
import sys, wave, zlib
import numpy as np
from sons_esportes import SR, SAIDA, tempo, filtra, curva, poe, modos, graos, sala, mestre, lufs


def pancada_oca(r):
    """O PÓF: cabo de vassoura em barriga de desenho."""
    d = .26
    t = tempo(d)
    f = 95 + 210 * np.exp(-t / .018)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .055)
    x += .5 * filtra(r.standard_normal(len(t)), 500, 4200) * np.exp(-t / .012)
    poe(x, modos(.12, [410, 655, 980], [.07, .05, .04]), .002, .35)
    return sala(x, r, .10, .12), -17


def _mola(r, d, f0, alcance, treme):
    t = tempo(d)
    w = treme * (1 - .45 * t / d)
    f = f0 * (1 + alcance * np.exp(-t / (d * .5)) * np.sin(2 * np.pi * np.cumsum(w) / SR))
    fase = 2 * np.pi * np.cumsum(f) / SR
    return sum(g * np.sin(k * fase + k) for k, g in ((1, 1), (2, .55), (3, .34), (4.02, .2), (6.1, .1))) * np.exp(-t / (d * .32)) * np.minimum(t / .003, 1)


def mola_1(r):
    """BOING do quique."""
    return sala(_mola(r, .55, 175, .26, 17), r, .08, .10), -18


def mola_2(r):
    return sala(_mola(r, .42, 235, .24, 21), r, .08, .10), -18


def apito_voa(r):
    """Apito de êmbolo: sobe quando a pessoa decola e desce quando ela cai."""
    d = .95
    t = tempo(d)
    f = curva(d, (0, 620), (.34, 1650), (.42, 1620), (.92, 430), (d, 420)) * (1 + .012 * np.sin(2 * np.pi * 6.5 * t))
    fase = 2 * np.pi * np.cumsum(f) / SR
    env = curva(d, (0, 0), (.03, 1), (.80, .85), (d, 0))
    x = (np.sin(fase) + .16 * np.sin(2 * fase) + .07 * np.sin(3 * fase)) * env
    x += .05 * filtra(r.standard_normal(len(t)), 900, 5000) * env
    return sala(x, r, .16, .22), -21


def escorregada(r):
    """Bunda arrastando no piso encerado."""
    d = .48
    env = curva(d, (0, 0), (.03, 1), (.22, .6), (d, 0))
    f = curva(d, (0, 900), (.12, 1250), (d, 520))
    guincho = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * .3
    x = filtra(guincho * (1 + .6 * np.sin(2 * np.pi * 47 * tempo(d))), 500, 3600) * env
    x += .5 * filtra(r.standard_normal(int(d * SR)), 300, 2600) * env
    return sala(x, r, .10, .12), -21


def passarinhos(r):
    """Os passarinhos rodando na cabeça de quem caiu."""
    d = 1.1
    x = np.zeros(int(d * SR))
    for k, q in enumerate((.02, .17, .30, .52, .67, .80)):
        n = r.uniform(.07, .11)
        t = tempo(n)
        base = (2900, 3500, 3150)[k % 3] * r.uniform(.97, 1.03)
        f = base * (1 + .28 * np.sin(np.pi * t / n) + .03 * np.sin(2 * np.pi * 38 * t))
        poe(x, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / n) ** 1.4, q, r.uniform(.6, 1))
    return sala(x, r, .22, .30), -24


SONS = (pancada_oca, mola_1, mola_2, apito_voa, escorregada, passarinhos)

if __name__ == "__main__":
    for f in SONS:
        if sys.argv[1:] and f.__name__ not in sys.argv[1:]:
            continue
        x, alvo = f(np.random.default_rng(zlib.crc32(f.__name__.encode())))
        x = mestre(x, alvo)
        with wave.open(str(SAIDA / f"{f.__name__}.wav"), "wb") as w:
            w.setnchannels(1), w.setsampwidth(2), w.setframerate(SR)
            w.writeframes((np.clip(x, -1, 1) * 32767).round().astype("<i2").tobytes())
        print(f"{f.__name__}: {len(x) / SR:.2f} s, {lufs(x):.1f} LUFS")
