#!/usr/bin/env python3
"""Ícones de viagem e dos tamanhos de pizza, e os textos das embalagens. Uso: python3 fontes_dados/embalagens.py"""
from pathlib import Path
import json
from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parent.parent
E = 4
TINTA, KRAFT, CLARO, VERM, QUEIJO, CROSTA = "#4A3428", "#D9A766", "#F3D9A8", "#D0452F", "#FFD15C", "#D98B3A"


def tela():
    im = Image.new("RGBA", (256 * E, 256 * E))
    return im, ImageDraw.Draw(im)


def salva(im, nome):
    im.resize((256, 256), Image.LANCZOS).save(RAIZ / f"assets/ui/icones/{nome}.png")


def e(*v):
    return [x * E for x in v]


def pol(d, pts, cor):
    p = [(x * E, y * E) for x, y in pts]
    d.line(p + [p[0], p[1]], fill=TINTA, width=20 * E, joint="curve")
    d.polygon(p, fill=cor)


im, d = tela()  # saco de papel com alça
d.arc(e(88, 18, 168, 98), 180, 360, fill=TINTA, width=16 * E)
pol(d, [(56, 70), (200, 70), (212, 230), (44, 230)], KRAFT)
pol(d, [(56, 70), (200, 70), (203, 104), (53, 104)], CLARO)
d.ellipse(e(92, 126, 164, 198), fill=VERM)
d.line(e(110, 162, 124, 176, 148, 148), fill="#FFF3DC", width=12 * E, joint="curve")
salva(im, "pra_viagem")

for t, r in (("p", 74), ("m", 94), ("g", 116)):  # pizza que cresce, com a régua embaixo
    im, d = tela()
    c = 128
    d.ellipse(e(c - r, c - r, c + r, c + r), fill=TINTA)
    d.ellipse(e(c - r + 9, c - r + 9, c + r - 9, c + r - 9), fill=CROSTA)
    d.ellipse(e(c - r + 24, c - r + 24, c + r - 24, c + r - 24), fill=QUEIJO)
    for x, y in ((-0.42, -0.3), (0.36, -0.42), (0.45, 0.3), (-0.3, 0.46), (0.02, 0.0)):
        q = 13 + r * 0.05
        d.ellipse(e(c + x * r - q, c + y * r - q, c + x * r + q, c + y * r + q), fill=VERM)
    salva(im, "tam_" + t)

T = {
    "obj_estacao_embalagem": ("Balcão de Embalagem", "Packing Counter", "Mostrador de Empaque"),
    "peca_estacao_embalagem": ("Balcão de Embalagem", "Packing Counter", "Mostrador de Empaque"),
    "emb_dica": ("Abre os pedidos pra viagem e as pizzas P, M e G. A moto também passa a levar tudo embalado.",
                 "Unlocks takeaway orders and S, M and L pizzas. The delivery bike also starts carrying everything packed.",
                 "Abre los pedidos para llevar y las pizzas P, M y G. La moto también empieza a llevar todo empacado."),
    "emb_letra_p": ("P", "S", "P"), "emb_letra_m": ("M", "M", "M"), "emb_letra_g": ("G", "L", "G"),
    "emb_tam_p": ("Pizza pequena", "Small pizza", "Pizza pequeña"),
    "emb_tam_m": ("Pizza média", "Medium pizza", "Pizza mediana"),
    "emb_tam_g": ("Pizza grande", "Large pizza", "Pizza grande"),
    "emb_caixa_p": ("caixa {t}", "{t} box", "caja {t}"), "emb_caixa_m": ("caixa {t}", "{t} box", "caja {t}"),
    "emb_caixa_g": ("caixa {t}", "{t} box", "caja {t}"),
    "emb_caixinha": ("caixinha", "burger box", "cajita"), "emb_saco": ("saco de papel", "paper bag", "bolsa de papel"),
    "emb_pote": ("pote com tampa", "lidded bowl", "envase con tapa"),
    "emb_viagem": ("Pra viagem", "To go", "Para llevar"),
    "emb_bt_tamanho": ("Massa: {t}", "Dough: {t}", "Masa: {t}"),
    "emb_acao_abrir": ("Abrir {nome} · R$ {v}", "Open {nome} · R$ {v}", "Abrir {nome} · R$ {v}"),
    "emb_acao_por": ("Pôr em: {nome}", "Put in: {nome}", "Poner en: {nome}"),
    "emb_acao_dobrar": ("Dobrar a pizza {t} pra entrar em: {nome}", "Fold the {t} pizza to fit in: {nome}", "Doblar la pizza {t} para que entre en: {nome}"),
    "emb_nao_cabe_tudo": ("Só cabe o lanche. Pro resto, use o saco", "Only the sandwich fits. Use the bag for the rest", "Solo cabe el sándwich. Para el resto, usa la bolsa"),
    "emb_nao_serve": ("Isto não vai em: {nome}", "This doesn't go in: {nome}", "Esto no va en: {nome}"),
    "emb_acao_ocupada": ("Termine o pacote que está aí", "Finish the package that's there", "Termina el paquete que está ahí"),
    "emb_acao_guardar": ("Guardar a embalagem", "Put the packaging back", "Guardar el empaque"),
    "emb_acao_escolha": ("Mire na embalagem certa, ali atrás", "Aim at the right packaging, at the back", "Apunta al empaque correcto, ahí atrás"),
    "emb_acao_mire": ("Mire numa pilha pra abrir a embalagem", "Aim at a stack to open the packaging", "Apunta a una pila para abrir el empaque"),
    "emb_acao_por_vazia": ("Abrir a embalagem aqui", "Open the packaging here", "Abrir el empaque aquí"),
    "emb_acao_pegar_vazia": ("Pegar vazia", "Take it empty", "Tomarla vacía"),
    "emb_acao_bebida": ("Pôr a bebida junto", "Add the drink", "Añadir la bebida"),
    "emb_acao_fechar": ("Fechar", "Close it", "Cerrar"),
    "emb_acao_levar": ("Pegar o pacote", "Take the package", "Tomar el paquete"),
    "emb_aviso_dobrou": ("A pizza não cabia: foi dobrada.", "The pizza didn't fit: it got folded.", "La pizza no cabía: fue doblada."),
    "emb_aviso_sobra": ("Sobrou caixa: a pizza vai dançar no caminho.", "The box is too big: the pizza will slide around.", "Sobra caja: la pizza va a bailar en el camino."),
    "emb_aviso_primeira": ("Pedido pra viagem! Leve ao Balcão de Embalagem: {nome}.", "To-go order! Take it to the Packing Counter: {nome}.", "¡Pedido para llevar! Llévalo al Mostrador de Empaque: {nome}."),
    "emb_fala_tam_p": ("Tamanho pequeno.", "Small size.", "Tamaño pequeño."),
    "emb_fala_tam_m": ("Tamanho médio.", "Medium size.", "Tamaño mediano."),
    "emb_fala_tam_g": ("Da grande!", "The large one!", "¡De la grande!"),
    "emb_fala_viagem_1": ("É pra viagem!", "It's to go!", "¡Es para llevar!"),
    "emb_fala_viagem_2": ("Embrulha que eu levo.", "Wrap it up, I'm taking it.", "Envuélvelo que me lo llevo."),
    "emb_fala_viagem_3": ("Vou comer em casa, vendo novela.", "I'll eat it at home, watching my soap.", "Lo como en casa, viendo la novela."),
    "emb_fala_viagem_4": ("Pra levar, que o cachorro está esperando.", "To go, the dog is waiting.", "Para llevar, que el perro está esperando."),
    "emb_recl_sem_embalagem": ("Vou levar isso na mão?!", "I'm carrying this in my hands?!", "¿¡Me lo llevo en la mano!?"),
    "emb_recl_aberta": ("Nem fechou a tampa...", "You didn't even close the lid...", "Ni cerraste la tapa..."),
    "emb_recl_dobrada": ("Você DOBROU a minha pizza?", "You FOLDED my pizza?", "¿DOBLASTE mi pizza?"),
    "emb_recl_sobra": ("Tem uma pizza dançando aqui dentro.", "There's a pizza dancing in here.", "Hay una pizza bailando aquí dentro."),
    "emb_recl_menor": ("Encolheu? Eu pedi maior.", "Did it shrink? I ordered a bigger one.", "¿Se encogió? Pedí una más grande."),
    "emb_recl_maior": ("Nossa, maior do que eu pedi!", "Wow, bigger than I ordered!", "¡Vaya, más grande de lo que pedí!"),
    "emb_diag_sem_embalagem": ("É pra viagem: falta embalar.", "It's to go: it still needs packing.", "Es para llevar: falta empacar."),
    "emb_diag_aberta": ("Falta fechar a embalagem.", "The packaging isn't closed.", "Falta cerrar el empaque."),
    "emb_diag_menor": ("O pedido é de uma pizza maior.", "The order is for a bigger pizza.", "El pedido es de una pizza más grande."),
    "lab_emb_balcao": ("Balcão de Embalagem na loja", "Packing Counter in the store", "Mostrador de Empaque en la tienda"),
    "lab_emb_cliente": ("Freguês pra viagem", "Takeaway customer", "Cliente para llevar"),
    "lab_emb_pizza": ("Pizza pronta na mão", "Ready pizza in hand", "Pizza lista en la mano"),
    "lab_emb_lanche": ("Lanche com fritas na mão", "Sandwich with fries in hand", "Sándwich con papas en la mano"),
}
for i, lin in enumerate(("ptbr", "en", "es")):
    (RAIZ / f"data/textos/embalagem_{lin}.json").write_text(json.dumps({k: v[i] for k, v in T.items()}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
