# Som do jogo

Padrão: DIRECAO_ARTE.md, seção 6. Código: `src/core/som.gd` (canais e regras) e `Visuais.tocar/tocar_em` (quem toca).
Todos os sons saem de `fontes_audio/gerar.py` (síntese em Python, sementes fixas: rodar de novo dá o mesmo som).

> Ninguém ouviu estes sons ao fazer: as decisões vêm de medida (pico, volume, espectro, envelope). O ouvido final é o do Diego.

## O som de "tontura": o que era

**Eram `vozerio_leve.wav` e `vozerio_cheio.wav`**, a "conversa do salão". Tocavam em laço sempre que havia 1 cliente ou
mais (`loja.gd`, `_ambiente_som`), ou seja, quase o dia inteiro.

| Medida | vozerio_leve | vozerio_cheio | gravação real de bar* | salao_leve (novo) | salao_cheio (novo) |
|---|---|---|---|---|---|
| Pulsação do volume: pico sobre o fundo (0,8 a 15 Hz) | **318×** | **72×** | 8× | 17× | 9× |
| Oscilação lenta do volume (0,5 a 2 Hz) | **0,65** | 0,22 | 0,14 | 0,15 | 0,12 |
| Tamanho do laço | 5,2 s (metade em silêncio) | 6,2 s | — | 26 s | 26 s |

*Só pra comparar os números; nenhuma gravação de terceiros entrou no jogo.

- **No espectrograma** não há voz: são poucos tons puros que mergulham até perto de 0 Hz e sobem a 1 a 3 kHz, em arco, de
  3 a 7 vezes por segundo. Um tom que sobe e desce sem parar é o efeito clássico de "tontura".
- **A causa provável, no gerador antigo:** a forma do arco crescendo dentro de cada frase é a marca do erro
  `sin(2π·f(t)·t)`. O certo é somar a fase a cada amostra. O script antigo não está no repositório, então isso é
  dedução pela forma da onda. Os `resmungo_grave/medio/agudo` têm o mesmo defeito (varrem 2,5 a 3,5 oitavas).
- **De onde veio:** pacote de sons da Marin, pedido em 2026-12-16 (COMUNICACAO.md) e enviado no commit `5677bac` (2026-12-17).
- **O que foi descartado:** a lógica (não reiniciava a cada quadro, parava sem cliente); `carne_chapa` e `fritadeira`
  (ruído liso, sem tom, modulação ≤ 0,02); `agua_pia`, `brilho`, `estrela_charme` (curtos, um por ação). `motor` tremia a
  4 e 8 Hz, mas só quando o caminhão passa; foi refeito também.
- **A correção:** os dois arquivos saíram e entraram `salao_leve` e `salao_cheio`: 8 e 15 vozes desencontradas, cada
  frase com sílabas sorteadas, com a fase certa, mais talher e louça ao longe. São escritos num anel, sem emenda. O código agora
  tem um player por som, cruza os dois sem degrau e tem folga pra não ficar trocando entre 3 e 4 clientes.
- **Também achado:** o liquidificador tocava o som da **fritadeira** (apelido `"fritando"`), pegar qualquer coisa tocava
  "ingrediente no prato" (um bipe) e jogar no lixo tocava louça.

## Como usar

```gdscript
Visuais.tocar("faca_corte_unico", -3.0)          # efeito: sorteia variação, varia o tom ±5%, escolhe o canal
Visuais.tocar_em("sino_entrada", pos, -1.0)      # com lugar no mundo
Som.CANAIS                                       # "Geral", "Efeitos", "Ambiente", "Interface", "Vozes"
Som.volume("Ambiente")                           # 0..1
Som.definir_volume("Ambiente", 0.5)              # aplica e salva em user://som.cfg (0 = mudo)
Som.levar(player, alvo_db, delta)                # laço: liga, cruza e desliga sozinho; pode chamar todo quadro
```

- **Som novo:** função em `fontes_audio/efeitos.py`, linha em `SONS`, `python3 fontes_audio/gerar.py assets/audio nome`, reimportar.
- **Variações:** `id_1.wav`, `id_2.wav`... são achadas sozinhas. Nunca repete a última.
- **Trava:** o mesmo som não dispara duas vezes em 60 ms (sino da porta: 700 ms). Ajuste em `Som.TRAVA_MS`.
- **Som em laço** precisa de `loop=true` (.ogg) ou `edit/loop_mode=2` (.wav) no arquivo `.import`.
- **Canais** em `default_bus_layout.tres`: limitador no geral (+3 dB, teto −1 dB) e sala bem curta em Efeitos (7%) e Vozes (9%).
- `restaurar_assets.py` não sobrescreve som que já existe (os `.b64` antigos de `assets_binarios/` são os sons velhos).

## Auditoria

Volume em LUFS: momentâneo máximo (400 ms) nos efeitos, porque a medida integrada não serve pra som curto; integrado no ambiente.
Pico em dBFS, o maior entre as variações. "Onde toca" = arquivo:linha em `src/` no dia da auditoria (2026-12-24).

| Som | Onde toca | Antes (pico / volume) | Agora (pico / volume) | Var. | Veredito | Motivo |
|---|---|---|---|---|---|---|
| `agua_pia` | pia:68 | −2,5 / −14,0 | −6,8 / −19,1 | 2 | refaz | ruído liso; agora água, bolhas e dois pratos |
| `anotar` | delivery:144, loja:1546 | −12,2 / −25,3 | −4,1 / −19,1 | 3 | refaz | chiado único; agora riscos de caneta |
| `apito_fiscal` | fiscal:22 | −6,9 / −10,1 | −14,9 / −18,0 | 1 | ajusta mixagem | cumpre o papel; vinha 8 dB acima dos outros |
| `apito_pronto` | fritadeira:647, chapa:313, forno_pizza:360 | −2,2 / −5,9 | −6,9 / −18,0 | 1 | refaz | bipe puro, um dos mais altos do jogo |
| `bebendo` | cliente:528 | −2,2 / −10,6 | −5,8 / −20,0 | 2 | refaz | tom puro subindo sem parar; agora três goles |
| `brilho` | loja:1938 | −8,4 / −18,1 | −7,5 / −20,0 | 1 | refaz | três bipes; agora barra de metal, mesma escala |
| `buzina` | entregas:148 | −6,8 / −13,4 | −9,4 / −18,1 | 1 | refaz | onda quadrada dura; agora duas cornetas macias |
| `cadeira_arrastando` | cliente:220, cliente:286 | −2,2 / −8,8 | −3,6 / −20,1 | 3 | refaz | só chiado agudo; agora madeira que gruda e solta |
| `caixa_batendo` | caixa_entrega:50 | −0,5 / −19,8 | −3,1 / −18,6 | 3 | refaz | pico −0,5; agora papelão oco |
| `caixa_dinheiro` | entregas:65, entregas:69, entregas:108, modo_obra:605 | −6,0 / −8,1 | −3,5 / −18,2 | 1 | refaz | bipe; agora notas de papel e moedas |
| `caixa_registradora` | loja:1662 | −6,0 / −14,7 | −4,5 / −17,5 | 1 | refaz | dois bipes; agora tecla, sininho, trilho, batida e moedas |
| `canudo_final` | cliente:519 | −2,2 / −8,4 | −7,9 / −20,2 | 2 | refaz | assobio puro de 0,7 a 1,2 kHz |
| `carne_chapa` | modo_bancada:464 | −2,2 / −10,3 | −10,1 / −18,9 | 1 | fica, ajusta | o Diego gosta: mesmo material, laço de 8 s sem emenda, volume no padrão |
| `chapa_chiando` | fogao:307, chapa:202, chapa:222 | −14,9 / −19,9 | −3,1 / −18,0 | 3 | refaz | só acima de 8 kHz e baixo; agora encosta, chia e respinga |
| `comemoracao` | hud:334, dia_zero:144, jogo:639 | −6,0 / −10,3 | −3,1 / −16,2 | 1 | refaz | quatro bipes; agora melodia da casa com palmas |
| `comendo` | cliente:524 | −2,2 / −10,0 | −4,0 / −20,0 | 3 | refaz | ruído branco; agora mastigação abafada |
| `contratou` | tela_computador:273, tela_computador:761, hud:320 | −6,9 / −14,2 | −6,1 / −17,0 | 1 | refaz | bipe; agora barra de metal em dó |
| `cortar` | bancada_pizza:408, funcionario:580 | −0,3 / −15,7 | −3,1 / −18,2 | 3 | refaz | pico −0,3; agora lâmina que puxa e bate na tábua |
| `embrulhar` | — | −10,5 / −18,3 | — | — | sem uso | não apagado |
| `embrulhar_som` | tela_pizza:120, tela_montagem:87, bancada_montagem:582 | −2,2 / −10,6 | −3,1 / −18,4 | 3 | refaz | ruído liso; agora três dobras de papel |
| `erro_pedido` | cliente:576, modo_bancada:358, modo_bancada:399 | −6,0 / −11,4 | −3,2 / −18,0 | 1 | refaz | dois bipes graves; agora duas notas de madeira |
| `estrela_charme` | modo_obra:712, modo_obra:813, loja:384, loja:432 e mais 1 | −6,0 / −7,8 | −6,9 / −18,0 | 1 | refaz | agudo (até 2,6 kHz) e alto demais |
| `faca_cortando` | bancada_montagem:358 | −2,2 / −11,4 | −3,1 / −18,3 | 3 | refaz | sem tábua |
| `faca_corte_unico` | bancada_montagem:97, bancada_pizza:192 | −2,2 / −15,4 | −3,1 / −19,6 | 4 | refaz | um só, repetia igual |
| `fritadeira` | fritadeira:361, fritadeira:571 | −2,2 / −12,4 | −3,1 / −18,0 | 2 | refaz | ruído liso; agora mergulho e óleo borbulhando |
| `geladeira_abrindo` | geladeira:30, geladeira:40 | −2,2 / −11,4 | −3,1 / −18,0 | 2 | refaz | só grave; agora borracha, ar e garrafas |
| `ingrediente_prato` | bancada_pizza:155, bancada_pizza:347, bancada_pizza:362, bancada_pizza:453 | −2,2 / −13,2 | −3,1 / −20,9 | 4 | refaz | bipe de 470 Hz |
| `mapa_abrir` | tela_mapa:18 | −6,8 / −21,3 | −3,1 / −19,1 | 1 | refaz | bipe de 500 Hz e ruído grave; agora estalos de papel |
| `medalha` | modo_bancada:421, obra:83, fiscal:121, jogo:639 e mais 2 | −2,5 / −10,9 | −4,8 / −17,0 | 1 | refaz | energia em 3,2 kHz, fina; agora mesma escala dos outros prêmios |
| `moedas` | tela_venda:115, dinheiro_balcao:69 | −9,4 / −20,2 | −3,8 / −19,0 | 3 | refaz | chiado de 11 kHz, sem moeda |
| `mordida_crocante` | cliente:524 | −2,2 / −8,9 | −3,1 / −19,2 | 4 | refaz | ruído de 10 kHz, alto; agora croc e mastigada |
| `moto_chegando` | delivery:390 | −6,9 / −14,4 | −5,4 / −18,1 | 1 | refaz | pulsação regular de 13 Hz, tom de órgão; agora explosão por explosão |
| `moto_saindo` | moto_jogador:79, delivery:372 | −6,9 / −14,5 | −5,7 / −18,1 | 1 | refaz | mesma pulsação de 13 Hz |
| `motor` | entregas:140 | −11,1 / −21,8 | −4,0 / −18,8 | 1 | refaz | tremor de 4 e 8 Hz e degrau na emenda (3,6× o normal) |
| `nivel_subiu` | hud:343 | −6,0 / −10,3 | −3,1 / −16,0 | 1 | refaz | bipes |
| `ovo_fritando` | — | −22,5 / −30,6 | — | — | sem uso | não apagado |
| `panela_pf` | — | −18,7 / −29,4 | — | — | sem uso | não apagado |
| `passos` | jogador:122 | −2,2 / −14,8 | −3,1 / −20,7 | 5 | refaz | um só, repetia igual |
| `pc_desliga` | tela_computador:802 | −25,5 / −33,7 | −6,2 / −19,0 | 1 | refaz | quase inaudível |
| `pc_liga` | tela_computador:943 | −25,4 / −33,6 | −5,6 / −19,0 | 1 | refaz | quase inaudível |
| `pop_ui` | tela_conquistas:109, transicao_dia:202, tutorial:98, tela_computador:1030 e mais 7 | −6,8 / −18,8 | −3,1 / −21,0 | 3 | refaz | bipe; agora toque de madeira |
| `porta_enrolar` | transicao_dia:59, loja:1245 | −8,7 / −14,2 | −3,1 / −17,3 | 1 | refaz | zumbido parado com chiado; agora lâmina por lâmina e batida no fim |
| `prato_colocado` | bancada_pizza:244, bancada_pizza:303, bancada_pizza:322 | −2,2 / −15,7 | −3,1 / −18,3 | 3 | refaz | bipe; agora louça na madeira |
| `pratos_louca` | prato_na_mesa:198, loja:1895, pia:57 | −2,2 / −5,8 | −3,1 / −19,0 | 3 | refaz | o mais alto do jogo (−6 de média), tom puro |
| `puf` | entregas:423 | −6,0 / −22,1 | −3,1 / −18,1 | 1 | refaz | sopro fraco; agora fita e papelão |
| `repor` | lanche_pronto:99, lanche_pronto:104, geladeira:36, item_solto:75 e mais 9 | −8,0 / −20,5 | −3,1 / −19,7 | 3 | refaz | bipe grave |
| `resmungo_agudo` | cliente:501 | −2,2 / −11,8 | −6,5 / −19,0 | 3 | refaz | mesmo defeito do vozerio: tom varrendo 2,5 a 3,5 oitavas |
| `resmungo_bravo` | cliente:501 | −2,2 / −8,3 | −4,6 / −18,2 | 3 | refaz | bipe em degraus; agora voz com vogais |
| `resmungo_feliz` | cliente:501 | −2,2 / −7,6 | −5,8 / −18,0 | 3 | refaz | bipe em degraus; agora voz com vogais |
| `resmungo_grave` | cliente:501 | −2,2 / −12,8 | −4,3 / −19,0 | 3 | refaz | mesmo defeito do vozerio: tom varrendo 2,5 a 3,5 oitavas |
| `resmungo_medio` | cliente:501 | −2,2 / −12,2 | −5,2 / −19,0 | 3 | refaz | mesmo defeito do vozerio: tom varrendo 2,5 a 3,5 oitavas |
| `resmungo_surpreso` | cliente:501 | −2,2 / −9,8 | −4,8 / −18,0 | 3 | refaz | bipe em degraus; agora voz com vogais |
| `sino_bancada` | loja:1600, maquina_bebida:193 | −2,2 / −8,3 | −6,6 / −18,0 | 1 | refaz | um tom puro só, de 2,6 kHz |
| `sino_entrada` | cliente:166 | −2,2 / −10,1 | −10,2 / −20,0 | 3 | refaz | dois tons puros sem corpo de sino; agora 2 ou 3 batidas de latão |
| `sino_moto` | delivery:396 | −2,3 / −12,8 | −7,6 / −18,0 | 1 | ajusta mixagem | já tem corpo de sino; só estava alto |
| `sino_porta` | — | −2,2 / −10,1 | — | — | sem uso | não apagado |
| `spray` | modo_obra:757, mao_ferramenta:204 | −4,2 / −16,9 | −3,1 / −20,0 | 3 | refaz | um só |
| `transicao_dia` | transicao_dia:168 | −27,8 / −35,0 | −3,7 / −18,0 | 1 | refaz | quase inaudível |
| `vassoura` | sujeira:188, abandono:96, ajudante:430 | −10,5 / −14,4 | −3,9 / −19,2 | 3 | refaz | ruído branco; agora cerdas |
| `vassoura_lancou` | loja:1964 | −7,0 / −14,4 | −3,1 / −17,1 | 2 | refaz | apito subindo de 0,4 a 2,5 kHz; agora ar, pancada e pó |
| `virar_carne` | — | −4,4 / −12,8 | — | — | sem uso | não apagado |
| `virar_carne_som` | chapa:223 | −2,2 / −9,3 | −3,1 / −18,0 | 2 | refaz | ruído liso; agora espátula, queda e chiado |
| `vozerio_cheio` | — | −2,2 / −11,2 | — | — | **sai** | **o som de tontura**; entra `salao_cheio` |
| `vozerio_leve` | — | −2,2 / −11,9 | — | — | **sai** | **o som de tontura** (ver acima); entra `salao_leve` |
| `whoosh` | tela_pizza:111, porta:57, forno_pizza:281, forno_pizza:302 e mais 2 | 2,3 / −9,2 | −4,8 / −20,0 | 3 | refaz | estourava (pico +2,3 dB) |
| `salao_leve` | loja:_ambiente_som | — | −13,7 / −30,2 | 1 | **novo** | conversa de 8 vozes sem palavras, louça ao longe; 26 s |
| `salao_cheio` | loja:_ambiente_som | — | −15,3 / −30,2 | 1 | **novo** | 15 vozes, mais louça; 26 s |
| `rua_dia` | loja:_ambiente_som | — | −13,4 / −30,2 | 1 | **novo** | três passarinhos e carro longe; 26 s |
| `rua_noite` | loja:_ambiente_som | — | −14,9 / −30,1 | 1 | **novo** | três grilos fora de compasso; 26 s |
| `cliente_saindo` | cliente:170 | — | −3,1 / −20,0 | 2 | **novo** | sininho fraco e a porta encostando |
| `pedido_entregue` | cliente:299, loja:1561 | — | −3,1 / −18,0 | 2 | **novo** | prato na mesa e tum-tim |
| `pegar` | suporte_vassoura:141, suporte_vassoura:148, decoracao_viva:99, lanche_pronto:109 e mais 8 | — | −3,1 / −19,0 | 3 | **novo** | era o som de ingrediente no prato |
| `lixo` | tela_pizza:103, lixeira:85, lixeira:107 | — | −3,1 / −18,1 | 3 | **novo** | era o som de louça quebrando na pia |
| `servir_bebida` | maquina_bebida:277 | — | −7,6 / −20,1 | 2 | **novo** | era o som de repor; agora o copo enche |
| `liquidificador` | maquina_bebida:275 | — | −7,0 / −20,1 | 1 | **novo** | era o som da **fritadeira** |
| `esfregar` | limpeza com esfregão (mofo, mancha) | — | −3,8 / −19,0 | 3 | **novo** | não tinha som próprio; pano molhado, 3 vaivéns de 0,34 s (1,06 s) |
| `limpou` | mancha ou mofo que sumiu | — | −3,2 / −20,0 | 2 | **novo** | retorno de "ficou limpo": rangido do pano e brilhinho (0,41 s) |
| `teia` | teia derrubada | — | −3,2 / −20,0 | 2 | **novo** | era o som da vassoura; fios secos arrebentando (0,42 s) |
| `interruptor` | interruptor do Dia 0 | — | −3,1 / −22,7 | 1 | **novo** | era o som de `pegar`; tecla antiga, clique duplo (0,13 s) |
| `lampada_acende` | luz do Dia 0, junto do interruptor | — | −9,4 / −25,0 | 1 | **novo** | tubo velho: duas tentativas, pega e o zumbido assenta (0,70 s); baixo de propósito |
| `camera_troca` | troca de câmera (canal Interface) | — | −5,8 / −20,0 | 1 | **novo** | ar macio, mais grave que o `whoosh` (0,36 s) |

**Vozes dos clientes fixos** (`assets/audio/vozes/`, 6 falas): ficam. Só mixagem: picos de −0,8 a −5,3 foram pra −4 ou menos, todas em −18 LUFS.

**Sem uso no código** (não apagados, podem sair quando alguém confirmar): `embrulhar`, `virar_carne`, `sino_porta`, `ovo_fritando`, `panela_pf`.

Batidas muito curtas (`passos`, `pop_ui`, `ingrediente_prato`, cerca de 0,1 s) ficam em −21: subir mais exigiria esmagar a batida no teto de −3 dBFS.
O `interruptor` fica em −22,7 pelo mesmo motivo: mais alto, o limitador igualava o primeiro clique (fraco) ao segundo (forte).

**Sons da faxina (2026-12-24), conferidos por medida, sem ouvir:** começam e terminam em zero, DC abaixo de 0,0001 e nenhuma
amostra estourada. Metade da energia do `esfregar` fica abaixo de 1,3 kHz; na `vassoura`, abaixo de 4 kHz: um é molhado e abafado, a outra é seca.
A `teia` cresce até soltar, em vez de varrer duas vezes. `esfregar` tem trava de 300 ms; `limpou`, 150 ms (várias manchas juntas soam uma vez).

## Moto, minigames novos e obra (2026-12-24)

Todos novos, em `fontes_audio/efeitos.py`. Pico e volume medidos no arquivo (o pior caso entre as variações); laço em LUFS médio, efeito em LUFS momentâneo.

| Som | Dura | Pico / volume | Var. | O que é |
|---|---|---|---|---|
| `moto_motor` | 2,00 s, **laço** | −6,7 / −22,0 | 1 | 125 de um cilindro girando: 32 explosões por segundo (3.840 rpm no pitch 1) e válvula de máquina de costura |
| `moto_lenta` | 2,00 s, **laço** | −4,7 / −23,0 | 1 | marcha lenta: 10 "pof" por segundo (1.200 rpm), nenhum igual ao outro |
| `moto_vento` | 3,00 s, **laço** | −13,0 / −26,0 | 1 | ar no rosto: grave, lufadas rasas, sem assobio |
| `moto_freada` | 0,50 s | −7,4 / −20,0 | 1 | borracha segurando, metade da energia abaixo de 1,2 kHz |
| `moto_ligar` | 0,95 s | −5,4 / −19,0 | 1 | relê, partida elétrica em três giros, o motor pega e assenta |
| `carretilha_corte` | 0,31 a 0,36 s | −3,1 / −19,0 | 3 | rodinha na tábua, casca crocante e o toque no fim |
| `pizza_separa` | 0,19 s | −3,2 / −20,0 | 2 | casca estala, queijo solta |
| `encaixe_perfeito` | 0,37 s | −3,2 / −18,0 | 1 | "plim": dó e sol na barra de metal, madeira embaixo |
| `encaixe_bom` | 0,18 s | −3,1 / −20,1 | 1 | um toque de madeira em sol, sem brilho |
| `encaixe_torto` | 0,25 s | −3,1 / −20,0 | 1 | "plof" de almofada que balança |
| `sopa_borbulha` | 3,00 s, **laço** | −5,9 / −23,0 | 1 | caldo grosso: bolhas graves em intervalos soltos e bolhinhas |
| `colher_mexe` | 0,40 s | −6,6 / −21,0 | 3 | o caldo gira, a colher de pau encosta na panela |
| `ingrediente_agua` | 0,27 a 0,29 s | −3,1 / −19,0 | 3 | "plop" com respingo e gotinhas |
| `concha_serve` | 0,90 s | −8,1 / −20,0 | 1 | a tigela enche: o tom sobe de 230 para 650 Hz |
| `bacon_fritando` | 2,50 s, **laço** | −3,2 / −21,0 | 1 | chiado mais fino que o da carne, com estalos |
| `tira_no_ponto` | 0,27 s | −5,2 / −20,0 | 1 | cristal: mi e sol agudos |
| `sal_polvilha` | 0,25 s | −3,2 / −23,0 | 3 | duas sacudidinhas de grão fino |
| `sacode_tigela` | 0,24 a 0,26 s | −3,1 / −19,1 | 3 | três baques molhados no inox |
| `bisnaga_aperta` | 0,40 s | −9,7 / −23,0 | 2 | fio de molho, discreto |
| `colherada_prato` | 0,13 a 0,16 s | −3,1 / −20,6 | 3 | arroz e feijão pousam, metal na louça |
| `obra_confirma` | 0,27 s | −3,1 / −19,0 | 1 | madeira subindo, sol e dó (canal Interface) |
| `obra_cancela` | 0,20 s | −3,1 / −21,0 | 1 | madeira descendo, ré e lá (canal Interface) |
| `moveis_ocupado` | 0,18 s | −3,2 / −21,0 | 1 | "não dá agora": dois toques abafados iguais (canal Interface) |

**Laços:** nascem num anel (`_no_anel`, `_anel_ruido`): o que passa do fim entra pelo começo, então não há emenda. Tocar com
`Som.criar_laco(id, nome)` + `Som.levar(player, alvo_db, delta)` todo quadro; tom em `player.pitch_scale`.

| Laço | Pitch | Dica |
|---|---|---|
| `moto_lenta` | 0,9 a 1,6 | parada e saindo; cruza com o motor na arrancada |
| `moto_motor` | 0,7 a 2,2 | rpm = 3.840 × pitch; 0,7 emenda com a lenta em 1,6 |
| `moto_vento` | 0,8 a 1,3 | quem manda é o volume: mudo devagar, 0 dB na velocidade máxima |
| `sopa_borbulha` | 0,85 a 1,2 | mais fogo = um pouco mais agudo e mais alto |
| `bacon_fritando` | 0,95 a 1,1 | quase fixo; varie o volume |

**Conferido por medida, sem ouvir:** nenhum pico acima de −3 dBFS, nenhuma amostra estourada, DC abaixo de 0,003. Os cinco laços foram
gravados saindo do próprio motor de áudio do Godot em pitch 0,7, 1, 1,5 e 2,2: na emenda não há degrau maior que no resto do som.
Som musical (`encaixe_perfeito`, `encaixe_bom`, `tira_no_ponto`) e a moto ficam fora da variação de ±5% (`Som.TOM_FIXO`).

## Loja de esportes (25/12/2026)
Feitos por código em `fontes_dados/sons_esportes.py`: `bip_caixa` (leitor), `sacola_papel`, `cabide_arara`, `caixa_abre`,
`cortina_provador`, `bola_quica` e `torcida_curta`. Conferidos por medida (duração, pico, volume); **ninguém ouviu ainda**.

## Cozinhas do Mundo (24/12/2026)

| Som | Dura | Pico / volume | Var. | O que é |
|---|---|---|---|---|
| `espalha_arroz` | 0,32 s | −3,2 / −20,0 | 3 | três toquinhos grudentos, tábua por baixo |
| `espalha_goma` | 0,46 s | −8,0 / −21,0 | 3 | areia fina em duas passadas, chapa morna no fundo |
| `espalha_crepe` | 0,56 s | −6,5 / −20,0 | 3 | massa líquida e rodinho de madeira dando a volta |
| `esteira` | 0,44 s | −4,8 / −20,0 | 3 | varetas de bambu que aceleram e o aperto no fim |
| `molda_massa` | 0,30 a 0,32 s | −3,4 / −20,0 | 3 | duas apertadas de massa na palma |
| `empana` | 0,44 s | −6,4 / −20,0 | 3 | farelo seco e três batidinhas fofas |
| `wok_chia` | 0,92 a 1,08 s | −3,1 / −18,0 | 3 | "tsshhh" de fogo alto que assenta depressa |
| `wok_salto` | 0,76 s | −3,1 / −18,0 | 3 | raspa na grelha, a comida voa e cai chiando |
| `escorre_massa` | 1,05 s | −7,5 / −20,0 | 2 | a água cai do cesto, afina e sobram gotas |
| `tampa_panela` | 0,55 s | −3,1 / −20,0 | 3 | a tampa de metal pousa, dois quiques e o ar preso |
| `rala_queijo` | 0,40 s | −3,7 / −20,0 | 3 | duas passadas, dente por dente |
| `macarico` | 0,55 s | −9,9 / −21,0 | 3 | sopro de gás; repetir a cada 0,48 s (cruza 70 ms com o próximo) |
| `caramelo_quebra` | 0,15 s | −3,1 / −20,1 | 3 | a casquinha racha, dois estilhaços, ramequim embaixo |
| `dobra_massa` | 0,24 s | −3,1 / −20,0 | 3 | a massa vira no ar e pousa num "pof" |
| `latido` | 0,62 s | — / −20,0 | 3 | dois "au" de cachorro médio |
| `miado` | 0,7 s | — / −22,0 | 2 | a boca abre e fecha, voz tremendo de leve |
| `porta_carro` | 0,42 s | — / −22,0 | 2 | o trinco estala e a lata assenta na borracha |

Conferido por medida, sem ouvir: nenhum pico acima de −3 dBFS, começo e fim em zero, DC abaixo de 0,002.
