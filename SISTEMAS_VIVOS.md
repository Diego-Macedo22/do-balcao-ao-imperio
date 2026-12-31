# Sistemas vivos: segurança, arremesso, bairro, casa, rede, viagem e correios

O que entrou na expansão de gameplay (dezembro de 2026), como cada parte funciona, como testar na hora e o que ficou de fora.
Regra que vale pra tudo: **o acontecimento acontece no mundo**. O ladrão anda pela loja, a pizza dobra dentro da caixa, a moto sai voando. O aviso escrito só reforça.

## O que liga tudo: Acontecimentos

`src/core/acontecimentos.gd` guarda os últimos fatos da vizinhança, e `Eventos.aconteceu` conta na hora pra quem quiser ouvir. Quem causa o fato não conhece quem escuta: tirar um sistema não quebra os outros.

| Quem registra | Fatos |
|---|---|
| Segurança | `furto_desistiu`, `furto_evitado`, `ladrao_derrubado`, `ladrao_pego`, `roubo`, `ladrao_devolveu`, `bagunca`, `bagunca_fim` |
| Seu Bigode | `bigode_desmascarado`, `bigode_pego`, `bigode_recusado`, `bigode_proposta`, `bigode_boato`, `receita_copiada`, `sabotagem`, `copia_estragada`, `bigode_ponta`, `bigode_selfie`, `bigode_trapaca`, `bigode_desfeito`, `bigode_vassourada`, `bigode_golpe`, `bigode_frustrado` |
| Arremesso | `pancada_inocente`, `coisa_voou`, `veiculo_voou`, `arremesso_longo` |
| Bairro | `fiado_dado`, `fiado_pago`, `fiado_calote`, `apelido`, `boato`, `amizade` |
| Casa | `casa_nova`, `casa_decorada` |
| Viagem | `embalagem_dobrada`, `embalagem_nota10` |
| Correios | `pacote_entregue`, `pacote_perdido`, `correio_elogio` |

A rede social e as notícias leem essa lista.

## Arremesso (`src/arremesso`, `data/arremesso.json`)

- Segure o botão de arremessar com algo na mão: aparece a curva e o alvo acende. Solte e voa.
- **Encaixe:** carne cai na chapa ou no fogão, comida na bancada, caixa na estação que falta, louça na pia, pizza no forno ou na caixa aberta, lanche na mão de quem pediu.
- **Gente:** quem leva a pancada reage. Ladrão carregado larga o que pegou. Freguês inocente fica bravo e a loja perde um pouco de fama.
- **Vassoura e taco:** golpe de verdade. A vassoura arremessa longe, até veículo; o veículo dá a volta no ar, cai e retoma a rota.
- **Alvo novo:** entre no grupo `Arremessaveis.ALVO` e tenha `aceita_arremesso`, `ponto_de_encaixe` e `receber_arremesso`.

## Ladrões e segurança (`src/seguranca`, `data/seguranca.json`)

- Quatro ladrões com jeito próprio (Mão Leve, Dona Sacola, Larica, Zé Fininho) e os arruaceiros. Eles entram, olham produto, disfarçam, pegam quando ninguém está vendo e correm.
- **Dá pra impedir:** perguntar "Posso ajudar?", segurar, jogar algo, dar um susto com o taco. O que cai no chão volta a ser seu.
- **Equipamento:** câmera, alarme, antena da porta, espelho e cofre. Compra no computador, coloca onde quiser. Câmera, alarme e antena pifam com o tempo e se consertam na mão.
- **Vigia:** cargo novo. Faz ronda, repara em quem disfarça, corre atrás e põe arruaceiro pra fora.
- **Dosagem:** nada antes do dia 4 e do nível 3 nem durante as aulas; depois de um furto vem folga. Movimento, valor do estoque e nível aumentam o risco; proteção diminui. Em **Opções → Ladrões e confusão** dá pra escolher normal, pouca ou nenhuma.
- **Fecho do dia:** o balanço mostra o que foi levado.

## Seu Bigode em pessoa (`src/seguranca/*bigode*.gd`, `data/bigode.json`)

O antagonista que volta todo dia, em qualquer ramo. Números, falas e textos saem de `fontes_dados/bigode.py`; não edite o JSON na mão.

**A agenda (`AgendaBigode`)** é uma só, da rede inteira: ele vai aonde o jogador está. O dia é sorteado uma vez e fica no save.

| Cena | O que é | Quando |
|---|---|---|
| **ponta** (`PontaBigode`) | aparição curta: binóculo, trena, plaquinha, violão, panfleto, selfie, saco na cabeça... | desde o dia 2, quase todo dia, nunca dois dias seguidos sem ele; do dia 8 em diante às vezes duas |
| **trapaça** (`Bigode`) | entra disfarçado com um objetivo: copiar receita, sabotar, tirar funcionário, espalhar boato ou **aprontar** (deixa um estrago) | depois que o rival abre; no máximo uma por dia, mais comum com os dias e com o rancor |
| **grande golpe** (`GolpeBigode`) | três dias: a **pista** cai no chão (ler o plano deixa você prevenido), o **ensaio**, e o golpe: toupeira, barraca ou presentes | do dia 9, nível 4 da rede, com folga de 6 dias |

- **O que é marcado não se perde:** com o jogador longe ou ladrão na loja, a cena espera (até 82% do dia). Golpe que não coube fica pro dia seguinte.
- **Não se repete:** ele lembra das últimas cinco coisas que fez.
- **Estragos (`EstragoBigode`)** por ramo: sal no açucareiro, almofada de pum, bolas murchas, cabos, parafuso, cartas, araras, etiquetas, guarda-sol, plaquinhas na areia. Em qualquer porta: placa de "fechado", seta trocada, rato de corda. Cada um tem a assinatura dele em cima, some com 1 a 3 toques (na calçada, a vassoura também resolve) e acaba no fim do dia.
- **Consequência com teto:** juntos, os estragos espaçam a chegada dos fregueses em no máximo 25%. Não mexem em pedido, missão nem caminho (só a mira do jogador enxerga, ninguém esbarra). A seta atrasa um caminhão, uma vez.
- **O jogador reage:** conversa de três respostas (na boa, piada, firme), pegar no flagra, devolver os panfletos, desmentir o boato no Varal (com a câmera ligada tem **prova**), vassourada (bigode torto, larga o que levava, foge; no dia seguinte vem de capacete).
- **A relação:** olheiro, inimigo, rival, respeito, sócio. Perder pra você e ser bem tratado fazem subir; em `respeito` ele apronta menos, e como sócio vem ajudar (e atrapalha).
- **Prêmios:** atividades `bigode_reagiu`, `bigode_desfez` e `bigode_golpe`, fama, lembranças no caderno e, no terceiro golpe frustrado, o **Bigode de Ouro** (não se compra).
- **Os planos antigos seguem valendo:** receita copiada vai pro restaurante dele, no pedestal e na placa, e dá pra ir lá estragar a cópia.

**Ramo novo:** funciona sem fazer nada, com os estragos gerais. Pra ter o dele: ponha o id em `por_ramo` e a ficha em `ESTRAGOS` no `fontes_dados/bigode.py`, o desenho `no_<id>` em `CoisasBigode` e duas falas `bg_ramo_<ramo>_1` e `_2`. O `salao` já tem o dele (tinta de cabelo trocada).

**Por que ele sumia:** no dia 2 só vinha um aviso escrito. Em pessoa ele exigia dia 6, nível 4 e o rival aberto, com sorteio de 12 a 50% e folga de 3 a 4 dias, e a visita se perdia se o jogador estivesse fora. Em 60 carreiras simuladas de 30 dias (`medir_bigode`):

| | Antes | Agora |
|---|---|---|
| Dias com ele, lanchonete / correios | 2,5 / 2,3 de 30 (8%) | 27,8 / 27,9 de 30 (93%) |
| Maior sumiço típico | 15 / 16 dias | 1 dia |
| Carreiras em que ele nunca veio | 0 / 2 de 60 | 0 |

A simulação conta o que a agenda marca, com o jogador na loja; quem passa o dia fora vê menos.

## Bairro, fiado e apelidos (`src/bairro`, `data/bairro.json`)

- **Fiado:** o freguês com vínculo pede pra pendurar. Você anota, dá por conta da casa ou recusa. Ele volta e paga no balcão, traz desculpa ou some; o sumido pode passar de fininho na calçada e ser cobrado ali.
- **Apelidos:** um anônimo contente volta com o mesmo rosto e o mesmo pedido, e você escolhe o nome.
- **Também:** "o de sempre", amizade que vira agrado, boatos, fama da casa e o caderninho ao lado da caixa.
- **Limites:** nada antes do dia 3, no máximo um pedido de fiado a cada 2 dias e 4 contas abertas.

### O que veio da branch `practical-ptolemy`

| | |
|---|---|
| **Adaptado** | vínculo, palavra (confiança), fiado, apelidos, boatos, fama e as falas, reescritos sobre os sistemas da `main` e em três línguas |
| **Novo aqui** | o devedor que passa de fininho na calçada |
| **Ficou lá** | lousa, turmas, histórias longas dos fixos, presentes em forma de móvel, mural e cafezinho |

Nada foi fundido automaticamente e a branch continua intacta.

## Conversas no balcão (`src/bairro/conversas.gd`, 0.12.0)

- **Onde se escreve:** `fontes_dados/conversas.py`, com fala, respostas e efeito nos três idiomas. Rodar o arquivo gera `data/conversas.json` e `data/textos/conversas_*.json`. Nunca editar o JSON.
- **Como aparece:** balão amarelo em quem quer falar. Você ouve, escolhe uma de 2 ou 3 respostas, e só então o pedido é anotado. A partir do dia 2 (até 2 por dia enquanto a família ainda dá lição, e nunca com ela na loja); depois, umas 5 por dia, com respiro entre uma e outra.
- **37 assuntos:** quem pede sugestão come o que você recomendar; quem pede favor volta dias depois com notícia; o Seu Bigode entra pra pedir pão emprestado. Nenhuma resposta é marcada como a certa.
- **O que muda:** amizade, capricho, gorjeta, estoque, boato, trégua com o rival, presente numa caixa na calçada, lanche prometido, e a lembrança que fica no caderninho.
- **Quem atende sem você:** a equipe espera 22 s pelo dono e depois anota com a resposta básica. Com você na rua, não espera. Nada prende o dia.
- **Quem está esperando:** café na mão vira cafezinho da casa (um por visita). Se o prazo estourou, dá pra ir lá dar satisfação: já está saindo, hoje não vai dar, ou volta amanhã por conta da casa.

**Turmas** (dia 4, até 2 por dia): um fala por todos, sentam juntos, e quem é servido quase na mesma hora brinda e deixa gorjeta. Não deu tempo: só uma piada.

**Lousa de amanhã** (`src/core/lousa.gd`): depois do balanço, a previsão e três cartas, cada uma com o lado bom e o ruim. A previsão é o sorteio de verdade feito antes, então ela não mente.

**Preço que a reputação sustenta:** 110% com 3 estrelas, 120% com 5. Acima disso cai nota e gorjeta, e o balanço conta quantos acharam caro.

**Caderninho:** tecla B, L1, menu de pausa ou o caderno ao lado do caixa.

## Casa do personagem (`src/casa`, `data/casa.json`)

- Kitnet, apartamento, casa com quintal e mansão, com porta na cidade. A mudança leva os móveis junto.
- Decorar é pegar, girar, guardar e pintar. O depósito passa móveis da loja pra casa e de volta.
- **Atividades opcionais:** cochilo, folga, café, banho, TV com fatos reais do jogo, música, livro, planta e horta. Sem fome, sono ou obrigação.

## Pra viagem e caixas de pizza (`src/embalagem`, `data/embalagens.json`)

- Só começa quando você monta o **Balcão de Embalagem** (computador, Cozinha, nível 4). Sem ele a loja funciona como sempre.
- **Pizza P, M ou G:** o freguês diz o tamanho e você escolhe a massa. Abrir, molhar, cortar e assar acompanham o tamanho.
- **Passo a passo:** mirar na pilha abre a caixa (as abas se dobram sozinhas, modelo da Duet) e põe a comida dentro, depois fechar e levar. Pizza maior que a caixa só entra **dobrada**, e o freguês repara. Caixa grande demais: a pizza escorrega.
- **Outras comidas:** caixinha (só o lanche), saco (lanche com acompanhamento), pote (pratos do Chef).
- **Quem pede pra viagem** não ocupa mesa e sai com o pacote nas mãos. A moto passa a levar tudo embalado. A equipe embala o que ela mesma faz.
- **Nota:** sem embalagem −1; aberta −0,6; dobrada −1,6; tamanho menor −1 por tamanho. Certinho rende gorjeta maior e a taxa da embalagem.

## Correios (`src/correios`, `data/correios.json`)

- O sexto ramo, com três portes. **Por pacote:** pesar, medir, escolher a caixa, plástico-bolha se for frágil, fita e carimbo. Errar de verdade tem volta: caixa sem bolha quebra, carimbo trocado viaja pro lugar errado e o freguês volta pra reclamar.
- Gaiola por destino, malote, van (e furgão) que roda a rota e volta, estante de retirada com código, e entregas no endereço, a pé ou de moto.
- **Equipe:** atendente, separador, carteiro, zelador, gerente e vigia tocam a agência sozinhos.
- Pacote e malote podem ser arremessados na gaiola e na van. Uma vassourada na van manda ela pro céu; volta de paraquedas pra vaga com a carga dentro.

## Rede do bairro: o Varal (`src/social`, `data/social.json`)

- **Quem publica é gente do jogo contando o que aconteceu** (`Eventos.aconteceu`): quem viu o ladrão cair, a vizinha da janela, o Bigode com perfil falso. Um post guarda a chave do texto, então trocar o idioma troca o mural.
- **O jogador pode** publicar (até 2 por dia: foto do prato, da casa, promoção, recado pro rival, agradecer), curtir e responder em três tons. Ficar quieto não custa nada.
- **O que ela muda na loja:** promoção baixa o preço de verdade e traz gente pedindo aquele prato; curioso aparece depois de confusão; freguês feliz tira selfie; boato bem respondido perde força.
- **Freios:** tudo tem teto por dia e esfria pela metade a cada noite; curtir em série não rende; a mesma foto repetida em 3 dias vale metade.
- App no computador e página na Janelinha.

## Opções e acessibilidade

- **Pausa → Opções → Ladrões e confusão:** normal, pouca ou nenhuma.
- "Menos movimento" segura giro de veículo, balanço e tremida. Sons novos têm legenda.

## Referências pesquisadas (só ideias; textos, arte e regras são daqui)

| De onde | O que virou aqui |
|---|---|
| Reclamações de jogadores de Supermarket Simulator sobre ladrão frequente demais e segurança parado | opção de ligar e desligar, vigia que patrulha, mercadoria que se recupera, conta no fim do dia |
| Overcooked 2 (entrevista em redbull.com; resenhas em pcgamer.com e gamesradar.com): arremesso de um botão só | um botão, encaixe perdoador |
| Palestra da Monolith sobre o sistema Nemesis, GDC 2018 (80.lv, pcgamer.com) | Bigode com memória e personalidade |
| Meg Jayanth sobre personagens com vontade própria (gamedeveloper.com) | freguês que cobra, some, perdoa e lembra |
| Medidas de caixa de pizza (vistaprint.com/hub/pizza-boxes-sizes, webstaurantstore.com) | caixa cerca de 7% maior que a pizza |

## A cidade viva (`src/vida`, 0.16.0)

- **`VidaCidade`** (`loja.vida`) é o nó que acompanha a cidade e dá o passo de todo mundo. Por dentro tudo é metro do mapa; `no_mapa` e `no_mundo` convertem. As ruas, conversões, calçadas, faixas de pedestre e portas vêm de `data/cidade2/vias.json`, gerado por `fontes_dados/vias_cidade.py` e lido por `Vias`.
- **`Transito`**: sete modelos, distância do da frente, cruzamento reservado antes de entrar, preferência de quem espera mais, faixa de pedestre, buzina. `chamar(faixa, s, quem)` escolhe um carro que já está andando (ou põe um fora da vista) e o entrega em `quem.assumir(carro)`. Quem sai da rua por caminho próprio deixa uma **sombra** na faixa, e os outros esperam por ela.
- **`Povo`**: passeia, para em vitrine, senta, conversa em dupla, entra e sai de porta, atravessa na faixa. **`FreguesesDaRua`** é a ponte com o sistema de clientes que já existia: a loja continua decidindo quantos vêm; a rua só diz de onde (alguém que passava, uma porta, um carro). Quem sai da loja volta a ser gente da rua.
- **`Bichos`**: cachorro com dono (guia, senta quando ele para, acompanha até a loja) e gato com jeito próprio. **`VidaPraia`**: rodas, famílias, vôlei, altinha (dá pra jogar), carrinho, luau à noite, e o convite pra lanchar.
- Desenho: um `MultiMesh` por modelo, enchido a cada quadro (`Multidao`); o que está longe vira modelo simples. Densidade em Opções → Movimento na rua: Baixo, Médio ou Alto (`Automático` segue a qualidade).
- O que muda numa rua precisa rodar `python3 fontes_dados/vias_cidade.py` de novo.

## Quiosque, pesca e bebidas (0.17.0)

Ver `QUIOSQUE.md`, `BEBIDAS.md` e, pro que ficou só previsto, `FUTURO.md`.

## O pátio: estacionamento e drive-thru (`src/patio`, 0.16.0)

- **`GradePatio`** é só conta e regra: quadrados de uns 2,6 m presos às paredes da loja, o que cabe em cada um, o que falta pra funcionar, o preço. Fica em `loja.layout["patio_carros"]`. Quando a loja amplia, o que cabe vai junto e o resto é devolvido em dinheiro.
- **`PincelPatio`** é a prévia da ferramenta **Pátio** da Obra; quem confirma, cobra e desfaz é o `ModoObra`.
- **`PatioCarros`** (`loja.patio`) desenha o que foi construído e conduz cada `Visita`: chamando → vindo → entrando → desce → dentro → voltando → quer_sair → re → saindo. O motorista é um `Cliente` normal. Antes de se mexer, o carro reserva todos os quadrados do caminho de uma vez; por isso ninguém trava ninguém.
- **`PistaDrive`** passa pela faixa da grade. A mão da rua encostada na loja vai pra **-x**: carro, caminhão da entrega e motoboy vêm todos da direita. O `DriveThru` pega os carros do trânsito e devolve no fim.
- Vantagem só com estrutura: vaga **livre** encurta o intervalo entre fregueses (até 22 %, ou 27 % com a placa; lotado, nada); faixa comprida cabe mais carro (até 6); totem digital anota sozinho em 5 s; painel e jardineiras seguram a paciência; sem poste, à noite vem menos gente.

## Testes

`teste_vida` e `teste_patio` rodam com a cidade ligada; `medir_vida.tscn -- <perfil> <sem|baixa|media|alta>` mede o custo.


`teste_arremesso`, `teste_seguranca`, `teste_bigode_recorrente`, `teste_bairro`, `teste_conversas` (`regras`, `todas`, `balcao`, `dia`), `teste_casa`, `teste_correios`, `teste_correios_rua` (cidade ligada), `teste_embalagem`, `teste_social`. Quase todos aceitam o nome da prova: `godot --headless res://tests/teste_social.tscn -- _promocao`. Fotos: `prints_seguranca`, `prints_bigode`, `prints_embalagem`, `prints_casa`, `prints_correios`.

Tudo tem comando no **Mod Menu** (Demo & Testes): Segurança, Bairro, Casa, Correios, Embalagem e Rede do bairro.

## Limites conhecidos

- Ladrão, arruaceiro e Bigode só agem na loja em que o jogador está. Filial distante não é roubada; o Bigode só rende uma linha no relatório dela.
- O vigia não conserta equipamento. Embalagem não tem estoque: a taxa cobre o custo.
- O trânsito e as pessoas da rua existem só em volta de quem joga; longe dali a cidade está parada. Não há semáforo: nos cruzamentos vale a reserva do espaço e a vez de quem espera há mais tempo.
- Os carros do trânsito seguem só pelas ruas de `data/cidade2/vias.json`; a van dos Correios continua com o caminho dela.
- Móvel de casa (`casa_*`) não vai pra loja. Ninguém visita a casa, e não há trailer.
- O caderninho de fiado fica no balcão, sem aba no computador.
- O equilíbrio do dinheiro foi conferido em dias simulados, não numa carreira longa jogada por gente.
- Nada disto foi visto num celular de verdade.

## Ajuda na hora em que trava

- **Passo novo na cozinha** entra em `GuiaPedido.passo`: o professor, a bancada e a `AjudaCozinha` leem dali. A frase é `prof_<passo>`; se muda conforme o fogo, `prof_<passo>_fogao` ou `_fritadeira` (`GuiaPedido.chave`).
- **Sujeira nova no Dia 0** entra em `GuiaDiaZero.ferramenta_de` e em `DiaZero.ICONES`.
- **Efeito ou material que aparece de repente** (partícula, realce, fantasma) ganha uma amostra em `Carregamento._olhar_em_volta`, senão trava o celular na primeira vez.
- **O dia não termina sem avisar:** `Loja.ultima_hora` e `Loja.fecha_em`.

## Grupos e VIP

- **Uma recepção só** (`Loja.recepcao`): `sortear` chama no lugar de um freguês comum; as fases do grupo estão em `GrupoMesa` (chegando, esperando, seguindo, sentando, pedir, pediu, foi). Quem decide se cabe é `melhor_mesa`, contando cadeiras livres em volta.
- **Mesa grande nova** é só um móvel com `tampo` e cadeiras em volta; `"vip": true` no catálogo reserva pros VIPs.
- **Freguês VIP novo** entra em `fontes_dados/grupos.py`, com roupa em `RoupaGrupo`.
- **Visor do caixa:** lê `Jogo.dinheiro` direto, então qualquer entrada ou saída aparece sem avisar ninguém. Outro modelo de caixa precisa sair sem número gravado e com o visor no mesmo lugar.
