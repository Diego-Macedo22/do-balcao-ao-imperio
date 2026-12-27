#!/usr/bin/env python3
"""Os desenhos dos pinos do mapa (src/mapa/): silhueta branca de 48 x 48, posta em cima do círculo com a cor da categoria.

    python3 fontes_dados/mapa_icones.py   -> assets/ui/mapa/icones/*.svg
"""
import os, re
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/assets/ui/mapa/icones/"
B = 'fill="#fff"'
L = 'fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"'
F = 'fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"'
I = {
    "loja": f'<path {B} d="M8 9h32l4 11a5 5 0 0 1-8 3 6 6 0 0 1-8 0 6 6 0 0 1-8 0 6 6 0 0 1-8 0 5 5 0 0 1-8-3z"/><path {B} fill-rule="evenodd" d="M9 27h30v13H9zm4 3v7h9v-7zm14 0v10h8V30z"/>',
    "casa": f'<path {B} fill-rule="evenodd" d="M24 6 4 23l3 4 3-2v16h28V25l3 2 3-4zm-4 22h8v13h-8z"/>',
    "kitnet": f'<circle cx="16" cy="18" r="8" {L} stroke-width="5"/><path {L} stroke-width="5" d="m22 24 16 16m-6-6 5-5m0 10 4-4"/>',
    "predio": f'<path {B} fill-rule="evenodd" d="M12 5h24v38h-9v-8h-6v8h-9zm5 6v5h5v-5zm9 0v5h5v-5zm-9 9v5h5v-5zm9 0v5h5v-5z"/>',
    "vende": f'<path {L} d="M11 6v37M11 10h28"/><path {B} d="M17 15h23a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H17a2 2 0 0 1-2-2V17a2 2 0 0 1 2-2z"/><path {L} d="M20 10v5m16-5v5"/>',
    "unidade": f'<path {B} fill-rule="evenodd" d="m24 4 6 9 10-3-3 14H11L8 10l10 3zM11 28h26v14H11zm9 4v10h8V32z"/>',
    "shopping": f'<path {B} fill-rule="evenodd" d="M9 16h30l3 26H6zm7 5a3 3 0 1 0 .1 0zm16 0a3 3 0 1 0 .1 0z"/><path {L} d="M16 21v-6a8 8 0 0 1 16 0v6"/>',
    "mercado": f'<path {L} d="M5 9h6l5 21h19l5-15H13"/><circle cx="18" cy="38" r="4" {B}/><circle cx="33" cy="38" r="4" {B}/>',
    "farmacia": f'<path {B} d="M18 6h12v12h12v12H30v12H18V30H6V18h12z"/>',
    "restaurante": f'<path {L} d="M12 6v11a5 5 0 0 0 10 0V6m-5 0v36"/><path {B} d="M36 5c-6 2-8 9-8 20h5v17h5V5z"/>',
    "bigode": f'<path {B} d="M24 20c-3-6-13-6-15 2-1 4-4 5-7 4 3 8 17 9 22 1 5 8 19 7 22-1-3 1-6 0-7-4-2-8-12-8-15-2z"/>',
    "quiosque": f'<path {B} d="M24 5C12 5 5 13 4 23c4-4 9-4 12 0 2-3 5-4 8-4s6 1 8 4c3-4 8-4 12 0C43 13 36 5 24 5z"/><path {L} d="M24 20v19a4 4 0 0 1-8 0"/>',
    "estadio": f'<circle cx="24" cy="24" r="18" {F}/><path {B} d="m24 15 8 6-3 9H19l-3-9z"/><path {F} d="M24 15V7m8 14 8-3m-11 12 5 8m-15-8-5 8m2-17-8-3"/>',
    "igreja": f'<path {B} fill-rule="evenodd" d="M22 3h4v4h4v4h-4v5l10 8v18h-8V32a4 4 0 0 0-8 0v10h-8V24l10-8v-5h-4V7h4z"/>',
    "parquinho": f'<path {L} d="M6 41 13 8h22l7 33M20 8v20m9-20v20m-12 0h15"/>',
    "quadra": f'<path {F} d="M5 12h38v24H5zM24 12v24"/><circle cx="24" cy="24" r="5" {F}/><path {F} d="M5 19h5v10H5m38-10h-5v10h5"/>',
    "volei": f'<circle cx="24" cy="24" r="18" {F}/><path {F} d="M24 24c0-8 4-13 9-15M24 24c7 4 13 4 18 1M24 24c-7 4-9 10-9 15M24 24C19 17 12 16 7 18"/>',
    "salva_vidas": f'<circle cx="24" cy="24" r="13" fill="none" stroke="#fff" stroke-width="9"/><path d="m12 12 5 5m19-5-5 5m5 19-5-5m-19 5 5-5" stroke="#d9534f" stroke-width="5" stroke-linecap="round"/>',
    "portaria": f'<path {L} d="M8 42V20m0 4h34"/><path {B} d="M4 12h9v30H4z"/><path {L} d="m20 24 4-5m5 5 4-5"/>',
    "fonte": f'<path {L} d="M24 30V16m0 0c0-7-10-7-11 1m11-1c0-7 10-7 11 1"/><path {B} d="M5 28h38c-1 8-7 13-14 13H19C12 41 6 36 5 28z"/>',
    "praia": f'<path {L} d="M4 32c5-5 9-5 13 0s9 5 13 0 9-5 14 0M4 41c5-5 9-5 13 0s9 5 13 0 9-5 14 0"/><circle cx="24" cy="15" r="8" {B}/>',
    "lago": f'<path {L} d="M4 38c5-5 9-5 13 0s9 5 13 0 9-5 14 0"/><path {B} d="M20 4 9 20h6L7 31h10v2h6v-2h10L25 20h6z"/>',
    "ponto": f'<path {B} fill-rule="evenodd" d="M12 5h26l-6 9 6 9H16v20h-4z"/>',
    "missao": f'<path {B} d="M20 5h8l-1 24h-6z"/><circle cx="24" cy="38" r="5" {B}/>',
    "pacote": f'<path {B} fill-rule="evenodd" d="m24 4 18 9v22l-18 9-18-9V13zm0 5-11 5 11 5 11-5zM10 18v14l12 6V24zm28 0-12 6v14l12-6z"/>',
    "moto": f'<circle cx="11" cy="33" r="7" {L}/><circle cx="38" cy="33" r="7" {L}/><path {L} d="M11 33 19 21h13l6 12M30 12h5l3 9M16 16h8"/>',
    # manobras e botões
    "m_direita": f'<path fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round" d="M13 42V25a7 7 0 0 1 7-7h17M28 8l11 10-11 10"/>',
    "m_esquerda": f'<path fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round" d="M35 42V25a7 7 0 0 0-7-7H11M20 8 9 18l11 10"/>',
    "m_frente": f'<path fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round" d="M24 42V8M12 19 24 7l12 12"/>',
    "m_volta": f'<path fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round" d="M35 42V19a10 10 0 0 0-20 0v14M6 25l9 10 9-10"/>',
    "m_rotatoria": f'<path fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round" d="M24 44V34M35 18a12 12 0 1 0-6 14M27 18h9V9"/>',
    "m_chegada": f'<path {B} fill-rule="evenodd" d="M24 4a15 15 0 0 0-15 15c0 10 15 25 15 25s15-15 15-25A15 15 0 0 0 24 4zm0 9a6 6 0 1 1-.1 0z"/>',
}
os.makedirs(RAIZ, exist_ok=True)
for nome, d in I.items():
    d = re.sub(r'stroke-width="\d" ([^>]*stroke-width=)', r'\1', d)  # a grossura escrita no desenho vale mais que a do L
    open(RAIZ + nome + ".svg", "w").write(f'<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 48 48">{d}</svg>\n')
print(len(I), "desenhos")
