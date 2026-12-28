"""Ícones do jogo: render dos próprios modelos, mesma câmera (3/4), mesma luz, contorno creme de adesivo e
fundo transparente (DIRECAO_ARTE.md, seção 5). Sinais (certo, estrela, moeda...) são modelados aqui, no mesmo barro.
Uso: ~/ferr/bl/bin/python fontes_blender/estudio/icones.py [parte/partes | id id ...]"""
import math, os, sys, tempfile
import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageFilter

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
P = "produtos/lanchonete/"
Z = "produtos/pizzaria/"
K = "kaykit/food_ingredient_"
S = "sinal:"
# id: [(modelo, posição, giro em graus (x, y, z), escala), ...]; a câmera enquadra o conjunto
def u(arq, giro=(0, 0, 0)):
    return [(arq, (0, 0, 0), giro, 1)]
DE_PE, INCL = (0, 0, 25), (18, 0, 20)
ICONES = {
    # ingredientes (o mesmo modelo que aparece no jogo)
    "pao": u(K + "bun.gltf"), "pao_baixo": u(K + "bun_bottom.gltf"), "pao_cima": u(K + "bun_top.gltf"),
    "carne": u(K + "burger_cooked.gltf"), "queijo": u(K + "cheese_slice.gltf", INCL), "alface": u(K + "lettuce_slice.gltf", INCL),
    "tomate": u(K + "tomato.gltf"), "cebola": u(K + "onion.gltf"), "batata": u(K + "potato.gltf"),
    "ketchup": u("kaykit/ketchup.gltf", DE_PE), "mostarda": u("kaykit/mustard.gltf", DE_PE),
    "maionese": u(P + "maionese.glb", DE_PE), "barbecue": u(P + "barbecue.glb", DE_PE),
    "bacon": u(P + "bacon_pronto.glb", INCL), "picles": u(P + "picles.glb", INCL), "ovo": u(P + "ovo.glb", INCL),
    "presunto": u(Z + "presunto.glb", INCL), "pimenta": u(P + "pimenta.glb", INCL),
    "frango": u(P + "frango_pronto.glb", INCL), "peixe": u(P + "peixe_pronto.glb", INCL), "linguica": u(P + "linguica.glb", INCL),
    "pao_hotdog": u(P + "pao_hotdog.glb", INCL), "salsicha": u(P + "salsicha_pronto.glb", (18, 0, 48)),
    "balde": u(P + "balde_asinhas_vazio.glb"), "asinha": u(P + "asinha_pronto.glb", INCL),
    "massa_pastel": u(P + "massa_pastel.glb", INCL), "recheio_queijo": u(P + "recheio_queijo.glb", INCL),
    "recheio_carne": u(P + "recheio_carne.glb", INCL), "recheio_frango": u(P + "recheio_frango.glb", INCL),
    "massa": u(Z + "massa_bola.glb"), "molho_tomate": u(Z + "molho_tomate_cru.glb", INCL), "calabresa": u(Z + "calabresa.glb", INCL),
    "pimentao": u(Z + "pimentao.glb"), "champignon": u(Z + "champignon.glb"), "azeitona": u(Z + "azeitona_cru.glb", INCL),
    "milho": u(Z + "milho_cru.glb", INCL), "frango_desfiado": u(Z + "frango_cru.glb", INCL), "catupiry": u(Z + "catupiry_cru.glb", INCL),
    "bacon_cubo": u(Z + "bacon_cubo_cru.glb", INCL), "manjericao": u(Z + "manjericao_cru.glb", INCL), "oregano": u(Z + "oregano.glb", DE_PE),
    # estados
    "carne_cru": u(K + "burger_uncooked.gltf"), "carne_ponto": u(K + "burger_cooked.gltf"), "carne_queimado": u(K + "burger_trash.gltf"),
    **{"%s_%s" % (i, b): u(P + "%s_%s.glb" % (i, a), INCL) for i in ("frango", "peixe", "bacon", "asinha", "pastel")
       for a, b in (("cru", "cru"), ("pronto", "ponto"), ("queimado", "queimado"))},
    **{"salsicha_" + b: u(P + "salsicha_%s.glb" % a, (18, 0, 48)) for a, b in (("cru", "cru"), ("pronto", "ponto"), ("queimado", "queimado"))},
    "pizza_cru": u(Z + "massa_aberta_cru.glb", INCL), "pizza_ponto": u(Z + "massa_aberta_pronto.glb", INCL),
    "pizza_queimado": u(Z + "massa_aberta_queimado.glb", INCL),
    # acompanhamentos e pratos prontos
    "fritas": u(P + "porcao_fritas.glb"), "refrigerante": u(P + "copo_refrigerante.glb"), "suco": u(P + "copo_suco.glb"),
    "milkshake": u(P + "milkshake.glb"), "cafe": u(P + "xicara_cafe.glb"), "coxinha": u(P + "coxinha.glb"),
    "donut": u(P + "donut.glb"), "cupcake": u(P + "cupcake.glb"), "sorvete": u(P + "sorvete_casquinha.glb"),
    "hamburguer": u("kaykit/food_burger.gltf"), "hot_dog": u(P + "cachorro_quente.glb", INCL), "asinhas": u(P + "balde_asinhas_cheio.glb"),
    # ações
    "acao_cortar": [("kaykit/cuttingboard.gltf", (0, 0, 0), (0, 0, 20), 1), (K + "tomato_slices.gltf", (0, 0, .12), (0, 0, 0), .9),
                    ("kaykit/knife.gltf", (.55, -.15, .5), (0, -50, 20), 1.1)],
    "acao_virar": [(S + "volta", (0, 0, .95), (0, 0, 0), 1.15), (K + "burger_cooked.gltf", (0, 0, 0), (12, 0, 0), 1.6)],
    "acao_lixo": u("cozinha/lixeira.glb"), "acao_chapa": u("loja/lanchonete/chapa.glb", (0, 0, 20)),
    "acao_fritar": u("loja/lanchonete/fritadeira.glb", (0, 0, 20)), "acao_fogao": u("loja/lanchonete/frigideira.glb", (0, 0, 20)), "acao_forno": [(S + "chama", (0, 0, 0), (0, 0, 20), 1)],
    "acao_servir": [(P + "bandeja_lanche.glb", (0, 0, 0), (0, 0, 15), 5.2), ("kaykit/food_burger.gltf", (-.3, 0, .1), (0, 0, 0), .95),
                    (P + "porcao_fritas.glb", (.62, .15, .1), (0, 0, 0), 4.2)],
    # abas e melhorias do computador
    "grupo_tudo": u(S + "grade", (0, 0, 14)), "grupo_cozinha": u("cozinha/panela_sopa.glb", (0, 0, 20)),
    "grupo_salao": [("loja/lanchonete/mesa.glb", (0, 0, 0), (0, 0, 0), 1), ("decoracao/cadeira_madeira.glb", (.72, .1, 0), (0, 0, -80), 1)],
    "grupo_decoracao": u("decoracao/planta_vaso.glb", (0, 0, 20)), "grupo_moveis": u("decoracao/cadeira_fofa.glb", (0, 0, 30)),
    "grupo_obra": u(S + "martelo", (0, 0, 14)), "faca_aco": u("loja/lanchonete/faquinha.glb", (60, 0, 40)),
    "fritadeira_dupla": u("cozinha/fritadeira_dupla.glb", (0, 0, 20)), "jarrinha_gorjeta": u("loja/lanchonete/jarrinha_gorjeta.glb", (0, 0, 20)),
    "cubas_p": u(S + "cuba1", (0, 0, 14)), "cubas_m": u(S + "cuba2", (0, 0, 14)), "cubas_refrigerada": u(S + "cuba3", (0, 0, 14)),
    # modo Obra
    "obra_porta": [("construcao/porta_madeira_moldura.glb", (0, 0, 0), (0, 0, 24), 1), ("construcao/porta_madeira_folha.glb", (-.38, -.17, 0), (0, 0, -32), 1)],
    **{"obra_" + n: [(S + "obra_" + n, (0, 0, 0), (0, 0, g), 1)] for n, g in (("mover", 14), ("parede", 30), ("comodo", 0), ("apagar", 14), ("tinta", 14), ("piso", 0), ("desfazer", 14), ("refazer", -14), ("aulas", 14), ("patio", 14))},
    **{"patio_" + n: [(S + "patio_" + n, (0, 0, 0), (0, 0, 14), 1)] for n in ("via", "vaga", "faixa")},
    **{"patio_" + n: [("patio/%s.glb" % n, (0, 0, 0), (0, 0, 24), 1)] for n in ("placa_patio", "poste_patio", "jardineira_patio", "painel_menu", "totem_digital")},
    # sinais
    "livro_receitas": [(S + "livro_receitas", (0, 0, 0), (-18, 0, 32), 1)],
    **{n: [(S + n, (0, 0, 0), (0, 0, 14), 1)] for n in ("certo", "fechar", "seta_esq", "seta_dir", "estrela", "estrela_vazia", "moeda", "relogio",
       "paciencia", "cadeado", "aumentar", "diminuir", "recusar", "info", "alerta", "girar", "seta_baixo", "flor", "paleta")},
}
COR = {"asfalto": "#6A6670", "tomate": "#E4572E", "mostarda": "#F2B33D", "salvia": "#6FA27B", "petroleo": "#2F6F7E", "cafe": "#4A3428", "creme": "#FFF3DC",
       "inox": "#C9CED1", "cinza": "#D9CDB8", "vermelho": "#D8433A", "rosa": "#EE9A9A", "mel": "#D39A62"}


def lin(h):
    return [((int(h[i:i + 2], 16) / 255) + .055) ** 2.4 / 1.055 ** 2.4 if int(h[i:i + 2], 16) > 10 else 0 for i in (1, 3, 5)] + [1]


def barro(cor, bruto=.42, metal=0.0):
    m = bpy.data.materials.new(cor)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(COR[cor])
    b.inputs["Roughness"].default_value = bruto
    b.inputs["Metallic"].default_value = metal
    return m


def chapa2d(pts, cor, esp=.26, y=0.0, buracos=()):
    """Contorno 2D (x, z) extrudado com borda bem redonda."""
    c = bpy.data.curves.new("c", "CURVE")
    c.dimensions, c.fill_mode = "2D", "BOTH"
    c.extrude, c.bevel_depth, c.bevel_resolution = esp / 2 - .06, .06, 4
    if sum(x0 * z1 - x1 * z0 for (x0, z0), (x1, z1) in zip(pts, list(pts[1:]) + [pts[0]])) < 0:
        pts = list(pts)[::-1]  # sentido trocado inverte as normais (a peça sai escura)
    for lista in (pts, *buracos):
        s = c.splines.new("POLY")
        s.points.add(len(lista) - 1)
        for q, (x, z) in zip(s.points, lista):
            q.co = (x, z, 0, 1)
        s.use_cyclic_u = True
    o = bpy.data.objects.new("c", c)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(barro(cor))
    o.matrix_world = Matrix.Translation((0, y, 0)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    return o


def arred(pts, r=.12, n=6):
    """Arredonda os cantos de um polígono."""
    out = []
    for i, p in enumerate(pts):
        a, b, c = Vector(pts[i - 1]), Vector(p), Vector(pts[(i + 1) % len(pts)])
        d1, d2 = (a - b), (c - b)
        k = min(r, d1.length * .45, d2.length * .45)
        p1, p2 = b + d1.normalized() * k, b + d2.normalized() * k
        for t in np.linspace(0, 1, n):
            out.append(tuple(p1 * (1 - t) ** 2 + b * 2 * t * (1 - t) + p2 * t * t))
    return out


def disco(r, cx=0, cz=0, n=48):
    return [(cx + r * math.cos(t), cz + r * math.sin(t)) for t in np.linspace(0, math.tau, n, endpoint=False)]


def traco(pts, larg):
    """Fita grossa seguindo uma linha."""
    e, d = [], []
    for i, p in enumerate(pts):
        a, b = Vector(pts[max(i - 1, 0)]), Vector(pts[min(i + 1, len(pts) - 1)])
        n = (b - a).normalized()
        n = Vector((-n.y, n.x)) * larg / 2
        e.append(tuple(Vector(p) + n)); d.append(tuple(Vector(p) - n))
    return e + d[::-1]


def sinal(nome):
    estrela = arred([((1 if i % 2 == 0 else .52) * math.sin(i * math.pi / 5), (1 if i % 2 == 0 else .52) * math.cos(i * math.pi / 5)) for i in range(10)], .16)
    if nome == "certo":
        return [chapa2d(arred([(-.95, .05), (-.6, .4), (-.2, 0), (.62, .85), (.97, .5), (-.2, -.72)], .14), "salvia", .34)]
    if nome in ("fechar", "recusar"):
        a, b = .22, .85
        x = [(0, a * 1.41), (b - a, b + 0), (b, b - a), (a * 1.41, 0), (b, -b + a), (b - a, -b), (0, -a * 1.41), (-b + a, -b), (-b, -b + a), (-a * 1.41, 0), (-b, b - a), (-b + a, b)]
        return [chapa2d(arred(x, .12), "creme" if nome == "fechar" else "vermelho", .34)]
    if nome == "info":
        return [chapa2d(disco(1), "petroleo", .34), chapa2d(disco(.17, 0, .5), "creme", .5),
                chapa2d(arred([(-.16, -.62), (.16, -.62), (.16, .2), (-.16, .2)], .1), "creme", .5)]
    if nome == "alerta":
        return [chapa2d(arred([(0, 1), (1.08, -.82), (-1.08, -.82)], .4), "mostarda", .34), chapa2d(disco(.13, 0, -.52), "cafe", .5),
                chapa2d(arred([(-.1, -.26), (.1, -.26), (.15, .42), (-.15, .42)], .08), "cafe", .5)]
    if nome == "girar":
        arc = [(.72 * math.cos(a), .72 * math.sin(a)) for a in np.linspace(math.radians(400), math.radians(110), 40)]
        return [chapa2d(traco(arc, .27), "tomate", .3), chapa2d(arred([(-.5, 1.06), (-.72, .28), (.16, .66)], .07), "tomate", .37)]
    if nome == "seta_baixo":
        return [chapa2d(arred([(-.85, .5), (.85, .5), (0, -.75)], .28), "tomate", .34)]
    if nome == "flor":
        return [chapa2d(disco(.4, .56 * math.sin(i * math.tau / 5), .56 * math.cos(i * math.tau / 5)), "rosa", .28 + .03 * i) for i in range(5)] + [chapa2d(disco(.3), "mostarda", .46)]
    q4 = lambda x0, z0, x1, z1, r=.12: arred([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], r)
    if nome == "grade":
        return [chapa2d(q4(x - .42, z - .42, x + .42, z + .42, .2), c, .34) for x, z, c in ((-.5, .5, "tomate"), (.5, .5, "mostarda"), (-.5, -.5, "salvia"), (.5, -.5, "petroleo"))]
    if nome == "martelo":
        g = lambda pts: [(x * .77 - z * .64, x * .64 + z * .77) for x, z in pts]
        return [chapa2d(g(q4(-.13, -1.1, .13, .6, .1)), "mel", .26), chapa2d(g(q4(-.62, .42, .5, .88, .12)), "inox", .44), chapa2d(g(q4(-.74, .36, -.46, .94, .1)), "inox", .52)]
    if nome.startswith("cuba"):
        n = int(nome[-1])
        cs = {1: ["tomate"], 2: ["tomate", "salvia", "mostarda"], 3: ["salvia", "tomate", "mostarda"]}[n]
        l = 2.0 / len(cs)
        return [chapa2d(q4(-1.1, -.72, 1.1, .38, .16), "petroleo" if n == 3 else "inox", .4)] + [
            chapa2d(disco(min(l * .46, .5), -1 + l * (i + .5), .34), c, .3, .02) for i, c in enumerate(cs)] + (
            [chapa2d(traco([(.36 * math.cos(a), -.18 + .36 * math.sin(a)), (-.36 * math.cos(a), -.18 - .36 * math.sin(a))], .11), "creme", .5 + .02 * k) for k, a in enumerate((.52, 1.57, 2.62))] if n == 3 else [chapa2d(q4(-.4, -.3, .4, -.16, .06), "creme", .46)])
    if nome == "livro_receitas":
        ret = lambda x0, z0, x1, z1, r=.12: arred([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], r)
        return [chapa2d(ret(-.74, -.96, .78, .96), "tomate", .16, .2), chapa2d(ret(-.68, -.88, .71, .88, .05), "creme", .34, 0),
                chapa2d(ret(-.74, -.96, .78, .96), "tomate", .16, -.2), chapa2d(ret(-.82, -.96, -.5, .96, .1), "vermelho", .62, 0),
                chapa2d([(.14 + x * .5, .12 + z * .5) for x, z in estrela], "mostarda", .2, -.26),
                chapa2d(ret(-.2, -.62, .48, -.48, .06), "creme", .16, -.24), chapa2d(arred([(.3, -.8), (.56, -.8), (.56, -1.2), (.43, -1.08), (.3, -1.2)], .03), "mostarda", .1, 0)]
    if nome == "paleta":
        fora = [(math.cos(t) * (1.02 - .1 * math.cos(2 * t)), .86 * math.sin(t)) for t in np.linspace(0, math.tau, 48, endpoint=False)]
        return [chapa2d(fora, "mel", .3, 0, [disco(.17, .42, -.36)])] + [
            chapa2d(disco(.21, x, z), c, .52) for x, z, c in ((-.55, -.2, "tomate"), (-.48, .33, "mostarda"), (.05, .52, "salvia"), (.55, .22, "creme"))]
    if nome.startswith("seta_"):
        k = -1 if nome.endswith("esq") else 1
        return [chapa2d(arred([(-.5 * k, .85), (.75 * k, 0), (-.5 * k, -.85)][::k], .28), "tomate", .34)]
    if nome in ("estrela", "estrela_vazia"):
        return [chapa2d(estrela, "mostarda" if nome == "estrela" else "cinza", .36)]
    if nome == "paciencia":
        t = np.linspace(0, math.tau, 60, endpoint=False) + .10
        return [chapa2d([(16 * math.sin(a) ** 3 / 17, (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) / 17) for a in t[:28]] + [(0, -.93)] + [
            (16 * math.sin(a) ** 3 / 17, (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) / 17) for a in t[33:]], "vermelho", .42)]
    if nome == "moeda":
        return [chapa2d(disco(1), "mostarda", .3), chapa2d(disco(.78), "mostarda", .36, 0, [disco(.68)]),
                chapa2d(traco([(.30 * math.sin(a) , .43 * math.cos(a) * 1.0) for a in np.linspace(0, 0.01, 2)], .01), "mostarda")][:2] + [
                chapa2d([(x * .52, z * .52) for x, z in estrela], "creme", .42)]
    if nome == "relogio":
        return [chapa2d(disco(1), "petroleo", .3), chapa2d(disco(.78), "creme", .36), chapa2d(arred([(-.07, -.07), (.07, -.07), (.07, .6), (-.07, .6)], .06), "cafe", .46),
                chapa2d(arred([(-.05, -.07), (.46, .2), (.4, .33), (-.07, .07)], .06), "tomate", .46)]
    if nome == "cadeado":
        arco = traco([(-.42, .1)] + [(.42 * math.cos(a), .45 + .42 * math.sin(a)) for a in np.linspace(math.pi, 0, 16)] + [(.42, .1)], .2)
        return [chapa2d(arco, "inox", .24), chapa2d(arred([(-.72, -.85), (.72, -.85), (.72, .22), (-.72, .22)], .2), "mostarda", .46),
                chapa2d(disco(.15, 0, -.22), "cafe", .54), chapa2d(arred([(-.06, -.55), (.06, -.55), (.06, -.2), (-.06, -.2)], .04), "cafe", .54)]
    if nome in ("aumentar", "diminuir"):
        s = 1 if nome == "aumentar" else -1
        r = []
        for k in (1, -1):  # duas setas na diagonal, abrindo ou fechando
            cx = .48 * k
            seta = [(.5, .0), (0, .42), (0, .16), (-.46, .16), (-.46, -.16), (0, -.16), (0, -.42)]
            g = math.pi / 4 if k * s > 0 else math.pi * 5 / 4
            r.append(chapa2d(arred([(cx + x * math.cos(g) - z * math.sin(g), cx + x * math.sin(g) + z * math.cos(g)) for x, z in seta], .09), "tomate", .32))
        return r
    if nome == "chama":
        ext = [(0, 1.15), (.28, .72), (.36, .35), (.52, .5), (.74, .05), (.7, -.45), (.38, -.85), (0, -.95), (-.38, -.85), (-.7, -.45), (-.72, .0), (-.45, .42), (-.2, .7)]
        return [chapa2d(arred(ext, .3, 8), "tomate", .4), chapa2d(arred([(x * .55, z * .55 - .3) for x, z in ext], .2, 8), "mostarda", .5)]
    if nome == "volta":
        arc = [(.7 * math.cos(a), .55 * math.sin(a)) for a in np.linspace(math.pi * 1.0, .35, 20)]
        return [chapa2d(traco(arc, .24), "tomate", .24), chapa2d(arred([(.98, .28), (.34, .12), (.82, -.32)], .07), "tomate", .24)]
    if nome == "obra_mover":  # quatro setas
        seta = [(0, 1.08), (.40, .64), (.15, .64), (.15, .15)]
        pts = []
        for k in range(4):
            c, d = math.cos(-k * math.pi / 2), math.sin(-k * math.pi / 2)
            pts += [(x * c - z * d, x * d + z * c) for x, z in [(-.40, .64), (0, 1.08), (.40, .64), (.15, .64), (.15, .15)]] + [
                (x * c - z * d, x * d + z * c) for x, z in [(.64, .15)]]
        return [chapa2d(arred(pts, .05), "petroleo", .34)]
    if nome == "obra_parede":  # tijolos amarrados
        r = [chapa2d(q4(-1.0, -.86, 1.0, .86, .06), "creme", .40)]
        for i in range(4):
            x = -1.0 - (.34 if i % 2 else 0)
            while x < 1.0:
                a, b = max(x, -1.0) + .03, min(x + .67, 1.0) - .03
                if b - a > .12:
                    r.append(chapa2d(q4(a, -.86 + i * .43 + .03, b, -.86 + (i + 1) * .43 - .03, .05), "tomate" if (i + int(x * 3)) % 3 else "vermelho", .54))
                x += .67
        return r
    if nome == "obra_comodo":  # planta de um cômodo com a porta aberta
        w = .24
        return [chapa2d(q4(-.92, -.92, .92, .92, .06), "mel", .16, .06)] + [chapa2d(q4(*q, .05), "petroleo", .50 if q[3] - q[1] > 1 else .42) for q in (
            (-1, .76, 1, 1), (-1, -1, -.76, 1), (.76, -1, 1, 1), (-1, -1, -.30, -.76), (.38, -1, 1, -.76))] + [
            chapa2d(traco([(-.28, -.86), (.18, -.34)], .13), "mostarda", .5)]
    if nome == "obra_apagar":  # marreta e parede quebrada
        g = lambda pts: [(x * .77 - z * .64 + .22, x * .64 + z * .77 + .22) for x, z in pts]
        return [chapa2d(arred([(-1.05, -.95), (.95, -.95), (.95, -.5), (.55, -.32), (.35, -.55), (.02, -.18), (-.25, -.42), (-.6, .12), (-1.05, .02)], .04), "tomate", .34, .1),
                chapa2d(g(q4(-.11, -1.0, .11, .5, .09)), "mel", .22, -.12), chapa2d(g(q4(-.50, .36, .50, .86, .10)), "cafe", .50, -.12)]
    if nome == "obra_tinta":  # rolo
        return [chapa2d(q4(-.95, .28, .62, .92, .18), "salvia", .56), chapa2d(traco([(.60, .60), (.95, .60), (.95, .02), (.02, .02), (.02, -.22)], .13), "inox", .2),
                chapa2d(q4(-.14, -1.05, .18, -.18, .12), "tomate", .34)]
    if nome == "obra_piso":  # quatro pisos em perspectiva
        cs = ("creme", "petroleo", "petroleo", "creme")
        return [chapa2d(arred([(x * 1.0 + z * 0, z) for x, z in ((a, b), (a + .96, b), (a + .96, b + .96), (a, b + .96))], .10), c, .34) for (a, b), c in zip(((-1, .02), (.02, .02), (-1, -1), (.02, -1)), cs)]
    if nome in ("obra_patio", "patio_vaga"):  # a placa azul de estacionamento, e a vaga pintada no chão
        arco = lambda r: [(.08 + r * math.cos(a), .24 + r * math.sin(a)) for a in np.linspace(-math.pi / 2, math.pi / 2, 16)]
        pe = [chapa2d([(-.42, -.68), (-.14, -.68), (-.14, -.2)] + arco(.44) + [(-.42, .68)], "creme", .62, buracos=[[(-.14, .08)] + arco(.16) + [(-.14, .4)]])]
        if nome == "obra_patio":
            return [chapa2d(q4(-1, -1, 1, 1, .26), "petroleo", .4)] + pe
        return [chapa2d(q4(-.92, -1, .92, 1, .08), "asfalto", .3)] + [chapa2d([(-.86, -.94), (-.68, -.94), (-.68, .76), (.68, .76), (.68, -.94), (.86, -.94), (.86, .94), (-.86, .94)], "mostarda", .4)] + pe
    if nome in ("patio_via", "patio_faixa"):  # um pedaço de pista com a seta: reta no corredor, dobrando no drive-thru
        chao = [chapa2d(q4(-.86, -1, .86, 1, .1), "asfalto" if nome == "patio_via" else "tomate", .3)]
        if nome == "patio_via":
            return chao + [chapa2d(arred([(-.14, -.74), (.14, -.74), (.14, .1), (.46, .1), (0, .74), (-.46, .1), (-.14, .1)], .04), "creme", .44)]
        arc = [(-.4, -.72)] + [(-.1 + .3 * math.cos(a), .12 + .3 * math.sin(a)) for a in np.linspace(math.pi, math.pi / 2, 12)] + [(.2, .42)]
        return chao + [chapa2d(traco(arc, .26), "creme", .44), chapa2d(arred([(.12, .02), (.12, .82), (.66, .42)], .05), "creme", .44)]
    if nome == "obra_desfazer":
        arc = [(.10 + .62 * math.cos(a), -.16 + .62 * math.sin(a)) for a in np.linspace(math.radians(-110), math.radians(90), 34)] + [(-.42, .46)]
        return [chapa2d(traco(arc, .27), "petroleo", .3), chapa2d(arred([(-1.0, .46), (-.32, 1.0), (-.32, -.08)], .08), "petroleo", .37)]
    if nome == "obra_refazer":  # o desfazer no espelho
        arc = [(-.10 - .62 * math.cos(a), -.16 + .62 * math.sin(a)) for a in np.linspace(math.radians(-110), math.radians(90), 34)] + [(.42, .46)]
        return [chapa2d(traco(arc[::-1], .27), "petroleo", .3), chapa2d(arred([(.32, -.08), (.32, 1.0), (1.0, .46)], .08), "petroleo", .37)]
    if nome == "obra_aulas":  # capacete de obra
        cap = [(math.cos(t) * .84, -.18 + .86 * math.sin(t)) for t in np.linspace(0, math.pi, 26)]
        return [chapa2d(arred(cap, .04), "mostarda", .5), chapa2d(q4(-1.06, -.44, 1.06, -.12, .15), "mostarda", .72),
                chapa2d(q4(-.17, -.16, .17, .82, .12), "creme", .64), chapa2d(q4(-.62, -.72, .62, -.56, .07), "petroleo", .3)]
    raise KeyError(nome)


def cena():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples, s.cycles.use_denoising = 20, True
    s.render.resolution_x = s.render.resolution_y = 256
    s.render.film_transparent = True
    s.render.threads_mode, s.render.threads = "FIXED", 2
    s.view_settings.view_transform = "Standard"
    s.view_settings.look = "None"
    w = bpy.data.worlds.new("w"); s.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (1, .95, .88, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = .62
    for rot, e, cor, ang in (((42, 0, -38), 2.7, (1, .93, .82), 12), ((65, 0, 130), 1.3, (.78, .88, 1), 20), ((60, 0, 40), .5, (1, .9, .8), 40)):
        l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN"))
        l.data.energy, l.data.color, l.data.angle = e, cor, math.radians(ang)
        l.rotation_euler = [math.radians(a) for a in rot]
        s.collection.objects.link(l)
    c = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    c.data.type = "ORTHO"
    s.collection.objects.link(c)
    s.camera = c
    return s, c


AO_IMPORTAR = []  # funções (arquivo, objetos novos) pra acertar material antes do render (icones_pratos.py)


def render(nome, pecas, saida):
    s, cam = cena()
    objs, so_sinal = [], all(p[0].startswith(S) for p in pecas)
    for arq, pos, giro, esc in pecas:
        antes = set(bpy.data.objects)
        if arq.startswith(S):
            sinal(arq[len(S):])
        else:
            bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, "assets/modelos", arq))
        novos = [o for o in bpy.data.objects if o not in antes]
        for f in AO_IMPORTAR:
            f(arq, novos)
        pai = bpy.data.objects.new("pai", None)
        s.collection.objects.link(pai)
        for o in novos:
            if o.parent is None:
                m = o.matrix_world.copy()
                o.parent = pai
                o.matrix_world = m
        pai.matrix_world = Matrix.Translation(pos) @ Matrix.Rotation(math.radians(giro[2]), 4, "Z") @ Matrix.Rotation(math.radians(giro[0]), 4, "X") \
            @ Matrix.Rotation(math.radians(giro[1]), 4, "Y") @ Matrix.Scale(esc, 4)
        objs += [o for o in novos if o.type in ("MESH", "CURVE")]
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    elev = math.radians(14 if so_sinal else 35)
    cam.rotation_euler = (math.pi / 2 - elev, 0, 0)
    bpy.context.view_layer.update()
    inv = cam.matrix_world.to_3x3().inverted()
    pts = []
    for o in objs:
        me = o.evaluated_get(dg).to_mesh()
        n = len(me.vertices)
        co = np.empty(n * 3); me.vertices.foreach_get("co", co)
        pts.append((co.reshape(-1, 3) @ np.array((inv @ o.matrix_world.to_3x3())).T) + np.array(inv @ o.matrix_world.translation))
    pts = np.vstack(pts)
    lo, hi = pts.min(0), pts.max(0)
    cen, tam = (lo + hi) / 2, max(hi[0] - lo[0], hi[1] - lo[1])
    cam.data.ortho_scale = tam / .84
    cam.data.clip_start, cam.data.clip_end = tam * .05, 1000
    cam.location = cam.matrix_world.to_3x3() @ Vector((cen[0], cen[1], hi[2] + tam * 3))
    tmp = os.path.join(tempfile.gettempdir(), "ic_%s_%d.png" % (nome, os.getpid()))
    s.render.filepath = tmp
    bpy.ops.render.render(write_still=True)
    im = Image.open(tmp).convert("RGBA")
    os.remove(tmp)
    # adesivo: borda creme + sombra macia
    a = im.getchannel("A").point(lambda v: 255 if v > 90 else 0)
    borda = a.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.6)).point(lambda v: min(255, max(0, int((v - 90) * 2.4))))
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    som = Image.new("RGBA", im.size, (74, 52, 40, 0))
    som.putalpha(Image.fromarray(np.roll(np.asarray(borda), 3, 0)).filter(ImageFilter.GaussianBlur(3)).point(lambda v: int(v * .42)))
    cre = Image.new("RGBA", im.size, (255, 248, 236, 0)); cre.putalpha(borda)
    fio = Image.new("RGBA", im.size, (92, 60, 40, 0))  # fio café: maionese e massa crua não somem no painel creme
    fio.putalpha(borda.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(.8)).point(lambda v: int(v * .55)))
    for camada in (som, fio, cre, im):
        out.alpha_composite(camada)
    out.save(saida, optimize=True)
    if nome == "girar":
        out.transpose(Image.FLIP_LEFT_RIGHT).save(saida.replace("girar", "girar_esq"), optimize=True)


def main():
    ids, args = list(ICONES), sys.argv[1:]
    if args and "/" in args[0]:
        i, n = map(int, args[0].split("/")); ids = ids[i::n]
    elif args:
        ids = args
    for n in ids:
        try:
            render(n, ICONES[n], os.path.join(RAIZ, "assets/ui/icones", n + ".png"))
        except Exception as e:
            print("FALHOU", n, repr(e)[:200], file=sys.stderr)


if __name__ == "__main__":
    main()
