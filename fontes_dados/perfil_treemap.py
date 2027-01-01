#!/usr/bin/env python3
"""O mapa da memória de vídeo de uma cena: cada quadro é um tipo de coisa, do tamanho do que pesa na placa.

O número sai do tests/perfil.tscn (categorias e maiores de cada uma). Passe o mouse num quadro pra ver o valor.
Uso: python3 fontes_dados/perfil_treemap.py <perfil.json> <cena> <saida.svg>      (só a biblioteca padrão do Python)
"""
import json
import sys
from html import escape

L, TOPO, A = 1200, 84, 640
TINTA, FRACA = "#191919", "#666666"
CORES = {"textura": "#257de0", "malha": "#eb6834", "guardada": "#8a8a86"}
NOMES = {"desempenho": "Baixa", "normal": "Média", "ultra": "Alta", "maxima": "Máxima"}  # como aparecem nas opções
LEGENDA = [("textura", "textura em uso"), ("malha", "malha em uso"), ("guardada", "na memória, mas fora desta cena")]


def dividir(itens, x, y, w, h):
    """Treemap em fileiras (squarified): devolve [(nome, valor, x, y, w, h)]."""
    itens = [i for i in sorted(itens, key=lambda i: -i[1]) if i[1] > 0]
    fora = []
    while itens:
        total = sum(v for _, v in itens)
        escala = w * h / total
        lado = min(w, h)
        fila, melhor = [], None
        for it in itens:
            nova = fila + [it]
            soma = sum(v for _, v in nova) * escala
            grossa = soma / lado
            pior = max(max(grossa / (v * escala / grossa), (v * escala / grossa) / grossa) for _, v in nova)
            if melhor is not None and pior > melhor:
                break
            fila, melhor = nova, pior
        grossa = sum(v for _, v in fila) * escala / lado
        p = 0.0
        for n, v in fila:
            c = v * escala / grossa
            fora.append((n, v, x, y + p, grossa, c) if w >= h else (n, v, x + p, y, c, grossa))
            p += c
        if w >= h:
            x, w = x + grossa, w - grossa
        else:
            y, h = y + grossa, h - grossa
        itens = itens[len(fila):]
    return fora


def mb(v):
    return ("%.1f MB" % v).replace(".", ",")


def quebrar(s, cabe):
    linhas = [""]
    for p in s.split():
        if linhas[-1] and len(linhas[-1]) + 1 + len(p) > cabe:
            linhas.append(p)
        else:
            linhas[-1] = (linhas[-1] + " " + p).strip()
    return linhas


def desenhar(d, cena):
    m = d["memoria"]
    itens = [(n, v) for n, v in m["categorias"] if v >= 0.05]
    total = sum(v for _, v in itens)
    s = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" font-family="system-ui, sans-serif">' % (L, TOPO + A + 16),
         '<rect width="100%" height="100%" fill="#ffffff"/>',
         '<text x="16" y="32" font-size="22" font-weight="600" fill="%s">Memória de vídeo: %s, qualidade %s</text>' % (TINTA, escape(cena), NOMES.get(d["perfil"], d["perfil"])),
         '<text x="16" y="58" font-size="15" fill="%s">%s no total</text>' % (FRACA, mb(total))]
    x = 190
    for k, nome in LEGENDA:
        s.append('<rect x="%d" y="46" width="14" height="14" rx="3" fill="%s"/><text x="%d" y="58" font-size="15" fill="%s">%s</text>' % (x, CORES[k], x + 21, FRACA, nome))
        x += 40 + len(nome) * 8
    for n, v, x, y, w, h in dividir(itens, 16, TOPO, L - 32, A):
        tipo, nome = n.split(": ", 1)
        if nome.endswith(" (guardada)"):
            tipo, nome = "guardada", "%s: %s" % (tipo, nome[:-11])
        s.append('<g><title>%s: %s (%.0f%%)</title><rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="4" fill="%s"/>' % (escape(n), mb(v), 100 * v / total, x + 1, y + 1, max(w - 2, 1), max(h - 2, 1), CORES[tipo]))
        tam = 16 if min(w, h) > 90 else 13
        linhas = quebrar(nome, int((w - 16) / (tam * 0.56))) + [mb(v)]
        if max(len(t) for t in linhas) * tam * 0.56 <= w - 12 and len(linhas) * tam * 1.25 + 10 <= h:
            for i, t in enumerate(linhas):  # etiqueta em placa clara: a tinta é sempre a mesma em cima das três cores
                if i == 0:
                    s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="3" fill="#ffffff" fill-opacity="0.88"/>' % (x + 5, y + 5, min(max(len(t) for t in linhas) * tam * 0.56 + 10, w - 10), len(linhas) * tam * 1.25 + 4))
                s.append('<text x="%.1f" y="%.1f" font-size="%d" fill="%s"%s>%s</text>' % (x + 10, y + 6 + tam * (1 + i * 1.25), tam, TINTA, ' font-weight="600"' if i == len(linhas) - 1 else "", escape(t)))
        s.append("</g>")
    return "\n".join(s + ["</svg>\n"])


if __name__ == "__main__":
    arq, cena, saida = sys.argv[1:4]
    with open(arq, encoding="utf-8") as f:
        dados = json.load(f)
    if cena not in dados:
        sys.exit("não tem a cena %s; tem: %s" % (cena, ", ".join(dados)))
    with open(saida, "w", encoding="utf-8") as f:
        f.write(desenhar(dados[cena], cena))
    print("gravado", saida)
