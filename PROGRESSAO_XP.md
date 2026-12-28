# XP, níveis e progressão dos estabelecimentos

Cada estabelecimento tem o próprio XP, o próprio nível e a própria história. Quase tudo o que dá resultado no jogo vale XP, a
subida é lenta de propósito, alguns níveis pedem metas além do XP e cada nível dá alguma coisa.

- **Regras:** `src/core/progressao.gd` (`Progressao`, estático; estado em `Jogo.xp`, `Jogo.nivel` e `Jogo.progresso`).
- **Números:** `data/evolucao.json` (atividades, metas, vantagens, especialidades, títulos) e `data/progressao.json` (`niveis`, a tabela de XP).
- **Tela:** `src/ui/app_evolucao.gd` (conteúdo), `tela_evolucao.gd`, `ganho_xp.gd` ("+N XP"), `cartao_nivel.gd` (subiu de nível).
- **Textos:** `data/textos/evolucao_{ptbr,en,es}.json`.
- **Teste:** `tests/teste_progressao.tscn`. **Simulação:** `tests/simular_progressao.tscn`. **Fotos:** `tests/prints_evolucao.tscn`.

## Onde o jogador vê

- **Quadro da tela:** nível e barra. A cada ganho sai uma etiqueta pequena do lado da barra ("+14 XP · Prato servido"); ganhos
  seguidos somam na mesma etiqueta. XP pronto e meta faltando: a barra fica dourada, com "Faltam metas".
- **Evolução:** tocar no quadro, tecla **N**, pausa ou computador (Minha Rede → Caminho). Quatro abas: próximo nível (metas e
  o que vem), recompensas de todos os níveis, especialidades e histórico (14 dias por categoria e os últimos ganhos).
- **Subiu de nível:** vinheta curta com o título da casa e, depois, um cartão por 7 s com o que ganhou e o próximo alvo. Não
  trava o jogo. Níveis que vieram juntos viram um cartão só. Em "menos movimento", sem salto.
- **Fachada:** uma medalha do lado do letreiro com o número do nível. A cor é a do título e cada título põe um botão dourado.
- **Fim do dia:** o balanço mostra o XP do dia por categoria.

## De onde vem o XP

| Categoria | Exemplos (XP) |
|---|---|
| Atendimento | cliente satisfeito (5 × nota), pedido anotado 3, venda ajudada 9, entrega 8, balcão dos Correios 6, atendido pela equipe com você por perto até 12 |
| Produção | prato (4 + 1,2 por parte, até 20), prato perfeito 6, primeira vez de um prato 40, prato dominado 100, embalar 12, serviço da oficina (pela dificuldade) |
| Limpeza | varrer 5, esfregar mancha 7, louça 4, lixo 8, fechar com tudo limpo 60 |
| Gestão | compra de caixa 5, pedido ao fornecedor (raiz do valor, até 60), equipamento ou ingrediente novo (60 + 6 × raiz do preço), setor 300, projeto da empresa 1.500, dia no lucro (6 × raiz do lucro, até 150) |
| Equipe | contratar 120, curso contratado 80, curso concluído 120, funcionário subiu de nível 100, equipe feliz 12 por pessoa |
| Obra e decoração | valor da casa (12 × valor^0,75), meia estrela de charme 90, cômodo 100, obra da Dona Neide 250 + 70 por obra, ampliação 900, terreno 800, filial 1.000 e inauguração 1.500 |
| Cidade | missão (200 a 800), evento 90, lugar novo 60, figurinha 40, ladrão pego 25, casa nova 500 |
| Resultados | dia fechado 25, meta do dia (50 + 4 por nível), dia com um pouco de tudo, conquistas |

### O que não dá XP, e por quê

- **Só paga o que deu resultado.** O gancho fica no fim da ação: prato entregue e aprovado, compra paga, obra concluída.
- **Queda no dia.** Cada atividade tem um tanto por dia que vale inteiro (`cheio`); depois vale 40% e depois 10%. Nunca zera e
  volta no dia seguinte. Quem gosta de limpar continua ganhando, mas varrer sem parar rende uns 13 XP por minuto; o jogo normal rende uns 150.
- **Único.** Receita, setor, conquista, terreno, lugar da cidade: uma vez por alvo, pra sempre, guardado no save.
- **Obra paga pelo maior valor que a casa já teve.** Vender e comprar de volta, desfazer ou cancelar não rende. Obra enorme
  paga até um limite por dia (400 + 100 × nível) e o resto entra nos dias seguintes.
- **Demitir e contratar de novo** vale 15, porque só o maior tamanho da equipe paga inteiro.
- **Nota muito baixa** (menos de 1,5) não dá XP. Também não tira: XP nunca desce.

## A curva

XP total pra chegar em cada nível: perto de 300 × (nível − 1)^2,27.

| Nível | XP | Nível | XP | Nível | XP |
|---|---|---|---|---|---|
| 2 | 300 | 10 | 44.000 | 18 | 186.000 |
| 3 | 1.450 | 11 | 56.000 | 19 | 212.000 |
| 4 | 3.600 | 12 | 69.500 | 20 | 240.000 |
| 5 | 7.000 | 13 | 84.500 | 21 | 269.000 |
| 6 | 11.600 | 14 | 101.000 | 22 | 301.000 |
| 7 | 17.500 | 15 | 120.000 | 23 | 335.000 |
| 8 | 25.000 | 16 | 140.000 | 24 | 370.000 |
| 9 | 33.500 | 17 | 162.000 | 25 | 408.000 |

### Quanto tempo leva (simulado)

`tests/simular_progressao.gd` joga carreiras inteiras no motor de verdade, com os tempos do jogo por tarefa.

| Jeito de jogar | 2 | 5 | 8 | 10 | 12 | 15 | 20 | 25 | XP/min |
|---|---|---|---|---|---|---|---|---|---|
| Misto | 0,2 h | 1,9 h | 4,6 h | 6,2 h | 8,9 h | 14 h | 28 h | 46 h | 147 |
| Cozinha | 0,2 h | 1,3 h | 3,5 h | 4,9 h | 7,1 h | 12 h | 22 h | 37 h | 186 |
| Limpeza | 0,4 h | 2,2 h | 4,8 h | 6,4 h | 9,2 h | 15 h | 28 h | 47 h | 145 |
| Administração | 0,3 h | 2,2 h | 5,0 h | 7,9 h | 12 h | 19 h | 38 h | mais de 60 h | 105 |
| Construção e decoração | 0,3 h | 2,3 h | 4,7 h | 7,1 h | 10 h | 17 h | 33 h | 55 h | 124 |
| Exploração | 0,3 h | 2,1 h | 5,8 h | 8,6 h | 12 h | 19 h | 37 h | mais de 60 h | 112 |
| Loja de esportes, misto | 0,3 h | 1,5 h | 3,7 h | 7,8 h | 8,6 h | 14 h | 26 h | 45 h | 153 |
| Correios, misto | 0,3 h | 1,6 h | 3,4 h | 5,7 h | 8,5 h | 14 h | 26 h | 45 h | 152 |

Na 0.10.0 o misto levava 101 h. O Diego achou demais, e a 0.10.1 cortou o total de XP pela metade (845.000 → 408.000) e as metas junto:
sem isso, os 200 dias bons do nível 25 segurariam a subida.

Quem abre a loja e não faz nada para no nível 4: sem as metas, não passa do marco do 5. Quem só administra sobe mais devagar por
hora, mas o dia dele é curto e a equipe trabalha sozinha. Com 20 h de jogo, os perfis de lanchonete estão entre o nível 15 e o 19.

Repetir uma coisa só, 10 minutos por dia, rende de 3 a 14 XP por minuto (varrer 13, louça 14, comprar caixa 12). Só missões, 78.

O Gas Station Simulator serviu só de inspiração de ritmo: subir devagar, com cada nível pedindo mais. Nenhum número ou fórmula
dele foi usado.

## Metas dos marcos

Em nove níveis o XP sozinho não basta. Cada marco pede só uma parte da lista, pra cada um cumprir do seu jeito. Os outros
níveis pedem só XP. Enquanto a meta não sai, o XP continua entrando e, quando sai, sobe na hora.

| Nível | Precisa | Metas (lanchonete) |
|---|---|---|
| 5 | 3 de 4 | 50 clientes, 6 pratos diferentes, 20 limpezas, 1 pessoa na equipe |
| 8 | 3 de 4 | 120 clientes, 8 pratos, 5 dias com nota 4+, 3 na equipe |
| 10 | 3 de 4 | meta do dia 10 vezes, 3 equipamentos, 1 ampliação, 1 funcionário no nível 3 |
| 12 | 3 de 5 | 12 dias limpos, 3 estrelas de charme, 2 cursos, 4 missões, 350 clientes |
| 15 | 4 de 6 | 700 clientes, 16 pratos, 28 dias bons, 5 na equipe, 2 ampliações, 70 pratos perfeitos |
| 18 | 4 de 6 | 45 metas do dia, 5 cursos, 3 veteranos, loja de R$ 15 mil, 8 missões, 35 dias limpos |
| 20 | 4 de 6 | 1.400 clientes, 22 pratos, charme 4, 55 dias bons, 7 na equipe, 180 perfeitos |
| 22 | 3 de 5 | 4 veteranos, 7 cursos, 60 dias limpos, loja de R$ 22 mil, 12 missões |
| 25 | 5 de 7 | 2.500 clientes, 100 dias bons, 90 dias limpos, 5 veteranos, 100 metas, charme 4,5, loja de R$ 30 mil |

Nos marcos 5, 8, 10, 15 e 20 as lojas de prateleira trocam pratos por produtos vendidos e setores; os Correios, por
encomendas e serviços. O teste confere, ramo por ramo, que toda meta cabe no que já abriu no nível anterior.

## Recompensas

- **Todo nível** abre alguma coisa que se usa, em todo ramo. Na 0.10 quase tudo abria até o 10; na 0.11.0 os desbloqueios foram
  espalhados do 1 ao 25, numa tabela que o Diego aprovou (ver "Quem abre onde").
- **Vantagem da casa** em 19 níveis: um pouco mais de gorjeta, paciência, movimento, estoque, ou menos em compra e luz.
- **Especialidade** nos níveis 5, 10, 15, 20 e 25: uma de três, com efeito maior. A primeira é grátis; trocar custa.
- **Títulos:** Ponto novo, Querido do bairro (5), Referência da região (10), Destaque da cidade (15), Grande marca (20) e
  Lenda do império (25).

### Quem abre onde

| Nível | Lanchonete | Empresa |
|---|---|---|
| 1 a 5 | o básico da chapa, bebida, fritadeira, primeiros móveis | cargos do salão, varanda (4), 1 filial (5) |
| 6 a 9 | Estação do Chef (6), doces (8) | porão (6), vigia, separador e carteiro (6), estoquista (8), especialista (9), 3 filiais (9) |
| 10 a 14 | frituras do mundo (10), discos (12), massas (14) | terraço e 3º andar (10), supervisor (11), 6 filiais (13) |
| 15 a 18 | sushi (16), wok (18) | cobertura e 4º andar (16), transportadora (18), 8 filiais (16) |
| 19 a 25 | temas de móvel, chapéu dourado e coroa | 12 filiais (19), diretoria (20), 20 filiais (22), Imperial e 30 filiais (25) |

As lojas de prateleira e os Correios têm a sua ordem de setores, fornecedores, móveis e ampliações, sempre no nível **da própria
loja**. A fonte é uma só, `fontes_dados/niveis.py`; os geradores de cada ramo leem dela.

- **Save antigo não perde nada.** `data/niveis_antigos.json` guarda os níveis de antes, e `Progressao.guardar_antes` anota até onde
  cada save já tinha ido. Toda conferência passa por `Progressao.nivel_pedido`.
- **Dá pra ver tudo antes.** A aba Recompensas mostra o que abre no ramo em que você está.


| Porte novo | Lucro por dia simulado | O maior de antes |
|---|---|---|
| Imperial | R$ 645 | Palacete, R$ 619 |
| Torre Tech | R$ 986 | Mega Tech, R$ 732 |
| Torre Geek | R$ 759 | Megaloja geek, R$ 638 |
| Magazine | R$ 1.078 | Casa de moda, R$ 1.002 |

## XP, nível, reputação e nível de reputação

São quatro coisas separadas. A reputação vem das notas dos clientes, sobe e desce, e mexe no movimento. O nível de reputação
(de Desconhecida a Lendária) é só a leitura dela. O XP só soma, e o nível só sobe. Nenhuma das duas contas lê a outra: o
teste sobe e derruba cada uma e confere que a outra não se mexe.

## Filiais e ramos

- **Da casa:** XP, nível, metas, histórico, vantagens, especialidades, ampliação. A filial nova começa no nível 1, com 0 XP.
- **Da empresa:** o que ela aprendeu fica aberto pelo melhor nível entre as casas (`Progressao.nivel_rede`): sistemas,
  terrenos, cargos, receitas. Uma filial não trava o que o jogador já tinha.
- **Catálogo:** loja de prateleira abre com os produtos do nível em que o ramo começa, e prédio grande com os do nível que ele
  pede. Sem isso as prateleiras de uma Mega Tech nova nasciam vazias.
- **Sem o jogador,** a equipe rende XP pra casa dela (6 por cliente, contra até 25 do cliente que o jogador atende), e a conta entra no fim do dia.

## Saves antigos

O XP era um só, da empresa. Ao abrir um save antigo (`Progressao.trazer_antigo`):

- a matriz fica no **mesmo nível**, com a mesma parte da barra, na tabela nova;
- clientes, metas e pratos já feitos contam pras metas; receitas e móveis antigos não pagam de novo;
- cada filial ganha um nível pelo que já atendeu;
- nada que estava aberto fecha (`extras.legado` e `progresso.piso`).

Quem estava no 15, o máximo antigo, continua no 15, com dez níveis novos pela frente.

## Pra mexer

- **Atividade nova:** uma linha em `atividades`, o nome em `evo_a_<id>` nos três idiomas e `Progressao.ganhar("<id>")` no
  ponto em que ela **deu certo**. O teste acusa atividade sem ficha e ficha sem gancho.
- **Meta nova:** o tipo em `Progressao.valor_da_meta` (ou `Progressao.contar("<tipo>")`) e o texto `evo_m_<tipo>`.
- **Mudou número:** rode a simulação e o teste.

## Limites conhecidos

- Quem só administra ganha por minuto pouco mais da metade de quem só cozinha.
- Os tempos vêm da simulação, não de gente jogando. Vale conferir o ritmo com o jogador de verdade.
- "Limpezas" e os dias bons e limpos de um save antigo são estimados pelo que ele tinha (louça lavada, dias e metas batidas).
- Os bônus de nível são pequenos de propósito, pra a filial nova não parecer quebrada do lado da matriz.
