"""Ícones da loja de tecnologia: os próprios produtos na câmera e no adesivo de estudio/icones.py.
Uso: /opt/bpyenv/bin/python fontes_blender/tecnologia/icones_tecnologia.py [ids...]"""
import os, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "esportes"))
import icones_esportes as base
import icones

ROXO, CIANO, NEVE, PRETO, LARANJA, AMARELO, ROSA, VERMELHO, VERDE = "#7A55E8", "#35D0E2", "#F6F3EC", "#2F333E", "#FF7A2F", "#FFC93C", "#FF5E9C", "#E8453C", "#4FC96B"


def p(id, pos=(0, 0, 0), giro=(0, 0, 0), esc=1.0, pintura=NEVE, detalhe=CIANO):
    return base.p(id, pos, giro, esc, pintura, detalhe, "produtos/tecnologia/")


ICONES = {
    "ramo_tecnologia": [p("notebook_gamer", (.0, .06, 0), (0, 0, 14), 1, ROXO, CIANO), p("controle", (.11, -.26, -.045), (0, 0, 8), 1.55, NEVE, LARANJA)],
    "setor_celulares": [p("celular_top", (0, 0, 0), (0, 0, 12), 1, ROXO, AMARELO), p("celular_basico", (.095, .05, 0), (0, 0, 12), .85, VERDE, NEVE)],
    "setor_cabos": [p("cabo_usb", (0, 0, 0), (0, 0, 10), 1, ROXO, NEVE), p("carregador", (.10, -.03, -.05), (0, 0, 10), .85, AMARELO, NEVE)],
    "setor_perifericos": [p("teclado_mecanico", (0, 0, 0), (0, 0, 16), .85, PRETO, CIANO), p("headset", (.02, .16, .02), (0, 0, 10), 1.35, ROXO, ROSA)],
    "setor_games": [p("jogo_aventura", (0, 0, 0), (0, 0, 14), 1, CIANO, AMARELO), p("jogo_corrida", (.10, -.05, -.03), (0, 0, 14), 1, ROSA, NEVE)],
    "setor_consoles": [p("console_fliper", (0, 0, 0), (0, 0, 24), 1, "#B7A98F", VERMELHO)],
    "setor_portateis": [p("notebook", (0, 0, 0), (0, 0, 16), 1, "#9AA3B5", VERDE)],
    "setor_computadores": [p("pc_gamer", (0, 0, 0), (0, 0, 20), 1, PRETO, ROXO)],
    "setor_monitores": [p("monitor_gamer", (0, 0, 0), (0, 0, 16), 1, PRETO, ROXO)],
    "setor_componentes": [p("placa_mae", (0, 0, 0), (0, 0, 14), 1, "#1F7A5A", AMARELO), p("cooler_torre", (.12, -.14, 0), (0, 0, 14), .9, PRETO, CIANO)],
    "setor_placas": [p("placa_video_tripla", (0, 0, 0), (0, 0, 16), 1, PRETO, ROXO)],
}

if __name__ == "__main__":
    icones.AO_IMPORTAR += [base.tinge, base.cor_do_estudio]
    for n in sys.argv[1:] or ICONES:
        icones.render(n, ICONES[n], os.path.join(icones.RAIZ, "assets/ui/icones", n + ".png"))
