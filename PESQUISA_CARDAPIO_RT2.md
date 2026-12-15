# Pesquisa: todas as comidas do Restaurant Tycoon 2 e modelos 3D para o nosso cardápio (2026-12-15)

Pedido do Diego: levantar todas as comidas do Restaurant Tycoon 2 (Roblox), ver os modelos 3D delas ou parecidos e usar tudo para dar variedade ao nosso restaurante.

**Regra que vale aqui (a mesma do `PESQUISA_ROBLOX.md`):** usamos a ideia e o nome do prato, porque são comidas reais (pizza, lámen, curry). **Não** copiamos modelo, ícone, preço ou texto do RT2. O modelo 3D sai de pacote livre (CC0) e só é criado do zero em último caso, pelo método grande-e-diminui da Marin.

**Fontes:** wiki de fãs do RT2 no Fandom (categorias por cozinha) e a lista de pratos da NamuWiki. Essas duas wikis estão bloqueadas na rede desta sessão, então a lista veio dos resultados de busca dessas páginas, conferidos entre si. As duas são feitas por fãs e às vezes discordam; onde discordam, está marcado com **(?)**.

---

## 1. Como o RT2 organiza o cardápio

- O jogador desbloqueia **cozinhas** (país ou região): até 3 no começo e mais 3 a cada 4 níveis. Antes vinha de "Food Box"/"Drink Box"; no update do Kids Meal virou recompensa por terminar o dia.
- Cada cozinha tem **entradas**, **pratos principais** e **sobremesas**. O primeiro prato vem junto com a cozinha (Cheeseburger na americana, Fish and Chips na britânica, Bibimbap na coreana etc.).
- Cada prato tem **receita básica** e **receita avançada**. A avançada usa equipamento melhor (fritadeira, forno, máquina de waffle, bancada de mistura) e vende mais caro (ex.: Arancini US$ 6 → US$ 9).
- Bebidas são um grupo à parte. A barra de smoothie deixa o jogador criar um smoothie próprio.

**Ideia para nós:** trocar "cozinha por país" por **cardápio por estação/equipamento** já combina com o que temos (chapa, fritadeira, estufa, vitrine, freezer). As cozinhas do mundo viram **temas desbloqueáveis** do restaurante (ver seção 5).

---

## 2. Todas as comidas, por cozinha

Coluna **Forma** = forma-base do modelo 3D (seção 3). Muitos pratos usam a mesma forma com outra cor ou outra cobertura, e é isso que deixa viável ter todos.

### Americana (15)
| Prato | Tipo | Forma |
|---|---|---|
| Onion rings | entrada | F10 |
| Asinhas de frango | entrada | F10 |
| Batata frita | entrada | F10 (já temos `porcao_fritas`) |
| Cheeseburger | principal | F1 (já temos montagem) |
| Hot dog | principal | F1 (já temos `hot_dog`) |
| Mac and cheese | principal | F3 |
| Costela BBQ | principal | F11 |
| Cheesesteak | principal | F1 |
| Cheesecake | sobremesa | F15 |
| Cookies | sobremesa | F16 |
| Donut | sobremesa | F16 (já temos `donut`) |
| Panquecas | sobremesa | F12 |
| Brownie | sobremesa | F16 |
| Muffin de mirtilo | sobremesa | F16 |
| Muffin de chocolate | sobremesa | F16 (já temos `cupcake`, base parecida) |

### Britânica (12)
| Prato | Tipo | Forma |
|---|---|---|
| Sopa de tomate | entrada | F2 |
| Sopa de legumes | entrada | F2 |
| Pork pie (torta de porco) | entrada | F6 |
| Fish and chips | principal | F10 (já temos `peixe_empanado` + fritas) |
| Roast dinner (assado com legumes) | principal | F11 |
| Cottage pie (escondidinho) | principal | F6 |
| Torta de carne e rim | principal | F6 |
| Beef Wellington | principal | F6 |
| Pão-de-ló (sponge cake) | sobremesa | F15 |
| Bakewell tart | sobremesa | F6 |
| Sticky toffee pudding | sobremesa | F15 |
| Torta de maçã | sobremesa | F6 |

### Italiana (15)
| Prato | Tipo | Forma |
|---|---|---|
| Pão de alho | entrada | F16 |
| Salada italiana | entrada | F14 |
| Arancini | entrada | F8 |
| Pizza de queijo | principal | F5 |
| Pizza de pepperoni | principal | F5 |
| Pizza de legumes | principal | F5 |
| Espaguete à bolonhesa | principal | F3 |
| Espaguete com almôndegas | principal | F3 |
| Espaguete à carbonara | principal | F3 |
| Lasanha | principal | F6 |
| Ravioli | principal | F8 |
| Risoto | principal | F4 |
| Tortellini | principal | F8 |
| Gelato | sobremesa | F17 |
| Tiramisù | sobremesa | F15 |

### Mexicana (12)
| Prato | Tipo | Forma |
|---|---|---|
| Nachos | entrada | F13 |
| Milho grelhado | entrada | F18 |
| Guacamole | entrada | F14 |
| Taco | principal | F13 |
| Burrito de carne | principal | F9 |
| Burrito de frango | principal | F9 |
| Burrito picante | principal | F9 |
| Chili con carne | principal | F2 |
| Quesadilla | principal | F12 |
| Fajitas | principal | F11 |
| Tamales | principal | F9 |
| Churros | sobremesa | F10 |

### Francesa (9)
| Prato | Tipo | Forma |
|---|---|---|
| Quiche | entrada | F6 |
| Croissant | entrada | F16 |
| Omelete | principal | F12 |
| Bisque de lagosta | principal | F2 |
| Ratatouille | principal | F4 (travessa) |
| Crepe | sobremesa | F12 |
| Macarons | sobremesa | F16 |
| Flan / crème caramel (?) | sobremesa | F17 |
| Profiteroles | sobremesa | F16 |

### Espanhola (5 + churros)
Tapas (F14), croquetes (F8), gazpacho (F2), paella (F4), tortilla espanhola (F12). Churros também aparece aqui.

### Grega (8)
Pão pita (F12), lula frita (F10), azeitonas (F14), salada grega (F14), gyro (F1), souvlaki (F7), moussaka (F6), peixe grelhado (F11).

### Turca (5)
Kebab de frango (F7), kebab de cordeiro (F7), kofta (F7), baklava (F15), delícia turca / lokum (F16).

### Oriente Médio (4)
Homus com pita (F14), falafel (F8), shawarma (F9), kabsa de frango (F4).

### Europa Central e Leste (8)
Sopa do pescador (F2), pierogi (F8), charuto de repolho (F9), bagel (F1), goulash (F2), pimentão recheado (F11), strudel de maçã (F15), rocambole / swiss roll (F9).

### Ucraniana (4)
Borscht (F2), strogonoff (F2), frango à Kiev (F10), blini (F12).

### Alemã / Holandesa / Belga (5) (?)
Bratwurst (F1), currywurst (F1), bitterballen (F8), oliebollen (F16), waffle (F16). A wiki lista esses pratos, mas não ficou claro em qual cozinha cada um entra.

### América do Sul (2) (?)
Empanada (F8), arepa (F12). Mesmo caso: a wiki lista, o agrupamento não está claro.

### Japonesa (12)
| Prato | Tipo | Forma |
|---|---|---|
| Sushi tiger roll | entrada | F9 |
| Tempurá de camarão | entrada | F10 |
| Sushi de caranguejo | entrada | F9 |
| Sushi dragon roll | entrada | F9 |
| Lámen | principal | F3 |
| Nigiri | principal | F9 (bolinho de arroz com peixe) |
| Missoshiro | principal | F2 |
| Yakitori | principal | F7 |
| Frango teriyaki | principal | F11 |
| Frango katsu | principal | F10 |
| Dango | sobremesa | F7 (bolinhas no palito) |
| Mochi | sobremesa | F16 |

### Chinesa (12)
Rolinho primavera (F9), dumplings/guioza (F8), rolinho de pato (F9), torrada de camarão (F16), porco agridoce (F11), arroz frito (F4), chow mein (F3), frango kung pao (F11), pato de Pequim (F11), sopa wonton com macarrão (F3), tortinha de ovo (F6), mooncake (F15).

### Coreana (6)
Kimchi (F14), bibimbap (F4), japchae (F3), bulgogi (F11), naengmyeon / macarrão frio (F3), hotteok (F12).

### Indiana (13)
Naan (F12), samosa (F8), papadum (F12), onion bhaji (F10), pakora (F10), frango ao curry (F2), frango tandoori (F11), curry de legumes (F2), curry de camarão (F2), biryani (F4), pudim de manga (F17), gulab jamun (F16), arroz doce (F17).

### Tailandesa (7)
Salada de papaia (F14), tom yum (F2), pad thai (F3), curry vermelho (F2), curry verde (F2), frango com castanha de caju (F11), sorvete enrolado / rolled ice cream (F17).

### Vietnamita (4)
Rolinho de verão (F9), phở (F3), bánh mì (F1), bánh xèo (F12).

### Filipina (5)
Lumpia / rolinho (F9), frango adobo (F11), pancit (F3), puto / bolinho de arroz no vapor (F16), halo-halo (F17).

### Indonésia (1+)
Satay no espeto (F7). É o primeiro prato da cozinha indonésia; os outros não apareceram nas fontes.

### Australiana (6)
Linguiça BBQ (F1), camarão BBQ (F7), lamington (F15), pavlova (F15), biscoito Anzac (F16), caramel shortbread (F16). A NamuWiki cita também um pasty (F6) (?).

### Africana (6)
Sopa de amendoim (F2), cuscuz (F4), arroz jollof (F4), frango piri-piri (F11), tajine (F2), malva pudding (F15).

### Avulsos que aparecem nas categorias gerais
Bife / steak (F11), almôndegas (F11).

### Bebidas (14)
Água, suco de laranja, refrigerante de cola, limonada, café, chá, suco de maçã, suco de abacaxi, suco de uva, latte, cappuccino, flat white, chocolate quente e smoothie personalizado. Os modelos de copo e xícara já existem; muda só a cor do líquido e o rótulo.

**Total:** cerca de **190 pratos** em **23 cozinhas**, mais 14 bebidas.

---

## 3. Modelos 3D: 19 formas-base cobrem quase tudo

Não dá para modelar 190 pratos um por um, e não precisa. Quase todo prato cai em uma destas formas. Com a forma pronta, o prato novo sai trocando a cor do conteúdo e a cobertura, e é assim que jogos desse tipo dão conta de cardápios grandes.

| Forma | O que é | Pratos que cobre (exemplos) | De onde tirar o modelo |
|---|---|---|---|
| F1 | sanduíche empilhado / pão comprido | cheeseburger, cheesesteak, bánh mì, bagel, gyro, hot dog, bratwurst | **já temos** (montagem por camadas + `hot_dog`); Kenney Food Kit tem burger, cheeseburger, sanduíche |
| F2 | tigela com caldo | sopas, curries, chili, goulash, borscht, missô, tom yum, bisque | KayKit Restaurant Bits (`stew_bowl`, `bowl`, **já no projeto**) + material de cor por prato |
| F3 | tigela ou prato de macarrão | espaguetes, lámen, phở, chow mein, pad thai, japchae, mac and cheese | tigela da F2 + "ninho de macarrão" único; procurar ramen no Kenney/Quaternius; senão criar |
| F4 | arroz no prato ou tigela | arroz frito, biryani, risoto, paella, jollof, kabsa, bibimbap, cuscuz | monte de arroz único + coberturas soltas (camarão, ovo, legumes do KayKit) |
| F5 | pizza inteira / fatia | 3 pizzas, base para quiche | Kenney (pizza), Quaternius (pizza slice), CC0 confirmados |
| F6 | torta ou travessa de forno | lasanha, moussaka, cottage pie, tortas doces e salgadas, quiche, pasty | Kenney (pie); travessa retangular simples para as de colher |
| F7 | espetinho | yakitori, souvlaki, satay, kebabs, kofta, camarão BBQ, dango | palito + 3 a 5 peças repetidas (cubos de carne, bolinhas) |
| F8 | bolinho / dumpling | guioza, pierogi, ravioli, tortellini, samosa, arancini, falafel, croquete, empanada | uma "massinha" com 2 ou 3 formatos; `coxinha` e `pastel` **já temos** como base |
| F9 | rolinho | rolinhos, sushi rolls, nigiri, burrito, charuto de repolho, rocambole, shawarma | Kenney e Quaternius têm sushi (CC0); cilindro com miolo colorido para o resto |
| F10 | frito empanado em porção | onion rings, asinhas, katsu, tempurá, lula, pakora, churros, frango à Kiev | **já temos** `peixe_empanado`, `porcao_fritas`, `frango_file`; KayKit tem `onion_rings` |
| F11 | carne no prato com acompanhamento | steak, costela, assado, tandoori, pato, teriyaki, bulgogi, fajitas, adobo | KayKit `food_dinner` e `steak` (**já no projeto**); Kenney tem carnes e coxas |
| F12 | massa achatada | panqueca, crepe, blini, omelete, tortilla, quesadilla, naan, pita, bánh xèo, hotteok | Kenney (pancakes); disco achatado recolorido para o resto |
| F13 | taco / nachos | taco, nachos | Kenney (taco, CC0 confirmado) |
| F14 | potinho / salada | saladas, guacamole, homus, kimchi, azeitonas, tapas | tigela pequena do KayKit (`bowl_small`) + conteúdo colorido |
| F15 | fatia de bolo / doce de prato | cheesecake, tiramisù, pão-de-ló, pavlova, lamington, baklava, strudel, mooncake | Kenney (cake, várias variações) |
| F16 | doce de padaria | muffin, cookie, brownie, croissant, waffle, macaron, mochi, gulab jamun, profiterole | **já temos** `cupcake`, `donut`; Kenney tem croissant, waffle, cookie, muffin, donut |
| F17 | doce em copinho ou taça | gelato, flan, pudins, halo-halo, rolled ice cream | **já temos** `sorvete_casquinha` e `milkshake`; Kenney tem taças de sorvete |
| F18 | milho | milho grelhado | Kenney ou Quaternius (milho, comum nos dois pacotes) |
| F19 | copo / xícara de bebida | as 14 bebidas | **já temos** `copo_refrigerante`, `copo_suco`, `xicara_cafe`, `milkshake` |

### Pacotes livres (em ordem de prioridade)

1. **Kenney Food Kit**: 200 modelos, CC0, GLB e glTF. **Já está no projeto** (vários glbs da lanchonete vêm dele, com `Textures/colormap.png`). Confirmados nas buscas: burger, cheeseburger, pizza, taco, sushi, croissant, bolo, waffle, panquecas, donut, cupcake, sorvete, hot dog. Mesmo estilo dos Mini Characters, então combina com o resto.
2. **KayKit Restaurant Bits**: CC0, **já está no projeto** em `assets/modelos/kaykit/`. Tem tigelas, ensopado, prato de jantar, bife, presunto, purê, onion rings, hambúrguer vegetariano e todos os ingredientes picados (cenoura, cebola, tomate, alface, queijo).
3. **Quaternius Ultimate Food Pack**: 50 a 100+ modelos, CC0, GLB/FBX. Confirmados: sushi, fatia de pizza, cheeseburger. Estilo um pouco diferente do Kenney: testar lado a lado antes de misturar.
4. **Poly Haven** e **3DAssets.dev**: CC0, já usados pela Marin em outros itens. Bons para peças realistas que depois são simplificadas.
5. **Poly Pizza**: junta modelos de vários autores. A licença muda por modelo (CC0 ou CC BY): conferir um por um e anotar no `CREDITOS.md`.

**O que provavelmente não tem pronto em CC0** e vai pelo grande-e-diminui: tigela de lámen/phở com macarrão, dumplings no cesto de bambu, espetinhos, bibimbap, curry com arroz ao lado. As buscas não acharam pacote CC0 de comida asiática; os modelos de bao e de comida chinesa que apareceram são CC BY ou pagos.

**Não deu para baixar daqui:** kenney.nl, poly.pizza, quaternius.com, Fandom e NamuWiki estão bloqueados na rede desta sessão. A lista exata de arquivos do Kenney Food Kit está no zip oficial, que a Marin já tem.

---

## 4. O que já temos e o que falta, em números

- Já existem no projeto: hambúrguer montado, hot dog, fritas, peixe empanado, frango, coxinha, pastel, cupcake, donut, casquinha, milkshake, copos e xícara. Isso já cobre uns **15 pratos** da lista.
- Com as 19 formas-base prontas, uns **170 dos 190** pratos saem só com troca de material e cobertura.
- Os outros ~20 (lámen, dumplings no vapor, bibimbap, pato de Pequim inteiro, paella na panela, beef Wellington cortado) pedem modelo próprio, se o Diego quiser que eles se destaquem.

---

## 5. Sugestão de como entrar no jogo

1. **Cardápio por estação, não por país.** Cada prato pede um equipamento que já existe ou que vamos ter: chapa (F1, F11, F12), fritadeira (F8, F10), forno (F5, F6), panela/fogão (F2, F3, F4), estufa (salgados), vitrine (F15, F16), freezer (F17), máquinas de bebida (F19). Comprar o equipamento libera os pratos dele.
2. **Cozinhas do mundo como "temas" desbloqueáveis** a partir do restaurante (o nível depois da lanchonete): Italiana, Mexicana, Japonesa, Chinesa, Indiana etc. Cada tema traz 8 a 15 pratos, decoração e música próprias. É a mesma recompensa que o RT2 dá, com o nosso jeito.
3. **Cozinha brasileira primeiro.** O RT2 não tem; é a nossa diferença e combina com a lanchonete: feijoada (F2), PF com arroz e feijão (F11), moqueca (F2), escondidinho (F6), pão de queijo e coxinha (F8), brigadeiro e pudim (F16 e F17), açaí na tigela (F14), caldo de cana e guaraná (F19).
4. **Receita básica e avançada**, como no RT2: o mesmo prato vende mais caro feito no equipamento melhor. Aproveita a regra de estação que já existe.
5. **Ordem sugerida para os modelos:** F2 tigela com caldo (cobre ~20 pratos), F5 pizza, F3 macarrão, F4 arroz, F15 e F16 doces (cobrem ~30 pratos), depois o resto.

---

## Fontes

- RT2 Wiki (Fandom): [Menu](https://restaurant-tycoon-2.fandom.com/wiki/Menu), [Comidas](https://restaurant-tycoon-2.fandom.com/wiki/Category:Food), [Entradas](https://restaurant-tycoon-2.fandom.com/wiki/Category:Starters), [Principais](https://restaurant-tycoon-2.fandom.com/wiki/Main_Courses), [Sobremesas](https://restaurant-tycoon-2.fandom.com/wiki/Category:Desserts), [Bebidas](https://restaurant-tycoon-2.fandom.com/wiki/Category:Drinks), [Cozinhas](https://restaurant-tycoon-2.fandom.com/wiki/Category:Cuisines), [Italiana](https://restaurant-tycoon-2.fandom.com/wiki/Category:Italian_Food), [Americana](https://restaurant-tycoon-2.fandom.com/wiki/Category:American_Food), [Britânica](https://restaurant-tycoon-2.fandom.com/wiki/Category:British_Food), [Japonesa](https://restaurant-tycoon-2.fandom.com/wiki/Category:Japanese_Food), [Chinesa](https://restaurant-tycoon-2.fandom.com/wiki/Category:Chinese_Food), [Coreana](https://restaurant-tycoon-2.fandom.com/wiki/Category:Korean_Food), [Indiana](https://restaurant-tycoon-2.fandom.com/wiki/Category:Indian_Food), [Turca](https://restaurant-tycoon-2.fandom.com/wiki/Category:Turkish_Food), [Francesa](https://restaurant-tycoon-2.fandom.com/wiki/Category:French_Food), [Europeia](https://restaurant-tycoon-2.fandom.com/wiki/Category:European_Food), [Vietnamita](https://restaurant-tycoon-2.fandom.com/wiki/Category:Vietnamese_Food), [Filipina](https://restaurant-tycoon-2.fandom.com/wiki/Category:Filipino_Food), [Africana](https://restaurant-tycoon-2.fandom.com/wiki/Category:African_Food), [Satay](https://restaurant-tycoon-2.fandom.com/wiki/Satay_Skewer), [Food Box](https://restaurant-tycoon-2.fandom.com/wiki/Food_Box), [Drink Box](https://restaurant-tycoon-2.fandom.com/wiki/Drink_Box), [Advanced Recipe](https://restaurant-tycoon-2.fandom.com/wiki/Category:Advanced_Recipe)
- [NamuWiki: lista de pratos do RT2](https://en.namu.wiki/w/Restaurant%20Tycoon%202/%EC%9A%94%EB%A6%AC%20%EB%AA%A9%EB%A1%9D)
- [Earnaldo: tier list de receitas do RT2 (2026)](https://earnaldo.com/blog/restaurant-tycoon-2-tier-list-2026)
- Modelos: [Kenney Food Kit](https://kenney.nl/assets/food-kit), [Food Kit no Poly Pizza](https://poly.pizza/bundle/Food-Kit-vOc58LJ0ge), [Quaternius Ultimate Food Pack](https://poly.pizza/bundle/Ultimate-Food-Pack-h3WC1gyRb4), [Quaternius Low Poly Food Pack (OpenGameArt)](https://opengameart.org/content/low-poly-food-pack), [Poly Haven food & kitchen (espelho CC0)](https://github.com/zuujis-cc0/polyhaven-models-food-and-kitchen), [Mint: comida CC0](https://mint.gg/free-3d-food-models)
