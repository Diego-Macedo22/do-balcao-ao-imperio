#!/usr/bin/env python3
"""Textos do pedido grande dos outros negócios (FreteDaCasa) e da negociação -> data/textos/frete_*.json. Uso: python3 fontes_dados/frete_textos.py"""
import json
from pathlib import Path

LINHAS = """
fre_festa_aviso|Festa! {n} pratos pra {e}. Pratos prontos vão pro baú do caminhão.|Party! {n} dishes for {e}. Put the finished dishes in the truck.|¡Fiesta! {n} platos para {e}. Los platos listos van a la caja del camión.
fre_caixas_aviso|Pedido grande: {n} produtos pra {e}. Carregue o caminhão!|Big order: {n} items for {e}. Load the truck!|Pedido grande: {n} productos para {e}. ¡Carga el camión!
fre_vazio|Ponha alguma coisa no baú antes|Put something in the truck first|Pon algo en la caja primero
fre_por_prato|Pôr no baú ({n}/{t})|Put in the truck ({n}/{t})|Poner en la caja ({n}/{t})
fre_nao_e_da_festa|Este prato não é da festa|This dish isn't for the party|Este plato no es de la fiesta
fre_por_caixa|Carregar: {o} ({n}/{t})|Load: {o} ({n}/{t})|Cargar: {o} ({n}/{t})
fre_descer|Descer as caixas ({n})|Unload the boxes ({n})|Bajar las cajas ({n})
fre_entregar|Entregar o pedido|Deliver the order|Entregar el pedido
fre_falta|No baú! Faltam {n}|In the truck! {n} to go|¡En la caja! Faltan {n}
fre_tudo_pronto|Tudo no baú: agora é dirigir até lá|All loaded: now drive there|Todo en la caja: ahora a conducir
fre_recebeu|Entregue {e}: R$ {v} + R$ {g} de gorjeta|Delivered {e}: R$ {v} + R$ {g} tip|Entregado {e}: R$ {v} + R$ {g} de propina
fre_perdeu|O pedido grande ficou sem entrega|The big order was never delivered|El pedido grande quedó sin entregar
fre_fala_3|Chegou tudo perfeito! Vocês salvaram o dia!|Everything arrived perfect! You saved the day!|¡Llegó todo perfecto! ¡Salvaron el día!
fre_fala_2|Chegou... meio sacudido, mas chegou.|It arrived... a bit shaken, but it arrived.|Llegó... un poco sacudido, pero llegó.
fre_fala_1|Isso veio de caminhão ou de liquidificador?|Did this come by truck or by blender?|¿Esto vino en camión o en licuadora?
neg_amigo|já fez negócio com você|has dealt with you before|ya hizo negocios contigo
neg_acabou|acabou|gone|se acabó
neg_labia|Sua lábia: {n}/5|Your charm: {n}/5|Tu labia: {n}/5
neg_perto|Estamos chegando a um acordo. Melhora um pouquinho e fechamos: R$ {valor}?|We're almost there. Come down a little and it's a deal: R$ {valor}?|Estamos llegando a un acuerdo. Mejóralo un poco y cerramos: ¿R$ {valor}?
neg_alto|Está bem acima do que eu acho justo. Posso chegar a R$ {valor}.|That's well above what I call fair. I can go up to R$ {valor}.|Está muy por encima de lo que considero justo. Puedo llegar a R$ {valor}.
neg_ultima|Última palavra: R$ {valor}. É pegar ou largar.|Final word: R$ {valor}. Take it or leave it.|Última palabra: R$ {valor}. Lo tomas o lo dejas.
neg_usar_estado|Mostrar a qualidade|Show the quality|Mostrar la calidad
neg_usar_carinho|Contar a história|Tell its story|Contar su historia
neg_usar_pressa|"Tem mais gente querendo"|"Others want it too"|"Hay más interesados"
neg_estado_sim|Olha só, está inteirinho mesmo. Subo pra R$ {valor}.|Well, look at that, it really is spotless. I'll go to R$ {valor}.|Mira, sí que está impecable. Subo a R$ {valor}.
neg_estado_nao|É, está bom. Mas bom eu já esperava. Continuo em R$ {valor}.|Sure, it's good. Good is what I expected. Still R$ {valor}.|Sí, está bien. Pero eso ya lo esperaba. Sigo en R$ {valor}.
neg_estado_irrita|Não vim aqui ver ficha técnica! R$ {valor}.|I didn't come here for a spec sheet! R$ {valor}.|¡No vine a ver una ficha técnica! R$ {valor}.
neg_carinho_sim|Que história bonita... Vale R$ {valor}, vai.|What a lovely story... Alright, R$ {valor}.|Qué historia tan bonita... Vale R$ {valor}, venga.
neg_carinho_nao|Bonito. Mas história não paga conta: R$ {valor}.|Sweet. But stories don't pay bills: R$ {valor}.|Bonito. Pero las historias no pagan cuentas: R$ {valor}.
neg_carinho_irrita|Poupa o drama, estou fazendo conta. R$ {valor}.|Spare me the drama, I'm doing math here. R$ {valor}.|Ahórrate el drama, estoy haciendo cuentas. R$ {valor}.
neg_pressa_sim|Opa, então deixa comigo! R$ {valor}, agora.|Whoa, then it's mine! R$ {valor}, right now.|¡Ey, entonces es mío! R$ {valor}, ahora mismo.
neg_pressa_nao|Sempre tem, né? R$ {valor}.|There always is, isn't there? R$ {valor}.|Siempre hay, ¿no? R$ {valor}.
neg_pressa_irrita|Comigo esse truque não cola. R$ {valor}.|That trick doesn't work on me. R$ {valor}.|Ese truco no funciona conmigo. R$ {valor}.
perfil_apressado|com pressa|in a hurry|con prisa
perfil_sentimental|sentimental|sentimental|sentimental
fre_combinar|Combinar o preço|Agree on a price|Acordar el precio
fre_avulso|Na prateleira sairia por R$ {v}|On the shelf it would cost R$ {v}|En el estante costaría R$ {v}
lab_frete|Pedido grande de caminhão|Big truck order|Pedido grande en camión
"""
for i, l in enumerate(("ptbr", "en", "es")):
    d = {p[0]: p[i + 1] for p in (x.split("|") for x in LINHAS.strip().split("\n"))}
    (Path(__file__).resolve().parent.parent / "data" / "textos" / ("frete_%s.json" % l)).write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(d), "textos")
