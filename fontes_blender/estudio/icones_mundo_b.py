"""Ícones dos ingredientes de Cozinhas do Mundo, lote B: os modelos de pratos_mundo_b.py na câmera, luz e
adesivo de icones.py. O nome do arquivo é o nome do INGREDIENTE no jogo.
Uso (Blender como módulo): python fontes_blender/estudio/icones_mundo_b.py [i/n | ids...]"""
import os, sys
import bpy
import numpy as np
import icones
import pratos_mundo_b as b
import icones_pratos
from icones import u, INCL

P = A = icones_pratos.A          # os modelos são refeitos em pasta temporária, sem a compensação de luz do jogo
b.LUZ_DO_JOGO, b.PASTA = False, A
SAIDA = os.path.join(icones.RAIZ, "assets/ui/icones")


# --- apoios que só existem no ícone --------------------------------------------------------------
def apoio(id, **kw):
    return b.comida(id, **kw)


def camarao_cru():
    m = apoio("camarao_cru", alcance=.02, sombra=.4)
    j = b.Junta()
    b.camarao(j, c1="#C98C80", c2="#8E9AA0", rabo="#D8684C", abre=3.9, na=10)
    j.solta(m, lim=60); m.exportar()


def acucar():
    m = apoio("acucar", alcance=.05, sombra=.42)
    r = np.random.default_rng(3)
    R = b.tigela_rasa(m)
    Q, F = b.monte_po(m, R, "#FFFAF0", "#D8CDB8", .022, .031)
    j = b.Junta(); b.salpica(j, Q, F, 46, .0032, ["#FFFFFF", "#EDE6D8"], r, filtro=lambda q, k: k[1] > .4 and np.hypot(q[0], q[2]) < .060)
    for x, z, g in ((-.012, .010, 20), (.012, -.004, 65)):
        B, G = b.bloco(.021, .019, .021, .0022); j.poe(B, G, "#FFFDF6", (x, .058, z), b.giro(8, g, 6))
    j.solta(m, lim=45); m.exportar()


def massa_acaraje():
    """Tigela com a massa de feijão-fradinho batida e um bolinho já moldado."""
    m = apoio("massa_acaraje", alcance=.05, sombra=.42)
    R = b.tigela_rasa(m)
    Q, F, C, _ = b.redemoinho(R * 2, .024, R * 2, "#EBD3A2", "#B98E50", 28, (1, .9, .74, .56, .38, .2), .16, 2, 4.5, 2, .030, 0)
    j = b.Junta(); j.poe(Q, F, C); j.solta(m)
    r = np.random.default_rng(2); j = b.Junta()
    b.salpica(j, Q, F, 26, .0030, ["#8E5E2C", "#F4E4C0"], r, filtro=lambda q, k: k[1] > .4 and np.hypot(q[0], q[2]) < .058)
    j.solta(m, lim=60); m.exportar()


def tres(arq, d, giro=(18, 0, 20), esc=1.0):
    """Mesmo modelo repetido em montinho: d = [(x, y, z, giro z)] na régua do Blender."""
    return [(arq, (x, y, z), (giro[0], giro[1], g), esc) for x, y, z, g in d]


PILHA = lambda s, h: [(-s * .62, s * .10, 0, 15), (s * .60, s * .22, 0, -20), (.0, -s * .55, h * .25, 40)]
ICONES = {
    "couve": u(P + "couve_monte.glb"), "paio": tres(P + "paio_rodela.glb", [(-.016, .010, 0, 10), (.018, .006, .003, 40), (.001, -.014, .007, 80)], (24, 0, 0)),
    "feijao_preto": u(P + "feijao_preto_monte.glb"), "carne_seca": tres(P + "carne_seca_cubo.glb", [(-.019, .004, 0, 20), (.018, .010, 0, -25), (.001, -.004, .024, 40)], (0, 0, 0)),
    "laranja": tres(P + "laranja_meia_lua.glb", [(-.012, .012, 0, 24), (.012, -.016, .004, -20)], (34, 0, 0)), "peixe_posta": u(P + "peixe_posta.glb", (20, 0, 24)),
    "dende": u(P + "dende_garrafinha.glb"), "leite_coco": u(P + "leite_coco_garrafinha.glb"),
    "torrada": tres(P + "torrada_baguete.glb", [(-.012, .016, 0, 20), (.014, -.010, .012, -14)], (24, 0, 0)), "gruyere": u(P + "gruyere_monte.glb"),
    "frango_cubo": tres(P + "frango_cubo.glb", [(-.018, .004, 0, 20), (.017, .010, 0, -25), (.001, -.004, .023, 40)], (0, 0, 0)),
    "especiarias": u(P + "especiarias_potinho.glb"), "naan": u(P + "naan.glb", (26, 0, 20)),
    "massa_coxinha": tres(P + "coxinha_casa_massa.glb", [(-.026, .016, 0, 0), (.026, .010, 0, 0), (.0, -.024, 0, 0)], (0, 0, 0)),
    "falafel": tres(P + "falafel_pronto.glb", [(-.025, .008, 0, 20), (.024, .014, 0, -30), (.001, -.006, .024, 60)], (0, 0, 0)),
    "massa_acaraje": u(A + "massa_acaraje.glb"), "camarao_empanar": u(A + "camarao_cru.glb", (24, 0, -30)),
    "massa_churro": tres(P + "churro_cru.glb", [(-.004, .024, 0, 24), (.004, -.002, .002, 32), (.0, -.012, .021, 12)], (0, 0, 0)), "pita": u(P + "pita_aberto.glb", (14, 0, -14)),
    "vatapa": u(P + "vatapa_colherada.glb"), "camarao_seco": tres(P + "camarao_seco.glb", [(-.018, .010, 0, 20), (.018, .014, .001, 140), (.001, -.012, .008, -40)], (20, 0, 0)),
    "vinagrete": u(P + "vinagrete_monte.glb"), "tahine": u(P + "tahine_potinho.glb"), "doce_leite": u(P + "doce_leite_potinho.glb"),
    "farinha_rosca": u(P + "tigela_rosca.glb"), "tortilha": u(P + "tortilha.glb", (24, 0, 10)), "carne_pastor": u(P + "carne_pastor_monte.glb"),
    "abacaxi": u(P + "abacaxi_monte.glb"), "cebola_coentro": u(P + "cebola_coentro_monte.glb"), "goma_tapioca": u(P + "goma_monte.glb"),
    "queijo_coalho": u(P + "queijo_coalho_monte.glb"), "coco_ralado": u(P + "coco_ralado_monte.glb"), "massa_crepe": u(P + "massa_crepe_tigela.glb"),
    "morango": u(P + "morango_monte.glb", (14, 0, 0)), "creme_avela": u(P + "creme_avela_colherada.glb"), "pao_sirio": u(P + "pao_sirio.glb", (24, 0, 10)),
    "frango_shawarma": u(P + "frango_shawarma_monte.glb", (10, 0, 14)), "picles_shawarma": u(P + "picles_monte.glb", (14, 0, 16)), "toum": u(P + "toum_potinho.glb"),
    "leite_condensado": u(P + "leite_condensado_lata.glb"), "cacau": u(P + "cacau_potinho.glb"), "granulado": u(P + "tigela_granulado.glb"),
    "acai": u(P + "acai_tigela.glb"), "banana": u(P + "banana_rodelas_monte.glb"), "granola": u(P + "granola_monte.glb"), "mel": u(P + "mel_pote.glb"),
    "creme_brulee": u(P + "ramequim_creme.glb"), "acucar": u(A + "acucar.glb"),
    "biscoito_champagne": tres(P + "biscoito_champagne.glb", [(-.004, .024, 0, 28), (.006, -.010, .004, 40), (.0, .002, .021, 16)], (0, 0, 0)),
    "mascarpone": u(P + "mascarpone_camada.glb", (14, 0, 16)), "cebola_sopa": u(P + "cebola_fatiada_monte.glb"),
}


if __name__ == "__main__":
    icones.AO_IMPORTAR.append(icones_pratos.cor_do_estudio)
    args, ids = sys.argv[1:], list(ICONES)
    if args and "/" in args[0]:
        i, n = map(int, args[0].split("/")); ids = ids[i::n]
    elif args:
        ids = args
    usados = {os.path.basename(p[0])[:-4] for n in ids for p in ICONES[n]}
    for f in b.TODOS + [camarao_cru, acucar, massa_acaraje]:
        if f.__name__ in usados:
            f()
    for n in ids:
        try:
            icones.render(n, ICONES[n], os.path.join(SAIDA, n + ".png"))
        except Exception as e:
            print("FALHOU", n, repr(e)[:200], file=sys.stderr)
