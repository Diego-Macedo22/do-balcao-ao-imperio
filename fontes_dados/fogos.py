#!/usr/bin/env python3
"""Som e textos da queima de fogos: três estouros (grave que cai + chiado das faíscas) em assets/audio/sfx/fogos_N.wav."""
import json, wave, numpy as np, pathlib
R = pathlib.Path(__file__).resolve().parent.parent
sr = 44100
for n, (f, estalo) in enumerate(((62, .5), (48, .9), (80, .25)), 1):
    rng = np.random.default_rng(n); t = np.arange(int(sr * 1.5)) / sr
    ruido = rng.normal(size=t.size); k = np.exp(-np.arange(200) / 40); baixo = np.convolve(ruido, k / k.sum(), "same")
    s = np.sin(2 * np.pi * f * (t + .02 * np.exp(-t * 18))) * np.exp(-t * 7) * .9 + baixo * np.exp(-t * 9) * 3.2
    grao = (rng.random(t.size) < .0016 * np.clip(t * 5, 0, 1) * np.exp(-t * 2.4)).astype(float)
    s += np.convolve(grao * rng.normal(size=t.size), np.exp(-np.arange(300) / 45) * rng.normal(size=300), "same") * estalo * .35
    s *= np.clip((1.5 - t) * 6, 0, 1); s = s / np.abs(s).max() * .5
    with wave.open(str(R / f"assets/audio/sfx/fogos_{n}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((s * 32767).astype("<i2").tobytes())
T = {"fogos_ano": ("🎆 Feliz {ano}, Maravela! Olhe pro mar: a queima de fogos começou.", "🎆 Happy {ano}, Maravela! Look at the sea: the fireworks have started.", "🎆 ¡Feliz {ano}, Maravela! Mira al mar: empezaron los fuegos artificiales."),
     "fogos_festa": ("Noite de festa em Maravela: tem queima de fogos sobre o mar!", "Party night in Maravela: fireworks over the sea!", "Noche de fiesta en Maravela: ¡fuegos artificiales sobre el mar!")}
for i, l in enumerate(("ptbr", "en", "es")):
    (R / f"data/textos/fogos_{l}.json").write_text(json.dumps({k: v[i].replace("🎆 ", "") for k, v in T.items()}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
