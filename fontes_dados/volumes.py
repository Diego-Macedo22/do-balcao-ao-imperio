#!/usr/bin/env python3
"""Encomendas grandes e carros de carga -> data/volumes.json. Uso: python3 fontes_dados/volumes.py

Medidas do modelo (correios_modelos.py): metros, pé no zero, frente +Z.
pontos: [proteção, x, y, z, tam x, tam y, tam z]: o lugar fraco e o tamanho do que se põe nele ("canto", "espuma" ou "manta").
soltas: as partes que saem. em = onde prendem (e o giro em graus); guarda = como viajam, amarradas no corpo.
fecho: "cinta" ou "engradado". pede: a chave de trabalhos (correios.json) que abre a encomenda."""
import json
from pathlib import Path

ALVO = Path(__file__).resolve().parent.parent / "data" / "volumes.json"


def espelha(lista):
    """[tipo, ±x, ...]: um de cada lado."""
    return [[t, s * x, *r] for t, x, *r in lista for s in (-1, 1)]


volumes = {
    "sofa": {"medida": [1.50, 0.76, 0.72], "fecho": "cinta", "custo": 0, "perfil": [[0, 0.5, 0.84], [0.5, 1, 0.60]],
             "pontos": [["manta", 0, 0.60, -0.20, 1.14, 0.44, 0.36], ["espuma", 0, 0.475, 0.13, 1.06, 0.06, 0.36]] + espelha([["canto", 0.655, 0.34, 0.26, 0.24, 0.48, 0.24]])},
    "geladeira": {"medida": [0.64, 1.40, 0.62], "fecho": "cinta", "em_pe": True,
                  "pontos": [["manta", 0.03, 0.55, 0.32, 0.40, 0.56, 0.07]] + espelha([["canto", 0.27, 1.32, 0.22, 0.16, 0.18, 0.20], ["canto", 0.27, 0.15, 0.24, 0.16, 0.18, 0.18]])},
    "mesa": {"medida": [1.24, 0.72, 0.74], "desmontada": [1.24, 0.24, 0.74], "fecho": "cinta", "corpo": [0, 0.62, 0], "vira": 0.715, "monta": 22,
             "pontos": [["manta", 0, 0.105, 0, 0.84, 0.035, 0.50]] + espelha([["canto", 0.57, 0.06, 0.32, 0.18, 0.12, 0.16], ["canto", 0.57, 0.06, -0.32, 0.18, 0.12, 0.16]]),
             "soltas": [{"modelo": "parte_perna", "em": [x, 0, z, 0, 0, 0], "pega": [x, 0.02, z], "guarda": [0.31, 0.165, -0.15 + 0.10 * i, 0, 0, 90]}
                        for i, (x, z) in enumerate(((-0.52, -0.28), (0.52, -0.28), (-0.52, 0.28), (0.52, 0.28)))]},
    "bicicleta": {"perfil": [[0, 1, 9]], "medida": [1.50, 0.92, 0.50], "desmontada": [1.40, 0.92, 0.50], "fecho": "cinta", "monta": 18,
                  "pontos": [["espuma", 0.06, 0.685, 0, 0.40, 0.10, 0.10], ["canto", -0.46, 0.07, 0, 0.34, 0.14, 0.13], ["manta", 0.47, 0.80, 0, 0.36, 0.19, 0.30]],
                  "soltas": [{"modelo": "parte_roda", "em": [0.46, 0.30, 0, 0, 0, 0], "pega": [0.46, 0.30, 0.05], "guarda": [-0.02, 0.40, 0.115, 0, 0, 0]},
                             {"modelo": "parte_pedal", "em": [-0.10, 0.28, 0.07, 0, 0, 0], "pega": [-0.10, 0.22, 0.09], "guarda": [0.40, 0.84, 0.05, 90, 0, 0]},
                             {"modelo": "parte_pedal", "em": [-0.10, 0.28, -0.05, 180, 0, 0], "pega": [-0.10, 0.36, -0.07], "guarda": [0.52, 0.84, 0.05, 90, 0, 0]}]},
    "televisao": {"medida": [1.26, 0.82, 0.24], "fecho": "engradado",
                  "pontos": [["espuma", 0, 0.45, 0.062, 1.06, 0.54, 0.05]] + espelha([["canto", 0.59, 0.76, 0, 0.16, 0.13, 0.13], ["canto", 0.59, 0.12, 0, 0.16, 0.13, 0.13]])},
    "piano": {"medida": [1.30, 1.08, 0.58], "fecho": "engradado",
              "pontos": [["manta", 0, 1.055, -0.10, 1.10, 0.09, 0.42], ["espuma", 0, 0.715, 0.18, 1.06, 0.09, 0.22]] + espelha([["canto", 0.60, 0.30, 0.18, 0.13, 0.46, 0.24]])},
    "escultura": {"medida": [0.56, 1.18, 0.54], "fecho": "engradado",
                  "pontos": [["espuma", 0, 0.92, 0.15, 0.30, 0.26, 0.12], ["manta", 0, 0.57, 0, 0.62, 0.30, 0.46]] + espelha([["canto", 0.23, 0.09, 0.22, 0.14, 0.18, 0.14]])},
}

# O que as bancadas de proteção custam por peça posta, e quanto cada fecho segura a carga no lugar.
materiais = {"canto": {"cor": "#C99A63", "custo": 1.5}, "espuma": {"cor": "#F7D9E3", "custo": 2.5}, "manta": {"cor": "#5E7FA8", "custo": 3.0},
             "cinta": {"cor": "#F4793B", "custo": 4.0}, "engradado": {"cor": "#D9A066", "custo": 14.0}}

# bau: [x da porta, x da parede da cabine, piso, altura livre, largura livre] no espaço do modelo (ele anda pro +X). banco: onde o quadril apoia.
# velocidades em m/s. estavel: o quanto o carro poupa a carga nas batidas e curvas.
carros = {
    "van_postal": {"bau": [-1.90, 0.56, 0.575, 1.46, 1.50], "banco": [1.00, 0.80, -0.387], "olho": [1.16, 1.63, -0.387], "volante": [1.60, 1.33, -0.387], "corpo": [4.0, 2.08, 1.72], "eixos": [-1.22, 1.38],
                   "velocidade_max": 13.0, "aceleracao": 4.6, "estavel": 0.0},
    "furgao_postal": {"bau": [-2.45, 1.01, 0.575, 1.74, 1.68], "banco": [1.47, 0.80, -0.4275], "olho": [1.66, 1.63, -0.4275], "volante": [2.15, 1.33, -0.4275], "corpo": [5.1, 2.36, 1.90], "eixos": [-1.77, 1.93],
                      "velocidade_max": 12.5, "aceleracao": 4.0, "estavel": 0.25},
    "caminhao_loja": {"bau": [-2.20, 0.82, 0.575, 1.56, 1.60], "banco": [1.25, 0.80, -0.41], "olho": [1.42, 1.63, -0.41], "volante": [1.90, 1.33, -0.41], "corpo": [4.6, 2.18, 1.82], "eixos": [-1.52, 1.68],
                      "velocidade_max": 13.0, "aceleracao": 4.3, "estavel": 0.1},
}

doc = {"_doc": "Encomendas grandes e carros de carga (gerado por fontes_dados/volumes.py; leia lá o que é cada campo).",
       "volumes": volumes, "materiais": materiais, "carros": carros,
       "direcao": {"velocidade_re": 3.2, "freio": 8.5, "atrito": 1.5, "guidao_max": 34.0, "aderencia": 4.6, "inercia_curva": 0.42},
       "dano": {"batida": 0.11, "tranco": 0.05, "solto": 1.8, "espremido": 1.5, "quebra": 0.8},
       "entrega": {"alcance": 26.0, "calma": 70.0, "por_metro": 0.24, "gorjeta": 0.16, "gorjeta_max": 45.0}}


def linhas(d, n=0, fundo=2):
    if isinstance(d, dict) and n < fundo and d:
        t = "  " * (n + 1)
        return "{\n" + ",\n".join("%s%s: %s" % (t, json.dumps(k), linhas(v, n + 1, fundo)) for k, v in d.items()) + "\n" + "  " * n + "}"
    return json.dumps(d, ensure_ascii=False)


ALVO.write_text(linhas(doc) + "\n", encoding="utf-8")
print("volumes.json:", len(volumes), "volumes,", len(carros), "carros")
