#!/usr/bin/env python3
"""Textos das bandejas de andares, do aspirador e das melhorias das motos -> data/textos/equipamentos_*.json.
Uso: python3 fontes_dados/equipamentos_textos.py. Nível, preço e efeito de cada um: data/progressao.json (equipamentos)."""
import json
from pathlib import Path

LINHAS = """
eq_bandeja_dupla|Bandeja dupla|Two-tier tray|Bandeja doble
eqd_bandeja_dupla|Leva até 6 itens. O garçom serve dois pedidos por viagem|Carries up to 6 items. The waiter serves two orders per trip|Lleva hasta 6 cosas. El mesero sirve dos pedidos por viaje
eq_bandeja_tripla|Bandeja tripla|Three-tier tray|Bandeja triple
eqd_bandeja_tripla|Leva até 9 itens. O garçom serve três pedidos por viagem|Carries up to 9 items. The waiter serves three orders per trip|Lleva hasta 9 cosas. El mesero sirve tres pedidos por viaje
eq_vassoura_larga|Vassoura larga|Wide broom|Escoba ancha
eqd_vassoura_larga|Uma passada a menos por monte de sujeira. Com a pá, basta uma.|One less sweep per pile. With the dustpan, just one.|Una pasada menos por montón. Con el recogedor basta una.
eq_mop_microfibra|Esfregão de microfibra|Microfiber mop|Trapeador de microfibra
eqd_mop_microfibra|O piso seca na metade do tempo e o zelador esfrega 25% mais rápido.|Floors dry in half the time and janitors mop in 25% less time.|El suelo seca en la mitad del tiempo y el conserje tarda un 25% menos.
eq_aspirador_pro|Aspirador profissional|Professional vacuum|Aspiradora profesional
eqd_aspirador_pro|Alcance de 1,35 m e copo para 12 resíduos secos. O zelador também usa.|1.35 m reach and room for 12 dry scraps. Janitors use it too.|Alcance de 1,35 m y depósito para 12 residuos secos. También lo usa el conserje.
eq_aspirador|Aspirador|Vacuum cleaner|Aspiradora
eqd_aspirador|Liga e passa por cima: puxa a sujeira seca. Não tira mancha|Switch it on and walk over dry dirt. Won't remove stains|Se enciende y se pasa por encima: aspira lo seco. No quita manchas
asp_ligar|Ligar o aspirador|Turn the vacuum on|Encender la aspiradora
asp_desligar|Desligar o aspirador|Turn the vacuum off|Apagar la aspiradora
asp_cheio|Aspirador cheio: esvazie na lixeira|Vacuum full: empty it in the trash bin|Aspiradora llena: vacíala en la basura
asp_encheu|O copo do aspirador encheu. Esvazie na lixeira.|The vacuum cup is full. Empty it in the trash bin.|El depósito de la aspiradora se llenó. Vacíalo en la basura.
asp_esvaziar|Esvaziar o aspirador ({n}/{t})|Empty the vacuum ({n}/{t})|Vaciar la aspiradora ({n}/{t})
asp_nao_tira|!Aspirador não tira mancha: use o esfregão|!The vacuum can't remove stains: use the mop|!La aspiradora no quita manchas: usa el trapeador
eq_moto_bau|Baú duplo da moto|Double bike box|Baúl doble de la moto
eqd_moto_bau|O entregador leva 2 pedidos por viagem|The courier takes 2 orders per trip|El repartidor lleva 2 pedidos por viaje
eq_moto_bau_grande|Baú grande da moto|Big bike box|Baúl grande de la moto
eqd_moto_bau_grande|O entregador leva 3 pedidos por viagem|The courier takes 3 orders per trip|El repartidor lleva 3 pedidos por viaje
rota_estado|{e} · Prazo {s} s · Sabor {p}%|{e} · Time left {s} s · Flavor {p}%|{e} · Plazo {s} s · Sabor {p}%
rota_aceitar|Entregar de moto|Take a bike order|Repartir en moto
rota_voltar|Retomar rota de entrega|Resume delivery route|Retomar ruta de reparto
rota_cozinha|Prepare o pedido {n} e leve o prato à sua moto.|Prepare order {n} and take the dish to your bike.|Prepara el pedido {n} y lleva el plato a tu moto.
rota_guardar|Guardar o prato na moto|Pack the dish on the bike|Guardar el plato en la moto
rota_levar|Siga até {e}. Estacione perto do cliente e desça para entregar.|Ride to {e}. Park near the customer and get off to deliver.|Ve a {e}. Estaciona cerca del cliente y baja para entregar.
rota_estacionar|Estacione a moto a até 10 m e desça|Park the bike within 10 m and get off|Aparca la moto a menos de 10 m y baja
eq_forro_termico|Forro térmico|Insulated liner|Forro térmico
eqd_forro_termico|Conserva o sabor por 90 s em vez de 45 s nas motos e no caminhão. O prazo não muda.|Keeps food fresh for 90 s instead of 45 s on bikes and trucks. Same deadlines.|Conserva el sabor 90 s en vez de 45 s en motos y camiones. Mismo plazo.
eq_suspensao_carga|Suspensão de carga|Cargo suspension|Suspensión de carga
eqd_suspensao_carga|45% menos impacto nas curvas e freadas dos caminhões. Batidas ainda estragam a carga.|45% less shock when turning and braking in trucks. Crashes still damage cargo.|45% menos impacto al girar y frenar en camiones. Los choques aún dañan la carga.
eq_moto_gps|Celular no guidão|Handlebar phone|Celular en el manubrio
eqd_moto_gps|Com a rota na frente, as entregas atrasam menos|With the route in sight, fewer late deliveries|Con la ruta a la vista, menos entregas tarde
eq_moto_motor|Motor preparado|Tuned engine|Motor preparado
eqd_moto_motor|Entregas 25% mais rápidas, e a sua moto também corre mais|Deliveries 25% faster, and your own bike goes faster too|Entregas 25% más rápidas, y tu moto también corre más
moto_sai_ja|Mandar sair já ({n}/{t} no baú)|Send off now ({n}/{t} in the box)|Que salga ya ({n}/{t} en el baúl)
moto_espera|No baú: {n}/{t}. O entregador espera um pouco pelo próximo.|In the box: {n}/{t}. The courier waits a bit for the next one.|En el baúl: {n}/{t}. El repartidor espera un poco por el próximo.
moto_saiu_com|O entregador saiu com {n} pedidos|The courier left with {n} orders|El repartidor salió con {n} pedidos
"""
for i, l in enumerate(("ptbr", "en", "es")):
    d = {p[0]: p[i + 1] for p in (x.split("|") for x in LINHAS.strip().split("\n"))}
    (Path(__file__).resolve().parent.parent / "data" / "textos" / ("equipamentos_%s.json" % l)).write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(d), "textos")
