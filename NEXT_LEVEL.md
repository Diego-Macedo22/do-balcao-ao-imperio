# Operação Next Level: o bairro lembra

Missão do Diego (dezembro de 2026): estudar o jogo e o mercado, achar o que falta e **pôr no jogo**, não só no papel.
Os relatórios inteiros da equipe estão em `next_level/`. Aqui fica o resumo e as decisões.

**Equipe (10, todos rodaram de verdade):** 1 direção do jogo (Claude principal) · 2 design · 3 mercado · 4 design dos concorrentes · 5 simulação de restaurante · 6 sistemas e economia · 7 experiência de uso · 8 técnica · 9 inovação · 10 QA.

**O antes e o depois em uma frase.** Antes, o cliente era um pedido que andava. Agora ele tem nome, deve dinheiro, some de vergonha, volta, indica um amigo, e amanhã é um dia que você escolheu.

---

## 1. Análise do jogo original

**O que já era muito bom (e não mexemos):** o trabalho na mão (cortar, virar, montar na ordem), o ritmo calmo, a loja que se constrói, a equipe com carreira, o humor, o visual fofo.

**O que faltava** (achado por três agentes, cada um por um caminho):
- **O jogo não lembrava de ninguém.** De cada cliente fixo guardava visitas, último dia e última nota. Do cliente comum, nada. Tudo virava um número só, a reputação, que é média móvel: metade de qualquer efeito some em 5 ou 6 clientes.
- **Nenhuma decisão sobre pessoas.** O jogador executava dezenas de gestos por dia e decidia quase só o preço. Todo evento tinha um botão: "Bora!".
- **O fim do dia não puxava pra amanhã.** O sorteio do dia seguinte acontecia depois da última tela.
- **Repetição** a partir dos dias 6 a 9: cada cliente fixo tinha 5 falas.
- **O preço tinha resposta certa:** cobrar o máximo (160%) sempre dava mais lucro.

## 2. Jogos de referência

18 títulos novos na tabela de `next_level/03_mercado.md`, com 57 links, e mais 10 dissecados por mecânica em `next_level/04_design_concorrentes.md`.

**Cuidado com os números:** a rede daqui bloqueia os sites. Os agentes leram os **trechos que a busca devolveu**, com link, e não as páginas inteiras. O Reddit não abre. Antes de publicar qualquer número, confira no link.

Os sinais mais fortes:
| Jogo | Sinal (fonte no relatório 03) | O que interessa pra nós |
|---|---|---|
| Probably Stolen | pico de 186 mil jogadores ao mesmo tempo | ler a pessoa no balcão e decidir |
| Dressmaker | 96% positivas | entender o que o cliente quis dizer |
| ReStory | 300 mil cópias em uma semana | trabalho na mão com história que muda |
| Tiny Bookshop | 1 milhão de cópias | fregueses fixos; cozy pago no celular |
| Cooking Simulator 2 | 45% positivas | tirar o gesto gostoso da mão afunda o jogo |

**Reclamação que mais apareceu:** o jogo fica vazio depois de contratar todo mundo, e os dias ficam iguais.

## 3. Mecânicas e princípios que ficaram

1. **Guardar um fato pequeno sobre uma pessoa e devolver dias depois.** (Good Pizza: o favor volta torto.)
2. **Dilema curto, com rosto, barato, sem dizer qual era o certo.** (Papers, Please, sem o peso.)
3. **Dificuldade escolhida é aventura; sorteada é azar.** (PlateUp!)
4. **Reputação que muda quem entra, não só quantos.** (Potion Craft)
5. **Fala com condição, não sorteada.** (Hades)
6. **Amizade em degraus, com prêmio que é cena ou objeto.** (Stardew, Animal Crossing)
7. **Não trocar gesto por menu.** (o tombo do Cooking Simulator 2)

**O que não entrou de propósito** (decisões do Diego): energia, moeda paga, caos de Overcooked, histórias em capítulos, banco, cliente que vai embora por esperar.

## 4. Oportunidades de inovação

- **Fiado:** jogo onde o *dono* deve existe; onde o *freguês* deve pra você, os agentes 3, 4 e 9 não acharam. ("Não achei" não prova que não existe.)
- **Freguês que nasce do que aconteceu:** a carne queimou e ele voltou mesmo assim? O apelido dele pode ser "Bem-Passado".
- **Lanchonete brasileira cozy em 3D no celular:** não acharam nenhuma. Os vizinhos brasileiros são de PC e de correria.

## 5 e 6. O que entrou no jogo

### O bairro lembra (`src/cliente/bairro.gd`, `data/bairro.json`)
- **Conversas no balcão.** A partir do dia 2, até 3 por dia, alguém traz um assunto. O jogo para, aparecem 2 ou 3 respostas. São 34 assuntos e muitos voltam dias depois. O Bruno quer um favor; o Enzo tem prova; o Seu Bigode, o rival, aparece pedindo pão emprestado.
- **Fiado.** "Pendura pra mim?" Você anota, dá de cortesia ou diz não. Cada pessoa tem uma *palavra* escondida: quem paga, quem paga com serviço, quem passa do outro lado da rua por uns dias e volta com vergonha. Limite de R$ 60 por pessoa e 4 devendo ao mesmo tempo. Até o nível 5, uma cortesia por dia.
- **Freguês com apelido.** Cliente comum bem atendido pode voltar. Na terceira visita ele pergunta se já é de casa, e você batiza: 3 sugestões tiradas do que aconteceu com ele, ou o que você escrever. Ele ganha rosto só dele, página, costume e pode dever também.
- **"O de sempre."** O conhecido senta e fala só isso. Lembrou? Gorjeta 30% maior. Errou? Ele ri e fala o pedido.
- **Amizade em 5 degraus.** De casa, a pessoa espera com mais calma, dá mais gorjeta e traz um **presente**, que chega numa caixa na calçada e vira móvel.
- **Boatos e fama.** O que você faz corre a rua e mexe no movimento por uns dias. Uma semana de um jeito só dá um título: casa rápida, caprichosa, de coração ou do povo. **O título muda quem entra pela porta.**
- **Cafezinho da casa.** Café na mão e alguém esperando: ofereça. Ele acalma e fica mais fácil de virar freguês. Mimou três vezes seguidas e um dia faltou? Ele reclama.

### Caderninho do balcão (tecla B, L1, pausa, livro de receitas ou o objeto do lado do caixa)
Página de cada pessoa: retrato, corações, o de sempre, quanto deve e o que já aconteceu. E "O que a rua diz": fama, boatos e lembranças da casa. O caderno em cima do balcão foi modelado no Blender pra isto.

### Turmas (`src/cliente/turma.gd`)
A partir do dia 3, chegam 2 ou 3 juntos. Um fala por todos, saem os pedidos de uma vez, sentam na mesma mesa. Serviu todos em até 30 segundos (com o cozinheiro da casa fazendo, 35 por pessoa)? **Brinde**, gorjeta e boato bom. Não serviu? Só uma piada, sem castigo. Mesa com mais cadeiras traz turma maior. Era pedido antigo do Diego.

### A lousa de amanhã (`src/core/lousa.gd`)
No fim do dia você vê o que vem por aí (chuva, crítico, quem prometeu voltar, quem vai acertar a conta) e escolhe **1 de 3 cartas**: prato do dia, almoço pra firma, dia de prosa, preço de amigo, só no capricho ou dia comum. Cada uma tem o lado bom e o ruim escritos. O preço do cardápio agora fica ali, **depois** de ver a previsão.

### Preço que vira escolha
A reputação sustenta um preço (3 estrelas: 110%; 5 estrelas: 120%). Passou disso, o cliente reclama, tira nota e gorjeta, e o resumo do dia conta quem achou caro. No modelo do Agente 6, cobrar 160% deixou de compensar pra todos os perfis.

### Fim do dia que explica
Três números grandes, "por que a reputação mexeu" (quem recebeu lanche trocado, quem achou caro, quem esperou), e as contas num segundo lado. Se foi embora com o jogo no meio do dia, ele **continua da mesma hora**.

### Economia (números do Agente 6)
Meta do dia 6 + 1 por nível, até 14 (antes ficava impossível no nível 6). Forno de pizza de R$ 700 por 420 e bancada de 280 por 170. Cachorro-quente e pastel mais caros, porque liberar os dois **diminuía** o lucro. O cozinheiro gastava 4 porções de asinha por balde; agora gasta 1.

### Consertos
- Uma cadeira da loja inicial nunca deixava o cliente sentar, e **o dia não fechava**.
- Celular desligou no meio do save: agora existe cópia de segurança.
- Jogar a demo apagava o seu jogo. Agora ela tem arquivo próprio, e "Novo jogo" pede confirmação.
- Vender a mobília do Dia 0 rendia uns R$ 1.400.
- Pedido impossível (sem ingrediente ou sem fogão) prendia o cliente. Agora ninguém pede o que a loja não faz, e dá pra conversar e liberar.
- Vendeu a pia principal e tem outra? A outra assume na hora.
- Estoque do computador sem rolagem, texto ilegível na vista de cima, avisos em cima dos pedidos, janela em cima da folhinha do dia, cartão do tutorial em cima do controle do celular.

## 7. Arquivos

**Novos:** `src/cliente/bairro.gd`, `src/cliente/turma.gd`, `src/core/lousa.gd`, `src/ui/tela_conversa.gd`, `src/ui/tela_lousa.gd`, `src/ui/tela_caderninho.gd`, `data/bairro.json`, `assets/ui/retratos/` (33), `assets/modelos/props/caderninho.glb`, `fontes_blender/caderninho/`, `tests/prints_bairro.*`, `tests/gerar_retratos.*`, `next_level/`.

**Alterados:** `src/core/` jogo, dados, dia_especial, controles · `src/cliente/` cliente, pedido, clientes_fixos · `src/loja/` loja, navegacao, caixa_registradora, entregas, construcao, modo_obra, obra, fiscal · `src/funcionario/funcionario.gd` · `src/main.gd` · `src/ui/` balanço, pausa, receitas, computador, transição, hud, tutorial · `data/` textos, config, progressao, ramos, construcao · `tests/testes.gd`.

## 8. Avaliação técnica

- **Sem reescrita.** Os sistemas novos seguem o padrão da casa: classe com funções estáticas, números em `data/*.json`, estado num dicionário do `Jogo`. Pra escrever um assunto novo de balcão, basta o `bairro.json`.
- **Save antigo abre.** As chaves novas têm valor padrão. A memória tem limite (40 fatos no total, 8 por pessoa, 10 fregueses), então o save não cresce sem fim.
- **Celular.** Caderninho com 2.252 triângulos e 1 material. Retrato novo é imagem pequena já pronta.
- **Dívida que ficou:** `loja.gd` passou de 2.200 linhas e merece ser dividido em arquivos. Não fiz agora pra não misturar mudança de lugar com mudança de regra.


## 9. Testes

**Bateria automática: 921 de 921 passaram.** Só o que é novo desta missão ganhou testes próprios: bairro (regras, 40 dias simulados e dentro da loja), turma, lousa, save seguro e os achados do QA.

**QA (Agente 10):** um robô jogou dias inteiros na loja de verdade. Achou uma trava e uma dúzia de erros; o relatório está em `next_level/10_qa.md`. O que foi consertado depois dele:

| Achado | Agora |
|---|---|
| Cozinheiro sem ingrediente prendia o cliente e o dia não fechava | Dá pra falar com o cliente e liberar |
| Fiado e presente sumiam se o jogo fechasse com a pessoa na loja | Ela volta no dia seguinte; ninguém que deve fica sem data |
| "Aquele cliente" sem apelido podia sumir e bloquear fregueses novos | Sempre tem volta marcada |
| Recarregar perdia o dinheiro de quem estava comendo | Entra no save |
| Compra com a porta fechada sumia do balanço ao recarregar | Fica nas contas |
| Prateleira dava erro com 10 ingredientes | Corrigido |
| Dava pra vender a mesa de quem estava andando até ela | O lugar já conta como ocupado |
| Turma atendida pela equipe nunca brindava, nem com um a menos | Prazo maior, e o brinde vale pra quem ficou |
| Notícia da fama repetia toda manhã | Sai uma vez |
| Bigode ganhava o dia quando quase ninguém vinha; empate virava derrota | Textos próprios |
| Botões e letras pequenas nas telas novas; textos no masculino; um apelido de mau gosto | Trocados |

Rodando o robô de novo depois disso, apareceu **mais uma trava**: um cliente esbarrado ficava empurrando a quina da porta pra sempre. Agora ele percebe que parou e refaz o caminho. As últimas quatro partidas do robô (13 dias de loja, com e sem equipe) fecharam sem nenhum problema.

**Não foi testado:**
- **Celular de verdade:** desempenho, toque e aquecimento. Só rodei no computador, com a tela no tamanho de celular.
- **Som** e **sensação de jogo:** isso só pessoa jogando.
- **Partida longa:** o robô jogou poucos dias seguidos por partida. Os 40 dias do bairro foram simulados só nas regras, sem a loja aberta.
- **Save antigo de um jogador real:** testei com um save antigo montado à mão, e abriu.
- **Preços:** saíram de um modelo de contas, não de gente jogando.

**Conhecido e deixado assim:** recarregar o jogo livra a reputação de quem estava impaciente. É bondade com quem recebe ligação no meio do dia.

## 10. Próximas etapas

**Primeiro:** o Diego jogar uns 5 dias no celular, com relógio, pra acertar os números da economia.

**Alta**
- Conteúdo pros níveis 7 a 10, onde hoje falta novidade.
- Tutorial mais curto (são 39 tarefas) e com o primeiro lanche mais cedo.
- Pausa em duas colunas, com volume, e letra maior nas telas antigas.
- Mais conversas no `bairro.json`. É só texto, e é o que mais rende.

**Média**
- Tirar receita do cardápio e dar preço especial a um prato.
- Dia de pagamento a cada 5 dias e poder dispensar funcionário.
- Porções da véspera: adiantar serviço na limpeza do fim do dia.
- Tradições da semana (quarta de feijoada, sexta de música).
- Dividir o `loja.gd` em arquivos.

**Futuro**
- Gambiarra (melhorias improvisadas com lado bom e ruim), Rádio Esquina, mutirão do bairro, festa junina.
- As histórias em capítulos dos clientes, que o Diego já tinha adiado.
