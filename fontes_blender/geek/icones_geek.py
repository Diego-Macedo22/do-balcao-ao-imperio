"""Ícones da loja geek: os próprios produtos, na câmera e no adesivo dos outros. Uso: /opt/bpyenv/bin/python fontes_blender/geek/icones_geek.py [ids...]"""
import os, pathlib, sys
sys.path[:0] = [str(pathlib.Path(__file__).resolve().parents[1] / q) for q in ("esportes", "estudio")]
import icones_esportes as ie
import icones

G = "produtos/geek/"
p = lambda id, pos=(0, 0, 0), giro=0, esc=1.0, c1="#1FA9A6", c2="#FF6F59": ie.p(id, pos, (0, 0, giro), esc, c1, c2, G)
CREME, ESCURO, AMARELO, PITAYA, ROXO, TURQUESA, LARANJA = "#F8F1E2", "#2A2733", "#FFD23F", "#E0408F", "#7A55D8", "#1FA9A6", "#FF9A2E"
ICONES = {
    "ramo_geek": [p("fig_quindim", (-.03, .02, 0), 14, 1, "#F4B62A", "#263B73"), p("jogo_rapido", (.17, .10, 0), -14, 1.25, PITAYA, AMARELO), p("dados_rpg", (.13, -.12, .0), 0, 1.5, TURQUESA, CREME)],
    "setor_figuras": [p("fig_marola", (0, 0, 0), 12)],
    "setor_mangas": [p("almanaque", (.05, .06, 0), -8, 1, "#FF4F93", AMARELO), p("manga", (-.10, -.05, 0), 22, 1.1, ROXO, CREME)],
    "setor_quadrinhos": [p("gibi", (-.03, .05, 0), 10, 1, "#E8443A", AMARELO), p("gibi", (.10, -.03, 0), -10, 1, TURQUESA, "#FFFFFF")],
    "setor_cartas": [p("caixa_cartas", (0, .05, 0), 16, 1, TURQUESA, AMARELO), p("pacote_cartas", (.10, -.09, 0), -10, 1.1, PITAYA, AMARELO)],
    "setor_colecao": [p("globo_neve", (-.04, .04, 0), 0, 1.25, "#7A55D8", "#B9E34B"), p("caneca", (.12, -.10, 0), 20, 1.0, "#F4B62A", "#263B73")],
    "setor_tabuleiro": [p("jogo_grande", (0, .06, 0), 8, 1, "#3F8F56", AMARELO), p("dados_rpg", (.08, -.13, 0), 0, 1.5, "#E8443A", CREME)],
    "setor_cosplay": [p("mascara", (0, 0, 0), 14, 1, "#FFFFFF", PITAYA)],
    "setor_miniaturas": [p("mini_dragao", (0, 0, 0), 16, 1, "#4FA650", "#FFE58F")],
}


def render(quais, lista):
    icones.AO_IMPORTAR += [ie.tinge, ie.cor_do_estudio]
    for n in quais or lista:
        icones.render(n, lista[n], os.path.join(icones.RAIZ, "assets/ui/icones", n + ".png"))


if __name__ == "__main__":
    render(sys.argv[1:], ICONES)
