"""Passaporte gastronômico (11 selos de carimbo) e o varal de bandeirinhas dos dias temáticos.
Selo: moeda recortada em duas cores, em barro 3D na câmera de icones.py, com o ícone do prato da cozinha no meio.
Uso (Blender como módulo): python fontes_blender/estudio/selos_e_varal.py [varal|selo_brasil|...] [pratos=<pasta dos prato_*.png>]"""
import json, os, struct, sys
import numpy as np
from PIL import Image, ImageFilter
import icones
from base import Modelo
from icones import RAIZ, S, chapa2d, disco

# cozinha: (cor 1, cor 2, recorte da borda, enfeite, prato, largura do prato)
SELOS = {
    "brasil": ("#1F8A4C", "#FFCB2E", "gomos", "losango", "feijoada", 176),
    "portugal": ("#2C5FAE", "#F7F0DC", "azulejo", "flor", "caldo_verde", 164),
    "franca": ("#8A6CC0", "#F6D9E4", "babado", "ponto", "creme_brulee", 164),
    "italia": ("#2F5A2E", "#E2452F", "selo", "barra", "espaguete_pomodoro", 176),
    "japao": ("#EE8FA8", "#C6203A", "cerejeira", "ponto", "nigiri_salmao", 186),
    "mexico": ("#D81E78", "#17B3AE", "ziguezague", "triangulo", "tacos_pastor", 176),
    "arabe": ("#0F5F6B", "#E3B04A", "estrela8", "losango", "falafel_pita", 172),
    "espanha": ("#F0982A", "#A3231B", "sol", "ponto", "churros_doce_leite", 176),
    "china": ("#C01F1C", "#F5BE3C", "nuvem", "barra", "yakisoba", 150),
    "coreia": ("#2B3350", "#EE6A5A", "hexagono", "triangulo", "bibimbap", 162),
    "india": ("#F27A1A", "#6A2A86", "lotus", "gota", "frango_curry", 176),
}


def borda(tipo, n=240):
    """Raio da borda recortada: sempre redondo de longe, cada cozinha com o seu dente."""
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    s = lambda k: np.abs(np.sin(k * t / 2))
    dente = lambda k: np.abs(((t * k / (2 * np.pi)) % 1) * 2 - 1)        # 1 na ponta do dente
    r = {"gomos": lambda: .89 + .11 * s(14) ** .7, "azulejo": lambda: .86 + .14 * np.maximum(s(8) ** .55, .0), "babado": lambda: .925 + .075 * np.cos(18 * t),
         "selo": lambda: 1 - .11 * np.exp(-((dente(18) - 0) / .42) ** 4), "cerejeira": lambda: .80 + .20 * np.abs(np.cos(2.5 * (t - np.pi / 2))) ** .5 - .07 * np.exp(-(((t - np.pi / 2) * 5 / (2 * np.pi) + .5) % 1 - .5) ** 2 / .003),
         "ziguezague": lambda: .87 + .13 * dente(16), "estrela8": lambda: np.maximum(.76 / np.cos(((t + np.pi / 4) % (np.pi / 2)) - np.pi / 4), .76 / np.cos((t % (np.pi / 2)) - np.pi / 4)) * .93,
         "sol": lambda: .85 + .15 * dente(22) ** 1.6, "nuvem": lambda: .84 + .16 * s(6) ** .45, "hexagono": lambda: np.minimum(.90 / np.cos(((t + np.pi / 6) % (np.pi / 3)) - np.pi / 6), 1.0),
         "lotus": lambda: .86 + .14 * (1 - np.sqrt(np.clip(1 - dente(12) ** 2, 0, 1))) + .03 * s(12)}[tipo]()
    return [(a * np.cos(b), a * np.sin(b)) for a, b in zip(r, t)]


ENFEITE = {"ponto": [(np.cos(a) * .85, np.sin(a) * .85) for a in np.arange(14) * np.pi / 7], "losango": [(1.25, 0), (0, .8), (-1.25, 0), (0, -.8)], "barra": [(-.5, -1.1), (.5, -1.1), (.5, 1.1), (-.5, 1.1)],
           "triangulo": [(1.1, 0), (-.8, 1.1), (-.8, -1.1)], "gota": [(1.5, 0), (.4, .7), (-.6, .7), (-1, 0), (-.6, -.7), (.4, -.7)], "flor": [(np.cos(a) * (.85 + .4 * np.cos(4 * a)), np.sin(a) * (.85 + .4 * np.cos(4 * a))) for a in np.arange(24) * np.pi / 12]}
QTD = {"barra": 24, "ponto": 20, "flor": 16, "losango": 16, "triangulo": 18, "gota": 12}


def moeda(nome):
    c1, c2, b, enf, *_ = SELOS[nome]
    icones.COR.update(selo1=c1, selo2=c2)
    ps = [chapa2d(borda(b), "selo1", .30), chapa2d(disco(.80, n=64), "selo2", .38), chapa2d(disco(.585, n=64), "selo1", .46)]
    k = QTD[enf]
    for i in range(k):          # enfeites em relevo no anel da segunda cor
        a = (i + .5) * 2 * np.pi / k + np.pi / 2
        q = [(x * .052, y * .052) for x, y in ENFEITE[enf]]
        ps.append(chapa2d([(.695 * np.cos(a) + x * np.cos(a) - y * np.sin(a), .695 * np.sin(a) + x * np.sin(a) + y * np.cos(a)) for x, y in q], "selo1", .42))
    return ps


def selo(nome, pratos):
    prato, larg = SELOS[nome][4:]
    saida = os.path.join(RAIZ, "assets/ui/icones", f"selo_{nome}.png")
    icones.sinal = moeda
    icones.render("selo_" + nome, [(S + nome, (0, 0, 0), (0, 0, 0), 1)], saida)
    fundo = Image.open(saida).convert("RGBA")
    p = Image.open(os.path.join(pratos, f"prato_{prato}.png")).convert("RGBA")
    p = p.crop(p.getbbox())
    p = p.convert("RGBa").resize((larg, round(p.height * larg / p.width)), Image.LANCZOS).convert("RGBA")
    if p.height > 172:
        p = p.resize((round(p.width * 172 / p.height), 172), Image.LANCZOS)
    x, y = 128 - p.width // 2, 130 - p.height // 2
    som = Image.new("RGBA", fundo.size, (40, 20, 12, 0))
    a = Image.new("L", fundo.size); a.paste(p.getchannel("A"), (x + 1, y + 6))
    som.putalpha(a.filter(ImageFilter.GaussianBlur(4)).point(lambda v: int(v * .5)))
    fundo.alpha_composite(som); fundo.alpha_composite(p, (x, y))
    fundo.save(saida, optimize=True)


def renomeia(caminho, nomes):
    """Troca nomes de material no .glb (o base.py põe o id na frente; aqui o código procura `cor_a` e `cor_b`)."""
    d = open(caminho, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    g = json.loads(d[20:20 + n])
    for m in g["materials"]:
        m["name"] = nomes.get(m["name"], m["name"])
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    resto = d[20 + n:]
    open(caminho, "wb").write(struct.pack("<III", 0x46546C67, 2, 20 + len(j) + len(resto)) + struct.pack("<II", len(j), 0x4E4F534A) + j + resto)


def varal():
    """Vão de 2 m, pontas em y = 0 e barriga de 0,16. As pontas do cordão são cortadas em pé, sem tampa: emendam no vão vizinho."""
    m = Modelo("varal_bandeirinhas", "assets/modelos/loja/lanchonete/varal_bandeirinhas.glb",
               {"cor_a": ("#E4572E", 0.0, .75, None), "cor_b": ("#F2B33D", 0.0, .75, None), "cordao": ("#F3E2C7", 0.0, .8, None)}, sombra=.4, alcance=.05, chao=False)
    y = lambda x: -.16 * (1 - x * x)
    nl, xs = 5, np.linspace(-1, 1, 15)
    P = [(x, y(x) + .0055 * np.cos(a), .0055 * np.sin(a)) for x in xs for a in np.arange(nl) * 2 * np.pi / nl]      # anéis sempre em x constante
    m.malha("cordao", P, [(k * nl + i, k * nl + (i + 1) % nl, (k + 1) * nl + (i + 1) % nl, (k + 1) * nl + i)[::-1] for k in range(len(xs) - 1) for i in range(nl)], lim=180)
    for i in range(9):
        x = (i - 4) * 2 / 9
        par = i % 2 == 0
        # cor_a: rabo de andorinha; cor_b: ponta de flâmula. Bainha grossa em cima abraçando o cordão, pano fino embaixo
        W = .080
        frente = [(-W, .011), (0, .011), (W, .011), (W, -.159 if par else -.100), (0, -.115 if par else -.159), (-W, -.159 if par else -.100)]
        solta = .010 * np.sin(i * 2.1 + .6)            # cada uma embicada um pouco pra um lado
        Q = []
        for s in (1, -1):
            for a, b in frente:
                k = (b - .011) / -.17
                e = .0085 * (1 - k) + .0016 * k
                Q.append((a, b + .32 * x * a, s * e + (.012 * (1 if a == 0 else -.4) + solta) * k))
        F = [(0, 5, 4, 1), (1, 4, 3, 2), (7, 10, 11, 6), (8, 9, 10, 7)] + [(k, (k + 1) % 6, 6 + (k + 1) % 6, 6 + k) for k in range(6)]
        m.malha("cor_a" if par else "cor_b", Q, F, (x, y(x), 0), lim=40)       # a bainha segue o cordão, o pano cai a prumo
    m.exportar()
    renomeia(m.caminho, {f"varal_bandeirinhas_{c}": c for c in ("cor_a", "cor_b", "cordao")})


if __name__ == "__main__":
    ids = [a for a in sys.argv[1:] if "=" not in a]
    pratos = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("pratos=")), os.path.join(RAIZ, "assets/ui/icones"))
    if not ids or "varal" in ids:
        varal()
    for n in SELOS:
        if not ids or "selo_" + n in ids:
            selo(n, pratos)
