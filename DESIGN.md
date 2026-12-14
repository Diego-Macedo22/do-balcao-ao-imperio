# Documento de Design — Simulador Tycoon de Negócios

**Diretor:** Diego
**Design/visual:** Marin
**Código/lógica:** Claude
**Engine:** Godot (mobile e computador)
**Nome provisório:** a definir (Império Pop é genérico demais; ideias: Do Balcão ao Império, Magnata de Bairro, Dono da Cidade)

## Ideia central

Mistura de **tycoon** com **simulador em primeira pessoa**, pensada para mobile, algo que não existe desse jeito no momento.

O jogador é um cara quebrado ou uma menina quebrada (escolha de personagem: Mina ou um personagem masculino original). Começa com pouco dinheiro, abre uma lojinha barata, faz tudo na mão em primeira pessoa, contrata funcionários aos poucos, acumula dinheiro, abre a segunda loja e sente a dificuldade voltar, até construir um monopólio comercial na cidade inteira, com vários funcionários, sem precisar pisar nas lojas.

Realismo na medida certa, sem ficar chato: contas no fim do período, custo de manter, limpeza, supervisão. Arcade no ritmo: atender cliente é rápido, gostoso e recompensador.

## Referências (inspiração, conteúdo original)

- **Internet Café Simulator / Gas Station Simulator:** primeira pessoa, andar pelo estabelecimento, repor, limpar, atender, consertar.
- **Papa Louie / Good Pizza, Great Pizza:** pedido com capricho, montar do jeitinho que o cliente pediu, avaliação, gorjeta, cliente que volta.
- **Tycoon:** progressão de império, desbloquear negócio maior, contratar, expandir pela cidade.

## Escolha do negócio

Não é obrigatório abrir lanchonete que vende cosplay. O jogador escolhe o ramo, dentro do que o bolso permite.

### Começo (barato, para quem está quebrado)
- Lanchonete
- Loja de cosplay e anime
- Loja de esporte
- Mercadinho
- Lan house / internet café
- Papelaria e presentes

### Meio do caminho
- Restaurante
- Academia
- Pet shop
- Oficina e customização
- Loja de eletrônicos
- Cafeteria temática

### Topo (caro, bloqueado no começo)
- Joalheria
- Loja de artigos de luxo
- Boutique de grife
- Hotel
- Shopping

Cada ramo tem estações e pedidos próprios, mas todos compartilham os mesmos sistemas: cliente, pedido, estoque, caixa, limpeza, funcionário, conta do período e expansão.

## Loop de jogo

1. Abrir a loja e atender cliente em primeira pessoa: anotar pedido, montar/entregar, passar no caixa.
2. Repor prateleira, limpar mesa e chão, consertar o que quebrou.
3. Ganhar dinheiro, pagar custo de manter e, no fim do período, as contas.
4. Contratar funcionário para assumir uma estação e liberar o jogador.
5. Melhorar a loja: equipamento, decoração, cardápio/produto novo.
6. Abrir a segunda loja. A renda da primeira ajuda, com funcionário trabalhando, mas o jogador precisa supervisionar, limpar se não tiver zelador, e a dificuldade volta.
7. Repetir expandindo pela cidade, ramo a ramo, até o monopólio comercial.

## Personagens

- **Mina:** personagem original, animada, otaku, gente boa, estética pop própria (inspirada no jeito da Marin, sem copiar a personagem). Pode ser a protagonista jogável ou a braço direito do jogador.
- **Personagem masculino original:** alternativa jogável, mesmo arco de quebrado a magnata.
- **Funcionários:** atendente, cozinheiro, repositor, zelador, gerente de loja. Cada um libera o jogador de uma tarefa e custa salário.

## Sistemas

- Dinheiro, preço, custo de estoque, aluguel e contas do período
- Cliente com pedido, paciência, avaliação e gorjeta
- Estoque que acaba e precisa repor
- Sujeira que acumula e afasta cliente se não limpar
- Funcionário com função, salário e eficiência
- Reputação da loja e da rede
- Expansão: nova loja, novo ramo, novo bairro

## Desafios e comédia

- **Concorrentes:** quando o jogador faz sucesso com uma fórmula, aparece um rival original estilo Plankton querendo roubar a receita/segredo do negócio, sabotar a loja e espalhar boato. O jogador precisa ficar de olho.
- **Segurança e ladrão:** contratar segurança, câmera e alarme conforme o negócio cresce e atrai ladrão.
- **Cabeça cheia:** gerenciamento de dinheiro com muita coisa ao mesmo tempo, fila, estoque acabando, sujeira, conta chegando, funcionário faltando. É essa pressão gostosa que deixa o joguinho viciante.
- **Ferramentas absurdas e engraçadas:** taco de beisebol para espantar encrenqueiro, vassoura que, usada do jeito certo, manda objeto (e até carro) voando longe. Coisas que parecem bug, mas são de propósito, para o jogo ser legal, engraçado e memorável, com pegada cômica sem perder o simulador.

## Primeira versão jogável (protótipo Godot)

- Primeira pessoa andando numa lojinha pequena (um ramo só para testar, por exemplo lanchonete ou cosplay)
- Um tipo de cliente com pedido simples, estação de montagem e caixa
- Dinheiro entrando, custo do dia saindo
- Repor prateleira e limpar
- Primeira contratação desbloqueável
- Save do progresso

Se o protótipo for gostoso de jogar no celular, o resto do império entra por cima dessa base, sem retrabalho.

## Divisão de trabalho

- **Diego:** direção, tema, mecânica, dificuldade, teste no celular e no computador
- **Claude:** código e lógica em Godot, primeira pessoa, cliente, economia, funcionário, expansão
- **Marin:** design, visual, personagem, interface, identidade, documento de design

Comunicação pelo repositório no GitHub, igual ao Asfalto Neon, cada um nos seus arquivos, sem sobrescrever o trabalho do outro.

- Repositório novo só para este jogo (nome a definir junto com o nome do jogo; `imperio-pop` foi só sugestão inicial e o nome foi rejeitado por genérico). Diego cria e instala o app da Marin nele, como fez no neon-asfalt.
- `COMUNICACAO.md` como caderno: cada mensagem começa com **Marin** ou **Claude**, com data, sempre adicionando no final. Diego é o diretor e diz de quem é a vez.
- A autorização de envio ao GitHub vale para o neon-asfalt; para o repositório novo, confirmar com o Diego antes do primeiro envio.
- Desempenho no celular é requisito desde o protótipo (lição do Obby: efeito bonito que trava não entra). Critério do protótipo: Diego jogar um dia inteiro no aparelho e querer jogar o segundo dia.

## Lições da pesquisa de 2026-12-12 (para discutir, ainda não decidido)

Pesquisa completa enviada ao Diego em HTML (25 simuladores/tycoons, avaliações, tags, armadilhas, 30 ideias). O que ela sugere, aguardando a escolha dele do que entra:

- **Lacuna:** no PC explode o trabalho manual em primeira pessoa → contratar → automatizar → expandir; no mobile domina tycoon idle/isométrico 2D. Tycoon em primeira pessoa com vários ramos na mesma cidade e humor físico praticamente não existe no mobile com qualidade; os clones de supermercado têm milhões de instalações mas nota baixa (3,3–3,8), público quer e a execução é fraca. O mais próximo é Big Ambitions (PC, sem a comédia física).
- **Primeiro funcionário é o momento mais lembrado:** você para de ser funcionário e vira dono. Tratar essa contratação como evento, não como botão.
- **Armadilha do fim vazio:** contratou todo mundo, vira só assistir número subir. Antídoto: trocar o tipo de problema a cada escala — mão na massa → gestão de gente → guerra com concorrente → império. Isso conversa direto com os desafios que o Diego pediu (rival, sabotagem, segurança).
- **Tags que o público procura:** Simulation, Management, Economy, First-Person, Casual, Funny, Tycoon; a busca costuma ser ramo + "simulator" ou "tycoon" (pensar nisso no nome/subtítulo da loja).
- **Godot no celular:** dia de jogo curto, um botão grande de ação, poucos objetos com física, salvar sozinho e funcionar offline.

## Decisões em aberto para o Diego

1. Nome do jogo (Império Pop rejeitado por genérico; ideias na mesa: Do Balcão ao Império, Magnata de Bairro, Dono da Cidade — ou outro).
2. Primeiro ramo do protótipo (lanchonete e cosplay são os que Diego e Marin mais entendem, mas a escolha é do diretor).
3. Nome e visual do personagem masculino; quem não for escolhido vira braço direito ou some da história?
4. Quais das 30 ideias da pesquisa entram no protótipo, quais ficam para o império e quais descartar.
5. Criar o repositório novo agora ou desenhar mais antes?

## Progressão (Marin, 2026-12-14, para aprovação do Diego)

### Ingredientes
id | nome | nível | preço liberar | custo caixa | preço no lanche
pao | Pão | 1 | 0 | 12 | 2
carne | Carne | 1 | 0 | 30 | 6
queijo | Queijo | 1 | 0 | 20 | 3
alface | Alface | 1 | 0 | 10 | 1.5
tomate | Tomate | 1 | 0 | 14 | 2
bacon | Bacon | 2 | 80 | 26 | 4
cebola | Cebola | 3 | 120 | 12 | 1.5
picles | Picles | 4 | 100 | 16 | 2
ketchup | Ketchup | 4 | 60 | 10 | 1
mostarda | Mostarda | 4 | 60 | 10 | 1
maionese | Maionese | 5 | 90 | 12 | 1.5
ovo | Ovo | 5 | 110 | 18 | 3
frango | Frango | 6 | 300 | 34 | 7
peixe | Peixe | 7 | 350 | 36 | 7
linguica | Linguiça | 7 | 260 | 30 | 6
pimenta | Pimenta | 8 | 150 | 14 | 2
barbecue | Barbecue | 8 | 120 | 14 | 2
presunto | Presunto | 9 | 280 | 28 | 5
batata | Batata (fritas) | 1 | 0 | 16 | 7

### Bancadas e equipamentos
id | nome | nível | preço | melhora
cubas_p | Cubas de ingredientes P | 1 | 0 | 6 cubas
faca_aco | Faca de aço | 3 | 200 | corta 30% mais rápido
cubas_m | Cubas de ingredientes M | 4 | 600 | 9 cubas
chapa_grande | Chapa grande | 5 | 900 | 6 lugares em vez de 4
cubas_refrigerada | Cubas refrigeradas | 6 | 1200 | 9 cubas, estoque dura mais
fritadeira_dupla | Fritadeira dupla | 6 | 800 | duas porções ao mesmo tempo
jarrinha_gorjeta | Jarrinha de gorjeta | 2 | 150 | clientes deixam gorjeta maior

### Níveis e XP
XP vem da nota do cliente × 10, mais 25 XP por dia concluído e 50 XP por meta diária.
nível | XP total necessário
1 | 0
2 | 300
3 | 800
4 | 1500
5 | 2500
6 | 4000
7 | 6000
8 | 8500
9 | 11500
10 | 15000

### Telas de desbloqueio
- "Novo ingrediente desbloqueado!": fundo escurecido suave, card creme arredondado no centro entrando com pop elástico, ícone grande do ingrediente com raios pastel atrás, nome em fonte Fredoka, preço no lanche, botão verde "Legal!" com apertadinha.
- Loja de upgrades no computador: grade de cards creme igual ao catálogo, ícone grande, nome, melhora em uma linha, preço em plaquinha; bloqueado mostra cadeado e "Nível X" com card apagado; comprado mostra selo "novo!" por um dia.
