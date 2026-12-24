# 04 · Por que os melhores funcionam (análise de mecânica)

**Marcação.** [V] = vi a afirmação no trecho que a busca devolveu, com link. **Não abri as páginas**: a rede da sessão bloqueia o acesso direto (WebFetch falhou nos 6 sites tentados). O resumo da busca às vezes mistura fontes, então um link pode apontar pra página vizinha da certa. Trate número de wiki como "bom pra inspirar", não como exato. [O] = observação minha (código nosso ou leitura de design). [H] = hipótese.
Não rodei o jogo: o que digo do nosso vem de ler código e dados.

## O que importa primeiro

1. **O nosso jogo esquece tudo em meia dúzia de clientes.** Tirando multa e XP, toda consequência (crítico, fiscal, rival, sujeira, louça) cai em um número só, a reputação. E ela é média móvel: `reputacao * 0.88 + nota * 0.12` (`src/core/jogo.gd:307`). Metade de qualquer efeito some depois de **5,4 clientes**. O +0,3 do crítico vira +0,15 em 5 clientes e +0,02 em 20, ou seja, no mesmo dia. [O, conta feita]
2. **O jogador quase nunca decide nada com gente na frente.** O popup de evento só tem o botão "ok" (`src/ui/tela_evento.gd:18`). Crítico, chuva, festival, fiscal e rival são sorteados e avisados, não escolhidos. [O]
3. Os jogos abaixo fazem o contrário: **guardam um fato pequeno sobre uma pessoa e devolvem dias depois, numa hora em que o jogador já esqueceu.** É barato, funciona no celular e é o que gera apego.

## Os sistemas, dissecados

### 1. Good Pizza, Great Pizza: o favor que volta como notícia
- **Regra:** Buddy, morador de rua, pede pizza de graça umas 5 ou 6 vezes; é preciso aceitar todas. Depois sai no telejornal que alguém está dando pizza pra ursos, ele passa na loja dizendo que te ajudou (sem pedir nada) e sai outra notícia: sumiram ursos do zoológico. [V](https://gamerjournalist.com/good-pizza-great-pizza-homeless-man-walkthrough/) Os ursos vão parar no concorrente. [V](https://www.gamerevolution.com/?p=71490) Já o Rufus pede 100 pra abrir um app, fracassa e devolve 50; dá pra dizer "fica com o dinheiro". [V](https://www.touchtapplay.com/does-the-homeless-guy-pay-you-back-in-good-pizza-great-pizza-everything-you-need-to-know-about-rufus/) (as fontes discordam se ele paga o resto)
- **Emoção:** generosidade sem recibo. Na hora parece só prejuízo; quando volta, volta torto e engraçado, então vira história pra contar. Se voltasse como "+50 de reputação", seria investimento. [O]
- **Irrita:** repete; a crítica citada na própria página da Steam diz "viciante, mas repetitivo". [V](https://store.steampowered.com/app/770810/) Aceitar sempre é o certo, então a dúvida acaba na segunda vez. [O]
- **Princípio:** o retorno de um favor tem que ser atrasado, indireto e com a cara de quem recebeu.

### 2. Papers, Please: a bondade com preço pequeno e visível
- **Regra:** 5 créditos por pessoa atendida certo; as 2 primeiras infrações do dia são só aviso, depois a multa cresce. [V](https://en.wikipedia.org/wiki/Papers,_Please) Contas à noite num guia: aluguel 25, comida 5 por pessoa, aquecimento 10. [V](https://guides.magicgameworld.com/?p=23033) O marido tem os papéis, a mulher não: deixar entrar rende infração, negar separa o casal. [V](https://medium.com/@gbs/infusions-of-humanity-in-papers-please-13d5f9276d82)
- **Emoção:** culpa e orgulho. As 2 infrações grátis viram, na prática, um **orçamento diário de bondade**: a pergunta não é "sou bom?", é "gasto com esta pessoa ou guardo pra próxima?". [O] Pope fez questão de não julgar o jogador. [V](https://reason.com/2013/09/26/papers-please-politics-in-games-and-the/)
- **Irrita:** é pesado; a versão cozy precisa de custo leve e nenhum castigo de família. [O]
- **Princípio:** dilema bom é curto, tem rosto, custa pouco e o jogo não diz qual era a resposta certa.

### 3. Recettear + Moonlighter: o preço lido na cara
- **Regra (Moonlighter):** 4 carinhas. A faixa "perfeita" é o valor base ±10%; item em alta sobe o teto em 25%. [V](https://moonlighter.fandom.com/wiki/Selling_and_Reactions) Uma moeda acima do ponto, o cliente compra de cara feia e o item perde popularidade. [V](https://steamcommunity.com/sharedfiles/filedetails/?id=1757126124)
- **Regra (Recettear):** cada tipo aceita um tanto: menina 113% do preço base, homem 125%, idoso 116%. [V](https://recettear.fandom.com/wiki/Pricing_Strategies) Reputação é **por cliente**: preço na mosca +5, quase na mosca +2, venda comum +1, abuso −1. Ao subir, aparece um coração na cabeça e o orçamento dele cresce quase 10%. [V](https://recettear.fandom.com/wiki/Customer_Reputation) Encomenda: até 5 itens pra 2 ou 3 dias; a loja tem que abrir no dia. [V](https://recettear.fandom.com/wiki/Haggling) Por cima, dívida de 820 mil em parcelas semanais; perdeu o prazo, recomeça mantendo nível e itens. [V](https://www.wikiwand.com/en/articles/Recettear)
- **Emoção:** esperteza ("li a pessoa"). Quem cobra barato do cliente novo está plantando um cliente rico.
- **Irrita:** esgota. A PC Gamer resume o Moonlighter: começa alto e vai baixando até comprarem. [V](https://www.pcgamer.com/au/moonlighter-review) No Recettear, decorou cada tipo, acabou o desafio. [V](https://en.wikipedia.com/wiki/Recettear)
- **Princípio:** número escondido + reação visível = conversa; número visível = planilha.

### 4. Potion Craft: duas famas (quantos vêm × quem vem)
- **Regra:** *popularidade* sobe a cada venda, boa ou ruim. *Reputação* depende de **pra quem** você vendeu: recusar gente suspeita sobe, atender desce. Reputação boa traz mais pedido bom; ruim traz mais negócio escuso. [V](https://attackofthefanboy.com/guides/difference-between-reputation-vs-popularity-in-potion-craft/) Um crítico vendeu veneno a um tipo suspeito, que depois voltou e o puxou mais pra dentro do esquema. [V](https://www.pcgamer.com/potion-craft-has-finally-given-me-a-crafting-system-i-dont-hate)
- **Emoção:** identidade. A loja fica com a cara das suas escolhas porque a **fila** muda.
- **Irrita:** repetitivo do meio pro fim. [V](https://vaporlens.app/app/1210320/potion_craft_alchemist_simulator)
- **Princípio:** reputação interessante não é nota, é um filtro que muda quem entra pela porta.

### 5. PlateUp!: escolher o próprio problema
- **Regra:** a cada 3 dias, 2 cartas: uma de comida (receita nova) e uma de cliente (muda como eles chegam ou se comportam). Leva uma, e ela vale o resto da partida. [V](https://wiki.plateupgame.com/Cards) Ex.: todo mundo de manhã, clientes que comem devagar, todo mundo sentado sozinho. [V](https://www.shapes.inc/fandom/plateup/cards)
- **Emoção:** responsabilidade. Quando o salão lota, a culpa é sua, e isso faz rir em vez de reclamar. Cada par de cartas também vira plano pra amanhã: "com essa, preciso de mais mesa". [O]
- **Irrita:** carta que decide a partida sozinha; jogador diz perder 90% das vezes quando é obrigado a pegar a do rush. [V](https://steamcommunity.com/app/1599600/discussions/0/685240346635030858/)
- **Princípio:** dificuldade escolhida é aventura; dificuldade sorteada é azar.

### 6. Coffee Talk / VA-11 Hall-A: o prato é a resposta
- **Regra:** VA-11 não tem opção de diálogo, só o que você serve. [V](https://en.wikipedia.org/wiki/VA-11_Hall-A) Em Coffee Talk não há game over [V](https://screenwiseapp.com/guides/coffee-talk-game); errar não para a história, mas erros somados mudam o final daquela pessoa (fonte: guia do Coffee Talk Tokyo). [V](https://www.trueachievements.com/game/Coffee-Talk-Tokyo/walkthrough/4) A reação muda conforme o tamanho do erro. [V](https://tvtropes.org/pmwiki/pmwiki.php/VideoGame/CoffeeTalk)
- **Emoção:** cuidado. Você se importa com a pessoa *através* do trabalho, sem sair da cozinha pra ler menu.
- **Irrita:** em VA-11 nem sempre dá pra saber, até o fim, o que você fez certo ou errado. [V](https://wegotthiscovered.com/?p=532323)
- **Princípio:** a melhor caixa de diálogo de um jogo de cozinha é o prato.

### 7. Stardew / Animal Crossing: amizade em degraus
- **Regra:** Stardew: 250 pontos por coração, presente amado +80 (×8 no aniversário), −2 por dia sem contato. [V](https://stardewvalleywiki.com/Friendship) Animal Crossing: escala escondida de 0 a 255 em 6 níveis, vizinho novo começa em 25 [V](https://nookipedia.com/wiki/Friendship); o prêmio máximo é a **foto dele**, com chance de até 10,2% por presente. [V](https://www.thegamer.com/animal-crossing-new-horizons-ultimate-friendship-guide/)
- **Emoção:** intimidade ganha. O prêmio é cena ou objeto que não serve pra nada, por isso vale tanto.
- **Irrita:** quando as cenas acabam, o vizinho vira robô [V](https://community.playstarbound.com/threads/villager-de-roboticising.110169/); em New Horizons a queixa é fala repetida. [V](https://www.sportskeeda.com/esports/4-disliked-things-animal-crossing-new-horizons) Perder ponto por faltar um dia soa a cobrança: não copiar. [O]
- **Princípio:** relação sobe em degraus com cena única; barra que só cresce não emociona.

### 8. Papa's: cliente fixo com carimbo
- **Regra:** pedido com nota 80+ dá estrela; cartela cheia vira bronze, prata, ouro. [V](https://fliplinestudios.fandom.com/wiki/Star_Customer_Award) Medalha faz o cliente pedir mais rápido e pagar mais; quem já é ouro vem menos e abre vaga pros outros; os "closers", exigentes, vêm 1 vez a cada 7 dias. [V](https://www.flipline.com/blog/?p=3629) (não achei quantas estrelas por medalha)
- **Emoção:** coleção com rosto + agenda: "hoje é dia *daquele* cliente".
- **Irrita:** vira lista de tarefa: a pessoa é um carimbo. [O]
- **Princípio:** cliente com dia certo da semana transforma "mais um dia" em "o dia de Fulano".

### 9. Dave the Diver: montar o cardápio da noite é uma aposta
- **Regra:** você escolhe pratos e quantidades. Preparou 5, pediram 2 ou 3, o resto vai pro lixo. [V](https://www.gameskinny.com/tips/dave-the-diver-is-auto-supply-worth-it/) A "Cooksta" dá degrau: bronze com 10 seguidores rende +1 vaga no cardápio e +1 na cozinha; ouro pede 100 seguidores, 125 de sabor e 5 receitas. [V](https://twinfinite.net/guides/what-is-best-taste-dave-the-diver/)
- **Emoção:** antecipação. O dia ganha um "será que acertei?".
- **Irrita:** desperdício dói; existe a reposição automática, que tira o risco (e um pouco da aposta). [V](https://dotesports.com/dave-the-diver/news/what-is-auto-supply-in-dave-the-diver-answered)
- **Princípio:** aposta pequena de manhã + resposta à noite = motivo pra jogar o dia inteiro.

### 10. Hades / Left 4 Dead: a fala que sabe o que aconteceu
- **Regra:** Valve: centenas de fatos do mundo comparados com milhares de falas [V](https://gdcvault.com/play/1015528/AI-driven-Dynamic-Dialog-through); o sistema dá nota às regras e usa a maior. [V](https://developer.valvesoftware.com/wiki/Response_System) Hades: o autor diz que o sistema é simples, só foram somando condições pra checar. [V](https://gamespot.com/articles/hades-writer-explains-script-philosophy-after-player-discovers-incredible-detail/1100-6482650/) A maioria das falas toca uma vez e some; um fundo genérico cobre o silêncio. [V, análise de fã](https://saschb2b.github.io/game-mechanics/games/hades/death-as-narrative)
- **Emoção:** "esse jogo viu o que eu fiz". Uma fala certeira vale mais que cinquenta sorteadas. [O]
- **Custo:** texto (Hades tem 22 mil+ falas [V](https://gdcvault.com/play/1026975/contactUs)) e controle: no fim ficou difícil acompanhar todas as condições. [V, mesmo link da GameSpot]
- **Princípio:** surpresa não vem de sorteio, vem de condição.

*Trocas:* Schedule I, TCG Card Shop e Restaurant Tycoon ficaram de fora: não achei número confiável ou já estão na pesquisa antiga. Do Schedule I vale guardar uma ideia: cliente bem tratado abre a rede de contatos dele. [V](https://www.screenhype.co.uk/?p=30672)

## Os 8 princípios, em ordem de impacto pro nosso jogo

**1. Guardar fatos sobre pessoas e devolver tarde. → NÃO FAZ**
- O histórico do fixo tem 3 campos: `visitas`, `dia`, `ultima_nota` (`jogo.gd:286-293`). `visitas` é somado e **nenhum código lê**.
- Atendeu mal? Ele só volta com peso normal (1,0 em vez de 2,5; `clientes_fixos.gd:40`) e com a fala comum. Ninguém reclama, some ou perdoa. O anônimo grita "Nunca mais piso aqui!" e nada acontece.
- **Erro que já existe:** as 6 falas de "voltou" dizem "Ontem...", mas `loja.gd:1397` só olha a última nota, não o dia. Ele fala "ontem" mesmo tendo vindo há uma semana.
- Caminho: uma lista de fatos no save (quem, o quê, dia, já cobrado?). A consequência longa mora aí, **não na reputação**.

**2. Dilema no balcão: custo pequeno, resposta atrasada. → NÃO FAZ**
- Nenhum evento pergunta nada ao jogador. O calote só existe quando o lanche é péssimo (`pedido.gd`, nota < 1,5), nunca como pedido de alguém.
- O **fiado** é o nosso dilema natural, e não achei nada igual nos jogos que olhei: 14,1 milhões de lares usaram a caderneta num ano recente, na base da confiança [V](https://jornalcontabil.com.br/noticia/com-crise-velha-e-tradicional-compra-na-caderneta-o-fiado-volta-ganhar-forca/amp/); em Fortaleza, mercadinhos acabaram com ela pra cortar prejuízo [V](https://diariodonordeste.verdesmares.com.br/negocios/vender-fiado-esta-cada-vez-mais-raro-nos-mercadinhos-de-fortaleza-era-muito-prejuizo-1.3265741). Não é o banco com empréstimo que o Diego adiou: aqui quem confia é o jogador.

**3. O jogador escolhe o problema de amanhã, e escolhe antes de sair. → NÃO FAZ (o preparo da manhã, sim, FAZ BEM)**
- Evento e jogada do rival são sorteio puro (`dia_especial.gd:27` e `:43`); o Bigode só reage a 3 derrotas seguidas.
- O sorteio roda **depois** do toque em "Próximo dia" (`jogo.gd:672`), então a tela do balanço não consegue prometer nada. É a hora em que o jogador de celular decide se volta, e está vazia.
- Já bom: cortar 4 porções antes de abrir, que valem só pro dia. Falta a aposta em cima disso (o que vai sair hoje?).

**4. Fala com condição, não sorteada. → RASO (é a base técnica do 1, 2 e 6: fazer junto com o 1)**
- `cliente.gd:667` sorteia de uma lista fixa, sem memória do que já foi dito. Fora a situação (chegou, demorou, nota), só 3 casos olham alguma coisa: charme alto, descrição do lanche e fixo que voltou.
- Cada fixo tem 5 falas, uma por situação. Com ~20 clientes por dia e 15% de chance, dá uns 3 fixos por dia entre 6: cada um aparece dia sim, dia não. **Em uma semana já repetiu tudo.** [O, conta com os números de `clientes.json`]
- Caminho: escolher a fala com mais condições verdadeiras; marcar como dita; genérica só quando nada serve. Dezenas de falas bastam. [H]

**5. Reputação que muda QUEM vem. → RASO**
- Hoje muda só o intervalo entre clientes (`jogo.gd:312-316`). A mistura normal/apressado/exigente é fixa em 6/3/2 (`clientes.json`), com 1 ou 5 estrelas.
- Caminho: a loja ganhar fama *de alguma coisa* (rápida, caprichada, barata, do fiado, do especial da casa) e a fila mudar de cara.

**6. Relação em degraus, com prêmio que é cena ou objeto. → RASO**
- Existe: 6 fixos com retrato, voz, favorito e a medalha "Cliente de casa" (5 atendimentos felizes, soma de todos). Não existe degrau por pessoa nem dia certo da semana.
- O prêmio pode cair em sistemas prontos: foto ou presente dele na parede (enfeite já conta no charme), ingrediente ou nome pro **Especial da casa** (hoje nenhum fixo tem o especial como favorito), indicação de um conhecido.
- Não punir ausência e não fazer capítulos (adiado pelo Diego): são fatos soltos que se somam.

**7. Preço lido na cara do cliente. → RASO**
- Um controle só, geral, de 70% a 160%, no fim do dia (`tela_balanco.gd:60`). O efeito é invisível: chega menos gente (`preço^1,6`) e a paciência cai (`preço^1,2`, `loja.gd:1422`). Ninguém comenta o preço.
- **Temos a peça pronta no lugar errado:** `src/core/negociacao.gd` tem teto escondido, perfil, paciência e ofensa, melhor que Moonlighter, e só serve pra vender móvel usado. Dá pra reaproveitar em encomenda, fiado e fornecedor.
- Mínimo barato: cliente reagir ao preço por fala, e preço por item em vez de geral.

**8. Trabalho da mão com nota clara por etapa. → FAZ BEM, NÃO MEXER**
- Espera, Ponto e Montagem com estrelas (`pedido.gd:250`), mira, ponto da carne, ticket desenhado, gorjeta por cliente no fechamento. Está no nível do Papa's.
- O que falta é o passo do Coffee Talk: o prato **dizer** algo. Ex.: lembrar sozinho que o Cabo Nunes não come tomate deveria valer mais que ler no ticket. Hoje o balão entrega a resposta entre parênteses (`clientes_fixos.gd`, `p.resumo()`), então não há o que lembrar.

## Síntese (hipótese minha, pro Game Director decidir) [H]

**Uma caderneta de verdade em cima do balcão** junta os princípios 1, 2 e 6 num objeto só: quem deve, quem pediu favor, do que cada um gosta, o que você prometeu. É memória do bairro que se folheia, bem brasileira, funciona no toque, e conversa com fixos, caixa, reputação, funcionário e rival (o Bigode não vende fiado). Riscos: virar planilha (limite de nomes abertos, letra à mão); existir resposta certa (às vezes a pessoa não paga e o motivo é bom, às vezes paga em outra coisa); piada com pobreza (usar vizinho com nome e aperto da semana, não caricatura).

## O que não consegui verificar
- Percentuais das cartas do PlateUp!, estrelas por medalha no Papa's, conta exata da gorjeta do Good Pizza, regras de carma detalhadas do Potion Craft.
- Fala de desenvolvedor explicando a *intenção* da reação de preço (Moonlighter), das cartas (PlateUp!) e do ciclo dia/noite (Dave): a "emoção" nesses itens é leitura minha.
- Reddit é bloqueado pra busca; as queixas vêm de Steam, fóruns e críticas.
- Efeito em retenção: nenhuma fonte com dado. A ordem dos 8 é julgamento de design.
