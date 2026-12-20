# Obra: o que pegamos do The Sims e do House Flipper

O jogador monta e edita a loja do jeito que quiser. Esta é a lista das mecânicas de construção dos dois jogos, convertidas pro nosso (celular, primeira pessoa) e o estado de cada uma.

| Mecânica | De onde vem | No nosso jogo | Estado |
|---|---|---|---|
| Comprar, mover, girar e vender móveis livremente | The Sims (modo compra), House Flipper | Casa Aconchego no PC + mover (F) e vender (V) na loja | ✅ |
| Encaixe em grade e encostar na parede | The Sims | Grade de 30 cm nos tampos; móvel gruda na parede e no vizinho | ✅ |
| Paredes módulo a módulo (pôr, tirar, mudar de lugar) | The Sims (ferramenta de parede), House Flipper (marreta e construir parede) | Aba **Obra** da Casa Aconchego: parede de 1 m e parede com porta vai-e-vem. As paredes de dentro (inclusive a da cozinha) são móveis e vendáveis; giram de 90 em 90° e se alinham sozinhas | ✅ |
| Empurrar a parede inteira de um cômodo | The Sims 4 (puxar a parede com as setas) | PC → Reforma → Parede da cozinha: **Cozinha maior / menor** (0,5 m por vez), com a janela e a porta indo junto | ✅ |
| Ampliar o terreno | The Sims (tamanho do lote), Gas Station Simulator | Ampliação no PC: a loja cresce pros lados **e pra trás** (cozinha 1 m mais funda a cada uma), tudo da cozinha vai junto | ✅ |
| Pintura e piso | The Sims (pintar parede/cômodo), House Flipper (rolo e azulejo) | PC → Reforma: pintura e piso da loja toda | ✅ (por cômodo: depois) |
| Decoração que vale onde fica | The Sims (ambiente do cômodo) | Charme da loja + enfeite perto da mesa/balcão vale mais (cantinho completo) | ✅ |
| Limpeza como parte da obra | House Flipper | Dia 0 com a loja abandonada (pó, teias, mofo) | ✅ |
| Desfazer/refazer | The Sims | Cancelar (Soltar) desfaz o móvel na mão | parcial |
| Conta-gotas (copiar o móvel) | The Sims | — | depois |
| Pintura por parede/cômodo | The Sims, House Flipper | — | depois |
| Segundo andar e área externa | The Sims, Restaurant Tycoon 2 | — | depois |

## Modo Obra visto de cima (dez/2026, estilo The Sims FreePlay)
Botão **Obra** (loja fechada) → câmera de cima, sem teto, paredes baixas, grade de 0,5 m.
Um dedo arrasta a vista/peça, pinça = zoom, dois dedos giram (PC: roda, botão direito, Q/E, R gira a peça).
Ferramentas: Mover (verde/vermelho, gira, vende), Comprar (catálogo), Parede (arrasta, R$ 60/m), Cômodo
(retângulo, liberado na 1ª missão), Demolir, Tinta (cada lado da parede com sua cor, ou a parede toda), Piso
(retângulo, R$/m²) e Missões da **Dona Neide**: Mãos à obra → Pátio → Varanda → Porão → Mezanino (em breve).
Código: `src/loja/modo_obra.gd`, `src/loja/obra.gd`. Próximos passos e peças que faltam: `PESQUISA_CONSTRUCAO.md`.
