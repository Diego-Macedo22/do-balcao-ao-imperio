"""Ícones da loja de artigos esportivos: os próprios produtos na câmera, luz e adesivo de estudio/icones.py.
Uso: python3 fontes_blender/esportes/icones_esportes.py [ids...]"""
import os, sys, tempfile
import acessorios  # põe o estúdio no caminho
import bpy
import numpy as np
import icones
from base import Modelo, linear
from icones import S, chapa2d, arred, traco
from icones_pratos import cor_do_estudio

E, L = "produtos/esportes/", "produtos/lanchonete/"
A = os.path.join(tempfile.mkdtemp(), "")
AZUL, AMARELO, TOMATE, CREME, VERDE, GRAFITE, OURO, LARANJA, ROXO, TURQUESA = "#2F7FD6", "#F7C531", "#E4572E", "#FFF3DC", "#1F7A4D", "#3A3F4A", "#F0AE22", "#F08A24", "#7A45C4", "#12A5B5"
icones.COR.update(azul=AZUL, amarelo=AMARELO, verde="#35A06A")


class Tinto(str):
    """Caminho de modelo que leva as cores de `pintura` e `detalhe` daquela cópia."""
    cores = {}


def p(id, pos=(0, 0, 0), giro=(0, 0, 0), esc=1.0, pintura=CREME, detalhe=AZUL, pasta=E):
    t = Tinto(pasta + id + ".glb")
    t.cores = {"pintura": pintura, "detalhe": detalhe}
    return t, pos, giro, esc


def tinge(arq, novos):
    for m in {m for o in novos if o.type == "MESH" for m in o.data.materials if isinstance(arq, Tinto)}:
        cor = arq.cores.get(m.name.split(".")[0].rsplit("_", 1)[-1])
        if not cor:
            continue
        nt = m.node_tree
        e = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"]
        cor = (*linear(cor), 1)
        if e.is_linked:
            mix = nt.nodes.new("ShaderNodeMix"); mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
            mix.inputs[0].default_value, mix.inputs[7].default_value = 1, cor
            nt.links.new(e.links[0].from_socket, mix.inputs[6]); nt.links.new(mix.outputs[2], e)
        else:
            e.default_value = cor


def taca():
    """Taça de campeão, com duas alças, estrela e base de madeira."""
    m = Modelo("taca", A + "taca.glb", {"ouro": (OURO, .55, .26, None)}, sombra=.35, alcance=.04)
    m.torno("ouro", [(0, .070), (.040, .070), (.044, .078), (.022, .092), (.014, .112), (.022, .128), (.016, .138), (.050, .160), (.082, .205), (.094, .262), (.098, .300), (.104, .306), (.100, .312), (.090, .306), (.084, .262), (.060, .200), (0, .180)], lados=40, lim=50)
    m.torno("atlas", [(0, 0), (.066, 0), (.070, .006), (.066, .034), (.054, .040), (.054, .066), (.048, .072), (0, .072)], lados=40, cor="#5A3A2A", lim=40)
    for s in (-1, 1):
        t = np.linspace(0, 1, 18)
        m.tubo("ouro", [(s * (.088 + .062 * np.sin(np.pi * k) ** .8 - .022 * k), .286 - .112 * k, 0) for k in t], .0095, lados=10)
    P = [(np.sin(k * np.pi / 5) * r, np.cos(k * np.pi / 5) * r) for k in range(10) for r in [.036 if k % 2 == 0 else .017]]
    acessorios.recorte(m, "atlas", [(x, .245 + y) for x, y in P], .014, .086, .004, cor=CREME)
    m.exportar()


original = icones.sinal


def sinal(nome):
    if nome == "barras":  # gráfico subindo
        r = [chapa2d(arred([(x - .22, -.95), (x + .22, -.95), (x + .22, z), (x - .22, z)], .10), c, .40) for x, z, c in ((-1.10, -.30, "azul"), (-.52, .10, "mostarda"), (.06, .52, "verde"))]
        return r + [chapa2d(traco([(-1.28, .12), (-.62, .52), (-.30, .42), (.30, 1.02)], .17), "tomate", .24, -.02), chapa2d(arred([(.62, 1.38), (.02, 1.22), (.46, .74)], .06), "tomate", .28, -.02)]
    return original(nome)


BANDEJA = "produtos/lanchonete/bandeja_lanche.glb"
ICONES = {
    "app_mercadoria": [p("camisa_time_faixa", (0, 0, .62), (0, 0, 0), 1, AZUL, AMARELO), p("tenis_corrida", (.14, -.34, .02), (0, 0, 62), 2.0, TOMATE, CREME)],
    "app_fornecedores": [("entrega/caminhao.glb", (0, 0, 0), (0, 0, 40), 1), ("entrega/caixa_m.glb", (1.5, -2.2, 0), (0, 0, 20), 2.2)],
    "app_vendas": [(S + "barras", (0, 0, 0), (0, 0, 0), 1), p("sacola", (.72, -.55, -1.12), (0, 0, -24), 3.6, TOMATE, CREME)],
    "app_campeonato": [(A + "taca.glb", (0, 0, 0), (0, 0, 14), 1)],
    "ramo_lanchonete": [("kaykit/food_burger.gltf", (.22, -.50, 0), (0, 0, 0), 1.35), (L + "porcao_fritas.glb", (.46, .50, 0), (0, 0, -10), 4.4), (L + "copo_refrigerante.glb", (-.52, .30, 0), (0, 0, 0), 5.6)],
    "ramo_esportes": [p("raquete_tenis", (.05, .22, -.02), (0, 24, 0), .78, TOMATE, AMARELO), p("bola_campo", (-.08, .06, 0), (0, 0, 20), 1.35, CREME, GRAFITE), p("tenis_corrida", (.07, -.17, 0), (0, 0, 62), 1.45, AZUL, AMARELO)],
    "setor_futebol": [p("bola_campo", (.03, .08, .02), (0, 0, 20), 1.25, CREME, GRAFITE), p("chuteira_campo", (-.01, -.14, 0), (0, 0, 64), 1.45, "#2FA866", CREME)],
    "setor_corrida": [p("tenis_corrida", (0, 0, 0), (0, 0, 60), 1, AZUL, AMARELO)],
    "setor_academia": [p("halter", (-.02, -.10, 0), (0, 0, 22), 1.1, GRAFITE, TOMATE), p("kettlebell", (.06, .12, 0), (0, 0, 20), 1.15, "#4A5670", AMARELO)],
    "setor_torcida": [p("bandeira_torcida", (-.10, .05, 0), (0, 0, 0), 1, "#D9382E", CREME), p("cachecol_torcida", (.05, -.12, .40), (0, 0, 0), 1.3, "#D9382E", CREME)],
    "setor_quadra": [p("bola_basquete", (-.05, .05, 0), (0, 0, 25), 1.05, LARANJA, GRAFITE), p("bola_volei", (.14, -.11, 0), (0, 0, 20), .85, AMARELO, AZUL)],
    "setor_moda": [p("agasalho", (0, .1, .70), (0, 0, 0), 1, "#8A4FD0", CREME), p("bone", (.15, -.32, .17), (0, 0, 28), 1.9, AMARELO, "#5A2F9A")],
    "setor_raquetes": [p("raquete_tenis", (0, 0, 0), (0, 32, 0), 1, TURQUESA, CREME), p("tubo_bolas_tenis", (.28, -.1, .06), (0, 0, 0), 1.35, "#C8E03A", CREME)],
    "setor_natacao": [p("touca", (0, .10, 0), (0, 0, 20), 1.05, "#3AA7E0", CREME), p("oculos_natacao", (0, -.14, 0), (0, 0, 10), 1.35, AMARELO, "#1E5F9A")],
    "setor_lutas": [p("luva_boxe", (0, 0, 0), (0, 0, 20), 1, "#C22A24", CREME)],
    "setor_ciclismo": [p("bicicleta_mtb", (0, 0, 0), (0, 0, 62), 1, "#E3B21B", GRAFITE)],
    "setor_aventura": [p("barraca", (0, 0, 0), (0, 0, 24), 1, "#7E9440", LARANJA), p("lanterna_camping", (.62, -.85, 0), (0, 0, 10), 3.2, TOMATE, CREME)],
    "setor_skate": [p("skate", (0, 0, 0), (0, 0, 60), 1, "#FF4F6D", AMARELO), p("capacete_skate", (.05, .1, .12), (0, 0, 30), 1, TURQUESA, CREME)],
}

if __name__ == "__main__":
    icones.AO_IMPORTAR += [tinge, cor_do_estudio]
    icones.sinal = sinal
    taca()
    for n in sys.argv[1:] or ICONES:
        icones.render(n, ICONES[n], os.path.join(icones.RAIZ, "assets/ui/icones", n + ".png"))
