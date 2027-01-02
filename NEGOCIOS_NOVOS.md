# Negócios novos: encomendas grandes, caminhão e negociação

## O que existe

**Correios: 29 encomendas grandes.** Sofá, geladeira, mesa, bicicleta, televisão, piano, escultura, cama, colchão, guarda-roupa, lavadora, fogão, pebolim, aquário, contrabaixo, cavalo de carrossel, poltrona, cadeira, escrivaninha, estante, freezer, secadora, ar-condicionado portátil, micro-ondas, aspirador, bicicleta ergométrica, computador, impressora e cafeteira. Cada uma tem modelo, medida, peso, fragilidade e material próprios (tecido, esmalte, madeira, verniz, vime, pedra, vidro). Chegam na calçada do lado da loja a partir do nível 2; as frágeis no 3 e as pesadas no 4.

| Passo | O que o jogador faz | Onde |
|---|---|---|
| Avaliar | Passa a trena e acha os pontos fracos | `src/correios/mini/mini_avaliar.gd` |
| Preparar | Só algumas: escoar a água (lavadora, aquário, freezer) ou travar portas, gavetas e tampas que batem (guarda-roupa, fogão) | `mini_escoar.gd`, `mini_travar.gd` |
| Desmontar | Gira os parafusos (pernas da mesa e da escrivaninha, roda e pedais, cabeceira e peseira da cama, pés do pebolim) | `mini_desmontar.gd` |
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

A carga em trânsito fica em `Jogo.mercadoria` da unidade e volta à reserva antes de trocar de endereço. No formato anterior o campo global `frete.fora` não identificava a origem. O jogo espera uma unidade que venda todos os produtos legados. Se duas unidades do mesmo ramo vendem os mesmos itens, não há como distinguir a origem daquele save.

**Direção e carga**. A escala linear dos três veículos de carga aumentou 6%. A ficha em metros acompanha a carroceria, o banco, os eixos e o baú. O trânsito considera o comprimento e o ângulo do caminhão. A partida recalcula a aceleração e a frenagem conforme a carga. Se uma caixa ultrapassaria o teto, o encaixe tenta preencher os espaços com as caixas largas primeiro. O malote devolve à gaiola o que excede o limite.

**Restaurante, nível 3**. Com a loja aberta, perto do balcão, abra o mapa e selecione Tudo → Entregar de moto. Prepare o ticket numerado e interaja com a moto pessoal. O pedido fica reservado mesmo com motoboy disponível. Estacione a até 10 m do cliente, desça e fale com ele. O mapa permite retomar o guia e mostra o prazo e o sabor. A corrida dá baixa e paga uma vez. O pedido em andamento expira após 480 segundos de rua e não é retomado ao recarregar o jogo.

**Melhorias**. O forro térmico (nível 5, R$ 320) dobra de 45 para 90 segundos o tempo antes de perder sabor na entrega. A suspensão (nível 8, R$ 680) reduz em 45% os solavancos de curvas e freadas. Colisões continuam custando caro. A vassoura larga (nível 3, R$ 160) economiza uma passada, a microfibra (nível 5, R$ 290) reduz o tempo de piso molhado e o aspirador profissional (nível 10, R$ 980) substitui o básico no mesmo gancho. O profissional leva 12 resíduos secos e alcança 1,35 m. O zelador também aproveita os três equipamentos.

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

## O que era pendente e entrou na 0.21.0

Negociação na compra, costura, joias e campeonatos geek (`OFICIOS.md`), cosplay por pistas (`ESTILO.md`) e robôs (`ROBOTICA.md`).

### Referências de projeto

- [U-Haul, organização e direção com carga](https://www.uhaul.com/Tips/how-to-pack-load-and-drive-a-29-foot-u-haul-truck-41409/) e [FedEx, proteção de objetos para transporte](https://images.fedex.com/content/dam/fedex/us-united-states/services/HowToPack_fxcom.pdf). As medidas, o dano e os limites do jogo foram adaptados à cidade fictícia.
- [World Cosplay Summit, regulamento e critérios](https://wcc.worldcosplaysummit.jp/en/championship/rule/) e [Emily Post, trajes por ocasião](https://emilypost.com/advice/attire-guide-dress-codes-from-casual-to-white-tie). As histórias, paletas, interpretações e notas são originais do jogo.
