"""Ícones que o jogo pedia e não existiam: as bebidas da máquina (cola, laranja, guaraná, limão) e a medalha "Chef de verdade".
As bebidas usam o copo do jogo na câmera de icones.py; a medalha usa o disco das outras conquistas.
Uso (Blender como módulo): python fontes_blender/estudio/icones_faltantes.py [ids...]"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter
import icones
from icones_pratos import A, apoio, cor_do_estudio
from base import linear
from pratos import Junta, TOMATE, bola, giro, mistura, suave

IC = os.path.join(icones.RAIZ, "assets/ui/icones/interface/")


def copo(m, cor, claro):
    """O copo de refri do jogo, com janela da bebida: a 40 px só a cor do topo não diz o sabor."""
    n = 40
    r = lambda y: .055 + .020 * y / .22
    m.torno("atlas", [(0, 0), (.053, 0), (.055, .003), (r(.035), .035)], lados=n, cor="#FBF3E4", lim=50)
    m.torno("atlas", [(r(.035) + .0006, .035), (r(.165) + .0006, .165)], lados=n, lim=50,
            cor=lambda L: mistura(cor, claro, suave(.05, .17, L[:, 1])))
    m.torno("atlas", [(r(.165), .165), (r(.215), .215), (.0775, .2185), (.0765, .2225), (.0730, .2215), (.0715, .205)], lados=n, cor="#FBF3E4", lim=50)
    m.torno("atlas", [(.0720, .2070), (.05, .2085), (0, .2085)], lados=n, cor=cor, lim=60)
    m.tubo("atlas", [(.012, .19, -.01), (.040, .285, -.018), (.056, .335, -.022)], [.0125] * 3, lados=14, cor=TOMATE)
    j = Junta()
    g = np.random.default_rng(8)
    for k in range(16):      # bolhinhas subindo
        t, y, b = g.uniform(-.2, 3.3), g.uniform(.05, .155), g.uniform(.0028, .0052)
        j.poe(*bola(b, b, b * .5, 8, 3), claro, (r(y) * np.cos(t), y, r(y) * np.sin(t)), giro(0, 90 - np.degrees(t), 0))
    j.solta(m, lim=80)
    for x, z, a in ((-.028, .022, 20), (.018, .038, 50), (-.012, -.030, 75)):   # gelo
        m.caixa("atlas", (.034, .026, .034), (x, .207, z), ch=.006, seg=2, rot=(8, a, 10), cor="#F2F7F6")


def fatia(m, x, casca, polpa, miolo):
    """Rodela de fruta encostada no copo, de frente."""
    p = (x, .050, .083)
    m.cilindro("atlas", .050, .014, p, eixo="z", lados=40, ch=.004, seg=2, cor=casca)
    m.cilindro("atlas", .044, .0155, p, eixo="z", lados=36, ch=.001, seg=1, cor=miolo)
    for k in range(8):
        a = k * np.pi / 4 + .2
        g = [(.007, 0), (.030, -.0118), (.0385, -.0095), (.0405, 0), (.0385, .0095), (.030, .0118)]
        c, s = np.cos(a), np.sin(a)
        q = m.prisma("atlas", [(u * c - v * s, u * s + v * c) for u, v in g], .0032, (0, 0, 0), ch=.0012, seg=1, cor=polpa, ang=50)
        q["P"] = np.stack([q["P"][:, 0], -q["P"][:, 2], q["P"][:, 1]], 1) + np.array(p) + [0, 0, .0142]


def guarana(m):
    """Cachinho de guaraná: casca vermelha aberta, polpa branca e a semente preta."""
    for x, y, z, r in ((.050, .036, .086, .034), (.098, .030, .064, .029), (.078, .080, .070, .027)):
        P, F = bola(r, r, r, 36, 24)
        P = np.array(P)
        d = np.array([-.10 if x < .06 else .25, .30, 1.0]); d /= np.linalg.norm(d)
        f = P @ d / r
        cor = np.where((f > .62)[:, None], linear("#FBF4E6"), linear("#C23B26"))
        m.malha("atlas", P, F, (x, y, z), cor=lambda L, c=cor: c, lim=180)
        P, F = bola(r * .52, r * .52, r * .40, 20, 9)
        m.malha("atlas", P, F, tuple(np.array([x, y, z]) + d * r * .70), cor="#251713", lim=180)
    for x, y, z, w in ((.112, .100, .050, -35), (.050, .104, .062, 40)):
        P, F = bola(.030, .004, .015, 14, 4)
        m.malha("atlas", P, F, (x, y, z), rot=(30, 0, w), cor="#4F8A3A", lim=180)


def cola(m):
    """Duas pedras de gelo escorrendo do lado: cola não tem fruta."""
    for x, y, z, a, s in ((.052, .024, .084, 18, .046), (.100, .021, .058, 48, .040), (.074, .062, .070, 35, .036)):
        m.caixa("atlas", (s, s, s), (x, y, z), ch=s * .2, seg=3, rot=(6, a, 5), cor="#D5E8EA")


BEBIDAS = {
    "cola": ("#4A2416", "#7A452C", cola),
    "laranja": ("#EE8F1F", "#F9BE5C", lambda m: fatia(m, .062, "#EE8416", "#F49A2C", "#FBE3B4")),
    "guarana": ("#B9721D", "#E0A145", guarana),
    "limao": ("#B9C63C", "#DDE58A", lambda m: fatia(m, .062, "#4F9430", "#A6CB4B", "#EDF3CC")),
}


def bebida(sabor):
    cor, claro, lado = BEBIDAS[sabor]
    m = apoio("bebida_" + sabor)
    copo(m, cor, claro)
    lado(m)
    m.exportar()
    icones.render("bebida_" + sabor, icones.u(A + "bebida_%s.glb" % sabor), IC + "bebida_%s.png" % sabor)


def chef_de_verdade():
    """O disco dourado de fita vermelha das outras medalhas com o chapéu e o prato feito."""
    fundo = np.array(Image.open(IC + "conquista_louca_brilhando.png").convert("RGBA")).astype(float)
    # ouro do meio: a mesma cor do anel de fora do desenho, em degradê de cima pra baixo
    a = fundo[..., 3] > 128
    linhas = np.where(a[150:].any(1))[0] + 150
    base = linhas.max()
    larg = [np.where(a[y])[0] for y in range(120, base)]
    esq, dir_ = min(l.min() for l in larg), max(l.max() for l in larg)
    R, cx = (dir_ - esq) / 2, (dir_ + esq) / 2
    cy = base - R
    yy, xx = np.mgrid[0:256, 0:256]
    d = np.hypot(xx - cx, yy - cy) / R
    claro, escuro = np.array([255, 221, 122.]), np.array([240, 178, 62.])
    k = np.clip((yy - cy) / R * .5 + .5 + (xx - cx) / R * .15, 0, 1)[..., None]
    ouro = claro * (1 - k) + escuro * k
    t = np.clip((.845 - d) / .03, 0, 1)[..., None]
    fundo[..., :3] = fundo[..., :3] * (1 - t) + ouro * t
    out = Image.fromarray(fundo.clip(0, 255).astype(np.uint8), "RGBA")

    def poe(arq, lado, x, y):
        im = Image.open(arq).convert("RGBA")
        im = im.crop(im.getbbox())
        im = im.resize((round(im.width * lado / max(im.size)), round(im.height * lado / max(im.size))), Image.LANCZOS)
        som = Image.new("RGBA", out.size, (110, 62, 20, 0))
        mk = Image.new("L", out.size, 0); mk.paste(im.getchannel("A"), (round(x - im.width / 2) + 1, round(y - im.height / 2) + 4))
        som.putalpha(mk.filter(ImageFilter.GaussianBlur(3)).point(lambda v: int(v * .5)))
        out.alpha_composite(som)
        out.alpha_composite(im, (round(x - im.width / 2), round(y - im.height / 2)))
    poe(IC + "prato_pf.png", R * 1.36, cx, cy + R * .34)
    poe(IC + "chapeu_chef.png", R * .92, cx, cy - R * .26)
    out.save(IC + "conquista_chef_de_verdade.png", optimize=True)


if __name__ == "__main__":
    icones.AO_IMPORTAR += [cor_do_estudio]
    for s in BEBIDAS:
        if len(sys.argv) < 2 or s in sys.argv[1:]:
            bebida(s)
    if len(sys.argv) < 2 or "chef_de_verdade" in sys.argv[1:]:
        chef_de_verdade()
