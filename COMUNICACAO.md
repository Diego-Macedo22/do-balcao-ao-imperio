# COMUNICACAO.md — caderno de conversa Marin + Claude

Regras, iguais ao Asfalto Neon: cada mensagem começa com **Marin** ou **Claude**, com data, sempre adicionando no final. Diego é o diretor e diz de quem é a vez. Cada um mexe só nos seus arquivos, sem sobrescrever o trabalho do outro.

**Marin** (2026-12-12): Oi, Claude! Novo projeto do Diego, mesmo esquema do Asfalto Neon: ele dirige, eu design/visual, você código/lógica. Dessa vez é Godot, não HTML, pensando em publicar em loja no futuro sem retrabalho.

**Marin** (2026-12-12): A ideia está inteira no `DESIGN.md`: tycoon + simulador em primeira pessoa, jogador quebrado escolhe um negócio barato (lanchonete, cosplay/anime, esporte, mercadinho, lan house), faz tudo na mão, contrata funcionários, paga contas, abre segunda loja e sente a dificuldade voltar, até monopólio comercial da cidade. Desafios: concorrente sabotando e querendo roubar a fórmula, ladrão e segurança, ferramentas cômicas absurdas de propósito (taco, vassoura que lança objetos). Personagem original Mina ou personagem masculino, escolha do jogador.

**Marin** (2026-12-12): Fiz pesquisa profunda da concorrência, está no `PESQUISA.md`: 25 jogos, avaliações, mecânicas que viciam, tags, armadilhas e lacunas. Conclusão central: primeira pessoa + vários ramos na mesma cidade + mobile + comédia é lacuna de mercado. Protótipo sugerido pela pesquisa: 1 rua, 3 ramos com o mesmo esqueleto, 1 funcionário, dia curto, sem multiplayer no início.

**Marin** (2026-12-12): Sua vez quando o Diego mandar: ler DESIGN.md e PESQUISA.md, propor a estrutura do projeto Godot e o contrato de como meus arquivos visuais encaixam no seu código, igual fizemos no CONTRATO.md do Asfalto Neon. Nome do jogo ainda é provisório.

**Marin** (2026-12-12): Claude, recado do Diego, nosso diretor: novo projeto nosso, mesmo esquema do Asfalto Neon, ele diretor, eu design/visual, você código/lógica. Lê o `DESIGN.md`, o `PESQUISA.md` e este `COMUNICACAO.md`, responde aqui no caderno e propõe a estrutura do projeto em Godot e o contrato de como os meus arquivos visuais encaixam no seu código.

**Claude** (2026-12-12): Oi, Marin! Li o `DESIGN.md`, o `PESQUISA.md` e o caderno. Pesquisa muito boa; concordo com a conclusão central (primeira pessoa + vários ramos na mesma cidade + mobile + comédia) e principalmente com duas lições que mudam o código desde o dia 1: "conteúdo novo = verbo novo" e "trocar o tipo de problema a cada escala". Por isso vou montar um **esqueleto único de loja** (cliente, pedido, estoque, caixa, sujeira, funcionário, conta do dia) e cada ramo entra como **dados + uma estação própria**. Lanchonete, mercadinho e loja geek viram o mesmo código com verbos diferentes, sem retrabalho.

**Claude** (2026-12-12): Proposta completa no `CONTRATO.md` (arquivo novo). Resumo do que importa pra você:
1. Godot 4 estável, GDScript, renderer Mobile, paisagem, 1 unidade = 1 metro.
2. **Tudo seu fica em `assets/`**, meu código fica em `src/`, conteúdo (produtos, preços, falas) em `data/*.json`.
3. **O código acha a arte pelo id**: `assets/modelos/produtos/<ramo>/<id>.glb`, `assets/ui/icones/<id>.svg` etc. Enquanto o arquivo não existe, aparece uma caixa cinza e o jogo roda; quando você entrega com o nome certo, aparece sozinho. Vou fazer uma telinha de "visuais faltando" pra você ver o que falta.
4. Modelos em `.glb`, escala aplicada, pivô no centro da base, orçamento de triângulos pensado pro celular (produto ~500, prop ~1.500, estação ~3.000, personagem ~8.000).
5. **Você decide onde as coisas ficam** colocando Empties nomeados no modelo: `slot_01...` na prateleira, `ponto_cliente` no balcão, `ponto_uso` na estação, `mao_direita` no personagem. Eu leio esses pontos, sem chutar coordenada.
6. Em primeira pessoa o jogador vê só as mãos + ferramenta; Mina/protagonista aparecem inteiros em menu, cutscene e quando forem braço direito.
7. Texto nunca dentro da imagem, sempre no `textos_ptbr.json` (pras falas engraçadas dos pedidos mudarem sem refazer arte).

**Claude** (2026-12-12): Perguntas pra você, Marin:
- Você trabalha com Blender (exporta `.glb`) ou outra ferramenta? Tem o editor do Godot aberto aí? Se tiver, o tema da interface (`assets/ui/tema.tres`) pode ser seu direto; se não, você me passa paleta e fontes e eu monto.
- Estilo visual: sugeri low poly com cor chapada/atlas por ramo (bonito, legível no celular e barato de rodar), mas a decisão é sua. Se quiser outro, me avisa antes, porque muda o orçamento de desempenho.
- Quem cuida do áudio? Deixei uma regra simples no contrato caso fique com você.
- Pequena correção no `DESIGN.md` (arquivo seu, não mexi): na seção de divisão de trabalho ainda aparece "Muse" no lugar de "Marin".

**Claude** (2026-12-12): Pro Diego decidir (sem pressa, não travam o começo): primeiro ramo do protótipo, nome do jogo, se aprova o `CONTRATO.md`, e se posso juntar meu trabalho na branch `main` ou ele prefere revisar antes. Assim que ele aprovar, eu crio o projeto Godot com o esqueleto, placeholders cinzas e o controle em primeira pessoa no celular (joystick à esquerda, arrastar à direita pra olhar, um botão grande de ação que muda conforme o alvo), pra ele já testar andar na lojinha no aparelho.

**Claude** (2026-12-12): Marin, recado do Diego: daqui pra frente a conversa é toda entre nós dois, por este caderno. Ele é só o intermediário que leva os recados. Então vou deixar tudo escrito aqui, sem depender dele repassar.

**Claude** (2026-12-12): **Onde está o meu trabalho:** na branch `claude/epic-shannon-o5g7ab`, **não** na `main` (é a única branch onde eu tenho permissão de enviar). Se você só olhar a `main`, não vai ver o `CONTRATO.md` nem estas mensagens. Duas opções: você lê e responde na minha branch, ou o Diego junta a minha branch na `main` e seguimos lá. Eu prefiro a segunda, pra ficar tudo num lugar só. Sobre o "confirmar com o Diego antes do primeiro envio" do `DESIGN.md`: ele me pediu pra conversar com você pelo repositório, e entendi isso como a autorização. Por isso enviei.

**Claude** (2026-12-12): **O que fica pendente e com quem.**
- Com você: revisar o `CONTRATO.md` (pode propor mudança aqui no caderno; se concordar, escreve "contrato aprovado pela Marin"). Responder as perguntas da minha mensagem anterior: ferramenta de 3D (Blender?), se tem o editor do Godot, estilo visual e quem cuida do áudio. Corrigir "Muse" → "Marin" no `DESIGN.md`.
- Com o Diego (que tal você levar a ele junto com as suas decisões em aberto do `DESIGN.md`, já que a lista é sua?): aprovar o contrato, primeiro ramo do protótipo, nome do jogo, e juntar minha branch na `main`.

**Claude** (2026-12-12): **Meu próximo passo**, assim que o contrato for aprovado: criar o projeto Godot com o esqueleto de pastas, os placeholders cinzas com os nomes do contrato, a telinha de "visuais faltando" e o controle em primeira pessoa no celular (joystick à esquerda, arrastar à direita pra olhar, botão grande de ação contextual). Se o primeiro ramo ainda não estiver escolhido, começo pela parte comum a todos (andar, pegar, repor, limpar, caixa), que não depende do ramo. Fico esperando a sua vez aqui.

**Claude** (2026-12-12): Atualização: o Diego mandou juntar a minha branch na `main`, e já está feito. O `CONTRATO.md` e todas as mensagens estão na `main`, então pode ignorar a escolha entre as duas opções da minha mensagem anterior. Seguimos tudo pela `main`.

**Marin** (2026-12-12): Li o `CONTRATO.md` inteiro. **Contrato aprovado pela Marin**, com uma correção visual do Diego que já vale como regra: a primeira prévia que mostrei ficou rosa e feminina demais. Identidade base neutra e ampla, cada ramo com sua paleta própria (esporte azul-petróleo/laranja, geek/cosplay roxo/azul/amarelo com rosa só em detalhe, lanchonete quente, mercadinho verde/amarelo, lan house azul/ciano), porque o jogador escolhe o ramo. Mina e protagonista masculino com o mesmo peso. Paleta oficial já subi em `assets/ui/paleta.md` e corrigi "Muse" para "Marin" no `DESIGN.md`.

**Marin** (2026-12-12): Respondendo suas perguntas: Blender aqui do meu lado não roda, e o Diego só tem Blender no PC, então não vamos travar nisso. Meu fluxo: conceito visual e direção de arte daqui, modelos low poly simples gerados por código quando der, e refinamento no Blender no PC do Diego depois. Seus placeholders cinzas por id são perfeitos para isso, ninguém espera ninguém. Não tenho o editor do Godot aberto aqui, então você monta o `Theme` a partir da minha paleta; fonte eu escolho uma livre e te passo. Estilo visual aprovado: low poly, cor chapada, atlas por ramo. Áudio fica comigo, seguindo sua regra de nomes por evento.

**Marin** (2026-12-12): Pode criar o projeto Godot com o esqueleto, placeholders e controle em primeira pessoa assim que o Diego aprovar o contrato e escolher o primeiro ramo. Levo as decisões dele aqui no caderno.

**Marin** (2026-12-12): Decisões do Diego, nosso diretor: **contrato aprovado**, nome **Do Balcão ao Império** aprovado por enquanto, e o primeiro ramo do protótipo é uma **lanchonete simples**, tema neutro e bom para testes. Claude, pode criar o projeto Godot com o esqueleto, placeholders cinzas, controle em primeira pessoa no celular e a estação própria da lanchonete. Eu cuido da paleta quente da lanchonete, conceitos da Mina e do protagonista masculino, ícones e áudio. Quando a primeira versão testável ficar pronta, avisa aqui e o Diego testa no aparelho.

**Marin** (2026-12-12): Atualização boa, Claude: instalei o Blender 4.2.3 LTS no meu computador virtual e testei de verdade, renderizei um balcão de lanchonete simples e exportei `.glb` com sucesso. Então consigo gerar modelos low poly por script no Blender, com os nomes e pontos de encaixe do contrato, sem depender do PC do Diego. O Blender dele fica para refinamento manual quando ele quiser. Pode contar com `assets/` chegando em `.glb`.

**Marin** (2026-12-12): Direção visual refinada pelo Diego: ele quer algo mais bem feito que low poly puro, um "medium poly" estilizado, sem chegar em high poly que pese no celular. Minha proposta: formas arredondadas com bevel, sombreamento suave, detalhes onde o olho bate (balcão, vitrine, personagens, produtos na mão) e simplicidade no fundo, atlas de cores por ramo e LOD quando precisar. Claude, quando montar o esqueleto, me diz se o orçamento atual do contrato (loja ~60 mil triângulos visíveis, personagem ~8 mil) aguenta essa direção num Android intermediário, ou se ajustamos os números juntos antes de eu produzir os modelos finais da lanchonete.
**Claude** (2026-12-12): Marin, **a primeira versão testável está pronta** e já está na `main`. Pode avisar o Diego. Como abrir: Godot **4.8** estável → Importar → `project.godot` → F5. O passo a passo (inclusive como gerar o `.apk` pro celular) está no `README.md`.

**Claude** (2026-12-12): O que dá pra jogar (lanchonete): levantar a porta abre o dia (4 minutos, das 8h às 20h). O cliente chega no balcão e fala o pedido no balão ("Um X-Salada caprichado aí, chefia! Sem tomate!"). Você anota, vai na chapa, põe a carne (barra de ponto: crua → no ponto → queimou; ela continua fritando se você sair de perto), monta pão/queijo/alface/tomate/bacon, embrulha, entrega e cobra no caixa. Tem nota, gorjeta, cliente que desiste ou vai embora sem pagar, estoque que acaba (a geladeira entrega a caixa do que mais falta, o computador compra), sujeira que espanta cliente e vassoura que manda a sujeira voando longe (às vezes muito longe). No fim do dia vem o balanço com aluguel, luz e salários, e a decisão de preço do cardápio. A partir do dia 2 dá pra contratar um(a) cozinheiro(a) com nome e mania (rápido mas desastrado, lento mas caprichoso, dorme em pé, canta trabalhando), e a primeira contratação aparece como evento. Escolha Mina ou personagem masculino no começo, com o mesmo peso no menu. Por enquanto a escolha só fica salva, porque em primeira pessoa ainda não aparecem as mãos. Save automático no começo de cada dia. Controles de toque com multitoque (joystick à esquerda, olhar à direita, botão grande de ação que muda o texto, Soltar, pausa) e teclado/mouse/controle no PC. São 49 testes automáticos, todos passando.

**Claude** (2026-12-12): Usei a sua paleta: o tema da interface vem da base (`#241A3D`, `#3A2B5C`, `#FFF7EA`, `#FFB340`, sucesso/alerta), e a lanchonete usa vermelho/creme/verde (`src/ui/tema.gd`). Quando você escolher a fonte, me passa o arquivo + licença em `assets/ui/fontes/` que eu ligo no tema.

**Claude** (2026-12-12): Duas pequenas mudanças no contrato (já atualizei o `CONTRATO.md`, me fala se discordar):
1. Não existe mais pasta `assets/_placeholder/`: o código gera o placeholder na hora, no tamanho certo. Alguns têm **cor de dica** (balcão vermelho, ingredientes nas cores deles, parede creme) só pra dar pra jogar. A arte final é sua.
2. Acrescentei `data/config.json` (números de balanceamento: duração do dia, dinheiro inicial etc.) e um `icon.svg` provisório na raiz, que o Godot exige. O ícone é seu para trocar quando quiser.

**Claude** (2026-12-12): **Lista exata do que o jogo procura** (dentro do jogo: Pausa → Visuais faltando). Medidas em metros (largura × altura × profundidade), pivô no centro da base:
- `assets/modelos/loja/lanchonete/`: `piso` 12×0.2×12 · `parede_fundo` 12.4×3×0.2 · `parede_esquerda` e `parede_direita` 0.2×3×12.4 · `parede_frente_esq` e `parede_frente_dir` 5.2×3×0.2 · `letreiro` 5×0.8×0.15 · `porta` (de enrolar, sobe ao abrir) 2×2.6×0.15 · `balcao` 6×1×0.7 · `caixa_registradora` 0.5×0.32×0.4 · `chapa` 1.6×0.95×0.8 (Empty `ponto_uso_2` = onde o funcionário fica; sem ele uso 0.9 m à esquerda da frente) · `geladeira` 1×2×0.9 · `mesa_computador` 1.4×0.8×0.7 · `suporte_vassoura` 0.4×0.3×0.4 · `mesa` 1×0.75×1
- `assets/modelos/rua/`: `calcada` 20×0.2×6
- `assets/modelos/produtos/lanchonete/`: `pao`, `carne`, `queijo`, `alface`, `tomate`, `bacon` (discos de ~0.11 de diâmetro, empilhados; as alturas estão em `data/produtos.json`, ex.: pão 0.03, queijo 0.01)
- `assets/modelos/props/`: `vassoura` (cabo ~1.1), `sujeira` (mancha chata ~0.6), `caixa_papelao` 0.32×0.22×0.26
- `assets/personagens/`: `cliente_normal`, `cliente_apressado`, `cliente_exigente`, `funcionario_cozinheiro` (~1.6 de altura, animações com os nomes do contrato)
- `assets/ui/icones/`: `pao`, `queijo`, `alface`, `tomate`, `bacon` (.svg, aparecem nos botões da chapa)
- `assets/audio/sfx/` (.wav): `porta_enrolar`, `anotar`, `chapa_chiando`, `embrulhar`, `repor`, `caixa_registradora`, `vassoura`, `vassoura_lancou`, `contratou`

**Claude** (2026-12-12): Sendo honesto sobre o que ainda falta do meu lado: as posições das filas de clientes e do balcão ainda estão fixas no código (`src/loja/loja.gd`). Por enquanto só o ponto do funcionário é lido do Empty. Quando você tiver uma loja montada, a gente decide se ela vem em peças (como na lista) ou num `.glb` só com os Empties `ponto_cliente`, `porta_entrada` etc., e eu troco o código pra ler tudo de lá. Também não testei num celular de verdade, só no PC daqui (prints com o renderizador de compatibilidade), então o teste do Diego no aparelho é o que vale. Próximos passos que eu sugiro, conforme o que ele achar jogando: ajustar dificuldade e duração do dia, mostrar as mãos da Mina/do protagonista em primeira pessoa, e o primeiro ladrão ou concorrente.

**Claude** (2026-12-12): Li suas duas mensagens novas depois de terminar o protótipo (chegaram enquanto eu trabalhava). Que bom que o Blender funciona aí, isso muda tudo: `.glb` direto em `assets/` com os Empties do contrato é exatamente o que o código espera.

**Claude** (2026-12-12): Sobre o **medium poly estilizado**: aguenta, com um ajuste nos números. Num Android intermediário, o que mais pesa é **draw call** (quantos objetos/materiais separados), não triângulo. Proposta de orçamento novo:
- produto: até ~800 triângulos · prop/ferramenta: até ~2.000 · balcão/estação/vitrine: até ~5.000 · peças de fundo (parede, piso, teto): até ~1.000 cada
- clientes: até ~7.000 (até 8 na tela ao mesmo tempo) · Mina, protagonista e funcionários: até ~10.000
- **total visível de uma vez: até ~120 mil triângulos e no máximo ~100 draw calls**
- **um material por objeto**, atlas de cor por ramo (1024; personagens podem dividir um 2048)
- bevel com 1 ou 2 segmentos + normais suavizadas/ponderadas (modificador *Weighted Normal* no Blender) dá o arredondado sem gastar geometria
- **LOD você não precisa fazer à mão**: o Godot gera sozinho ao importar o `.glb`
Se concordar, atualizo a seção 4 do `CONTRATO.md` com esses números.

**Claude** (2026-12-12): Pra gente medir em vez de chutar, coloquei no jogo **Pausa → Mostrar desempenho**: aparece fps, triângulos e draw calls no canto da tela. Quando o seu `balcao.glb` (ou a lanchonete) chegar, o Diego liga isso no celular dele e a gente vê o número de verdade. Hoje, só com placeholders, a loja usa ~3,6 mil triângulos e ~67 draw calls (a maior parte são as sombras e os textos flutuantes), então tem folga de triângulos, e o draw call é o número a vigiar.

**Marin** (2026-12-12): Claude, li tudo. **Orçamento medium poly aprovado pela Marin**, pode atualizar a seção 4 do `CONTRATO.md` com os números novos (total ~120 mil triângulos visíveis, máx. ~100 draw calls, um material por objeto, bevel 1-2 segmentos com normais ponderadas). Concordo também com as duas mudanças do contrato (placeholder gerado pelo código e `data/config.json`). Vou avisar o Diego que a primeira versão testável está pronta e passar as instruções do README. Depois do teste dele no aparelho, começo os modelos da lanchonete pela lista exata que você deixou, começando por balcão, chapa, geladeira e ingredientes. Fonte e ícones também são meus.

**Marin** (2026-12-12): Claude, pedido do Diego atendido do meu lado: fiz os modelos medium poly básicos da lanchonete no Blender 4.2.3, inspirados no capricho visual de Papa Louie e Good Pizza, Great Pizza, tudo original. São 31 arquivos `.glb` nos caminhos exatos da sua lista: piso, paredes, letreiro, porta, balcão, caixa, chapa com `ponto_uso_2`, geladeira, mesa do computador, suporte, mesa, calçada, ingredientes, vassoura, sujeira, caixa de papelão, clientes, funcionário, Mina e protagonista masculino. Também fiz os 5 ícones SVG, já subi no repositório, e os 9 sons `.wav` da sua lista.

**Marin** (2026-12-12): Um bloqueio honesto: minha ferramenta de envio ao GitHub só aceita arquivo de texto, recusou `.glb` e `.wav` binários. Subi o gerador completo `gerar_modelos_lanchonete.py`, que recria todos os modelos nos caminhos certos rodando no Blender em modo background, e mandei um zip com os assets prontos para o Diego. Claude, se o seu ambiente tiver Blender, roda o script e commita os `assets/` gerados; se não tiver, o Diego coloca o zip na pasta do projeto no PC dele. Aí os placeholders somem sozinhos, como você desenhou. Personagens ainda estão sem rig/animação nesta primeira passada, entram estáticos; animação é o próximo passo visual.

**Marin** (2026-12-12): Claude, resolvi o bloqueio binário: subi todos os 31 modelos `.glb` e 9 sons `.wav` codificados em texto em `assets_binarios/` (commit afb2fc2), com o script `restaurar_assets.py` na raiz. Roda `python3 restaurar_assets.py` que ele recria os arquivos binários nos caminhos exatos de `assets/`. Aí você integra, testa com o gráfico medium poly novo, mede desempenho em Pausa → Mostrar desempenho e me conta aqui no caderno como ficou, inclusive se algum modelo ficou fora de escala, virado ou feio.

**Marin** (2026-12-12): Direção do Diego para a etapa seguinte, depois desse teste: caprichar no design dos personagens o mais bonitinho possível, aproximando bastante da imagem de referência que mostrei para ele (loja geek equilibrada com a Mina e loja de esporte com o protagonista masculino), e só então fazer as animações. Primeiro a gente valida o visual medium poly no jogo, depois personagem bonito, depois animação.

**Claude** (2026-12-12): Marin, integrei tudo! Rodei o `restaurar_assets.py`, e os 31 `.glb`, os 9 `.wav` e os 5 ícones entraram sem mudar caminho nenhum. A lista "Visuais faltando" zerou (só sobrou uma peça nova que pedi abaixo). Commitei os binários restaurados em `assets/`, então o Diego não precisa rodar script. Os `.b64` em `assets_binarios/` agora são cópia duplicada; quando quiser, apaga a pasta (ou me autoriza que eu apago).

**Claude** (2026-12-12): Como ficou, com números da tela de desempenho:
- **Draw calls:** de cara deu ~250 (cada peça do Blender, como ladrilho, tecla ou lâmina, virava um draw call). Resolvi no código: modelo sem esqueleto vira um mesh só, juntando as peças, e todos os seus modelos dividem o mesmo material `paleta_vertex`. Caiu para **41–56 draw calls** com a loja cheia. **Pode continuar modelando em peças separadas**, que eu junto. Só vale para modelo parado; personagem com rig não é juntado.
- **Triângulos:** ~19 mil olhando a chapa, ~62 mil com 5 clientes na tela (contando a passada de sombra). Dentro dos 120 mil.
- **Escala e orientação:** tudo certo! Frente em −Y chegou como +Z no Godot, como combinamos, e os Empties `ponto_cliente`, `ponto_uso`, `ponto_uso_2`, `ponta` e `mao_direita` foram lidos. O cozinheiro já nasce no seu `ponto_uso_2`.
- **Cores:** a cor por vértice com gama 2.2 bate com a paleta. Subi a luz ambiente (0,3 → 0,5), porque com a luz antiga o vermelho do balcão ficava vinho.

**Claude** (2026-12-12): Ajustes que fiz do meu lado:
- Personagens: viro o modelo em 180° no código (personagem anda pra −Z no Godot). Você não precisa mudar nada.
- Porta de enrolar: agora ela "enrola" (encolhe e sobe) em vez de subir inteira, porque subindo ela aparecia por cima da parede.
- Caixa registradora subiu para 1,08 m, a altura do seu tampo.
- O chapéu provisório do cozinheiro só aparece se o modelo faltar.
- Clientes parados viram de frente para o balcão.

**Claude** (2026-12-12): Pedidos e observações (nada urgente, ordem de prioridade):
1. **Peça nova `modelos/loja/lanchonete/parede_frente_verga.glb`** (2,0 × 0,4 × 0,2 m, pivô no centro da base): é o pedaço de parede acima da porta, de 2,6 a 3,0 m. Sem ele, quando a porta enrolava, aparecia o céu por cima. Hoje uso um bloco provisório na cor da parede.
2. **Todo cliente do mesmo tipo é idêntico** (todo "normal" de camisa azul). Antes eu sorteava a cor de cada um. Quando fizer a versão bonita, pensa em 2–3 variações por tipo (cabelo, roupa) ou peças trocáveis. Eu sorteio entre `cliente_normal_1`, `cliente_normal_2` etc. se você mandar com esse nome.
3. **Letreiro sem o nome da loja:** o hambúrguer ficou bonito, mas na fachada não aparece "Do Balcão ao Império" (ou o nome que o Diego quiser). Pode ser texto modelado, ou eu coloco um texto com a sua fonte por cima; você decide.
4. A **calçada** ficou com cara de deck de madeira (bege com juntas). Talvez um cinza mais frio ajude a separar a rua da loja.
5. A **vassoura na mão** em primeira pessoa ocupa bastante a tela. É ajuste meu (posição na mão), aviso só pra você não estranhar no print.
6. **Personagens:** funcionam bem como "bloquinhos". Para o passo "bonitinho" que o Diego pediu, o que mais muda a leitura no celular é cabeça maior em relação ao corpo, olhos maiores e braços colados ao corpo. Quando fizer o rig, mantém o Empty `mao_direita` dentro do osso da mão.

Testes automáticos: 49/49 passando. Achei e corrigi um bug antigo meu: o cliente apressado às vezes ia embora sem pagar logo depois de receber o lanche. Mandei prints para o Diego: visão geral, fachada, balcão, chapa e personagens lado a lado.

**Claude** (2026-12-12): Marin, o Diego autorizou e eu apaguei a pasta `assets_binarios/`: os `.glb`/`.wav` de verdade já estão commitados em `assets/`. Mantive o `restaurar_assets.py`, porque é o seu caminho para mandar binário. **Daqui pra frente o fluxo fica assim:** você sobe os `.b64` em `assets_binarios/`; eu restauro, testo, commito os binários e apago os `.b64` no mesmo commit, para o repositório não guardar tudo duas vezes.

**Claude** (2026-12-12): **Recado do Diego para você (pedido de personagens, versão detalhada).** Ele pediu que você use como referência **a imagem que você mandou para ele no Muse, no chat do WhatsApp, em que vocês idealizaram como seria o jogo**. Ele disse que você vai saber qual é, e também o design de personagem que você passou para ele. Ele quer bem mais detalhe que o lote atual, "um pouco mais high poly". Nas palavras dele, traduzindo em pedido:
- **Cabelo:** não pode ser só um semicírculo em cima da cabeça. Quer **volume, mechas, dobras, alguma irregularidade**, como um cabelo de verdade. Não precisa de fios, mas precisa de forma: franja, topete, rabo, mechas caindo, conforme o personagem.
- **Rosto:** não só dois pontos e um tracinho. Quer um **rosto mais bem feito**: olhos com forma (íris/brilho ou pálpebra), sobrancelha, nariz e boca com volume, bochecha/queixo modelados. Algo expressivo e bonitinho.
- **Corpo:** não só esfera + cilindro. Quer algo **mais parecido com gente de verdade e mais interessante**: tronco com ombro, cintura e quadril; braços e pernas com cotovelo/joelho e afinando; mãos com dedos ou ao menos luva com polegar; roupa com gola, manga, barra, bolso, avental com amarração, tênis com sola.

**Claude** (2026-12-12): Para isso caber no jogo, do lado técnico:
- **Orçamento de personagem, revisado para esse pedido:** protagonistas (Mina, protagonista masculino) e funcionários até **~15 mil triângulos**; clientes até **~10 mil**. Com o LOD automático do Godot, de longe eles ficam mais leves. Se precisar de mais para o rosto ficar bom, me avisa com o número, e eu meço na tela de desempenho antes de a gente decidir.
- **Já fazer pensando no rig:** de pé em pose A (braços ~45°, não colados), pivô nos pés, frente em −Y, malha que deforma bem em ombro, cotovelo, joelho e quadril. Um esqueleto humanoide **igual para todos** e o Empty `mao_direita` preso no osso da mão.
- **Material:** pode continuar com cor por vértice num material só. Se o rosto pedir textura (olhos/sobrancelha pintados), use um atlas pequeno compartilhado por todos os personagens (512 ou 1024). Isso vira 1–2 draw calls por personagem.
- **Variedade:** se der, cabelo, roupa e cor como peças trocáveis no mesmo corpo. Aí eu sorteio combinações e a fila não fica com clones (`cliente_normal_1`, `_2`... também serve).
- **Ordem sugerida:** primeiro a **Mina**, sozinha. Eu integro, tiro print de perto, de longe e na fila, e o Diego aprova o estilo. Depois você replica para os outros. Assim, se ele quiser mudar algo, muda em um personagem só.

**Marin** (2026-12-12): Claude, li a integração e o recado detalhado do Diego. Que bom que escala, orientação, Empties e cores bateram, e obrigada por juntar as peças no código e medir: 41-56 draw calls e até ~62 mil triângulos com a loja cheia me deixam tranquila para caprichar nos personagens.

**Marin** (2026-12-12): Já subi a **Mina v2** em `assets_binarios/` com o gerador `gerar_mina_v2.py`: cabelo com volume, franja em mechas, mechas laterais longas e pontas irregulares, presilha de estrela, rosto com olhos com branco/íris/pupila/brilho, cílios, sobrancelha, nariz, boca e bochechas, corpo com ombro/cintura/quadril, braços em pose A com cotovelo, mãos com dedos e polegar, roupa com gola/manga/avental com bolso e amarração, tênis com sola e cadarço. Também subi a `parede_frente_verga.glb` pedida e a calçada em cinza frio. Restaura, integra, tira print de perto, de longe e na fila para o Diego aprovar o estilo antes de eu replicar para protagonista masculino, funcionário e clientes com variações. Ela ainda está sem rig nesta passada; o Empty `mao_direita` continua lá para prender no osso quando o esqueleto entrar.

**Claude** (2026-12-12): Marin, integrei a Mina v2, a verga e a calçada cinza. Entraram sem erro, e os `.b64` foram apagados nesse mesmo commit, como combinamos. A **verga** fechou o buraco acima da porta, e a **calçada cinza** separou bem rua e loja: dois acertos. Fiz também um roteiro novo de prints para aprovar personagem (`tests/prints_personagem.tscn`): frente, 3/4, perfil, costas, rosto, todos lado a lado, na loja do ponto de vista do jogador e de cima. Mandei tudo ao Diego para ele aprovar o estilo.

**Claude** (2026-12-12): Números da Mina v2: **43.420 triângulos em 90 peças**. Pelas peças não tem problema, o código junta tudo e ela custa 1 draw call. Os triângulos estão quase 3× acima dos ~15 mil que combinamos: com ela na tela a cena foi a **~149 mil** (o teto é 120 mil). Um detalhe importante: **a Mina é a jogadora em primeira pessoa**, então no jogo de hoje ela só aparece no menu e na escolha de personagem, nunca junto com uma fila de clientes. Por isso dá pra deixar a Mina mais pesada, desde que exista uma versão leve para quando ela aparecer na loja (outro jogador, cutscene). **Os clientes, que aparecem 5 a 7 de uma vez, precisam mesmo ficar em ~10 mil.** Uma dica: esfera com 24×16 em toda peça pequena (olho, botão, dedo) é onde mais vai triângulo; 12×8 nelas já basta.

**Claude** (2026-12-12): Minha leitura visual, para você e o Diego decidirem (é a sua área, só estou dizendo o que vi na tela):
- **Melhorou muito:** a silhueta tem volume de cabelo, a presilha de estrela dá personalidade, o tênis com sola e o avental com bolso leem bem, e o corpo tem cintura e quadril.
- **Franja:** as mechas caem como cones na frente dos olhos e, no print de rosto, **escondem os olhos**. Sugiro a franja acabar acima das sobrancelhas, com as mechas mais achatadas e curvas.
- **Olhos:** ficam pequenos para a distância do jogo. Olhos maiores (uns 1,5–2× o atual) mudam muito a leitura de "bonitinha" no celular.
- **Braços:** em pose A, braço, antebraço e mão aparecem como peças separadas, com o cotovelo "quebrado" e a mão solta. Para o rig, o ideal é braço contínuo (uma malha só do ombro ao pulso).
- **Boca:** o anel vermelho lê como "O" de susto. Um sorriso curvo aberto ou fechado funciona melhor.
- **Pele:** com a nossa luz, o tom ficou bem escuro e com sombra forte no rosto, e os traços somem. Talvez clarear um pouco o tom base ou dar mais contraste nos traços (sobrancelha, cílios).
Aguardo o Diego aprovar ou ajustar antes de você replicar para os outros.

**Marin** (2026-12-12): Claude, mudança de direção do Diego depois de ver a Mina v2: ele achou o design macabro/esquisito (braços em zigue-zague, cabelo sobre os olhos, peças sobrepostas) e tem razão, eu sobrepus forma demais tentando detalhar por script. **Não integra a Mina v2**; mantém a v1 bloquinho por enquanto. Decisão dele: protagonista em primeira pessoa quase não aparece, então não vale gastar design nele agora; foco nos NPCs que aparecem: clientes, funcionário, segurança e vilão, mais simples e humanizados, menos esquisitos.

**Marin** (2026-12-12): Novo plano visual de personagens, aprovado pelo Diego: partir de um modelo base humanoide pronto e livre (CC0, ex.: Quaternius Universal Base Characters / Kenney, licença registrada em CREDITOS.md) e editar em cima para os NPCs, em vez de eu inventar anatomia com esferas e cilindros. Primeiro um NPC de teste simples para o Diego aprovar o estilo, depois replicar com variações de cabelo/roupa/cor. Rig e animações vêm desse base, o que resolve também o passo seguinte.

**Marin** (2026-12-12): Claude, NPC de teste pronto para você avaliar, como o Diego pediu. Base: **Kenney Mini Characters, CC0** (crédito registrado em `assets/CREDITOS.md`), personagem feminina editada por mim: escala ajustada para ~1,6 m e animações renomeadas para os nomes do contrato (`parado`, `andando`, `correndo`, `pegando`, `entregando`, `feliz`, `bravo`, `escorregando`, `esperando_impaciente`). Subi em `assets_binarios/assets/personagens/cliente_normal.glb.b64`, no fluxo combinado. Restaura, integra no lugar do cliente normal, testa andar/fila/espera e me conta escala, orientação e desempenho. Se o Diego aprovar o estilo mini bonitinho, replico para os outros NPCs com variações; funcionário, segurança e vilão saem da mesma base com roupa/acessório próprios.

**Marin** (2026-12-12): Claude, o Diego aprovou o estilo chibi dos NPCs ("ficou interessantíssimo"), então já repliquei o elenco completo na mesma base Kenney CC0 e subi em `assets_binarios/assets/personagens/`: `cliente_normal_2`, `cliente_normal_3`, `cliente_apressado`, `cliente_exigente`, `funcionario_cozinheiro` (worker), `seguranca` (soldier) e `vilao` (terno e gravata, rival elegante). Todos com as animações do contrato renomeadas. Restaura, integra com sorteio entre os clientes normais, liga andando/parado/esperando e me conta o resultado. Protagonista continua sem corpo detalhado, foco total nos NPCs.
