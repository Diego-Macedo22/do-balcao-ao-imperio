# Referências visuais — fichas para modelar

Complementa a `DIRECAO_ARTE.md` (que manda em caso de conflito). Feito pelo Agente 1, 24/12/2026.
Links só onde a medida foi conferida; o resto é referência de estilo, com medida definida por nós.

## 0. Compatibilidade com o jogo

**Trocam o arquivo antigo (mesmo id, caminho e tamanho externo):**

| id antigo | L × A × P (m) | altura do assento | ficha |
|---|---|---|---|
| `mesa` (loja/lanchonete) | 1,10 × 0,76 × 1,10 | — | A1 redonda de pedestal |
| `mesa_quadrada` | 0,90 × 0,76 × 0,90 | — | A2a lanchonete, borda de metal |
| `mesa_madeira` | 0,90 × 0,76 × 0,90 | — | A2b madeira maciça |
| `mesa_vidro` | 0,90 × 0,76 × 0,90 | — | A2c vidro |
| `cadeira_madeira` | 0,48 × 1,05 × 0,48 | 0,50 | A11 palito |
| `cadeira_colorida` | 0,48 × 1,05 × 0,48 | 0,50 | A12 lanchonete tubular |
| `cadeira_fofa` | 0,48 × 1,05 × 0,48 | 0,50 | A13 estofada |
| `banqueta` | 0,60 × 1,12 × 0,60 | 0,75 | A17a banqueta com encosto |

**Ids novos (precisam de entrada no `data/construcao.json`; pasta `assets/modelos/decoracao/`):**

| id novo | `tamanho` [L, A, P] | assento | quadrados do tampo (0,30 m) | bandejas |
|---|---|---|---|---|
| `mesa_retangular` | [1.30, 0.76, 0.80] | — | 4 × 2 | 4 |
| `mesa_oval` | [1.50, 0.76, 0.95] | — | 4 × 2 | 4 |
| `mesa_losango` | [1.40, 0.76, 0.90] | — | 4 × 2, só os 4 do meio servem | 2 |
| `mesa_comunitaria` | [2.50, 0.76, 0.90] | — | 8 × 2 | 8 |
| `mesa_bistro` | [0.70, 0.76, 0.70] | — | 2 × 2 | 2 |
| `mesa_alta` | [0.70, 1.05, 0.70] | — | 2 × 2 | 2 |
| `mesa_parede` | [0.80, 0.76, 0.45] | — | 2 × 1 | 1 |
| `mesa_praca` | [1.30, 0.76, 1.70] | 0,46 | 4 × 2 (tampo 1,30 × 0,70) | 4 |
| `cadeira_aco` | [0.46, 0.86, 0.52] | 0,46 | | |
| `cadeira_concha` | [0.48, 0.83, 0.53] | 0,46 | | |
| `cadeira_plastico` | [0.46, 0.84, 0.52] | 0,45 | | |
| `banqueta_aco` | [0.44, 0.75, 0.44] | 0,75 | | |

**Ligação no código (para o diretor, não para o modelador):**
1. **Tampo:** o topo tem que ficar **exatamente na altura do `tamanho`**; a grade de pratos (`superficie.gd`) usa esse valor e o retângulo inteiro. Redonda e oval passaram na conta (prato de 12 cm de raio dentro do tampo em todos os quadrados). No **losango**, os 4 quadrados das pontas ficam no ar: a grade precisa ignorá-los (campo novo, ex.: `"fora": [[0,0],[3,0],[0,1],[3,1]]`).
2. **`mesa_praca`:** mesa e assento na mesma peça. A grade e o `mesa_do_lugar` precisam de um campo `"tampo": [1.30, 0.70]`; sem isso o prato aparece em cima do banco. `lugares`: `[[-0.34,0.62],[0.34,0.62],[-0.34,-0.62],[0.34,-0.62]]`. O `fundo` em `reservar_assento` supõe encosto em −Z: aqui precisa ser `tamanho.z/2 − abs(z)`.
3. **Material liso perde o nome:** `Visuais._mesclar` junta todo material "de cor chapada" num só, com a cor no vértice. Componente personalizável precisa **ter textura** (mesmo neutra) ou o código precisa pular os sufixos da direção de arte. Outra armadilha: material cujo nome **contém `vitrine`** vira vidro (`_vidro`); nos ids `vitrine_*` o nome `<id>_pintura` deixaria a peça toda transparente.
4. `mesa` esconde os nós `prato` e `Sphere`; `balcao` esconde `vitrine`, `prateleira`, `Sphere*`. **Não use esses nomes** em peça que deve aparecer, nem ponha comida no modelo novo.

## 1. Convenções das fichas

- **L** = largura (X), **P** = profundidade, **A** = altura. **Frente = −Y no Blender** (vira +Z no Godot). Encosto de cadeira em **+Y do Blender**. Nas fichas, `f` = metros para a frente a partir do centro (negativo = para trás): **y do Blender = −f**. Origem no centro da base, pé em A = 0.
- **Encosto:** o jogo encosta as costas do cliente num plano a 5 cm do limite traseiro da peça. A face da frente do encosto, 25 cm acima do assento, fica em `f ≈ −(P/2 − 0,05)`. As fichas já respeitam isso.
- **Até 4 materiais por móvel** (cada um é um desenho a mais no celular). Parafuso, sapata e borracha vão no `_atlas`.
- **Funções que valem para tudo** (escreva uma vez):
  - `tampo(contorno, esp, ch_topo, ch_baixo)`: polígono 2D → extrusão → chanfro com 2 segmentos. Contorno curvo: 32 lados (Ø > 0,9) ou 24.
  - `torno([(raio, altura), …], lados)`: revolução. 16 lados em coluna, 10 em perna, 8 em palito.
  - `tubo(pontos, raio, lados)`: curva Bézier com `bevel_depth`, convertida em malha. 8 lados até Ø 0,03; 12 acima. Feche as pontas.
  - `perna(topo, pe, r_topo, r_pe)`: cone entre dois pontos 3D. **Corte o pé na horizontal** (vértices de baixo com A = 0), senão ele fica na ponta.
  - No fim: aplicar transformações, normais ponderadas, UV em caixa **por peça antes de girar** (o veio segue o comprimento), sombra de contato no vértice.
- **Teste de aceitação:** render cinza a 4 m, de cima (35°) e na altura dos olhos. Se não der para dizer qual mesa é, engrosse pé e borda antes de pôr detalhe.

---

# BLOCO A — Mesas

### A1. Mesa redonda de pedestal → `mesa` · até 1.800 tri
1. **O que é:** mesa de café de madeira, coluna torneada e quatro pés em arco.
2. **Silhueta:** disco fino em cima, cintura com um "bulbo" e aranha de 4 pés. Vão livre para as pernas.
3. **Componentes:** `_tampo` (madeira/pedra/cerâmica); `_pes` = coluna + pés + disco de apoio (madeira/metal); `_atlas` = sapatas.
4. **Medidas:** tampo Ø 1,10, esp. 0,040 (A 0,72–0,76), chanfro 8 mm em cima e 14 mm embaixo. Disco de apoio Ø 0,36 × 0,02 (A 0,70–0,72). Coluna em torno (raio, A): (.060,.06) (.060,.10) (.045,.14) (.040,.30) (.052,.42) (.040,.52) (.044,.64) (.075,.70). Pés: 4 a 90°, do raio 0,04/A 0,16 ao raio 0,36/A 0,035, em arco para cima; seção 0,07 L × 0,05 A na coluna → 0,055 × 0,035 na ponta. Sapata Ø 0,05 × 0,012.
5. **Personaliza:** tampo e pés separados (mármore + ferro preto vira outra mesa).
6. **Referência:** mesa pedestal "tripod/spider base" de café.
7. **bpy:** pé = curva de 4 pontos com seção retangular; entre 2 cm dentro da coluna. **Erro:** base em disco maciço (vira carretel) e deixar o prato/lanche do modelo antigo.

### A2a. Quadrada de lanchonete → `mesa_quadrada` · até 1.500 tri
1. **O que é:** mesa de diner, tampo de laminado com borda de alumínio frisada e coluna central.
2. **Silhueta:** cantos bem redondos, faixa brilhante na borda, um tubo só, pé em cruz.
3. **Componentes:** `_tampo` (plástico/cerâmica/madeira); `_metal` = borda, coluna, cruzeta; `_atlas` = sapatas.
4. **Medidas:** tampo 0,896 × 0,896, esp. 0,036, canto vertical R 0,07; cinta de metal 0,036 de altura, 2 mm para fora (total 0,90), com 2 frisos de 3 mm de largura e 1,5 mm de fundo. Coluna Ø 0,08, A 0,04–0,70, anel Ø 0,11 × 0,025 embaixo. Cruzeta superior 0,46 × 0,05 × 0,02. Pé em cruz **nas diagonais**: 4 braços de 0,38 a partir do centro, 0,075 L × 0,04 A → 0,05 × 0,022; sapata Ø 0,045 × 0,012.
5. **Personaliza:** tampo vermelho/menta/creme; metal cromado, latão, preto.
6. **Referência:** mesa de diner americana anos 50.
7. **bpy:** cinta = mesmo contorno do tampo, extrudado como faixa. **Erro:** friso só na cor; tem que ser geometria, é ele que pega a luz.

### A2b. Quadrada de madeira maciça → `mesa_madeira` · até 1.600 tri
1. **O que é:** mesa de fazenda, tábuas largas, saia e pé quadrado afunilado.
2. **Silhueta:** tampo grosso, saia recuada criando sombra, 4 pés que afinam para baixo.
3. **Componentes:** `_tampo` (madeira/pedra); `_pes` = pés + saia (madeira ou pintado).
4. **Medidas:** tampo 0,90 × 0,90 × 0,048, 5 tábuas de 0,18 com sulco de 4 mm × 4 mm, chanfro 8 mm. Pés 0,078 no topo → 0,050 no chão, **afinando só nas 2 faces de dentro**, face externa a 0,045 da borda, A 0–0,712. Saia 0,09 × 0,024, recuada 0,014 da face do pé.
5. **Personaliza:** tampo em qualquer madeira e pés em outra (clássico: tampo mel, pés creme).
6. **Referência:** farmhouse / Shaker.
7. **bpy:** sulco = 5 tábuas separadas com 2 mm de folga sobre uma chapa de 0,030; deslocar a UV de cada tábua para o veio não continuar. **Erro:** pé rente à borda, sem saia: é o defeito atual.

### A2c. Quadrada de vidro → `mesa_vidro` · até 1.300 tri
1. **O que é:** tampo de vidro sobre estrutura de tubo cruzada.
2. **Silhueta:** o X da estrutura aparece pelo vidro.
3. **Componentes:** `vidro` (tampo, com o nome começando por `vidro`); `_estrutura` (metal/madeira); `_metal` = 4 discos de apoio; `_detalhe` = borda.
4. **Medidas:** vidro 0,90 × 0,90 × 0,016, canto R 0,05, chanfro 3 mm, topo em 0,76. Borda: filete Ø 0,006 no contorno, verde-água `#A9CFC6`, a 2 mm **para dentro** (é o que faz ler "vidro"). Duas armações em pórtico nas diagonais: tubo Ø 0,036, pé em (±0,36, ±0,36, 0), sobe com 3° para dentro até A 0,715, curva R 0,06 e atravessa por cima; a segunda passa 0,04 mais baixa e as duas se tocam no centro com um anel Ø 0,09 × 0,03. Discos Ø 0,06 × 0,012 (4) sob o vidro.
5. **Personaliza:** metal da estrutura e filete.
6. **Referência:** mesa de vidro com base em X.
7. **bpy:** pórtico = 4 pontos + arredondamento. **Erro:** vidro sem borda some no celular.

### A3. Retangular de 4 lugares → `mesa_retangular` (nova) · até 1.700 tri
1. **O que é:** mesa de jantar escandinava com pés palito abertos.
2. **Silhueta:** tampo comprido com cantos macios e pés redondos que abrem para fora.
3. **Componentes:** `_tampo` (todas); `_pes` = pés + travessas (madeira/metal).
4. **Medidas:** tampo 1,30 × 0,80 × 0,042, canto R 0,06, chanfro 8 mm em cima; embaixo chanfro largo de 16 × 12 mm (a borda parece fina). Pés Ø 0,062 no topo → 0,036 no chão, topo em (±0,52, ±0,29), pé em (±0,58, ±0,35): ~5° em cada eixo. Quadro sob o tampo 1,04 × 0,58, seção 0,07 A × 0,024.
5. **Personaliza:** tampo e pés.
6. **Referência:** mid-century escandinavo.
7. **bpy:** `perna()` com pé cortado reto. **Erro:** inclinar mais de 8°: a cadeira bate no pé.

### A4. Oval → `mesa_oval` (nova) · até 2.000 tri
1. **O que é:** mesa oval de cavalete, dois apoios em "T" e travessa.
2. **Silhueta:** tampo em elipse cheia e dois pés largos ligados por uma barra baixa.
3. **Componentes:** `_tampo` (madeira/pedra); `_pes` (madeira/metal); `_atlas` = cunhas/sapatas.
4. **Medidas:** contorno `|x/0,75|^2,5 + |y/0,475|^2,5 = 1` (total 1,50 × 0,95), 40 lados, esp. 0,040, chanfro 6 mm em cima e "faca" de 22 × 16 mm embaixo. Colunas em x = ±0,40: tábua de 0,16 (P) × 0,05 (x), com cintura de 0,11 no meio, A 0,07–0,69. Pé em sapata 0,66 (P) × 0,075 × 0,07 A, pontas em rampa de 30°, vão de 10 mm no centro. Barra superior 0,60 (P) × 0,06 × 0,03. Travessa 0,92 × 0,028 × 0,08 A em A 0,20, atravessando 0,035 além da coluna com uma cunha.
5. **Personaliza:** tampo claro + cavalete escuro.
6. **Referência:** trestle table com encaixe passante.
7. **bpy:** contorno por fórmula, com pontos espaçados por ângulo. **Erro:** elipse pura (n = 2): aperta o prato da ponta.

### A5. Losangular → `mesa_losango` (nova) · até 1.400 tri
1. **O que é:** mesa-assinatura para 2, tampo em losango e base de duas tábuas encaixadas em X.
2. **Silhueta:** pontas compridas arredondadas; de lado, a base com recorte em arco.
3. **Componentes:** `_tampo` (cerâmica/pedra/madeira); `_estrutura` (madeira/metal); `_detalhe` = filete na borda.
4. **Medidas:** losango de semi-diagonais 0,762 (x) e 0,471 (y), pontas arredondadas com R 0,07 (x) e R 0,12 (y): dá 1,40 × 0,90 no total. Esp. 0,036, chanfro 7 mm; filete 0,008 de altura no meio da borda, 1,5 mm para dentro. Tábua 1: 0,92 (x) × 0,042 × 0,724 A; tábua 2: 0,52 (y), igual. Recorte embaixo em arco: 0,22 de altura, deixando dois pés de 0,11; as laterais entram 5° para cima.
5. **Personaliza:** ótima para tampo chamativo (cerâmica petróleo, mármore).
6. **Referência:** mesas laterais de compensado encaixado; tampo losango de café retrô.
7. **bpy:** arredondar no 2D e **conferir a caixa final**. **Erro:** ponta viva (parece quebrada e fura a cadeira).

### A6. Comprida comunitária → `mesa_comunitaria` (nova) · até 2.400 tri
1. **O que é:** mesão de pranchas para 8, cavaletes em "A" de ferro.
2. **Silhueta:** tampo longo e grosso; dois "A" nas pontas; barra comprida embaixo.
3. **Componentes:** `_tampo` (madeira); `_estrutura` (metal/madeira); `_atlas` = parafusos.
4. **Medidas:** tampo 2,50 × 0,90 × 0,060, 3 pranchas de 0,30 com folga de 5 mm; cada prancha 0 a 6 mm mais curta/longa; chanfro 10 mm. Cavaletes em x = ±0,92: perfil 0,055 × 0,055; pés em y = ±0,36, topo em y = ±0,24 (abertura ~10°), chapa superior 0,74 × 0,07 × 0,012, trava horizontal em A 0,22. Barra 1,84 × 0,045 × 0,045 em A 0,22. 4 parafusos sextavados Ø 0,026 × 0,010 por cavalete.
5. **Personaliza:** madeira com nós (demolição) combina mais; ferro preto ou pintado.
6. **Referência:** mesa comunitária de cafeteria/cervejaria.
7. **bpy:** seção do cavalete com chanfro de 5 mm. **Erro:** 4 pés finos nas pontas: com 2,5 m ela "embarriga" no olho.
- **Par:** `banco_comprido` (novo) [1.20, 0.46, 0.36], assento 0,46, `lugares` [[-0.30,0],[0.30,0]]: tampo de 0,048 em 2 pranchas e dois "A" de 0,045 em x = ±0,44.

### A7. Compacta/bistrô → `mesa_bistro` (nova) · até 1.600 tri
1. **O que é:** mesinha de calçada: mármore com aro de latão e pé de ferro fundido.
2. **Silhueta:** tampo pequeno e fino, coluna magra com anéis, três pés curvos.
3. **Componentes:** `_tampo` (pedra/cerâmica/madeira); `_metal` = aro; `_pes` = coluna e pés (metal).
4. **Medidas:** tampo Ø 0,692 × 0,028 + aro de 4 mm × 0,032 A (total Ø 0,70). Coluna em torno (raio, A): (.045,.10) (.030,.14) (.024,.30) (.036,.33) (.036,.36) (.024,.39) (.024,.62) (.040,.66) (.095,.725). 3 pés a 120°, ponta no raio 0,29, em "S": saem em A 0,17, descem até 0,03 e terminam num calço Ø 0,05 × 0,02. Seção 0,042 × 0,032 → 0,034 × 0,024.
5. **Personaliza:** aro e ferro em metais diferentes; pedra do tampo.
6. **Referência:** guéridon parisiense.
7. **bpy:** um pé no −Y, os outros a ±120°. **Erro:** coluna real de 3 cm some a 4 m; mínimo Ø 0,048.

### A8. Alta de bar → `mesa_alta` (nova) · até 1.500 tri
1. **O que é:** mesa de ficar em pé, com apoio de pés.
2. **Silhueta:** taça alta: disco, haste comprida, anel no terço de baixo, prato no chão.
3. **Componentes:** `_tampo` (todas); `_metal` = haste, anel e base.
4. **Medidas:** tampo Ø 0,70 × 0,038, topo em 1,05. Haste Ø 0,07 (A 0,03–1,00), flange Ø 0,26 × 0,012. Base Ø 0,48: borda de 0,014 subindo em cone até Ø 0,11/A 0,045. Anel Ø 0,44 de tubo Ø 0,026 em A 0,30, com 4 raios Ø 0,020.
5. **Personaliza:** tampo e metal.
6. **Referência:** mesa bistrô alta de bar.
7. **bpy:** anel = torus 24 × 8. **Erro:** base menor que 60% do tampo (parece que tomba).

### A9. De parede, dobrável → `mesa_parede` (nova) · até 1.400 tri
1. **O que é:** aparador para 1 pessoa, com mão-francesa e dobradiça.
2. **Silhueta:** sem pé no chão; dois triângulos com braço curvo embaixo.
3. **Componentes:** `_tampo`; `_madeira` = régua da parede; `_metal` = mãos-francesas e dobradiça; `_atlas` = parafusos.
4. **Medidas:** parede em f = −0,225. Régua 0,80 × 0,03 (P) × 0,10 (A 0,66–0,76). Tampo 0,80 × 0,415 × 0,036, cantos da frente R 0,05, folga de 5 mm da régua, onde aparece a dobradiça Ø 0,014 em 5 gomos. Mãos-francesas em x = ±0,26: montante 0,34 (A 0,384–0,724), braço 0,36 sob o tampo, seção 0,032 × 0,022; escora em arco do pé do montante até 0,30 do braço, Ø 0,022. Dois parafusos por montante.
5. **Personaliza:** ferro ornamentado ou preto; tampo em pedra.
6. **Referência:** mesa rebatível de parede (drop-leaf).
7. **bpy:** só a versão aberta. **Erro:** deixar solta da parede. No JSON usar `na_parede: true`, `elevar: 0`, `bloqueia: true`, e testar a mira de construção (seria a primeira peça de parede com tampo).

### A10. Praça de alimentação → `mesa_praca` (nova) · até 3.200 tri
1. **O que é:** conjunto de shopping: tampo e 4 bancos presos no mesmo chassi.
2. **Silhueta:** braços curvos que saem de baixo da mesa e seguram conchas no ar.
3. **Componentes:** `_tampo` (plástico/cerâmica/madeira); `_assento` = 4 conchas (plástico/madeira); `_estrutura` = colunas, braços, bases (metal/tinta); `_atlas` = sapatas e parafusos.
4. **Medidas:** tampo 1,30 × 0,70 × 0,036 em A 0,76, canto R 0,09. Duas colunas quadradas 0,075 em x = ±0,34, A 0,03–0,72. Pé: barra 0,60 (P) × 0,08 × 0,035 em cada coluna. Travessa superior 0,68 × 0,05 × 0,03. Braços Ø 0,052: saem da coluna em A 0,26 e sobem em curva até f = ±0,62, A 0,415. Conchas centradas em (±0,34, ±0,62): assento 0,42 L × 0,38 P, topo em 0,46, esp. 0,016, encosto baixo até A 0,76 (não passa do tampo) inclinado 12°, limite em ±0,85. Placa de fixação 0,16 × 0,16 × 0,012.
5. **Personaliza:** conchas coloridas são o ponto de cor; tampo neutro.
6. **Referência:** cluster seating. Conferido: tampo 24 × 48", assento a 17½" (0,44 m), conjunto de 61½" (1,56 m) — [NPS 24 × 48](https://www.webstaurantstore.com/national-public-seating-24-x-48-wild-cherry-cluster-swivel-booth-with-mdf-core-protectedge-and-charcoal-seats/386KSMPECH20.html).
7. **bpy:** fazer 1 concha + 1 braço e espelhar (aplicar escala negativa e recalcular normais). **Erro:** encosto virado para a mesa; ele fica sempre do lado de fora.

# BLOCO A — Cadeiras

### A11. Madeira palito → `cadeira_madeira` · até 2.200 tri
1. **O que é:** Windsor: arco com palitos sobre assento esculpido.
2. **Silhueta:** arco redondo **vazado** em leque, pés torneados abertos.
3. **Componentes:** `_encosto` = arco e palitos; `_assento`; `_pes` = pés e travessas (todos madeira ou pintura).
4. **Medidas:** assento 0,44 L (atrás 0,38) × 0,42 P × 0,045, de f +0,22 a −0,20, borda em 0,50, concavidade de 12 mm, chanfro de baixo 18 mm. Pés: topo (±0,14, f ±0,13); chão frente (±0,215, +0,215), trás (±0,205, −0,222); Ø 0,028 topo → 0,038 a 45% da altura → 0,026 no chão. Travessas em H em A 0,20, Ø 0,022 com barriga 0,028. Arco: tubo Ø 0,026 de (±0,175, f −0,148) até A 1,05, largura máxima 0,41 em A 0,80, inclinado **8°**. 7 palitos Ø 0,014, a cada 0,046 no assento e 0,056 no arco.
5. **Personaliza:** natural, dois tons (assento mel, resto preto), pintada.
6. **Referência:** Windsor bow-back. Pé da frente abre mais para o lado e o de trás mais para trás — [Fine Woodworking](https://www.finewoodworking.com/2014/10/01/the-right-angles-for-a-comfortable-windsor).
7. **bpy:** fazer o encosto reto no plano XZ e girar 8° pela base; palito de 6 lados. **Erro:** encosto em placa: sem vão não é palito.

### A12. Lanchonete tubular → `cadeira_colorida` · até 1.900 tri
1. **O que é:** cadeira de diner: tubo cromado e dois estofados de vinil.
2. **Silhueta:** duas almofadas separadas por um vão, ligadas por tubo contínuo.
3. **Componentes:** `_assento` e `_encosto` (estofado/plástico); `_metal` = tubos; `_atlas` = sapatas.
4. **Medidas:** tubo Ø 0,028. Trás: chão (±0,205, f −0,220) → assento (±0,19, −0,150) → topo A 1,02 (−0,222), ligados em cima por curva R 0,08. Frente: chão (±0,205, +0,215) → (±0,19, +0,17, A 0,44), curva R 0,05 e segue para trás sob o assento. Assento 0,43 × 0,41 × 0,065 (topo 0,50), cantos R 0,07, almofadado 10 mm no centro **para baixo da borda alta**, vivo Ø 0,010 no contorno. Encosto 0,40 L × 0,30 A × 0,045, A 0,75–1,05, canto de cima R 0,10, 8°, 2 gomos horizontais (sulco 5 mm).
5. **Personaliza:** vinil tomate/menta/mostarda/creme + metal.
6. **Referência:** cadeira cromada de diner anos 50.
7. **bpy:** almofada = caixa com chanfro grande + `Subdivision` 1 aplicada. **Erro:** almofada encostando no assento: feche o vão e ela vira a caixa atual (mínimo 0,22 m).

### A13. Estofada → `cadeira_fofa` · até 1.900 tri
1. **O que é:** cadeira de bistrô acolchoada, encosto alto em gomos.
2. **Silhueta:** encosto "concha" de topo redondo, assento gordo, pezinhos cônicos.
3. **Componentes:** `_encosto`, `_assento` (estofado); `_pes` (madeira/metal); `_detalhe` = vivo.
4. **Medidas:** assento 0,47 × 0,44 × 0,11 (A 0,39–0,50), cantos R 0,09, chanfro 25 mm. Encosto A 0,46–1,05, largura 0,42 embaixo → 0,47 em A 0,80, topo em semicírculo achatado, esp. 0,058, 6°, limite em f −0,24; 5 gomos verticais (sulco 8 mm). Pés Ø 0,042 → 0,026, abertura 7°, chão em (±0,20, ±0,20). Vivo Ø 0,010 no contorno do encosto.
5. **Personaliza:** veludo sálvia/petróleo/tomate, linho, couro; pé de latão.
6. **Referência:** channel-back.
7. **bpy:** gomo = grade de 11 colunas com seno na espessura. **Erro:** cantos secos: estofado precisa de raio ≥ 25 mm.

### A14. Metálica industrial → `cadeira_aco` (nova) · até 2.200 tri
1. **O que é:** cadeira de chapa estampada, empilhável, tipo Tolix (não usar o nome).
2. **Silhueta:** pés largos em cima que afinam e abrem; encosto em arco com uma régua central.
3. **Componentes:** `_metal` **ou** `_pintura` no corpo todo (um só, começar com `_pintura`); `_assento` opcional em madeira; `_atlas` = ponteiras.
4. **Medidas:** assento 0,37 × 0,37 × 0,025 com aba para baixo de 0,035, topo 0,46, cantos R 0,06, rebaixo central de 6 mm e furo oval 0,05 × 0,02. Pés de chapa em "V": 0,065 no topo → 0,034 no chão, chão em (±0,205, f +0,225) e (±0,205, −0,235). Arco do encosto Ø 0,026, de (±0,165, −0,150) a A 0,86, 12°, canto R 0,10. Régua 0,12 → 0,095 L × 0,008, com friso vertical de 0,03.
5. **Personaliza:** qualquer tinta, galvanizado, cobre; assento de madeira.
6. **Referência:** Chaise A, 1934: 44 × 85 × 51,5 cm, assento 43 cm, empilha 8 — [Tolix](https://tolix.com/international/products/chaise-a).
7. **bpy:** pé = prisma de 5 lados entre dois quadros. **Erro:** pé de tubo redondo: perde a identidade.

### A15. Moderna de concha → `cadeira_concha` (nova) · até 2.000 tri
1. **O que é:** concha única com pés palito de madeira.
2. **Silhueta:** curva contínua assento-encosto com "ombros" e pés finos abertos com trama preta.
3. **Componentes:** `_assento` = concha inteira (plástico/estofado/madeira); `_pes` (madeira); `_metal` = trama.
4. **Medidas:** concha por seções (f, A, largura, quanto a lateral sobe): (+.215,.430,.40,0) (+.170,.458,.44,.008) (+.02,.446,.47,.022) (−.10,.452,.47,.040) (−.165,.500,.465,.045) (−.195,.580,.45,.040) (−.225,.700,.41,.020) (−.250,.830,.28,0); do ombro para cima a "lateral" vem **para a frente**. Esp. 0,014, borda com chanfro 5 mm. Pés Ø 0,034 → 0,024, topo (±0,13, ±0,12, A 0,42), chão (±0,205, f +0,20/−0,21). Trama em X Ø 0,010 em A 0,14–0,36, nos 4 lados.
5. **Personaliza:** cor da concha é o destaque; pés em qualquer madeira.
6. **Referência:** Eames side chair com base de madeira: ~80 × 45 × 53 cm, assento ~43 cm — [DWR](https://www.dwr.com/dining-chairs-and-stools/eames-molded-plastic-dowel-leg-side-chair-dsw/1104.html).
7. **bpy:** grade 8 × 9 → `Subdivision` 1 → `Solidify` → chanfro. **Erro:** encosto e assento em peças separadas.

### A16. Empilhável de plástico → `cadeira_plastico` (nova) · até 2.000 tri
1. **O que é:** a cadeira de boteco brasileira, peça única de plástico, sem braço.
2. **Silhueta:** encosto arqueado com ripas verticais vazadas; pés em "L" abertos.
3. **Componentes:** `_assento` = peça toda (plástico); `_detalhe` = placa redonda no encosto (logo/cor).
4. **Medidas:** assento 0,42 L frente/0,38 trás × 0,41 P, esp. 0,014, topo 0,45, borda da frente caindo com R 0,04, 3 rasgos de 0,16 × 0,008. Pés em "L": abas de 0,055 → 0,040, esp. 0,012, chão em (±0,205, f +0,225/−0,235). Encosto A 0,45–0,84, 12°, moldura de 0,045, 4 ripas de 0,038 com vãos de 0,026, topo em arco com 0,03 de flecha. Placa Ø 0,10 × 0,006 no alto.
5. **Personaliza:** branco, amarelo, vermelho, verde.
6. **Referência:** cadeira monobloco.
7. **bpy:** encosto = 2D com furos (4 "janelas") → extrusão → curvar 15° na largura. **Erro:** esquecer o vão das ripas; não pôr marca real na placa.

### A17. Banquetas altas · até 1.800 tri cada
**a) `banqueta` (troca): giratória de balcão.** 2. Silhueta: cogumelo cromado com encosto baixo em arco. 3. `_assento`, `_encosto` (estofado), `_metal`. 4. Assento Ø 0,40 × 0,085 (topo 0,75), chanfro 25 mm, cinta de metal Ø 0,41 × 0,03 com 2 frisos. Haste Ø 0,065 (0,04–0,66), sino Ø 0,16 em cima. Base Ø 0,56 em cone até A 0,05. Aro de pé Ø 0,42, tubo Ø 0,026, A 0,28. Encosto: almofada em arco de 130° no raio 0,215, 0,16 de altura (A 0,96–1,12), esp. 0,040, presa por 2 tubos Ø 0,022.
**b) `banqueta_aco` (nova): industrial sem encosto.** 2. Silhueta: tronco de pirâmide aberto. 3. `_pintura` (ou `_metal`), `_assento` opcional em madeira, `_atlas`. 4. Assento 0,31 × 0,31, cantos R 0,06, topo 0,75, furo de pega 0,09 × 0,03; pés em "V" de 0,055 → 0,032, chão em ±0,20 (abertura ~3,5°); travessas 0,03 × 0,012 em A 0,24 (frente e trás) e 0,32 (lados); X de reforço em A 0,52.
5. Mesmos acabamentos da A12 e da A14. 6. Banqueta de soda fountain; banqueta industrial francesa.
7. **bpy:** (a) quase tudo `torno`; (b) reaproveita o pé da A14. **Erro:** aro de pé sem ligação com a haste.

---

# BLOCO B — Decoração e balcão

**Trocam o arquivo antigo (mesmo tamanho):** `planta_mesa` (B1), `planta_flor` (B2), `planta_vaso` (B3), `planta_grande` (B4), `luminaria_teto` e `luminaria_pendente` (B6), `luminaria_parede` (B7), `luminaria_mesa` e `luminaria_chao` (B8), `tapete`, `tapete_listrado`, `tapete_redondo` (B10), `quadro_hamburguer/fritas/refri`, `quadro_menu` (B11), `estante`, `estante_colorida`, `estante_metal` (B12), `balcao` (B14).
**Ids novos:** `samambaia_pendente` (B5), `lamparina` (B9), `pratos_parede`, `relogio_parede` (B11), `prateleira_mao_francesa` (B13), `balcao_reto`, `balcao_canto`, `balcao_ponta` (B14).

**Regra das plantas:** cada espécie se reconhece pela **forma da folha**, não pela cor. Folha = grade de 2 × 4 quadros dobrada na nervura (~12°) e curvada para baixo, dupla face, nunca esfera nem elipsoide. Dois verdes por planta (folha nova mais clara) no `_atlas`; vaso em `_pintura`, prato/faixa em `_detalhe`. Terra a 25 mm abaixo da borda, com 6 a 8 pedrinhas. Gire cada folha com sorteio fixo (`random.seed`) de ±8° e ±12% no tamanho.

### B1. Manjericão na lata de tomate → `planta_mesa` [0.30, 0.37, 0.20] · até 900 tri
1. Ervinha plantada numa lata de conserva, a cara da lanchonete. 2. Lata com frisos + copa arredondada de folhas em pares cruzados.
3. `_pintura` lata, `_detalhe` rótulo, `_metal` aros, `_atlas` folhas. 4. Lata Ø 0,13 × 0,15, 3 frisos de 3 mm, aro Ø 0,136 × 0,006. 7 hastes Ø 0,006 até A 0,24–0,34, cada uma com 3 pares de folhas 0,055 × 0,038, ovais em colher; copa 0,30 × 0,20.
5. Cor da lata e do rótulo. 6. Horta de lata. 7. Copa mais larga que a lata, senão some. **Erro:** marca real no rótulo.

### B2. Gerânio → `planta_flor` [0.42, 0.51, 0.40] · até 1.500 tri
1. Vaso de barro com gerânio florido. 2. Vaso com borda grossa e **bolas de flor acima** das folhas, em alturas diferentes.
3. `_pintura` vaso (barro `#B9653F`), `_detalhe` pires, `_atlas` folhas e flores. 4. Vaso Ø 0,16 embaixo → 0,23 em cima, A 0,20; aro Ø 0,25 × 0,045; pires Ø 0,24 × 0,02. 14 folhas redondas de 0,075 com borda ondulada (8 pontas, dobra em guarda-chuva), A 0,22–0,36. 5 hastes até A 0,40–0,51 com cacho Ø 0,085: 12 flores de 5 pétalas em 1 quad dobrado cada.
5. Vaso; flor vermelha/rosa/branca (3 cores de atlas). 6. Floreira de janela. 7. **Erro:** flor como esfera lisa.

### B3. Espada-de-são-jorge → `planta_vaso` [0.63, 1.05, 0.46] · até 1.200 tri
1. Folhas em lâmina, em pé, num cachepô com pés de madeira. 2. **Só linhas verticais** pontudas; a única planta "de lanças".
3. `_pintura` cachepô, `_madeira` suporte, `_atlas` folhas. 4. Cachepô Ø 0,36 × 0,28, fundo em A 0,12, parede 0,014, chanfro 8 mm. Suporte: 4 pés Ø 0,028, A 0,34, cruzeta em A 0,11. 13 folhas de 0,40 a 0,68 (ponta mais alta em A 1,05), largura 0,055–0,075, seção em "U" aberto, 6 trechos, torção de 20° e 4 a 14° para fora (as de fora abrem mais e dão os 0,63).
5. Cachepô e madeira. 6. *Dracaena trifasciata*. 7. Faixas transversais escuras e borda amarela `#D9C46A` na textura. **Erro:** todas da mesma altura.

### B4. Costela-de-adão → `planta_grande` [1.01, 1.45, 0.74] · até 2.200 tri
1. Folhagem tropical grande de canto. 2. **Folhas enormes, recortadas**, em leque, com talo comprido aparecendo.
3. `_pintura` cesto/vaso, `_detalhe` faixa, `_atlas`. 4. Vaso Ø 0,32 embaixo → 0,42 em cima, A 0,38, aro 0,02. 11 talos Ø 0,016 em arco, saindo do centro, de A 0,38 a 0,85–1,40. Folhas em coração de 0,24 a 0,42, com 4 a 5 cortes por lado até 60% da largura e 2 furos na textura; inclinadas 35 a 60°, face para fora. Tutor de fibra Ø 0,05 × 0,75 no centro.
5. Vaso liso, cimento ou cesto. 6. *Monstera deliciosa*. 7. Desenhe o contorno em 2D (18 pontos por lado) e curve; 3 tamanhos reaproveitados. **Erro:** recorte feito só com transparência (pisca no celular).

### B5. Samambaia pendente → `samambaia_pendente` [0.70, 1.40, 0.70] (nova) · até 2.200 tri
1. Samambaia de varanda em vaso de macramê. 2. Cascata: frondes que **caem abaixo do vaso**.
3. `_pintura` vaso, `_detalhe` cordas, `_metal` gancho, `_atlas` frondes. 4. Topo em A 1,40; no JSON `livre: true`, `elevar: 1.6` (teto a 3,0). Vaso Ø 0,24 × 0,17, base em A 0,38. 4 cordas Ø 0,012 até argola Ø 0,05 em A 1,34. 22 frondes de 0,40–0,55, arco sobe 0,08 e cai até A 0,00–0,15; cada uma é uma tira com 9 pares de folíolos em triângulo, afinando na ponta.
5. Vaso e corda. 6. Samambaia-americana. 7. Folíolo = 1 triângulo por lado. **Erro:** frondes retas (vira ouriço).

### B6. Pendentes → `luminaria_teto`, `luminaria_pendente` · até 1.000 tri cada
1. Cúpula de esmalte de cozinha antiga / cesto trançado de salão. 2. (a) prato fundo com "pescoço" e boca larga; (b) sino de tiras vazadas.
3. `_pintura` por fora, `_detalhe` por dentro (branco quente), `_metal` pescoço e canopla, `lampada` (nome fixo, com emissão `#FFE2A8`), `_atlas` fio. Em (b), `_madeira` no lugar da pintura.
4. (a) `luminaria_teto`: Ø 0,44; mantém o topo do fio em A 0,70 e a lâmpada em A −0,09 a 0,09. Cúpula em torno (raio, A): (.030,.23) (.045,.19) (.075,.17) (.150,.125) (.220,.050) (.222,.035), esp. 6 mm, aro da boca Ø 0,010. (b) `luminaria_pendente`: fio até A 1,50, canopla Ø 0,11 × 0,03 no topo, cúpula Ø 0,56 entre A 0,56 e 0,88, 20 tiras de 0,022 × 0,005 e 4 anéis; lâmpada Ø 0,10 centrada em **A 0,60** (a luz do jogo nasce aí).
5. Cor de fora, metal. 6. Pendente de esmalte industrial; pendente de palha. 7. `torno` com parede dupla. **Erro:** cúpula fechada embaixo ou lâmpada invisível.

### B7. Arandela → `luminaria_parede` [0.36, 0.70, 0.38] · até 900 tri
1. Braço curvo de latão com globo leitoso. 2. "Pescoço de cisne" saindo da parede e globo na ponta.
3. `_metal`, `lampada` (globo com emissão fraca), `_detalhe` anel. 4. Parede em f = −0,19. Base Ø 0,13 × 0,022 em A 0,46, borda em 2 degraus. Braço Ø 0,020: sai 0,06, sobe a A 0,62, desce até f 0,05. Globo Ø 0,20 centrado em (f 0,05, A 0,50), copo Ø 0,08 × 0,04 em cima.
5. Metal. 6. Globo opalino de bistrô. 7. Luz em (0, 0.5, 0.2): não mexa. **Erro:** globo encostado na parede.

### B8. Abajures → `luminaria_mesa` [0.48, 0.99, 0.48], `luminaria_chao` [0.52, 1.70, 0.52] · até 1.000 tri
1. Abajur de cerâmica / luminária de tripé. 2. (a) corpo em pera + cúpula em tronco de cone; (b) três pernas abertas + cúpula cilíndrica.
3. `_detalhe` cúpula (tecido), `_pintura` corpo, `_madeira` tripé, `_metal`, `lampada`. 4. (a) corpo em torno (raio, A): (.095,0) (.10,.02) (.075,.05) (.12,.20) (.10,.34) (.035,.48) (.022,.54); haste até 0,66; cúpula Ø 0,48 embaixo, Ø 0,30 em cima, A 0,64–0,99; lâmpada em 0,80. (b) 3 pernas Ø 0,034 → 0,024, de raio 0,05/A 1,22 a raio 0,25/A 0; anel Ø 0,22 em A 0,55; cúpula Ø 0,44 × 0,32 (A 1,38–1,70).
5. Tudo separado. 6. Abajur gourd; tripod lamp. 7. Cúpula com costura de 4 mm em cima e embaixo. **Erro:** cúpula sem espessura.

### B9. Lamparina → `lamparina` [0.16, 0.30, 0.14] (nova, `em_cima: true`, `luz: [0, 0.16, 0]`) · até 900 tri
1. Lampião a óleo pequeno para mesa. 2. Bojo de vidro em gota, base bojuda e **alça de arame**.
3. `_metal` base, gaiola e alça; `vidro`; `lampada` = chama; `_pintura` tanque. 4. Tanque em torno (raio, A): (.055,0) (.060,.012) (.062,.045) (.040,.065) (.028,.075). Vidro (.028,.08) (.045,.12) (.040,.16) (.024,.205). Chama em gota 0,018 × 0,04 em A 0,12. 2 montantes Ø 0,006 em x = ±0,058 até A 0,22, tampa em chapéu Ø 0,075 × 0,03, alça em arco até A 0,30. Botão do pavio Ø 0,018.
5. Metal e tanque. 6. Lampião de querosene. 7. Vidro com parede só por fora. **Erro:** detalhe abaixo de 5 mm (some).

### B10. Tapetes → `tapete` [1.40, 0.04, 1.00], `tapete_listrado` [1.20, 0.04, 0.90], `tapete_redondo` [1.30, 0.05, 1.30] · até 700 tri
1. Tecido com moldura / kilim listrado com franja / sisal em espiral. 2. (a) moldura dupla; (b) franja nas pontas; (c) anéis concêntricos em relevo.
3. `_pintura` fundo, `_detalhe` desenho e franja. 4. Esp. **0,014** no corpo e borda 0,020; manter dentro da caixa. (a) faixa de 0,05 a 0,07 da borda e losango central 0,60 × 0,36. (b) corpo 1,06 × 0,90, 7 listras de larguras 0,06/0,14/0,10/**0,22**/0,10/0,14/0,06 (resto = fundo) e 22 franjas de 0,07 × 0,012 por ponta. (c) 9 anéis, relevo de 4 mm.
5. Duas cores. 6. Kilim; sisal. 7. Ondule a superfície ±2 mm. O desenho é **geometria coplanar recortada**, não sobreposta. **Erro:** duas faces no mesmo plano (piscam) e placa de 4 cm.

### B11. Parede · até 700 tri cada
- **Quadros** (`quadro_hamburguer`, `quadro_fritas`, `quadro_refri`, [0.62, 0.72, 0.08]): moldura `_madeira` de 0,045 L × 0,035 em meia-esquadria (45° nos cantos), degrau interno de 6 mm, passe-partout `_detalhe` 0,05 e arte rebaixada 10 mm (`_atlas`, pôster de 3 cores chapadas, sem marca). Sem vidro.
- **Lousa** (`quadro_menu` [1.10, 1.00, 0.10]): moldura de 0,06, lousa `#2E3A36` fosca, calha de giz 0,70 × 0,05 com 2 gizes, texto em textura de giz. **Erro:** barras brancas no lugar de letra.
- **`pratos_parede`** (novo, [0.90, 0.70, 0.06], `na_parede`): 5 pratos (Ø 0,30, 0,24, 0,22, 0,18, 0,16) em nuvem, com aro e 3 estampas; `_pintura` e `_detalhe`.
- **`relogio_parede`** (novo, [0.40, 0.40, 0.08], `na_parede`): aro `_metal` Ø 0,40 × 0,07 com chanfro 12 mm, mostrador creme, 12 traços, nós `ponteiro_hora` e `ponteiro_minuto` com pivô no centro (dá para mostrar a hora do dia do jogo).

### B12. Estantes → `estante`, `estante_colorida`, `estante_metal` [0.98, 1.26, 0.38] · até 1.500 tri
1. Três móveis diferentes, não três cores. 2. (a) `estante`: armário aberto com cornija e rodapé recortado; (b) `estante_colorida`: escada em "A", prateleiras que crescem para baixo; (c) `estante_metal`: tubos pretos e tábuas grossas.
3. `_madeira`, `_pintura`, `_metal`, `_atlas` (objetos). 4. (a) laterais 0,026, 4 prateleiras de 0,026 com frente de 0,034, cornija 0,98 × 0,38 × 0,045, fundo ripado com sulcos de 4 mm a cada 0,09, arco no rodapé de 0,07. (b) montantes 0,045 × 0,030 inclinados 9°, prateleiras de fundo 0,16/0,22/0,28/0,34 em A 1,18/0,82/0,46/0,12. (c) tubo Ø 0,030, flange Ø 0,07 no chão, tábuas de 0,040 em A 0,08/0,46/0,84/1,22.
5. Madeira e corpo separados. 6. Hutch, ladder shelf, industrial. 7. 5 a 7 objetos em grupos ímpares, deixando 40% de vazio. **Erro:** prateleira cheia por igual.

### B13. Prateleira com mão-francesa → `prateleira_mao_francesa` [0.90, 0.32, 0.24] (nova, `na_parede`, `elevar: 1.4`) · até 700 tri
1. Tábua sobre dois ferros em voluta. 2. Curva do ferro aparecendo por baixo. 3. `_madeira`, `_metal`. 4. Tábua 0,90 × 0,24 × 0,034, topo em A 0,32. Ferros em x = ±0,30: montante 0,26, braço 0,20, seção 0,022 × 0,010, voluta Ø 0,020 de raio 0,07; 2 parafusos.
5. Madeira × metal. 6. Ferragem colonial. 7. Mesma função da A9. **Erro:** vir com enfeite preso (deixe vazia).

### B14. Balcão modular → `balcao` [2.10, 0.70, 0.80] · até 3.000 tri; módulos até 1.500
1. Balcão de lanchonete antiga: frente ripada, tampo com balanço, faixa de metal e rodapé recuado; o lado do jogador tem prateleiras. 2. Tampo saliente, **ripas verticais** com sombra e rodapé escuro: parece móvel, não bloco.
3. `_tampo`; `_pintura` corpo; `_detalhe` ripas/painel; `_metal` friso e barra de pé. 4. **Atenção:** o catálogo aplica escala 0,8333 na altura; as alturas abaixo são **do arquivo** (0,84 vira 0,70). Tampo 2,10 × 0,80 × 0,055 (A 0,785–0,84), canto R 0,05, chanfro 10 mm, friso de 8 mm. Corpo 2,02 × 0,64, A 0,11–0,785, face da frente em f +0,32; ripas de 0,05 com vão 0,012 e saliência 0,012, entre duas travessas de 0,07. Rodapé recuado 0,06 (A 0–0,11). Barra de pé Ø 0,034 em A 0,19, f +0,375, com 3 suportes. Lado do jogador (f −0,32): nicho de 0,34 de fundo, 1 prateleira em A 0,42, divisória no meio.
5. Quatro partes livres. 6. Balcão de soda fountain com lambri. 7. Módulos já nascem em altura real, escala 1: **reto** [1.00, 0.70, 0.80]; **canto** [0.80, 0.70, 0.80], frente em f+ e em x+; **ponta** [0.50, 0.70, 0.80], quarto de círculo R 0,42. Ponha `papel: "balcao"` nos três (senão contam como mesa; o jogo já aceita vários). Tampo do módulo **sem chanfro nas emendas** e ripas múltiplas de 0,062 para casar. **Erro:** tampo rente ao corpo.

---

# Madeiras (8 acabamentos)

A ideia aproveitada do Red Dead 2 é que trocar a madeira muda **desenho, contraste e brilho**, não só o tom. Textura neutra (média ~`#EDEDED`), veio no comprimento da peça, repetição a cada 1 m. "Contraste" = quanto a linha do veio escurece em relação ao fundo. Metallic sempre 0.

| id | nome no jogo | espécie | veio (espaço entre linhas) | cor | contraste | roughness |
|---|---|---|---|---|---|---|
| `mel` | Mel da casa (padrão) | pinus tratado | médio, catedral suave (18 mm) | `#C98E5B` | 18% | 0,55 |
| `marfim` | Marfim claro | pau-marfim/bétula | fino, quase liso (6 mm) | `#E3C79A` | 8% | 0,50 |
| `carvalho` | Carvalho | carvalho-europeu | largo, com poros e raios (26 mm) | `#B88A57` | 26% | 0,62 |
| `nogueira` | Nogueira | nogueira-americana | médio, ondulado (16 mm) | `#7A4B2E` | 30% | 0,42 |
| `cerejeira` | Cerejeira | cerejeira | fino, com manchas longas (8 mm) | `#A65A38` | 14% | 0,35 |
| `demolicao` | Demolição | peroba antiga | largo, **com nós** e riscos (30 mm, 3 nós/m²) | `#8C6A4C` | 42% | 0,82 |
| `imbuia` | Imbuia envernizada | imbuia | figurado em redemoinhos (10–24 mm) | `#4F3124` | 36% | 0,24 |
| `espinha` | Espinha de peixe | tacos de carvalho | **espinha**: tacos 60 × 300 mm a 45° | `#BF8E5E` | 22% (e ±9% por taco) | 0,45 |

- `espinha` só em `_tampo` e painel; em pé e travessa cai para `carvalho`. O brilho também varia no veio: linha escura com +0,10 de roughness.

# Outros acabamentos

| grupo | id · nome | cor | metallic | roughness | textura |
|---|---|---|---|---|---|
| metal | `inox` escovado | `#C9CED1` | 0,85 | 0,38 | riscos finos numa direção |
| metal | `cromado` | `#DDE2E5` | 1,0 | 0,12 | lisa |
| metal | `latao` | `#D0A24C` | 0,90 | 0,30 | leve mancha nas bordas |
| metal | `cobre` martelado | `#B8693F` | 0,90 | 0,34 | covinhas de 12 mm |
| metal | `preto_fosco` | `#2F2C2B` | 0,25 | 0,68 | granulado de pintura a pó |
| metal | `ferro_antigo` | `#5A5350` | 0,55 | 0,72 | manchas, fundido |
| pedra | `marmore_claro` | `#ECE8E1` | 0 | 0,22 | veio cinza diagonal, raro e largo |
| pedra | `granito_verde` | `#3E4F48` | 0 | 0,28 | grãos de 3 a 8 mm |
| pedra | `granilite` | `#E6DCCB` | 0 | 0,40 | lascas de 8 a 25 mm, 3 cores |
| cerâmica | `ladrilho` | `#F1E9DA` | 0 | 0,20 | peças de 100 mm, rejunte de 4 mm rebaixado |
| cimento | `cimento_queimado` | `#A9A39B` | 0 | 0,70 | nuvem larga, sem veio |
| estofado | `vinil` | `#C9503A` | 0 | 0,38 | poro finíssimo |
| estofado | `couro` | `#8A5233` | 0 | 0,50 | poro + vinco |
| estofado | `veludo` | `#5E8A78` | 0 | 0,92 | lisa; borda mais clara no vértice |
| estofado | `linho` | `#D8C9AE` | 0 | 0,95 | trama de 3 mm |
| plástico | `plastico_fosco` | `#F2B33D` | 0 | 0,58 | casca de laranja leve |
| plástico | `laminado` brilhante | `#7FB3A6` | 0 | 0,24 | salpico claro (boomerang não) |

- Estofado e plástico aceitam qualquer cor da paleta; a da tabela é a de entrada. Metal 1,0 precisa de reflexo na cena: se escurecer no celular, baixe o metallic para 0,7 em vez de clarear a cor.

# O que os jogos do gênero acertam (e vira decisão nossa)

*(Do conhecimento dos jogos; só os itens com link foram conferidos agora.)*
1. **Papa Louie:** a comanda fica à vista durante todo o preparo, com os ingredientes na ordem de montar ([guia](https://coolmathgames.com/blog/how-to-play-papas-burgeria)); arrastada para o gancho lateral, ela cresce ([FAQ oficial](https://i.flipline.com/games/papasburgeria/faq.html)). O sentido de baixo para cima é de memória, não conferido. → **Pilha de ícones em pé, do pão de baixo (embaixo) ao de cima, sempre visível na bancada**; toque amplia.
2. A pilha precisa espelhar o lanche: próximo ingrediente com contorno mostarda, feito em sálvia, errado em alerta. Ícone ≥ 40 px, repetido aparece **duas vezes**, não "×2".
3. **Papa Louie:** cada etapa é uma tela limpa, com nota por etapa. → Nota curta de ponto, montagem e espera na entrega.
4. **Good Pizza, Great Pizza:** o pedido é uma fala com personalidade. → Fala no balão, **ícones na comanda**; o texto nunca é a única fonte.
5. **Overcooked:** cada estação tem silhueta e cor próprias, e o progresso aparece sobre o objeto. → Barra em cima da chapa/fritadeira, não no canto da tela.
6. **PlateUp!:** o móvel decide o fluxo; tampo é espaço de trabalho. → Mostrar na loja quantas bandejas cada mesa aceita.
7. **Two Point:** proporção gordinha, cor por função e 1 detalhe engraçado por objeto. → 1 toque de humor por móvel, no máximo.
8. **The Sims 4:** o mesmo móvel vem em amostras prontas e combinadas. → Oferecer **4 a 6 combinações prontas** antes do "personalizar tudo".

# Ordem sugerida para modelar
1) `mesa`, `cadeira_madeira`, `balcao`, `luminaria_teto` (aparecem no primeiro minuto) · 2) `cadeira_colorida`, `mesa_quadrada`, `banqueta`, plantas B3 e B4 · 3) `mesa_retangular`, `cadeira_concha`, `cadeira_aco`, `mesa_bistro` · 4) quadros, tapetes, estantes · 5) `mesa_oval`, `mesa_alta`, `mesa_comunitaria`, módulos do balcão · 6) `mesa_losango`, `mesa_praca`, `mesa_parede` (dependem de ajuste no código).
