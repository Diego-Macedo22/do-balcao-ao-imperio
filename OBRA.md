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
Botão **Obra** (a qualquer hora: com a loja aberta, os clientes seguem a vida e o que está em uso não sai do lugar, ver `src/loja/regras_obra.gd`) → câmera de cima, sem teto, paredes baixas, grade de 0,5 m.
Um dedo arrasta a vista/peça, pinça = zoom, dois dedos giram (PC: roda, botão direito, Q/E, R gira a peça).
O botão **Câmera** (ou **C**) alterna a vista inclinada e a de cima.
Ferramentas: Mover (verde/vermelho, gira, vende), Comprar (catálogo), Parede (arrasta, R$ 60/m), Cômodo
(retângulo, liberado na 1ª missão), Demolir, Tinta (cada lado da parede com sua cor, ou a parede toda), Piso
(retângulo, R$/m²) e Missões da **Dona Neide**: Mãos à obra → Pátio → Varanda → Porão → Mezanino (em breve).
Código: `src/loja/modo_obra.gd`, `src/loja/obra.gd`. Próximos passos e peças que faltam: `PESQUISA_CONSTRUCAO.md`.

### Cores e materiais dos móveis (24/12)
Tocar num móvel → **Cores**: escolhe a parte (tampo, pés, assento, metal, puxador...) e toca numa bolinha: madeira (8, cada uma com
seu veio), metal (7), pintura (14), estofado (10) ou pedra e azulejo (7). Muda na hora, é de graça, "Todas iguais" veste as peças
repetidas e a bolinha "Original" volta ao de fábrica. Fica no save, na entrada da peça: `"acabamento": {"tampo": "madeira/nogueira"}`.
- Cores e quais materiais cada parte aceita: `data/acabamentos.json`. Código: `src/core/acabamentos.gd` e `src/ui/painel_acabamento.gd`.
- Um móvel entra sozinho no sistema quando os materiais do .glb se chamam `<id>_<parte>` (`DIRECAO_ARTE.md`, seção 2).
- Modelo com atlas próprio (Duet): só cor, metal e brilho mudam; a textura fica.

## 2º andar e escada (20/12)
Missão **Laje nova** da Dona Neide (nível 3, depois do Pátio) libera o 2º andar: o teto vira laje andável
(`Loja.ALTURA_ANDAR` = 3,18 m) com guarda-corpo em volta. A **Escada** (aba Obra, R$ 450) só vai no térreo,
encaixa na grade de 1 m e abre o vão na laje; o jogador sobe andando. No modo Obra, ▲/▼ troca de andar
(paredes, móveis e decoração funcionam lá em cima; piso por área só no térreo por enquanto).
Demo já vem com o 2º andar liberado.
Código: `src/loja/escada.gd` (degraus e rampa em código, até o Duet mandar o modelo), `Loja._montar_andar2`.

## 3º andar, elevador e gente subindo (25/12)
A missão **Terraço** (nível 7, depois da Laje nova) libera o 3º andar. A escada agora também vai no 2º, e o **Elevador**
(aba Obra, R$ 2.400, nível 6) atravessa todas as lajes: ocupa 2 × 2 m, pede 1 m livre na porta e o mesmo espaço livre em
cada andar. Cada laje só tem o vão do que passa por ela. Nas câmeras de cima some tudo acima do andar do jogador, inclusive
a caixa do elevador. Cliente reserva mesa de cima, sobe a escada, come e desce; sem escada, a mesa de cima não vale
como lugar (elevador ainda é só do jogador). Código: `Loja.andares/andar_de/chao_em/passagens/_celulas_vao(n)`,
`Loja.caminho` (junta as grades dos andares pela rampa), `src/loja/elevador.gd`.
