"""Gera data/pesca.json: varas, iscas, peixes e pontos de pesca. Rodar: python3 fontes_dados/pesca.py"""
import json, os
B, F, M, S = "vara_bambu", "vara_fibra", "vara_molinete", "vara_surf"
# alcance em m; pressa = divide a espera; faro = peso dos peixes raros; controle = largura do verde e tempo pra fisgar;
# forca = kg que aguenta sem sofrer; dura = pescarias até precisar de conserto
V = lambda m, cor, nivel, preco, alcance, pressa, faro, controle, forca, dura: dict(modelo=m, cor=cor, nivel=nivel, preco=preco, alcance=alcance, pressa=pressa, faro=faro, controle=controle, forca=forca, dura=dura)
varas = {
    "bambu": V(B, "#D8B36A", 1, 0, 14, 1.0, 0.0, 1.0, 1.2, 999),
    "caicara": V(B, "#8E5B34", 1, 90, 17, 1.05, 0.05, 1.12, 1.6, 40),
    "fibra_curta": V(F, "#2BA6A0", 4, 180, 20, 1.15, 0.08, 1.15, 2.2, 45),
    "ligeira": V(F, "#FFC24B", 5, 260, 21, 1.45, 0.05, 1.08, 2.0, 42),
    "firme": V(F, "#C8433A", 6, 340, 23, 1.1, 0.12, 1.42, 2.8, 55),
    "molinete": V(M, "#3D7EA6", 7, 520, 30, 1.2, 0.18, 1.25, 4.0, 60),
    "costeira": V(M, "#5B2A6E", 9, 780, 33, 1.25, 0.24, 1.3, 5.5, 70),
    "arremesso": V(S, "#4C9F70", 10, 1050, 46, 1.15, 0.28, 1.2, 6.0, 70),
    "mar_aberto": V(S, "#22303C", 13, 1700, 52, 1.3, 0.36, 1.35, 9.0, 85),
    "mestra": V(S, "#E3B04B", 16, 3200, 60, 1.5, 0.5, 1.55, 12.0, 120),
}
iscas = {
    "massinha": dict(preco=6, un=10, nivel=1, cor="#E9CF9A", atrai=["sardinha", "tainha", "pargo"]),
    "minhoca": dict(preco=9, un=10, nivel=1, cor="#B5654A", atrai=["corvina", "pescada", "tainha"]),
    "camaraozinho": dict(preco=16, un=10, nivel=3, cor="#F0A07E", atrai=["pescada", "robalo", "corvina", "pargo", "badejo"]),
    "sardinha_corte": dict(preco=20, un=10, nivel=6, cor="#9DB4BD", atrai=["garoupa", "badejo", "cavala", "dourado"]),
    "artificial": dict(preco=60, un=25, nivel=8, cor="#FF7A59", atrai=["robalo", "cavala", "dourado", "garoupa"]),
}
# kg de/até; valor por kg na peixaria; peso = frequência; fundo = m de arremesso a partir de onde aparece; briga 0..1
E = lambda cor, de, ate, valor, peso, fundo, briga, usa, locais: dict(cor=cor, kg=[de, ate], valor=valor, peso=peso, fundo=fundo, briga=briga, usa=usa, locais=locais)
T, P, C = "beira", "trapiche", "costao"
especies = {
    "sardinha": E("#A9BCC6", 0.05, 0.15, 14, 10, 0, 0.10, "file_peixe", [T, P]),
    "tainha": E("#8FA3AD", 0.6, 2.2, 17, 8, 6, 0.30, "peixe_inteiro", [T, P]),
    "corvina": E("#C9B994", 0.5, 2.6, 18, 7, 8, 0.35, "peixe_inteiro", [T, P]),
    "pescada": E("#D5D8CF", 0.6, 3.0, 24, 5, 12, 0.40, "file_peixe", [T, P]),
    "pargo": E("#E58A78", 0.4, 1.8, 26, 4, 12, 0.42, "peixe_inteiro", [P, C]),
    "robalo": E("#B9C2A2", 1.0, 5.5, 36, 3, 16, 0.60, "file_peixe", [T, P, C]),
    "cavala": E("#5F8FA8", 1.0, 5.0, 25, 3, 26, 0.68, "file_peixe", [P, C]),
    "badejo": E("#8A7355", 1.5, 7.0, 40, 2, 18, 0.72, "file_peixe", [C]),
    "garoupa": E("#A4553A", 2.0, 9.0, 46, 1.4, 20, 0.80, "file_peixe", [C]),
    "dourado": E("#E0C341", 2.5, 11.0, 42, 1.0, 34, 0.92, "file_peixe", [P, C]),
}
# x, z na cidade; giro: pra onde se arremessa (0 = +Z da cidade)
locais = {
    T: dict(x=69.0, z=-92.5, nivel=1, quiosque=[6.6, 12.4]),
    P: dict(x=54.0, z=-88.0, nivel=5, modelo="trapiche"),
    C: dict(x=132.0, z=-93.5, nivel=8, modelo="costao_pedras"),
}
# armadilha de caranguejo: espera em dias, quantas iscas gasta e quantos no tamanho vêm com cada uma; passou de `dura` dias, fogem
covo = {"espera": 0.3, "dura": 2.0, "gasta": 2, "niveis": {T: 3, P: 5, C: 8}, "bonus": {C: 1},
        "iscas": {"massinha": [1, 2], "minhoca": [1, 3], "camaraozinho": [2, 4], "sardinha_corte": [3, 5]}}
json.dump({
    "_doc": "Pesca (src/pesca/, gerado por fontes_dados/pesca.py). Alternativa ao fornecedor: dá trabalho, sai mais barato e o peixe fresco rende gorjeta. Rio fica pra depois: basta um local novo com espécies próprias (QUIOSQUE.md).",
    "varas": varas, "iscas": iscas, "especies": especies, "locais": locais, "covo": covo,
    "gelo": {"base": 4, "por_caixa": 12, "dias": 2}, "porcoes_por_kg": {"file_peixe": 2.6, "peixe_inteiro": 1.5}, "conserto": 0.25, "gorjeta_fresco": 1.2,
    "atividades": {"pescar": {"cat": "mundo", "xp": 7}, "limpar_peixe": {"cat": "producao", "xp": 5}, "covo": {"cat": "mundo", "xp": 8}},
}, open(os.path.join(os.path.dirname(__file__), "..", "data", "pesca.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
