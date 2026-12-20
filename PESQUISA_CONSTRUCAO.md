# Pesquisa: simuladores de construção e de negócio → o que levar pro nosso jogo

Pedido do Diego (19/12): dar **significado** ao mundo (vendinhas pra comprar fisicamente, agenda com
dias úteis/folga/payday), loja **100% personalizável** (paredes, janelas, portas, cerca, área externa,
playground, vários andares, escada), **nome e logo** da loja (importar ou criar, estilo editor de
escudo de time), e o jogo indo além de restaurante. Construção em **grade vista de cima** porque o
público é celular.

Jogos estudados: The Sims FreePlay, The Sims 4, House Flipper 1/2, Planet Zoo / Planet Coaster,
Two Point Hospital, Restaurant Tycoon 2 (Roblox), Bloxburg, Supermarket Simulator, Stardew Valley,
Dream League Soccer (editor de logo). As fontes estão no fim do arquivo.

---

## 1. O que cada um faz melhor (e o que pegamos)

| Jogo | Mecânica forte | Como entra no nosso |
|---|---|---|
| **Sims FreePlay** | Vista de cima com grade; cômodo é um retângulo com alças pra esticar; cômodo em L é desbloqueado por missão; um NPC de obras dá **missões em cadeia** que liberam pátio → varanda → porão → mezanino | ✅ **Feito**: modo Obra, grade, Dona Neide com as missões. ⏳ Falta alça de esticar cômodo, L e 2º andar |
| **Sims 4** | Ferramentas separadas: parede, meia parede (5 alturas), coluna, fundação, plataforma, escada configurável (L, U), telhado com padrões, rodapé/friso, **cada lado da parede com sua tinta** | ✅ tinta dupla. ⏳ meia parede, coluna, escada, telhado |
| **House Flipper 2** | Parede em 3 cliques (início, fim, altura); seções inteiras de portas e janelas; **modo sandbox** sem dinheiro | ⏳ altura da parede; ⏳ modo criativo sem dinheiro |
| **Planet Zoo/Coaster** | Peças de grade + peças livres; **agrupar** várias peças e mover como uma; salvar como **planta (blueprint)** e reusar | ⏳ seleção múltipla + "salvar conjunto" (ex.: mesa+cadeiras+vaso) |
| **Two Point Hospital** | **Prestígio do cômodo** (1–5): tamanho + itens + janelas; repetir o mesmo item rende menos; staff e cliente ficam mais felizes em cômodo bonito | ✅ parcial (decoração local + "cantinho completo"). ⏳ nota por cômodo, janela conta |
| **Restaurant Tycoon 2** | Loja de construção (paredes e tetos); **2º andar** com escada; mas escada longe acaba com o tempo de serviço | ⏳ 2º andar só com escada; distância pesa de verdade (já temos navegação) |
| **Bloxburg** | Construção livre em grade com cerca, piscina, área externa, telhado automático | ⏳ cerca, telhado automático, piscina/playground como "kits" |
| **Supermarket Simulator** | Pedido pelo computador **ou** ir ao mercado local, que é mais barato porque não tem frete | ⏳ vendinhas físicas na cidade (seção 3) |
| **Stardew Valley** | Calendário com dias da semana; **cada loja tem horário e dia de folga**; festival fecha tudo | ⏳ agenda (seção 4) |
| **Dream League Soccer** | Editor de logo com camadas, paleta e cores RGB/hex; importar PNG 512×512 | ⏳ editor de logo (seção 5) |

---

## 2. Construção 100% personalizável: as peças que precisamos

Hoje temos: parede (1 m), parede com porta vai-e-vem, janela de entrega, piso por área e tinta por
lado. Falta **muita coisa básica**. Abaixo, a lista de modelos que vamos precisar, já organizada
pras abas do catálogo do modo Obra.

### 2.1 Estrutura (aba Obra)
- [ ] **Janela** em 3 tamanhos: pequena (basculante), média e grande (vitrine). *Erro atual: não tem janela.*
- [ ] **Porta** comum: madeira, vidro e de correr. Hoje só tem a vai-e-vem.
- [ ] Porta dupla de entrada e porta de enrolar (a da fachada já existe como peça fixa).
- [ ] **Meia parede** (1,1 m), também como balcão americano.
- [ ] Mureta (0,5 m).
- [ ] Parede alta (4 m), pra pé-direito duplo.
- [ ] **Coluna/pilar** quadrado e redondo.
- [ ] **Viga** horizontal, aparente, de madeira ou metal.
- [ ] **Escada**: reta, em L e em U, mais escada de marinheiro. *Obrigatória pro 2º andar.*
- [ ] Guarda-corpo / corrimão (vidro, metal, madeira).
- [ ] Laje / piso de andar superior: a peça que vira o "chão" do 2º andar.
- [ ] **Telhado**: automático por cômodo, com 3 estilos: duas águas, plano/laje e toldo.
- [ ] Rodapé, roda-teto e friso, como acabamentos que se pintam.
- [ ] Arco/vão sem porta.
- [ ] Parede de vidro (vitrine) e parede de tijolinho aparente.

### 2.2 Área externa (aba Externo)
- [ ] **Cerca**: madeira, metal e viva (arbustos), com portão.
- [ ] Toldo, pergolado e guarda-sol de mesa.
- [ ] Deck de madeira.
- [ ] Caminho de pedra.
- [ ] Grama e canteiro.
- [ ] **Playground**, como kit: escorregador, balanço, gira-gira e casinha.
- [ ] Banco de praça, lixeira externa e poste de luz.
- [ ] Bicicletário e vaga de moto.
- [ ] Food truck estacionado (vira balcão externo).
- [ ] Fonte, chafariz pequeno e piscina de bolinha.

### 2.3 Acabamentos (aba Tinta/Piso)
- [ ] Papel de parede com estampa.
- [ ] Azulejo de meia altura (cozinha).
- [ ] Tijolinho e cimento queimado.
- [ ] Piso: porcelanato, madeira, ladrilho hidráulico, cimento e carpete.
- [ ] Tapete (peça solta).
- [ ] Teto: forro de gesso e madeira, com luz embutida.

### 2.4 Ferramentas do modo Obra (próximas)
- [ ] **Alças pra esticar um cômodo** já feito (FreePlay).
- [ ] **Cômodo em L**: arrastar um canto pra dentro.
- [ ] **Andares**: botões ▲▼ no modo Obra mostram um andar por vez. O andar de cima só existe onde há laje e precisa de escada.
- [ ] **Altura da parede**: baixa, meia ou inteira (House Flipper).
- [ ] Seleção múltipla + agrupar + **salvar conjunto** (planta) pra reusar (Planet Zoo).
- [ ] Desfazer/refazer: botão ↶ com as últimas 20 ações.
- [ ] Conta-gotas (copia a tinta ou o piso de um lugar).
- [ ] Balde (pinta o cômodo inteiro).
- [ ] Ver as paredes inteiras, baixas ou escondidas (Sims: parede cortada).
- [ ] Modo criativo / sandbox: sem dinheiro, pra brincar.
- [ ] **Nota do cômodo** (prestígio 1–5), mostrada no modo Obra: área + janelas + enfeites variados.

### 2.5 Missões de obra (NPC Dona Neide), continuação
Feitas: Mãos à obra → Pátio → Varanda → Porão → Mezanino (em breve). Próximas:
- [ ] **Cômodo em L** (como no FreePlay).
- [ ] **Laje / 2º andar** (pré-requisito: escada).
- [ ] **Sótão** (depósito extra, baixa prioridade).
- [ ] **Terraço** com mesas no telhado.
- [ ] **Playground** (atrai família, mais cliente criança).
- [ ] Missões com espera (FreePlay usa 24 h): "a obra fica pronta amanhã", com a área isolada por fita.

---

## 3. Vendinhas na cidade (dar significado ao mundo)

Ideia do Diego e do Supermarket Simulator: **pedir pelo computador custa frete; ir buscar sai mais barato**.

- [ ] Lojas físicas na cidade. Cada uma tem um balcão, um vendedor com nome próprio e um catálogo:
  - **Atacadão**: ingredientes, 20–30% mais barato, só em fardo.
  - **Hortifrúti do Seu Tonho**: verduras frescas; tem bônus de qualidade se for de manhã.
  - **Açougue**: carnes.
  - **Loja de material de construção**: tinta, piso e peças da Obra mais baratas que no catálogo.
  - **Loja de móveis/decoração**: enfeites exclusivos que não estão no computador.
  - **Gráfica**: placa, cardápio impresso e uniforme com a logo (liga com a seção 5).
- [ ] Frete no computador: taxa fixa + entrega no dia seguinte. Na loja física, você leva na hora.
- [ ] **Carregar a compra**: a moto tem baú com capacidade; compra grande pede a van (desbloqueável).
- [ ] Horários: cada loja abre num horário e tem dia de folga (Stardew).
- [ ] Promoção do dia: uma loja por dia tem oferta, e isso dá motivo pra sair da loja.

## 4. Agenda / calendário (schedule)

- [ ] Semana de 7 dias com nome: **Seg–Sex úteis** (movimento normal), **Sáb** (movimento maior, dia de evento) e **Dom folga** (loja fechada por padrão; dá pra abrir com bônus de hora extra pro funcionário).
- [ ] **Payday**: toda sexta paga salário dos funcionários. Hoje o salário é diário, então vira acerto semanal, com tela de folha de pagamento.
- [ ] Dia livre: explorar a cidade de moto, comprar nas vendinhas, fazer missões de obra e entregas especiais.
- [ ] Calendário no computador e no celular do jogador, com:
  - festas (Festa Junina, Natal, Black Friday);
  - entrega marcada;
  - aniversário de funcionário (+felicidade se lembrar);
  - pagamento de conta: aluguel mensal, luz por consumo e água.
- [ ] Contas: aluguel no dia 1; a luz depende dos equipamentos ligados (dá peso a escolher equipamento).
- [ ] Clima por dia (chuva = menos cliente no pátio, mais delivery).

## 5. Identidade da loja: nome e logo

- [ ] **Nome da loja** editável (já aparece na fachada? conferir) e no recibo, cardápio, uniforme e placa.
- [ ] **Editor de logo** em camadas (Dream League Soccer):
  - formas: escudo, círculo, estrela, faixa e balão;
  - ícones de comida: hambúrguer, pizza, café, sorvete…;
  - texto com 3–4 fontes; até 8 camadas, cada uma com cor, tamanho, giro e espelho;
  - paleta + RGB.
  - Salva como PNG 512×512 em `user://logo.png`.
- [ ] **Importar logo**: no celular, abrir a galeria (Android: `DisplayServer.file_dialog_show` / plugin). Recorta pra quadrado e reduz pra 512.
- [ ] Onde a logo aparece: placa da fachada, letreiro luminoso, toldo, uniforme, embalagem do lanche, copo, sacola de delivery, moto e tela de loading.

## 6. Além do restaurante

O sistema de obra e de catálogo já é genérico (peças por grupo). Pra outros ramos:
- [ ] `data/ramos/*.json` define equipamentos e produtos por ramo: cafeteria, sorveteria, padaria, barbearia, loja de roupa, mercadinho.
- [ ] A construção (paredes, piso, área externa, andares) é a mesma pra todos; muda só o catálogo de equipamentos.

---

## 7. Modelos 3D que vamos precisar (lista pro Duet)

Prioridade **A** (sem isso a construção fica capenga):
1. Janela pequena, média e grande (com e sem cortina).
2. Porta comum de madeira, porta de vidro e porta dupla.
3. **Escada** reta (1 andar = 3 m), escada em L e guarda-corpo.
4. Meia parede e coluna.
5. Telhado em módulos (duas águas: meio, ponta e cumeeira) e laje plana.
6. Cerca de madeira com portão.

Prioridade **B**:
7. Toldo, pergolado e guarda-sol.
8. Deck e caminho de pedra.
9. Kit playground (4 peças).
10. Viga, rodapé e friso.
11. Papel de parede (texturas) e mais pisos.

Prioridade **C**:
12. Vendedores e balcões das vendinhas.
13. Van de compras.
14. Fonte, banco de praça e poste.

---

## Fontes
- FreePlay: thegirlwhogames.blog (L-shaped rooms, building/resizing rooms, DIY homes "All Mezzed Up"); simmersdigest.com (L-shaped update); sims.fandom.com/wiki/Bree.
- [Planet Zoo – building tips (TheGamer)](https://www.thegamer.com/planet-zoo-beginner-building-tips/) · [SegmentNext](https://segmentnext.com/planet-zoo-building-tips-understanding-construction-system) · [Planet Zoo help centre](https://www.planetzoogame.com/help-centre/player-guides/euren-zoo-bauen)
- [Two Point Hospital – Staff Room / prestige (wiki)](https://twopointhospital.gamepedia.com/Staff_Room) · [PC Gamer – interior decorating update](https://pcgamer.com/two-point-hospital-now-has-workshop-support-and-interior-decorating)
- [Supermarket Simulator (Steam)](https://store.steampowered.com/app/2670630/Supermarket_Simulator/)
- [Sims 4 build guide (CurseForge)](https://blog.curseforge.com/level-up-your-lots-a-sims-4-build-mode-guide-for-beginners-beyond/) · [Carl's Sims 4 building](https://carls-sims-4-guide.com/tutorials/building) · [PC Gamer – custom staircases](https://www.pcgamer.com/au/you-can-finally-customize-staircases-in-the-sims-4)
- [Restaurant Tycoon 2 – 50 new features (DevForum)](https://devforum.roblox.com/t/restaurant-tycoon-2-50-new-features/323619) · [RT3 build mode wiki](https://rt3.fandom.com/wiki/Build_Mode)
- [House Flipper 2 building tips](https://casualgameguides.com/walkthroughs/house-flipper-2/sandbox-mode-building-tips) · [PC Gamer – HF2 sandbox](https://pcgamer.com/house-flipper-2s-sandbox-mode-basically-looks-like-the-sims-build-mode-in-first-person)
- [Stardew – Shop Schedules](https://stardewvalleywiki.com/Shop_Schedules) · [Days of the Week](https://stardewvalleywiki.com/Days_of_the_Week)
- [DLS 27 logo/kit customisation](https://www.sportsdunia.com/gaming/dream-league-soccer-2027-kits-logos-customisation) · [BlueStacks DLS custom kits](https://www.bluestacks.com/blog/game-guides/dream-league-soccer-2020/dlsr-custom-kits-guide-en.html)
