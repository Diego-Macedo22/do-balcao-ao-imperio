#!/usr/bin/env python3
"""Desenha assets/texturas/materiais/detalhe.png: a textura que dá matéria a tudo que é de cor lisa (src/core/materia.gdshaderinc).
Uma imagem só, que repete sem emenda, com um assunto por canal (cinza 128 = não mexe na cor):
  R = grão fino (tinta, plástico, reboco)     G = veio da madeira e escovado do metal (corre no sentido V)
  B = manchas largas (uso, pó, tinta desigual) A = trama de tecido
Rodar: python3 fontes_dados/materia.py"""
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(22)


def ruido(fx, fy, queda=1.0, n=N):
    """Ruído suave que repete: soma de ondas só até (fx, fy) ciclos por lado."""
    e = np.fft.fft2(rng.standard_normal((n, n)))
    u = np.fft.fftfreq(n, 1.0 / n)
    r = np.sqrt((u[None, :] / fx) ** 2 + (u[:, None] / fy) ** 2)
    e *= np.exp(-r ** 2) / np.maximum(r, 0.15) ** queda
    e[0, 0] = 0
    a = np.real(np.fft.ifft2(e))
    return a / a.std()


def canal(a, forca):
    return np.clip(128 + a * forca, 4, 251).astype(np.uint8)


grao = ruido(150, 150, 0.0) * 0.8 + ruido(40, 40, 0.3) * 0.5
# veio: faixas finas muito esticadas, que ondulam de leve, com risquinhos escuros (poros)
onda = ruido(3, 2) * 5.0
linhas = ruido(70, 2.2, 0.2) * 0.9 + ruido(18, 1.6, 0.3) * 0.9
ys, xs = np.mgrid[0:N, 0:N]
veio = linhas[ys, (xs + onda.round().astype(int)) % N]
poros = np.minimum(ruido(150, 7, 0.0) + 1.3, 0) * 1.5
veio = veio + poros
manchas = ruido(3.2, 3.2, 0.6) + ruido(11, 11, 0.4) * 0.45
# trama: fio por cima, fio por baixo (64 fios por lado), com fio irregular
k = 64
fx, fy = xs * k / N, ys * k / N
cima = ((np.floor(fx) + np.floor(fy)) % 2)
arco_x, arco_y = np.sin(np.pi * (fx % 1)), np.sin(np.pi * (fy % 1))
trama = np.where(cima > 0, arco_x * (0.55 + 0.45 * arco_y), arco_y * (0.55 + 0.45 * arco_x))
trama = (trama - trama.mean()) / trama.std() + ruido(60, 60, 0.2) * 0.35

img = np.dstack([canal(grao, 26), canal(veio, 34), canal(manchas, 36), canal(trama, 38)])
Image.fromarray(img, "RGBA").save("assets/texturas/materiais/detalhe.png", optimize=True)
print("detalhe.png", img.reshape(-1, 4).mean(0).round(1), img.reshape(-1, 4).std(0).round(1))
