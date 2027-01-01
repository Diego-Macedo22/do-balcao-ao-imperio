# Negócios novos: encomendas grandes, caminhão e negociação

## O que existe

**Correios: dezesseis encomendas grandes.** Sofá, geladeira, mesa, bicicleta, televisão, piano, escultura, cama, colchão, guarda-roupa, lavadora, fogão, pebolim, aquário, contrabaixo e cavalo de carrossel. Cada uma tem modelo, medida, peso, fragilidade e material próprios (tecido, esmalte, madeira, verniz, vime, pedra, vidro). Chegam na calçada do lado da loja a partir do nível 2; as frágeis no 3 e as pesadas no 4.

| Passo | O que o jogador faz | Onde |
|---|---|---|
| Avaliar | Passa a trena e acha os pontos fracos | `src/correios/mini/mini_avaliar.gd` |
| Preparar | Só algumas: escoar a água (lavadora, aquário) ou travar portas, gavetas e tampas que batem (guarda-roupa, fogão) | `mini_escoar.gd`, `mini_travar.gd` |
| Desmontar | Gira os parafusos (pernas da mesa, roda e pedais, cabeceira e peseira da cama, pés do pebolim) | `mini_desmontar.gd` |
| Proteger | Cantoneira na quina, espuma no que trinca, manta no que risca | `mini_proteger.gd` |
| Fechar | Cada uma do seu jeito: cinta, engradado (prega as tábuas no tempo certo), filme (enrola de ponta a ponta sem rasgar) ou saco a vácuo (murcha o colchão e ele ocupa menos baú) | `mini_cinta.gd`, `mini_engradado.gd`, `mini_filme.gd`, `mini_vacuo.gd` |
| Carregar | Leva no carrinho e arruma o baú por peso, fragilidade e ordem de parada | `mini_carga.gd` |
| Dirigir | "Eu dirijo" no despacho, ou a porta da cabine. Batida e freada estragam a carga | `src/carga/caminhao_jogador.gd` |
| Entregar | Estaciona perto, abre o baú, desce no carrinho, entrega. A mesa e a bicicleta podem ser montadas na casa | `src/correios/entrega_local.gd` |

A nota junta estado da carga, embalagem, demora e montagem. Ela decide gorjeta, reputação e experiência. Encomenda quebrada devolve o frete. Despachar sem dirigir continua valendo e usa a mesma conta de estrago.

**Outros negócios: o pedido grande** (`src/carga/frete.gd`, `FreteDaCasa`). No máximo um por dia, do nível 3 em diante, com o mesmo caminhão na cor da casa.
- Restaurante: uma festa pede 3 ou 4 pratos. A cozinha faz normalmente e o prato pronto vai pro baú.
- Loja de prateleira: caixas do que há de sobra no estoque. Antes de carregar, o freguês negocia o preço.
- Não vale para quiosque nem salão.
- Se o dia vira sem entrega, conta um freguês perdido e o estoque volta. O pedido em aberto não é salvo; o estoque que já estava no baú, sim.

**Negociação** (`src/core/negociacao.gd`, tela em `src/ui/painel_negocio.gd`). Vale na venda de móvel e no preço do pedido grande de caixas.
- Cinco jeitos de ser: pão-duro, justo, colecionador, com pressa e sentimental. Cada um tem teto escondido, paciência e um argumento que convence e outro que irrita.
- Ele responde conforme o pedido: perto do acordo, acima do justo, absurdo, última palavra, desistência.
- Três argumentos, uma vez cada: mostrar a qualidade, contar a história, "tem mais gente querendo". O certo sobe o teto (no máximo 15%); o errado custa paciência.
- A lábia cresce a cada negócio fechado, a reputação da casa ajuda, e quem já fechou com você duas vezes tem mais paciência. Fica no save.

## Onde mexer

| Quero mudar | Arquivo |
|---|---|
| Medida, pontos fracos, carros, estrago, pagamento | `fontes_dados/volumes.py` → `data/volumes.json` |
| Peso, frete, chance de aparecer | `fontes_dados/correios.py` → `data/correios.json` |
| Nível que libera | `fontes_dados/niveis.py` |
| Modelos e material de cada parte | `fontes_dados/correios_modelos.py` |
| Textos | `fontes_dados/correios_textos.py`, `fontes_dados/frete_textos.py` |
| Regras | `src/correios/volume.gd` (quem precisa de quê: campos `prepara` e `fecho`) |
| Negociação: perfis, persuasão | `data/negociacao.json` |

Depois de gerar modelo ou classe nova: `godot --headless --import`.

**Material de cada parte.** No modelo, a cor leva o nome da matéria: `"mttecido:#D9695A"`, `mtmadeira`, `mtverniz`, `mtmetal`, `mtesmaltado`, `mtpedra`, `mtpalha`, `mtcouro`, `mtborracha`, `mtpapelao`, `mttinta`, `mttela`. O jogo lê o nome (`Materia.DITAS`) e não adivinha pela cor.

**Caminhão em outro negócio.** `CaminhaoJogador.criar(loja, "caminhao_loja", cor, cor2)` herda da moto: mesmos controles, câmera, mapa e destino. Quem usa liga `acao_bau`, `usar_bau`, `pode_dirigir` e o sinal `tranco`. `Carrinho.por(...)` põe qualquer coisa grande na frente do jogador.

**Mod Menu.** Encomenda grande, Caminhão com volumes e Pedido grande de caminhão (Eventos).

## Provas

```
godot --headless --fixed-fps 60 res://tests/teste_volumes.tscn
godot --headless --fixed-fps 60 res://tests/teste_frete.tscn
xvfb-run -a -s "-screen 0 1280x720x24" godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_negocios.tscn -- <pasta> [_minis|_rua|_casa|_festa]
```

Nada disso foi medido em celular.

## Pendente, por prioridade

1. Negociação também na compra: usados, joias e peças raras (hoje só na venda; o fornecedor continua com a pechincha antiga).
2. Cosplay por pistas na loja geek (3.1 e 3.2), com o personagem do jogo.
3. Campeonatos e eventos geek.
4. Costura e reparos na loja de roupas; avaliação de joias.
5. Montagem, teste e competição de robôs na loja de tecnologia.
6. Novas habilidades.
