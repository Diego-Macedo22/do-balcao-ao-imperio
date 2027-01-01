# Ofícios: negociação, costura, joias e campeonatos

O que cada parte faz, onde mora e como conferir. Textos em `fontes_dados/oficios.py` e `fontes_dados/encontro.py`; modelos em
`fontes_dados/oficios_modelos.py [costura|joias|encontro]`; depois `godot --headless --import`.

## Negociação (comprar usados e joias)
`src/oficina/pechincha_usado.gd` (as contas) e `balcao_compra.gd` (a tela). Quem vende tem um de seis jeitos, que se descobre pela fala e
pela pista. Três coisas mexem no preço: o argumento certo pro jeito da pessoa, os defeitos que o exame achou e a oferta. Oferta absurda
repetida perde o negócio; peça rara pode render muito mais pra quem reconhece.

## Costura (loja de roupas, `est_costura`)
Passos próprios em `src/oficina/mini/`: molde e corte, máquina com pedal, botão, zíper, remendo e ajuste no corpo. A pergunta do pano, da
linha ou do zíper tem resposta que se vê na peça.

## Joias (loja de roupas, `est_joias`, nível 15)
`src/oficina/joias.gd` e `mini_avaliar_joia.gd`: lupa, lanterna, ímã, medidor, balança e pedra de toque, com paciência pra só
quatro exames. Depois vem o laudo (metal, pedra e valor) e a compra passa pela negociação. O caderno de joias fica na estação.

## Campeonatos (loja geek, `est_campeonato`, nível 10)
Tudo em `src/encontro/`:

| arquivo | o que é |
|---|---|
| `encontro.gd` | os sete encontros, a conta de custo e procura, o save (`Jogo.extra("encontros")`), a chave |
| `encontro_vivo.gd` | o dia: acha lugar pras mesas, gente chegando, partidas, desfile, pódio, placar 3D |
| `mesa_encontro.gd` | a marca no chão, a mesa montada, os lances no tampo ou nas telas, o balão que chama |
| `participante.gd` | o freguês que veio competir; quando acaba, vira freguês comum |
| `tela_momento.gd` | os seis chamados: regra, narração, lanche, desempate, troca justa e nota do desfile |
| `tela_encontro.gd`, `placar_vivo.gd` | planejar, acompanhar e o resultado |
| `traje_encontro.gd` | ponte com o acervo do provador (`src/estilo`) |

O caminho: na arena, marcar o jogo, o dia (até 3 antes), 4 ou 8 lugares, inscrição, prêmio e divulgação. No dia, montar cada mesa na
marca amarela, abrir a loja e os portões, e atender quem chama. Quem vence é quem fez os pontos na mesa; o dono mexe no ânimo, e o ânimo
vira nota dos participantes, XP e procura do setor por 3 dias. Não fazer o que marcou custa reputação.

**Trajes:** com `src/estilo` e `data/estilo` no projeto, metade do desfile vem no tema do dia com trajes completos no corpo. Sem eles (ou
num modelo de corpo pequeno), entra a fantasia simples de `Fantasia`. Nada precisa ser ligado à mão.

**Mod Menu:** Eventos → "Campeonato agora...".

**Fontes de reserva:** `fontes_dados/fontes_reserva.py` recorta os sinais e emojis que `src/` e `data/` usam. Emoji novo: rodar de novo.

## Conferir
```
godot --headless --fixed-fps 60 res://tests/teste_oficios.tscn
godot --headless --fixed-fps 60 res://tests/teste_encontro.tscn [-- _cartas _desfile ...]
python3 fontes_dados/conferir_idiomas.py
xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --resolution 1280x720 --rendering-method gl_compatibility \
  res://tests/prints_encontro.tscn -- <pasta> <cartas|tabuleiro|console|pc|mobile|cosplay|colecionadores|telas>
```
