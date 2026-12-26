"""Ícones da loja de roupas: os próprios produtos, como em icones_geek.py. Uso: /opt/bpyenv/bin/python fontes_blender/roupas/icones_roupas.py [ids...]"""
import pathlib, sys
sys.path[:0] = [str(pathlib.Path(__file__).resolve().parents[1] / q) for q in ("geek", "esportes", "estudio")]
import icones_esportes as ie
from icones_geek import render

R = "produtos/roupas/"
p = lambda id, pos=(0, 0, 0), giro=0, esc=1.0, c1="#7FA287", c2="#F6EEDF": ie.p(id, pos, (0, 0, giro), esc, c1, c2, R)
OURO, VINHO, ROSE, JEANS, MARINHO, CREME = "#E2B54A", "#B0305C", "#F0A79C", "#4C78B0", "#33456B", "#F6EEDF"
ICONES = {
    "ramo_roupas": [p("polo", (-.05, .06, 0), 12, 1, "#5FA08A", CREME), p("bolsa_couro", (.19, .06, -.62), -12, 1.0, VINHO, OURO)],
    "setor_camisetas": [p("camiseta_listrada", (0, 0, 0), 14, 1, CREME, "#2F9C8A")],
    "setor_calcas": [p("calca_jeans", (0, 0, 0), 16, 1, JEANS, OURO)],
    "setor_vestidos": [p("vestido_florido", (0, 0, 0), 14, 1, "#EE5A86", "#FFFFFF")],
    "setor_intima": [p("cueca", (-.06, .05, .03), 12, 1, "#3E6FB0", CREME), p("meia_par", (.09, -.05, 0), -14, 1, CREME, "#E8443A")],
    "setor_passos": [p("tenis_lona", (-.02, .06, 0), 52, 1, "#E8443A", CREME), p("sandalia", (.06, -.14, 0), 52, 1, "#B9763F", OURO)],
    "setor_infantil": [p("conjunto_infantil", (0, 0, 0), 14, 1, "#F7B733", MARINHO)],
    "setor_social": [p("blazer", (0, 0, 0), 14, 1, MARINHO, OURO)],
    "setor_casacos": [p("moletom", (0, 0, 0), 14, 1, "#D96B45", CREME)],
    "setor_premium": [p("anel", (0, 0, 0), 18, 1, OURO, "#BFEFF5")],
}

if __name__ == "__main__":
    render(sys.argv[1:], ICONES)
