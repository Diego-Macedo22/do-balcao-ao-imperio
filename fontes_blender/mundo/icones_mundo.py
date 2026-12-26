"""Ícones das missões, dos eventos e do álbum, na câmera, luz e adesivo de estudio/icones.py.
Uso: /opt/bpyenv/bin/python fontes_blender/mundo/icones_mundo.py [ids...]"""
import math, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "estudio"))
import icones  # noqa: E402
from icones import S, arred, chapa2d, disco, traco  # noqa: E402

M, E = "mundo/", "entrega/"


def q4(a, b, c, d, r=.1):
    return arred([(a, b), (c, b), (c, d), (a, d)], r)


def estrela(r, cx=0, cz=0):
    return arred([(cx + r * (1 if i % 2 == 0 else .52) * math.sin(i * math.pi / 5), cz + r * (1 if i % 2 == 0 else .52) * math.cos(i * math.pi / 5)) for i in range(10)], .1 * r)


def sinais(nome):
    if nome == "missoes":  # pino de mapa com a estrela
        g = [(.80 * math.cos(t), .28 + .80 * math.sin(t)) for t in np.linspace(math.radians(-32), math.radians(212), 40)] + [(0, -1.12)]
        return [chapa2d(arred(g, .05), "tomate", .42), chapa2d(disco(.53, 0, .30), "creme", .56), chapa2d(estrela(.42, 0, .28), "mostarda", .72)]
    if nome == "missao_achar":  # lupa
        return [chapa2d(disco(.70, -.20, .24), "petroleo", .30), chapa2d(disco(.50, -.20, .24), "creme", .42),
                chapa2d(traco([(.28, -.24), (.92, -.90)], .32), "mostarda", .34), chapa2d(traco([(-.46, .34), (-.36, .50), (-.20, .58)], .09), "cinza", .50)]
    if nome == "missao_vender":  # sacola
        return [chapa2d(traco([(.40 * math.cos(t), .38 + .52 * math.sin(t)) for t in np.linspace(0, math.pi, 18)], .15), "cafe", .22),
                chapa2d(arred([(-.80, -.95), (.80, -.95), (.68, .48), (-.68, .48)], .14), "salvia", .46), chapa2d(estrela(.40, 0, -.24), "creme", .60)]
    if nome == "missao_foto":  # câmera
        return [chapa2d(q4(-.36, .42, .30, .82, .12), "petroleo", .40), chapa2d(q4(-1.0, -.66, 1.0, .58, .22), "petroleo", .50), chapa2d(disco(.52, 0, -.06), "creme", .66),
                chapa2d(disco(.38, 0, -.06), "cafe", .78), chapa2d(disco(.12, -.13, .09), "creme", .88), chapa2d(disco(.10, .74, .34), "mostarda", .62)]
    if nome == "missao_ajudar":  # chave de boca
        b = [(.62 * math.cos(t) - .38, .62 * math.sin(t) + .50) for t in np.linspace(math.radians(168), math.radians(462), 30)]
        return [chapa2d(arred(b + [(-.38, .62), (-.66, .42)], .07), "inox", .34), chapa2d(traco([(-.12, .18), (.72, -.84)], .38), "tomate", .40), chapa2d(disco(.10, .60, -.70), "creme", .54)]
    if nome == "missao_visita":  # sapato não: placa de rota
        return [chapa2d(q4(-.10, -1.0, .10, 1.0, .05), "cafe", .22), chapa2d(arred([(-.62, .30), (.56, .30), (.94, .56), (.56, .82), (-.62, .82)], .08), "salvia", .36),
                chapa2d(arred([(.62, -.32), (-.56, -.32), (-.94, -.06), (-.56, .20), (.62, .20)], .08), "mostarda", .36)]
    if nome == "figurinha":  # álbum aberto com figurinha
        return [chapa2d(q4(-.86, -.96, .86, .96, .12), "tomate", .34), chapa2d(q4(-.66, -.84, .78, .84, .07), "creme", .46), chapa2d(q4(-.34, -.42, .50, .52, .08), "petroleo", .58),
                chapa2d(estrela(.36, .08, .04), "mostarda", .70), chapa2d(q4(-.84, -.96, -.70, .96, .04), "cafe", .40)]
    if nome == "desafios":  # alvo
        return [chapa2d(disco(1), "tomate", .30), chapa2d(disco(.74), "creme", .40), chapa2d(disco(.48), "tomate", .50), chapa2d(disco(.20), "mostarda", .62)]
    if nome == "evento_relampago":  # raio
        return [chapa2d(arred([(.30, 1.05), (-.66, -.16), (-.10, -.16), (-.32, -1.05), (.68, .24), (.12, .24)], .08), "mostarda", .44)]
    if nome == "evento_excursao":  # ônibus
        r = [chapa2d(q4(-1.05, -.52, 1.05, .74, .20), "mostarda", .46)] + [chapa2d(q4(x, .08, x + .44, .50, .07), "petroleo", .56) for x in (-.88, -.34, .20)]
        return r + [chapa2d(q4(.72, -.20, .94, .50, .06), "petroleo", .56), chapa2d(q4(-1.05, -.20, .62, -.08, .02), "cafe", .54)] + [chapa2d(disco(k, x, -.56), c, e) for x in (-.56, .56) for k, c, e in ((.27, "cafe", .62), (.12, "inox", .72))]
    if nome == "evento_desafio":  # luva de mão aberta: setas em cruz
        return [chapa2d(q4(-.95, -.95, .95, .95, .30), "petroleo", .34)] + [chapa2d(arred([(math.cos(a) * u - math.sin(a) * v, math.sin(a) * u + math.cos(a) * v) for u, v in ((.80, 0), (.34, .30), (.34, -.30))], .06), c, .52)
                for a, c in ((0, "mostarda"), (math.pi / 2, "tomate"), (math.pi, "salvia"), (-math.pi / 2, "creme"))]
    raise KeyError(nome)


original = icones.sinal
icones.sinal = lambda n: sinais(n) if n in SINAIS else original(n)
SINAIS = ["missoes", "missao_achar", "missao_vender", "missao_foto", "missao_ajudar", "missao_visita", "figurinha", "desafios", "evento_relampago", "evento_excursao", "evento_desafio"]
ICONES = {n: [(S + n, (0, 0, 0), (0, 0, 14), 1)] for n in SINAIS}
ICONES.update({
    "missao_entrega": [(E + "caixa_p.glb", (0, 0, 0), (0, 0, 24), 1)],
    "evento_cachorro": [(M + "cachorro.glb", (0, 0, 0), (0, 0, 26), 1)], "missao_gato": [(M + "gato.glb", (0, 0, 0), (0, 0, 22), 1)],
    "evento_moedas": [(M + "cofrinho.glb", (0, 0, 0), (0, 0, 28), 1)], "evento_queda_luz": [(M + "disjuntor.glb", (0, 0, 0), (0, 0, 12), 1)],
    "evento_feira": [(M + "barraca.glb", (0, 0, 0), (0, 0, 24), 1)], "evento_influenciador": [(M + "camera_tripe.glb", (0, 0, 0), (0, 0, 20), 1)],
    "coisa_carteira": [(M + "carteira.glb", (0, 0, 0), (18, 0, 24), 1)], "coisa_caderno": [(M + "caderno.glb", (0, 0, 0), (28, 0, 24), 1)],
})

if __name__ == "__main__":
    for n in sys.argv[1:] or ICONES:
        icones.render(n, ICONES[n], os.path.join(icones.RAIZ, "assets/ui/icones", n + ".png"))
        if n == "missao_entrega":  # as duas fitas da caixa se cruzam no mesmo plano e o Cycles pinta de preto
            arq = os.path.join(icones.RAIZ, "assets/ui/icones", n + ".png")
            im = np.array(Image.open(arq))
            im[(im[..., :3].max(2) < 60) & (im[..., 3] > 200), :3] = (190, 140, 92)
            Image.fromarray(im).save(arq, optimize=True)
        print(n)
