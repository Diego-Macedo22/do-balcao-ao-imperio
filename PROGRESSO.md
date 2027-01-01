# Progresso: Simulator Universe

Última atualização: 01/01/2027, versão 0.21.0 ("Mais motivos para jogar cada empreendimento": provador de cosplay, consultoria de moda, costura, joalheria, esterilização, cabine UV/LED, escalda-pés, oficina de robôs, campeonatos geek, mais encomendas grandes). Antes dela, 0.20.0 (roupa com o material de cada peça, manicure e pedicure novas, encomendas grandes com caminhão que se dirige, negociação, perfil de desempenho). Antes dela, 0.19.2 (cabeleireiro em 3D, com cabelo de fios, e fim do chapéu de chef fora da cozinha). Antes dela, 0.19.1 (animação da moto, dos bichos e das portas). Antes dela, 0.19.0 ("Visual e desempenho": biblioteca de matéria, teto e luz por negócio, rua, movimento com peso, menos CPU). Antes dela, 0.18.0 ("Major Update 1": estações de serviço, salão de beleza, Correios com esteiras, quiosque completo, Seu Bigode de volta, areia, mar, desempenho e carregamento). Tudo em `main`. Este arquivo é o ponto de retomada: quem continuar começa por aqui.

Legenda: **I** implementado, **T** passou em teste automático, **V** visto rodando (vídeo ou foto do jogo). Só o primeiro dia foi visto num celular de verdade, na 0.10.1 (ver "Problemas conhecidos").

## Como ver as novidades

Menu → **Demo & Testes** → escolha o negócio (ou "Rede completa"). Dentro da loja, botão **Mods**:

| Quero ver | Onde |
|---|---|
| Quiosque e pesca | Nível 4 no Império → compre o ponto na praia (computador ou placa) |
| Deck e ala do bar do quiosque | Demo & Testes → Quiosque → computador → Móveis → Reforma |
| Qualquer serviço ou minijogo da bancada e das estações | Mods → Minijogos |
| Salão de beleza | Demo & Testes → Salão |
| Pedido de cosplay ou de moda à escolha | Mods → Minijogos → Escolher pedido do provador |
| Oficina de robôs | Demo & Testes → Tecnologia → computador → Móveis → Oficina de robôs |
| Campeonato geek | Demo & Testes → Geek → Mods → Eventos → Campeonato agora |
| Areia e mar por qualidade | Opções → Gráficos, olhando pro mar |
| Queima de fogos | 31/12 e 1/1 no relógio do aparelho, ou dia 15 do jogo, depois das 19h |
| Cada etapa da pizza | Mods → Minijogos (dentro do restaurante) |
| Freguês com conserto ou usado pra vender | Mods → Pessoas → Cliente da bancada |
| Missão, evento, figurinha | Mods → Missões e eventos |
| Outro ramo, filial, dinheiro, nível | Mods → Negócios, Economia, Progressão |
| Ladrão, Bigode, fiado, casa, correio, embalagem, rede | Mods → a categoria de cada um |
| Grupo esperando mesa, freguês VIP | Mods → Pessoas |
| Fachada e marca | Computador → Minha Rede → Fachada e marca |
| Começo da carreira | Menu → Novo jogo |

O Demo & Testes grava em `user://laboratorio.json`, nunca no arquivo da carreira. Os comandos do Mod Menu conferem `Laboratorio.ativo()` na hora de executar, não só na hora de mostrar o botão.

## Mais motivos para jogar cada negócio (0.21.0)

| O quê | Estado | Onde |
|---|---|---|
| Provador de cosplay: 57 personagens originais descritos por pistas; o cliente de verdade veste até dez peças | I T V | `ESTILO.md`, `src/estilo/` |
| Consultoria de moda: 57 ocasiões e 12 fregueses fixos com gosto próprio; acervo de 219 peças em 14 coleções | I T V | `ESTILO.md`, `src/estilo/` |
| Costura: molde e corte, máquina com pedal, botão, zíper, remendo, ajuste no corpo | I T V | `OFICIOS.md`, `src/oficina/mini/` |
| Joalheria: seis exames, laudo, pechincha, polir e revender | I T V | `OFICIOS.md`, `src/oficina/joias.gd` |
| Negociação também na compra: seis jeitos de gente, argumentos e última palavra | I T V | `OFICIOS.md`, `src/oficina/pechincha_usado.gd` |
| Campeonatos geek: sete encontros com mesas, chave, público, desfile e pódio dentro da loja | I T V | `OFICIOS.md`, `src/encontro/` |
| Salão: esterilização com autoclave, cabine UV/LED (30, 60, 99 s), escalda-pés, lixadeira, alongamento em gel, polygel e fibra | I T V | `SALAO.md` |
| Oficina de robôs: 43 peças, montagem, cinco provas, venda, liga e clube secreto | I T V | `ROBOTICA.md`, `src/robotica/` |
| Correios: dezesseis encomendas grandes (eram sete), com escoar, travar, filme e vácuo | I T V | `NEGOCIOS_NOVOS.md` |

**Nada disto foi visto num celular.**

## Roupa, unhas, caminhão e desempenho (0.20.0)

| O quê | Estado | Onde |
|---|---|---|
| Roupa com o material de cada item: pano com trama, dobra e costura, jeans, lã, malha, couro, borracha, metal; pele fica pele | I T V | `ROUPAS.md`, `src/core/roupa.gd` |
| Manicure e pedicure: uma unha por vez, com a mão e o pé chibi do Duet; 8 serviços, 5 formatos, 14 cores, francesinha, enfeites, gel e cabine | I T V | `SALAO.md`, `src/oficina/salao/palco_unhas.gd` |
| Correios: sete encomendas grandes, desmontar, proteger, cintar, engradar, carregar, dirigir o caminhão e montar na casa | I T V | `NEGOCIOS_NOVOS.md`, `src/correios/`, `src/carga/` |
| Pedido grande nos outros negócios, com o mesmo caminhão, e negociação com contraproposta | I T V | `src/carga/frete.gd`, `src/core/negociacao.gd` |
| Perfil de desempenho e a queda no quiosque | I T | `DESEMPENHO.md`, `tests/perfil.gd` |
| Ninguém repetido na rua nem dentro da loja; inox e pintura de carro com cara do que são; piloto sem avental | I V | `povo.gd`, `fregueses.gd`, `materia.gdshaderinc` |
| Trailer gravado do próprio jogo | V | `tests/trailer.gd` |

**Nada disto foi visto num celular.** O que tinha ficado pra depois (cosplay, costura, joalheria, robótica) entrou na 0.21.0.

## Cabeleireiro em 3D (0.19.2)
| O quê | Estado |
|---|---|
| Cabeleireiro: freguês de verdade na cadeira que gira, 11 ferramentas em qualquer ordem, tutorial que some com a prática (`palco_cabelo.gd`) | I T V |
| Cabelo com fios, volume e balanço: liso, ondas, cachos, crespo e trancinhas (`fios.gdshader`); versão simples no gráfico Baixo | I T V |
| 37 cortes × 5 texturas, femininos e masculinos; máquina com 5 pentes, 3 degradês e pezinho | I T V |
| 17 serviços de cabelo; satisfação vira nota, gorjeta e reputação; antes e depois no fim | I T V |
| Chapéu de cozinheiro só em ramo de comida: Dona Ivete, equipe do salão, estátua, ajuda (`teste_chapeus`) | I T V |
| Consertado: a tinta em quem tem cabelo preto estragava os olhos na primeira piscada (`Cara.trocar_cabeca`) | I T |

Os minijogos antigos de cabelo (corte, modelar, lavar, trança, babyliss, prender) saíram. Detalhes: `SALAO.md`. Ver em Demo & Testes → Salão.
**Nada disto foi visto num celular.**

## Moto, bichos e portas (0.19.1)

| Quem | O que mudou | Onde |
|---|---|---|
| Moto do jogador | freando a frente mergulha, no gás a traseira senta; motor treme parado; luz de freio; fumaça no escapamento e poeira na freada forte (fora da Baixa); o descanso dobra e desdobra; a perna do piloto desce quando para, e ele olha pra dentro da curva | `suspensao_moto.gd`, `moto_jogador.gd` (`_dar_vida`), `pose_piloto.gd` |
| Motoboy | sai da vaga e volta numa curva só, virando e deitando a moto (antes ia de lado) | `motoboy.gd` |
| Cachorro e gato | passo, trote e galope de verdade, pata que sai do chão, arranque com peso, curva deitada, respiração, rabo em onda, olhar em volta | `multidao.gdshader`, `bicho.gd` |
| Gato | **malha nova em pé**: a antiga já nascia sentada e escorregava pela rua | `fontes_blender/vida/gato.py` |
| Vira-lata da loja e gato da missão | os mesmos bichos da rua, com as mesmas animações | `bicho_vivo.gd` |
| Portas de dentro | mola por tipo: vai-e-vem balança até parar, a de girar fecha no braço e encosta no batente, a de correr freia no fim, a segunda folha atrasa um tiquinho | `porta_parede.gd` |
| Porta de aço | a pancada no chão sobe pelas lâminas | `porta.gd` |

Conferido: bateria 2457/2457, Dia 0 nas três câmeras, `teste_animacao` 46/46 e as outras suítes. `teste_filial_viva` (parte "restaurante": às vezes a filial abre com o relógio parado, 5 de 6 rodadas), `teste_patio` e `teste_primeiro_dia` oscilam **igual na 0.19.0**, rodadas lado a lado; a da filial merece ser investigada.

Conferir: `teste_animacao` (as contas) e `prints_animacao` (as tiras de quadros). Ficaram de fora: as portas do Bigode e a geladeira.

## Visual e desempenho (0.19.0)

Pedido do Diego de 01/01. Só qualidade do que existe: nenhum negócio nem mecânica nova. **Não foi visto num iPhone nem Android de verdade.**

| Frente | Estado | O que entrou | Onde |
|---|---|---|---|
| Gargalos | feito | menos CPU por quadro e menos engasgo ao chegar pedido | `DESEMPENHO.md` |
| Identidade | feito | teto, roda-teto, lâmpada e enfeite próprios de cada negócio | `src/loja/forro.gd` |
| Materiais | feito | biblioteca de matéria em móvel, piso, parede, vidro, rua, árvore e palha | `src/core/materia.gd` |
| Luz e sombra | feito | canto escuro pela planta, SSAO, piso que devolve a lâmpada, mais contraste dentro | `src/loja/casca.gdshader` |
| LOD, HLOD, culling | revisto | já existia e está bom; nada a trocar | `src/loja/cidade.gd` |
| Movimento | parcial | jogador e freguês com peso, vento nas árvores; moto, bichos e portas entraram na 0.19.1 | `jogador.gd`, `folhagem.gdshader` |
| Modelos | parcial | tetos e enfeites novos; os móveis ganharam matéria, não malha nova | — |
| Atmosfera | parcial | folhas na cidade e areia na praia, Alta e Máxima | `src/loja/ar.gd` |

Falta: FPS no iPhone do Diego; parede dos prédios vistos de perto (a textura do atlas é pequena e borra); malhas novas pros móveis mais simples.

Conferido: bateria 2457/2457, Dia 0 nas três câmeras 74/74, as outras 55 suítes sem falha, e a versão exportada aberta no Chromium (WebGL 2, loja geek, Alta). O APK foi assinado e conferido, mas **não foi instalado em aparelho nenhum**.

Provas que **já oscilavam na 0.18.0** e seguem oscilando: `teste_primeiro_dia` (o robô não fecha o dia 1 a tempo) e, às vezes, `teste_patio` e `teste_conversas` (sorteio).

## Major Update 1 (0.18.0)

Pedido do Diego de 31/12. Conferido no computador, no navegador (Chromium, placa por software) e por robôs que jogam. **Nada desta
versão foi visto num iPhone ou Android de verdade ainda.**

| Frente | O que entrou | Onde ler |
|---|---|---|
| Vassoura no celular | o toque não trava mais depois da vassourada; tombo de desenho animado pra freguês, equipe, bicho, móvel e trânsito, e tudo volta pro lugar | `src/arremesso/tombo.gd`, `teste_tombo` |
| Desempenho, sombras, carregamento | orçamento de pixels por qualidade no celular, reflexo do céu e sombras estáveis, modelos prontos na exportação, download em pedaços guardados | `DESEMPENHO.md` |
| Areia e mar | uma aparência por qualidade, da lisa à com ondas, pegadas e luz no fundo; o mar segue a cor do céu | `src/loja/praia.gd` |
| Estações de serviço | 16 equipamentos, 44 serviços, 10 minijogos, 12 dias especiais e setor em alta em tecnologia, esportes, roupas e geek | `ESTACOES.md` |
| Salão de beleza | ramo novo: 11 estações, 20 serviços, 4 minijogos só dele | `SALAO.md` |
| Correios | esteiras que se ligam na Obra, mesa de triagem, etiqueta errada, enchimento, carga da van, devoluções, encomendas especiais e rastreio | `CORREIOS.md` |
| Quiosque | sujeira de dentro separada do lixo da areia (catar e arremessar), copos e pia, drinks com e sem álcool, 4 petiscos, covo, garçom e bartender | `QUIOSQUE.md`, `BEBIDAS.md` |
| Seu Bigode | volta quase todo dia, em qualquer ramo, com pontas, trapaças, golpes de três dias e reações do jogador | `SISTEMAS_VIVOS.md` |
| Ícones | os que faltavam, fotografados dos modelos do jogo e com o contorno da família da Marin | `fontes_dados/adesivos.py` |
| Surpresa | queima de fogos sobre o mar na virada do ano de verdade e a cada 15 dias do jogo | `src/vida/queima_fogos.gd` |

### Estado de cada negócio

| Negócio | Completo | Ainda raso ou faltando |
|---|---|---|
| Restaurante | o mais fundo de todos; nada novo nesta versão além do Bigode | cardápio de combos promocionais; receitas do cliente |
| Quiosque | do estoque ao freguês na areia, bar, pesca, limpeza, equipe | cozinha maior, segundo ponto de praia, pesca em rio |
| Correios | recebe, tria, embala, despacha, devolve, rastreia; esteiras e desviador | leitor automático de etiqueta e rotas com mais de uma van por vez |
| Tecnologia | 5 estações, 14 serviços novos (diagnóstico, limpeza, montagem, micro conserto, teste de desempenho), usados | peças avulsas como estoque do conserto |
| Esportes | 4 estações, modalidade da vez, liga | aluguel de equipamento; quadra de teste |
| Roupas e luxo | 5 estações, looks, costura, estampa, vitrine da semana | encomenda sob medida com prova no freguês |
| Geek | 6 estações, campeonato, pintura, cartas, fregueses fantasiados nos dias especiais | concurso de cosplay com votação e desfile |
| Salão | 11 estações e 20 serviços, agenda com hora marcada, cabelo muda de cor de verdade | corte e penteado não aparecem no boneco |

### Decisões desta versão

- **Uma estação é um móvel.** Nada de sistema paralelo: compra, entrega, Obra, venda, save e nível são os de sempre. Ramo novo ganha estação só com dados.
- **Um motor de minijogo por gesto, não por serviço.** O mesmo `pintar` faz unha, miniatura e capacete; o que muda é a cena, a ferramenta e a regra de acerto.
- **O especialista contratado atende as estações**, com nota pior que a de um bom jogador.
- **Álcool:** fictício, com opção de desligar e par sem álcool de cada drink. Requisitos de loja em `FUTURO.md`; nada de coleta de documento nem verificação de idade improvisada.
- **Tatuagem, piercing e estética** são faz de conta em boneco, sem agulha, sangue ou instrução.
- **Consequência do Bigode com teto** (25% no movimento) e nunca em dinheiro direto.

### Problemas conhecidos desta versão

- **FPS no iPhone 15 não foi medido depois das mudanças.** Roteiro de medida em `DESEMPENHO.md`.
- A abertura no navegador ainda gasta a maior parte do tempo compilando shader.
- O site de testes sai com o álcool ligado. Pra divulgar, exportar com o recurso `sem_alcool` (`FUTURO.md`); essa exportação ainda não foi testada.
- O APK do GitHub continua parado por falta do segredo da chave (ver "Problemas conhecidos", abaixo).
- Os preços das estações e do salão saíram de conta e de simulação, não de uma carreira longa jogada por gente.
- Os ícones novos são provisórios até a Marin redesenhar.

### Próximas prioridades

1. Diego: medir o quiosque no iPhone nas quatro qualidades e contar o que ainda engasga.
2. Acertar o que ele relatar de toque nos minijogos novos (foram feitos pro dedo, mas testados com ponteiro).
3. Equilíbrio: jogar cada ramo do nível 1 ao 10 com as estações e rever preços.
4. O que ficou "raso ou faltando" na tabela acima, começando pela encomenda de roupa sob medida.
5. Segredo da chave do APK, quando ele quiser voltar ao Android.

## O que existe agora

| Sistema | I | T | V | Onde |
|---|---|---|---|---|
| XP, 25 níveis, metas, vantagens e especialidades por loja | x | x | x | `src/core/progressao.gd`, `PROGRESSAO_XP.md` |
| Correios, o sexto ramo | x | x | x | `src/correios/` |
| Drive-thru | x | x | x | `src/loja/drive_thru.gd`, `fontes_dados/drive_thru.py` |
| Arremesso, vassoura e taco | x | x | x | `src/arremesso/` |
| Ladrões, vigia, câmera, alarme, cofre; Seu Bigode em pessoa | x | x | x | `src/seguranca/` |
| Fiado, apelidos, amizade, boatos | x | x | x | `src/bairro/` |
| Conversas com escolha no balcão, cafezinho, satisfação a quem espera | x | x | x | `src/bairro/conversas.gd`, `fontes_dados/conversas.py` |
| Turmas de 2 ou 3 | x | x | x | `src/cliente/turma.gd` |
| Grupos de até 8 que esperam você levar à mesa; mesa e fregueses VIP | x | x | x | `src/cliente/recepcao.gd`, `grupo_mesa.gd`, `fontes_dados/grupos.py` |
| Lousa de amanhã, preço que a reputação sustenta, fim do dia explicado | x | x | x | `src/core/lousa.gd`, `src/ui/tela_balanco.gd` |
| Cópia de segurança do save | x | x |  | `src/core/jogo.gd` |
| Bebidas, copos e drinks sem álcool | x | x | x | `src/bebidas/`, `BEBIDAS.md` |
| Especial do Dia, duplos, triplos e ovo | x | x | x | `src/ramos/lanchonete/especial_da_casa.gd`, `src/loja/quadro_especial.gd` |
| Quiosque de Maravela, o sétimo ramo | x | x | x | `src/quiosque/`, `QUIOSQUE.md` |
| Pesca, caixa de gelo e limpeza do peixe | x | x | x | `src/pesca/`, `fontes_dados/pesca.py` |
| Casa do personagem: quatro moradias | x | x | x | `src/casa/` |
| Pra viagem, pizza P, M e G, caixas | x | x | x | `src/embalagem/` |
| Varal, a rede do bairro | x | x | x | `src/social/` |
| Cinco ramos: restaurante, esportes, tecnologia, geek, roupas com setor de luxo | x | x | x | `src/negocios/`, `data/negocios.json`, `data/varejo/` |
| Bancada de serviço: encomendas, consertos, usados com pechincha, prática por serviço | x | x | x | `src/oficina/`, `data/servicos/` |
| Doze motores de minijogo, 40 serviços | x | x | x | `src/oficina/mini/`, matriz em `MINIJOGOS.md` |
| Dobra com técnica por peça (camiseta, short, calça, cueca, calcinha, camisa social, vestido, casaco) | x | x | x | `mini_dobra.gd` |
| Pizza na mão: abrir, molho, queijo, pá, forno, corte, suporte | x | x | x | `src/minijogos/`, `src/ramos/pizzaria/` |
| Começo da carreira: Mina ou Marco, cores, nome, ramo, fachada, preparo | x | x | x | `src/ui/tela_inicio.gd` |
| Primeiro dia com a família: aulas jogadas, erros que ensinam, visitas nos dias seguintes | x | x | x | `src/ui/professor.gd`, `src/core/escola.gd`, `PRIMEIRO_DIA.md` |
| Ritmo que segue a prática; Relaxado, Normal, Desafiador | x | x | x | `src/core/ritmo.gd`, bloco `ritmo` do `config.json` |
| Fachadas: letreiro, cores, marca, enfeite, dia e noite; troca depois | x | x | x | `src/loja/fachada.gd`, `identidade.gd` |
| Mundo vivo: 39 missões, 8 eventos, desafios do dia e da semana, 20 figurinhas | x | x | x | `src/mundo/`, `data/missoes.json` |
| Carregamento real por etapas, com foto do ramo e dicas | x | x | x | `src/ui/carregamento.gd`, `assets/ui/carga/` |
| Mapa: minimapa, mapa grande com zoom, 12 bairros, 52 ruas, lugares e rota até a porta | x | x | x | `src/mapa/`, `MAPA.md` |
| Demo & Testes com Mod Menu e save separado | x | x | x | `src/laboratorio/` |
| Um cofre só, empréstimo simples, parcelas sem multa | x | x | x | `src/core/banco.gd` |

## Auditoria: as sete listas

**1. Já funcionava e ficou como estava:** 52 pratos do mundo e Estação do Chef, chapa e montagem, equipe com ficha e turnos, modo Obra com aulas, filiais ao vivo, moto e cidade, campeonato de esportes, três idiomas, acessibilidade.

**2. Tinha problema e foi consertado**
- Comprar terreno, abrir filial e entrar no jogo congelavam: o maior quadro da abertura caiu de 1380 para 249 ms e o da viagem de 742 a 975 para 329 ms (medido neste computador, sem placa de vídeo).
- Texturas novas de parede e loja estavam sem compressão: até 359 MB de memória de vídeo viraram cerca de 60 MB.
- Botão escondido engolia o corte da pizza; pizza cortada em 4 às vezes não contava.
- Prédio do Bigode ia pro lugar errado nas filiais; placa de rua não trocava de idioma.
- Sons chamados pelo código que não existiam.
- Num aparelho lento a caixa do caminhão era jogada longe da loja e podia cair pra fora do mundo. Agora sai sempre do mesmo ponto, e volta pra calçada se cair.
- Botão Mods, cartão de missão e texto da ação não se cobrem mais.

**3. Estava pela metade e foi completado:** varejo só vendia (ganhou bancada), pizza pequena e sem transferência, demo espalhada em vários botões.

**4. Branch `practical-ptolemy`:** tudo o que valia entrou na 0.12.0. Ficou de fora, de propósito: a chapa v3 (a da `main` é mais nova e tem as partes separadas que o jogo pinta), os retratos prontos (aqui o rosto é fotografado do próprio modelo) e os relatórios de `next_level/`, escritos pra um jogo que mudou muito; continuam na branch.

**5. Oportunidades:** papelaria, bicicletaria, pet shop e ótica reaproveitam os motores que já existem (`MINIJOGOS.md`).

**6. Desempenho e tela:** ver "Problemas conhecidos".

**7. Dependências:** ramo novo = `data/negocios.json` + `data/varejo/<ramo>.json` + `data/servicos/<ramo>.json` + planta em `data/layouts/`. `"em_obras": true` esconde um ramo inacabado. Minijogo novo herda `MiniOficina`.

## Decisões técnicas

- **O tutorial é a cozinha de verdade.** O passo sai do estado da loja (`GuiaPedido`), não de uma lista. Quem faz fora de ordem ou erra continua sendo guiado.
- **Prática vale mais que calendário.** A dificuldade usa `Ritmo.experiencia()`; mecânica nova entra pela visita que a ensina (`data/familia.json`).
- **Dia maior sem mais pedidos.** Tudo o que chega por relógio multiplica por `Ritmo.esticar()`. Intervalo novo que dependa do dia deve fazer o mesmo.
- **Menos burocracia.** Antes: caixa por loja, conta da empresa, transferência, repasse, score, multa, nome sujo, tomada de terreno, investimento. Agora: `Jogo.dinheiro` paga e recebe por todas as lojas. Uma linha de empréstimo com o total escrito antes de assinar. Faltou dinheiro: a parcela fica pra amanhã. Aluguel e luz viraram "Contas da casa". Save antigo junta tudo sozinho (`Banco.juntar_caixas`). IPTU e CNPJ nunca existiram no jogo e não vão existir.
- **Dificuldade cresce com prática, não com espera:** minijogo de quem já tem estrelas fica mais esperto, nunca mais comprido, e paga mais.
- **Listas que rolam com o dedo em qualquer lugar.** O autoload `Rolagem` (`src/core/rolagem.gd`) faz botão, cartão e ficha dentro de qualquer `ScrollContainer` passarem o toque adiante; tela nova não precisa fazer nada. A folga entre tocar e arrastar é `gui/common/default_scroll_deadzone` (14 px). Controle que precisa do arrasto pra si usa o meta `arrasto_proprio`.
- **Sem marca real:** todas as marcas, personagens e jogos nas prateleiras são inventados.
- **Textos novos** em `data/textos/<modulo>_{ptbr,en,es}.json`.

## Testes

`tests/rodar.sh 8` roda a suíte grande. Os sistemas novos têm o seu: `teste_oficina`, `teste_tecnologia`, `teste_geek_roupas`, `teste_mundo_vivo`, `teste_inicio`, `teste_pizza`, `teste_laboratorio`, `teste_imperio`, `teste_filial_viva`, `teste_varejo`, `teste_rolagem` (arrasta em cima de tudo que há nas listas). `teste_laboratorio` e `teste_mundo_vivo -- viagem` rodam **sem** `--fixed-fps` (o carregamento é em tempo real). Resultados da última rodada no fim deste arquivo.

Vídeos: `tests/video_universo.tscn -- <parte>`, sete partes, jogadas por um robô com mouse e teclado.

## Problemas conhecidos

- **O APK ainda não sai do GitHub:** falta o segredo `ANDROID_DEBUG_KEYSTORE_BASE64` no repositório (Settings → Secrets and variables → Actions), e o workflow para em "Conferir a chave" desde a primeira rodada (28/12). Com o segredo criado, basta disparar o workflow **APK de teste** em Actions → Run workflow, na `main`.
- **Encostão raro de carros** (rotatória e pátio cheio): apareceu uma vez em cinco rodadas de `teste_vida` e uma em três de `teste_patio`, na 0.17.0. O trânsito é sorteado e o código dele não mudou nesta versão; falta guardar a semente da rodada pra reproduzir. Não trava ninguém.

- **Primeiro dia num Redmi Note 12, Gráficos Baixa, versão 0.10.1** (duas pessoas que nunca tinham jogado; folha completa no `COMUNICACAO.md`, Duet, 28/12): 15 a 31 FPS (o perfil Baixa limita a 30), mínimo de 9 no Dia 0, sem esquentar. O Dia 0 desenha pouco (51 a 119 chamadas por quadro), então a queda parece engasgo de momento, ainda sem causa confirmada. Travaram no interruptor e no que limpa cada sujeira do Dia 0, na mesa de montagem, chapa, fogão e louça, e acharam o fim do dia abrupto. Os quatro pontos foram tratados na 0.12.2 (abaixo), mas **falta repetir no celular**: da 0.11.0 em diante nada foi visto num. A loja cheia desenha de 270 a 410 chamadas por quadro sem contar a cidade.
- O ritmo dos 25 níveis veio de simulação. Falta ver com gente jogando.
- As aulas foram testadas por um robô, nunca por alguém que não conhece o jogo. É o teste que mais falta: ver uma pessoa jogar o primeiro dia sem ajuda.
- Só a cozinha tem professor. As lojas de prateleira seguem com o tutorial de cartões, já no dia mais longo.
- O APK tem uns 280 MB. A maior parte são texturas.
- **Queda rara no áudio, defeito do Godot 4.8** ([#124217](https://github.com/godotengine/godot/issues/124217), aberto em 27/12/2026). O motor apaga os dados de volume antigos de um som dois quadros depois da troca, sem conferir se a thread de áudio ainda está lendo. Caiu uma vez, no `teste_primeiro_dia` com quatro testes disputando o processador, e foi reproduzido num projeto mínimo, sem código nosso, segurando a thread de áudio com um depurador. No celular, a 60 quadros por segundo, a chance é muito pequena.
  - Como reconhecer: `The caller thread can't call the function propagate_notification()` seguido de `Program crashed with signal 11`. A primeira linha é só efeito da queda e aparece em qualquer queda fora da thread principal; o que confirma é a pilha, com `+539cb88`, `+4462360` e `+4465b55` no Godot 4.8 oficial de Linux.
  - O que fazer: com essa pilha, repetir o teste. Qualquer outra queda precisa ser investigada. Quando o Godot corrigir, atualizar o motor e gerar outro APK.
- O interior da loja de roupas é verde e latão, e a fachada padrão é rosé.

## Mudou na 0.11.0

- **Desbloqueios redistribuídos** do nível 1 ao 25 nos seis ramos, pela tabela que o Diego aprovou. Fonte única em `fontes_dados/niveis.py`. Save antigo continua com tudo o que já tinha aberto.
- **Recompensas por ramo:** a loja de esportes vê os setores dela, não ingrediente de lanchonete.
- **Seu Bigode parado na loja no dia 2:** era um boneco fixo posto na frente do balcão até a loja abrir. Saiu; a fala dele continua na janela do dia. `testes.gd` (`_teste_sem_bigode_parado`) confere.
- **Ritmo e dinheiro simulados de novo:** nível 25 em 46,3 h (era 45,5 h). Lanchonete R$ 155 por dia, Palacete R$ 613, Avenida R$ 383 (era R$ 435, e se paga em 41 dias).

## Mudou na 0.10.1

Pedido do Diego: mais de 100 h até o nível 25 era demais. O XP total caiu de 845.000 pra 408.000 e as metas dos marcos acompanharam. O jogador misto chega ao 25 em umas 46 h simuladas (36 h só cozinhando, 68 h só administrando). Os níveis baixos quase não mudaram. Quem já joga não perde nível: se o XP dele passa da tabela nova, sobe no próximo ganho.

`tests/medir_balanco` media a filial de prateleira com setores a menos (comparava com o nível da filial, que agora começa em 1). Corrigido: as filiais rendem perto do que rendiam na 0.9.1, e a tabela dos prédios novos foi refeita.

Testes: `tests/rodar.sh` 2454 de 2454 e Dia 0 74/74 nas três câmeras; `teste_progressao` 215; império 206, operação 175, equipe 71, esportes 123, tecnologia 43, geek e roupas 60, Correios 94, começo 369, laboratório 1358, sem falha. Com a máquina cheia, `teste_geek_roupas` vendeu 5 peças numa rodada (pede 6); em cinco repetições sozinhas vendeu de 9 a 16.

Em aberto com o Diego: em que nível fica cada desbloqueio. O que cada nível libera hoje não mudou.

## Novo na 0.10.0

**Evolução de cada estabelecimento**, em `PROGRESSAO_XP.md`: o que dá XP, a curva, as metas, as recompensas, a simulação e como mexer.

O que foi achado e consertado no caminho:

- O XP era um só, da empresa: a filial nova nascia no nível da matriz. Agora cada loja tem o seu, e o save antigo é convertido sem perder nada.
- Varrer, tirar o lixo, comprar, contratar, construir, abrir filial e quase toda a administração não davam XP nenhum.
- Vender um móvel e comprar de volta, ou demitir e contratar, renderia XP pra sempre. O XP de obra olha o maior valor que a casa já teve, e o de contratar, o maior tamanho da equipe.
- A Geek de avenida, no nível mínimo dela, abria com a arara, o manequim e o pedestal vazios. Camisetas e a primeira estátua passaram do nível 7 pro 6.

| Teste (27/12/2026) | Resultado |
|---|---|
| `tests/rodar.sh 8` | 2454 de 2454. Dia 0: 74/74 nas três câmeras |
| `teste_progressao` | 215, sem falha: ganhos, repetição, curva, metas, recompensas, reputação, filial, ramos, save, save antigo e telas em 1280 × 720 e no celular, nos três idiomas |
| `teste_filial_viva`, império, equipe, operação | 638, 206, 71 e 175, sem falha |
| esportes, tecnologia, geek e roupas, Correios | 123, 43, 60 e 94, sem falha |
| primeiro dia, mundo vivo, laboratório, mapa e os outros curtos | sem falha |
| `teste_macaco` em cinco ramos (aperta tudo ao acaso) | sem erro |

Testes antigos que mudaram de valor, porque a regra mudou: a corrida do Fliperama paga 20 de XP (era 15), o topo é o nível 25, e a cuba e a gorjeta contam a vantagem do nível.

APK 0.10.0 (código 22, arm64, assinatura de depuração), 280 MB. Assinatura, alinhamento e zip conferidos; os arquivos de dentro dele abriram no Linux até o menu e a tela Evolução.

**Primeira vez rodando num Android:** o mesmo jogo, exportado em x86_64, instalou num Android 11 emulado, abriu até o menu e respondeu ao toque, sem erro de script nem queda. O que isso não cobre:

- O APK arm64 em si não foi instalado: a imagem do emulador que caberia aqui só aceita x86.
- O emulador roda sem aceleração, uns 5 minutos até o menu, e a placa de vídeo por software dele não compila o shader 3D do Godot. A loja em 3D, o FPS e a tela Evolução no Android estão por conferir num aparelho.

Pra repetir: imagem `aosp_atd` API 30 x86_64, `ANDROID_I_WANT_MY_TCG=yes`, `-accel off -gpu swiftshader_indirect`, 2 núcleos.

## Consertado na 0.9.1

Relato do Diego, com print do celular: um cilindro branco do chão ao teto no meio da loja. Era o facho de luz do destino, que nascia aceso na origem da loja e só apagava depois do primeiro destino. Nasce apagado agora; `teste_mapa -- _sem_destino` confere.

## Novo na 0.9.0

**Moto no chão.** O raio que mede a altura do chão batia na cápsula do próprio piloto, e a moto parava uns 68 cm no ar. Agora `Chao.altura` ignora quem não é chão, cada roda acha o seu apoio (`suspensao_moto.gd`), e descer corta o comando, freia e só então solta o piloto.

**Mapa e navegação**, em `MAPA.md`. O que a auditoria mundo × mapa achou:

- O mapa antigo era uma foto 3D sem ruas, lugares nem zoom, e a rota era só uma seta em linha reta. O bilhete da kitnet não marcava destino nenhum.
- Os marcadores, as portas das quatro casas e os lotes já estavam certos no mundo. Faltava a conta do mapa ser a mesma da cidade, também nas filiais, onde ela gira.
- Uma árvore fica bem na emenda de duas ruas a oeste do Centro: a rota desvia dela.

| Teste (27/12/2026) | Resultado |
|---|---|
| `tests/rodar.sh` | 2453 de 2453. Dia 0: 74/74 nas três câmeras |
| `teste_mapa` | 123, sem falha |
| `teste_moto_chao`, casa, arremesso, correios com cidade | 138, 96, 42 e 25, sem falha |
| mundo vivo, bairro, império, varejo, cidade, laboratório e os outros curtos | sem falha |

`teste_laboratorio` só vale em tempo real: com `--fixed-fps` ele falha porque espera pelo relógio de verdade.

APK 0.9.0 (código 20, arm64, assinatura de depuração) gerado com build-tools 36.1.0. Assinatura, alinhamento e zip conferidos; os arquivos de dentro dele abriram no Linux até o menu e traçaram uma rota. **Não foi instalado em Android:** o ambiente não tem emulador nem aparelho.

## Novo na 0.8.0

Sete sistemas que conversam por um caderno de acontecimentos (`Acontecimentos`, `Eventos.aconteceu`): arremesso, segurança com o Seu Bigode, bairro, casa, Correios, embalagem e o Varal. O que cada um faz, os limites e as referências estão em `SISTEMAS_VIVOS.md`.

| Teste (27/12/2026) | Resultado |
|---|---|
| `tests/rodar.sh` | 2453 de 2453. Dia 0: 74/74 nas três câmeras |
| arremesso, segurança, embalagem, rede | 42, 88, 62 e 88, sem falha |
| bairro, casa, correios, correios com a cidade ligada | 126, 96, 94 e 25, sem falha |
| laboratório, operação, equipe, varejo, começo | 1340, 175, 71, 123 e 369, sem falha |
| primeiro dia, sem você, pizza, janela, colegas, navegador, rolagem | 81, 23, 17, 39, 80, 64 e 416, sem falha |
| mundo vivo (regras e eventos), macaco em três sementes | sem falha |
| filial ao vivo | **oscila:** cada pouco falha uma checagem por sorteio ou carga. A versão anterior faz igual (1 em 8 lá, 0 em 8 aqui) |

APK 0.8.0 (código 19, arm64, assinatura de depuração) gerado com build-tools 36.1.0. Assinatura, alinhamento e zip conferidos; o pacote exportado abriu no Linux até o menu. **Não foi instalado em Android:** o ambiente não tem emulador nem aparelho.

Desenhos por quadro nos Correios: 142 a 233 dentro da loja e na fachada, até 170 na rua.

## Novo na 0.7.4

- **Janelinha entre a cozinha e o salão** (`src/loja/janela_entrega.gd`, teste `teste_janela`): era um bloco maciço com o vão só no desenho. Agora peitoril, laterais, verga e balcãozinho são sólidos e o vão é livre.
- Com o lanche na mão ou na bandeja, dos dois lados, dá pra **passar o pedido pela janela**. `Loja.dono_do_lanche` acha de quem é; o garçom leva na hora, e sem garçom vai a recepcionista ou o gerente.
- Cabem três pratos, cada um no lugar dele (`LanchePronto.na_janela`); antes um nascia dentro do outro.
- Tirar dois itens seguidos da bandeja quebrava a animação da mão.

## Consertado na 0.7.3

Relato do Diego: com equipe contratada, sair pra longe deixava pedidos sem fazer, clientes zangados e um dia que não fechava. O teste é `teste_sem_voce` (`-- <número>` sorteia equipe, turnos, estoque e idas e vindas).

- **Delivery:** o pedido nascia no nome do jogador e ninguém da equipe cozinhava. Com entregador contratado, o dia nunca fechava sem você. Agora o cozinheiro faz e o garçom (ou quem cobre) leva até a moto. Com você na loja, os primeiros 25 s são seus.
- **`Loja.voce_longe()`**, 4 s a mais de 12 m do lote: a equipe assume o que você anotou, o cozinheiro busca caixa na geladeira se não há gerente e leva o prato se não há quem leve. Só entra pedido que a equipe sabe e tem como fazer.
- **Mira travada:** se o cliente ou a peça na mira sumia, `Jogador._atualizar_alvo` falhava a cada quadro e o jogador não tocava em mais nada até desviar o olhar. `Jogador.alvo` agora nunca devolve quem já sumiu.
- **Pedido sem dono** volta pro quadro (`Loja._acudir_pedidos`).
- **Fim do dia:** com você longe, quem não tem mais como ser atendido desiste; com você na loja ninguém é dispensado, e a porta oferece "Fechar assim mesmo", com confirmação. O entregador faz hora extra se tem pedido na cozinha.

## Restaurante, bebidas, Maravela e pesca (0.17.0)

**Restaurante**
- **Bebidas de verdade:** refrigerantes, água, sucos e copos com estoque próprio, servidos na máquina ou na refresqueira. Funcionamento em `BEBIDAS.md`.
- **Duplos, triplos e ovo:** o pedido pode vir com carne a mais e ovo, e o lanche montado, o preço e o estoque acompanham.
- **Especial do Dia:** você inventa o lanche, dá nome e preço dentro da faixa que os ingredientes sustentam, e ele vai pro quadro do balcão.

**Quiosque de Maravela** (`QUIOSQUE.md`), ponto à venda na praia a partir do nível 4
- Loja aberta, de palha e bambu, virada pro mar, com nove petiscos e seis bebidas sem álcool, oito minijogos novos e fornecedores próprios.
- Equipe com roupa de praia, com dois cargos novos: bartender e auxiliar de cozinha. Gerente é opcional, zelador não existe.
- A praia ganhou banhistas com 12 roupas diferentes, e cadeiras e guarda-sóis passaram a olhar pro mar (os do cenário estavam de costas).
- A cidade agora tem nome, **Maravela**: letras gigantes na areia, mapa, notícias e textos nos três idiomas.

**Pesca**: beira do mar, trapiche e costão; dez varas, cinco iscas e dez espécies. Do anzol à caixa de gelo, à mesa de limpeza e ao prato. Comprar peixe continua valendo.

**Só documentado** (`FUTURO.md`): bebidas alcoólicas, classificação etária e Google Play, pratos flambados, pesca em rio e quiosque maior.

## Cidade viva, estacionamento e drive-thru construído (0.16.0)

Pedido do Diego de 28/12 (operação "Living City & Restaurant Expansion"). Conferido no computador; nada no celular ainda. O funcionamento está em `SISTEMAS_VIVOS.md`.

- **Trânsito.** Sete modelos pelas ruas que já existiam, na mão certa, com curva, freada, cruzamento, rotatória e faixa de pedestre. Param pra você, buzinam, não atravessam nada.
- **Gente na rua.** Passeia, olha vitrine, senta, conversa, entra e sai das portas. **O freguês da loja é gente da rua:** chega andando de onde estava, entra na fila de sempre e depois segue o passeio.
- **Bichos.** Cachorro com o dono (acompanha até a loja e espera), gato com jeito próprio, carinho, e dois móveis: bebedouro e casinha.
- **Praia.** Guarda-sóis, famílias, vôlei, banho de mar, quiosque, carrinho e luau à noite. Dá pra jogar **altinha** e **convidar** uma roda pra lanchar na sua loja.
- **Obra → Pátio.** O terreno em volta da loja virou uma grade: corredor, vaga, faixa do drive-thru, totem digital, painel do cardápio, placa de vagas, poste e jardineira. A prévia mostra verde ou vermelho e diz por que não pode. Três modelos prontos; desfazer e refazer valem.
- **Estacionamento.** O freguês chega dirigindo, estaciona na vaga dele, desce, anda até a porta, é atendido pelo sistema de sempre, volta e vai embora. Só a vaga livre traz movimento, e com o corredor engasgado ninguém mais vem de carro.
- **Drive-thru.** A janela da 0.15.0 continua; agora os carros vêm do trânsito, andam pela faixa que você desenhou e voltam pro trânsito. Quem já tinha a janela ganha a faixa pronta. O quadrinho em cima das comandas mostra cada carro, em que pé está o pedido e o tempo.
- **Mudou de lado:** o caminhão da entrega e os motoboys agora andam na mão da rua, vindo da direita.
- **Opções → Movimento na rua:** Automático, Baixo, Médio ou Alto.

Custo medido nos mesmos seis pontos (`tests/medir_vida.tscn`, sem placa de vídeo, perfil Desempenho): a cidade viva soma 0 a 7 draw calls na Baixa, 0 a 12 na Média e 2 a 19 na Alta; triângulos até +6 %, +15 % e +19 %; a memória de vídeo não muda.

Testes: `tests/teste_vida.tscn`, `tests/teste_patio.tscn`, `tests/teste_drive.tscn -- <prova>`. Fotos: `tests/prints_vida.tscn` e `tests/prints_patio.tscn -- <pasta> <parte>`.

Rodada de 28/12: `tests/rodar.sh 8` 2456/2456 e Dia 0 74/74 nas três câmeras; `teste_patio` 119, `teste_drive` 78, `teste_vida` 75, `teste_primeiro_dia` 87, `teste_sem_voce` 32, `teste_ramos` 326, `teste_obra` 308, `teste_operacao` 175, `teste_moto_chao` 138, `teste_varejo` 123 e o resto das suítes sem falha.

Duas provas oscilam por sorteio, e já oscilavam antes desta versão: `teste_filial_viva` ("já na frente das prateleiras", "a equipe serviu quem estava lá") e `teste_conversas -- dia` ("conversa todo dia": o mínimo de 3 é também o número mais comum). O `teste_primeiro_dia` tem limite em tempo de relógio: rode com a máquina livre e com `--fixed-fps 60`.

Consertado no caminho: na loja de prateleira, com o tutorial já encerrado, um freguês podia deixar de entrar (`LojaVarejo._sorteia_servico`).

Falta: ver no celular (FPS nas três densidades, e se a pessoa acha a ferramenta Pátio sozinha); acertar preços jogando uma carreira longa.

## Drive-thru, e grupos do tamanho da mesa (0.15.0)

Pedido do Diego de 28/12. Conferido no computador; nada no celular ainda.

- **Grupos.** Só chega grupo que cabe numa mesa inteira livre naquela hora: se as mesas são de 4, no máximo 4 pessoas; com mesa de 6 ou 8 livre, até 6 ou 8; sem mesa livre, nenhum. A mesa fica guardada enquanto eles andam até ela, e freguês sozinho não senta nela. Turma VIP segue a mesa VIP do mesmo jeito.
- **Drive-thru.** Nas lojas com cozinha, nível 4, R$ 1.500: computador → Reforma. A janela já vem instalada na melhor parede livre (dos lados ou de trás), e a Obra muda ela de lugar ou vende. Aparecem a pista em volta da loja, a placa na calçada e o totem.
  - **O carro** entra pela direita, pede no totem, espera na janela, paga e sai. Fila só do tamanho que cabe fora da rua. Ele para e buzina se você estiver na frente e espera o caminhão da entrega.
  - **Você** atende o interfone na janela (`E`), faz o pedido e entrega por ela; o dinheiro fica na prateleira. A comanda diz a cor do carro. Sem carro, a mesma janela abre e fecha o drive-thru.
  - **A equipe** atende pelo fone depois de uns segundos (atendente 4, garçom 7, gerente 8), o cozinheiro pega os carros na ordem de chegada junto com o salão e quem serve as mesas entrega. Com equipe completa e você fora, em três dias simulados foram 4 carros por dia, nenhum perdido, 27 atendidos no total.
  - Quem espera demais vai embora e conta como freguês perdido. Chuva e hora de movimento trazem mais carros. Nada de carro no Dia 0, nas aulas e no tutorial.
  - Na filial cabe até a primeira ampliação; na maior, a loja encosta nos vizinhos e o computador avisa antes.
- **Onde:** `src/loja/drive_thru.gd` (regras), `pista_drive.gd` (caminho e desenho), `carro_drive.gd`, `janela_drive.gd`; números em `config.json` → `drive`; textos e catálogo em `fontes_dados/drive_thru.py`; modelos em `fontes_blender/estudio/drive_thru.py` (três carros em sete cores, totem e placa). No Mods: "Instalar o drive-thru" e "Carro no drive-thru".

Teste: `tests/teste_drive.tscn -- <prova>`. Fotos: `tests/prints_ramos.tscn -- <pasta> drive lanchonete [ampliação] [terreno]`.

Rodada de 28/12: `tests/rodar.sh` 2456/2456 e Dia 0 74/74 nas três câmeras; `teste_drive` 77, `teste_grupos` 81, `teste_sem_voce` (todos os casos, com dois novos de drive-thru), `teste_primeiro_dia` 87, `teste_laboratorio` 1376, `teste_ramos` 326, `teste_obra` 308, `teste_colegas` 80, `teste_equipe` 71, `teste_embalagem` 64 e `teste_janela` 39 sem falha.

## Grupos, VIP e telas de passagem (0.14.0)

Pedido do Diego de 28/12, com duas fotos do celular. Conferido no computador; nada no celular ainda.

- **Cozinheiro parado, "fantasma" anotando.** O pedido que o jogador anotava ficava preso no nome dele e o cozinheiro só pegava os outros; e, sem atendente, a própria equipe anotava no balcão com você na loja. Agora o cozinheiro pega o que você anotou, a não ser que você já esteja fazendo; ninguém anota no seu lugar com você na loja; se um colega cobre o balcão porque você saiu, um aviso diz quem foi. Se ele não sabe fazer o prato, avisa uma vez. O delivery espera você por 6 s (eram 25).
- **Chapéu velho.** Sem chapéu escolhido, a cabeça fica nua. O corpo do garçom tinha um boné modelado na própria cabeça: `Aparencia._sem_bone` tira no jogador e deixa no funcionário.
- **Grupos.** `Recepcao`: famílias, amigos, colegas de trabalho e aniversários (2 a 8 pessoas) chegam, param na entrada e dizem quantas são. Aperte nelas, elas te seguem, aperte na mesa marcada no chão; depois anote na mesa. Precisa de mesa livre com cadeira pra todos; sem isso esperam, perdem a paciência e vão embora. Começam no dia 5 (depois das visitas da família), até 3 por dia; de vez em quando vem um maior que qualquer mesa, que vai embora sem raiva e deixa a dica. Garçom ou atendente recebe se você estiver longe. O balcão continua igual.
- **Móveis:** mesa de família (6 lugares, nível 2), mesa grande (8, nível 4), mesa VIP de mármore (4 ou 5, nível 5) e cadeira VIP.
- **VIP:** quatro turmas (a magnata com o assessor, o artista com a equipe, uma família de 4 e uma realeza de 5), a partir do dia 5, só aceitam a mesa VIP, pedem os pratos mais caros, pagam 1,8 vez o preço, dão gorjeta maior e mexem mais na reputação.
- **Telas de passagem:** arte nova em `fontes_blender/estudio/transicoes.py`. Placa de madeira que desce por cordas (abrir, última hora, fechar, fim, nível, meta, primeiro cliente), toldo que cobre a tela, calendário com a lanchonete em miniatura e você na calçada (`CenaLoja`), balanço em três colunas com a conta numa notinha. A arte antiga saiu de `assets/ui/transicao` e `assets/ui/vinhetas`; está no histórico do git.
- **Visor do caixa** (`VisorCaixa`): mostra o saldo; entrou ou saiu dinheiro, mostra a quantia por 5 s e volta pro saldo novo. Compras no computador somam e aparecem quando você fecha a tela. Só no modelo da lanchonete: o caixa das lojas de prateleira tem outro desenho.

- **Caderninho pelo menu de pausa** não abria (faltava uma função); achado pelo `teste_macaco`.

Rodada de 28/12: `tests/rodar.sh` 2456/2456 e Dia 0 74/74 nas três câmeras; `teste_grupos` 72, `teste_equipe` 71, `teste_colegas`, `teste_ajuda`, `teste_conversas`, `teste_sem_voce` (11 casos e 2 sorteios), `teste_primeiro_dia` (6 dias, agora com o robô levando grupo à mesa), `teste_clientes_presos` 91, `teste_seguranca` 88, `teste_embalagem`, `teste_pizza` e `teste_bairro` sem falha. Do `teste_varejo`, só `_balanco` e `_telas_cabem`.

Junto com a 0.13.1: `rodar.sh` 2454/2456 (as duas eram uma corrida no teste do peixe na fritadeira, acertada e repetida 4 vezes), Dia 0 74/74 cada; `teste_grupos` 72, `teste_ramos` 326, `teste_inicio` 384, `teste_laboratorio` 1373, `teste_obra` 308, `teste_oficina` 587, `teste_casa` 96, `teste_varejo` 123, `teste_equipe`, `teste_colegas` e `teste_ajuda` sem falha. `teste_conversas` 284 de 285: "conversa todo dia" pede 3 por dia num sorteio que dá de 1 a 5, e oscila igual na 0.13.1.

Teste: `tests/teste_grupos.tscn -- <prova>`. Fotos: `tests/prints_grupos.tscn -- <pasta> [moveis|chapeus|grupo|vip|vinhetas|dia|balanco|evento|visor]`.

## Cada loja com a experiência dela (0.13.0)

Sem ramo novo: os cinco de prateleira ganharam o que só o restaurante e os Correios tinham. **I e T** em `tests/teste_ramos.tscn`; **V** por foto no computador (`tests/prints_ramos.tscn`). Nada disto foi visto num celular.

- **Primeiros passos** (`src/varejo/tutorial_varejo.gd`, `data/primeiros_passos.json`, `mentor_loja.gd`). Cada ramo tem alguém que recebe, anda até o que está explicando e festeja: Dona Celeste (roupas), Treinador Bira (esportes), Lila (geek), Téo (tecnologia), Seu Ari (Correios). Visita → móveis do ramo → mercadoria → encher a vitrine → abrir → atender → vender → bancada → computador. "Arrumar pra mim" faz a sugestão do mentor. A primeira compra chega na hora no estoque, e quem enche a vitrine é o jogador.
- **Depois do tutorial**, `Caminho` (`src/varejo/caminho.gd`) dá metas próprias do ramo com prêmio, no cartão da tela.
- **Guarda-roupa** (`src/jogador/guarda_roupa.gd`, `data/guarda_roupa.json`): 18 roupas, 13 chapéus, 4 óculos, 7 acessórios, liberados por nível, vendas, dias e nível no ramo, nunca por dinheiro. Avental e chapéu de cozinha são opcionais. Abre na pausa, no cabideiro da loja, no espelho e em casa.
- **Sua porta** (`porta_parede.gd`) e **placa aberto/fechado** (`placa_funcionamento.gd`): entrar e sair não mexe na loja; a placa abre e fecha.
- **Paredes originais** aceitam porta, janela, quadro, prateleira, TV e relógio, igual às construídas (`paredes.gd`). 8 modelos de janela.
- **Piso por quadradinhos** (`pisos_loja.gd`, `pincel_piso.gd`): um, vários, área arrastada ou região inteira, com prévia e confirmar. 19 pisos.
- **Vassoura, esfregão e taco** soltos perto da parede ficam encostados nela (`ferramenta_encostada.gd`). No meio do salão continuam soltos.
- **TVs** (`televisao.gd`, desenhos em `fontes_dados/canais_tv.py`): 5 modelos novos, com canal próprio de cada loja.
- **Ambiente** (`ambiente.gd`): decoração, conforto, diversão, luz, limpeza e espaço. Muda a nota do cliente em até +0,25 ou -0,2, e um pouco a paciência. Peça repetida vale metade da anterior. O painel e o conselho ficam no computador, em Reforma.

- **Bancada de serviço com banquetas** (0.13.1, modelo da Duet; `bancada_servico.gd`, `cliente_servico.gd`): quem traz conserto, ajuste ou usado espera sentado, de frente pra bancada; o terceiro espera em pé. A banqueta fica recolhida, sai quando o cliente chega e some se houver móvel ou parede no lugar. Faz parte da bancada: anda junto e segue a pintura dela, que agora nasce pitaya na geek e sálvia na de roupas (só em loja nova). Teste: `teste_oficina -- banquetas`.

APK 0.13.0 (código 28, arm64, assinatura de depuração), 281 MB: assinatura, alinhamento e zip conferidos; os arquivos de dentro dele abriram no Linux sem erro de script. O mesmo jogo em x86_64 instalou num Android 11 emulado e abriu até o menu, sem queda nem erro de script. **O arm64 não foi instalado em aparelho**, e a loja em 3D no Android continua por conferir (a placa de vídeo por software do emulador não compila o shader 3D).

## O que travou quem jogou pela primeira vez (0.12.2)

Do teste de 28/12 no Redmi Note 12. Tudo isto passa em `tests/teste_ajuda.tscn` (I, T, V no computador; nada no celular ainda).

- **Engasgos.** A placa de vídeo só prepara um material quando ele aparece na tela, e a tela de carregamento só mostrava a frente do jogador: a primeira virada de câmera travava. `Carregamento._olhar_em_volta` agora olha dos quatro lados de dentro, da porta e da rua, com uma amostra dos efeitos, do modo de montar e do realce. Medido sem placa de vídeo, com o cache vazio, maior quadro antes e depois: virar a câmera 1,80 s e 0,06 s; sair pra rua 0,46 s e 0,11 s; primeira caixa de móvel 0,31 s e 0,08 s. Sobra um tropeço de uns 0,17 s ao acender a luz e na primeira teia. O carregamento ficou uns 2 s mais longo na mesma máquina.
- **Dia 0.** `GuiaDiaZero`: seta e frase pro próximo passo, em qualquer ordem; quem mira numa sujeira sem a ferramenta vê onde ela está. O interruptor brilha no escuro e tem área de toque maior. A lista mostra a ferramenta de cada item.
- **Cozinha.** `AjudaCozinha`: depois das aulas, quem fica 11 s sem nada avançar vê o próximo passo (pedido, dinheiro, louça, pia, chão). Some sozinha com a prática e tem "Agora não". Dentro da bancada, a orientação também volta. As aulas mandavam pra chapa mesmo quando o prato era do fogão, e o peixe apontava pro fogão em vez da fritadeira.
- **Fim do dia.** "Última hora!" e contagem nos 10% finais; loja vazia e limpa dá 8 s de despedida antes do balanço (a porta encerra já), e a contagem espera se houver tela aberta.

## Consertado na 0.7.2

Achado por um robô que aperta tudo sem parar, nos cinco ramos, com virada de dia, equipe e salvar e carregar no meio: `tests/teste_macaco.tscn -- <ramo> <semente> <segundos>` (com `--fixed-fps 30`). Passa se terminar sem `SCRIPT ERROR` e sem o jogo fechar; a mesma semente refaz quase o mesmo caminho.

- **O jogo fechava** ao mirar na bandeja da prateleira, depois de abrir a obra e tocar no suporte de ferramentas: a amostra pendurava outra bandeja lá, e ela ficava sem dono. O teste está em `_teste_ferramentas`.
- Erros de script no tutorial da obra, no computador, na oficina e na câmera, por usarem uma peça já apagada.
- Sinal que a fonte não tem saía como quadrado branco (o prato no nome do garçom). Setas, lápis e emojis agora vêm em `assets/ui/fontes/reserva_*`. Sinal novo em texto precisa entrar lá; `_teste_ferramentas` confere os textos.
- Na oficina, arrasto rápido soltava a peça antes do dedo e contava como torto.
- A aula do dinheiro era pulada com algo na mão, e a visita da família podia segurar a porta para sempre. Parente não volta como freguês pedindo o que a loja não faz. "Refazer aula" avisa quando falta ingrediente.
- No celular, o cartão da aula cobria o direcional, e a faixa de comemoração cobria o cartão.
- `barra_calca` costura uma perna de cada vez, de perto.

## Próximos passos

1. Jogar o começo de cada ramo no celular com a 0.13.0 (onde a pessoa para sem saber o que fazer?), e anotar FPS por ramo.
2. Repetir o primeiro dia no mesmo celular com a 0.14.0, e ver se um grupo de 8 sentado derruba o FPS.
3. Jogar uma carreira longa e acertar o dinheiro dos sistemas novos.
4. Visita de amigos em casa e aba do caderninho no computador.
5. Um ramo novo só com motores prontos: papelaria ou bicicletaria.

## Última rodada de testes (31/12/2026, versão 0.18.0)

No código final (os que têm * rodaram um pouco antes: depois deles só mudaram a tela de carga, as fantasias e a chegada na filial).

| Teste | Resultado |
|---|---|
| `testes` (12 fatias) e Dia 0 nas três câmeras | 2457/2457 e 74/74 cada |
| `teste_oficina` (cada serviço de cada ramo jogado do começo ao fim, regras, vitrine, fantasias) | 1799/1799 |
| `teste_salao` | 63, sem falha |
| `teste_quiosque`, `teste_quiosque_completo` | 408 e 119, sem falha |
| `teste_bigode_recorrente` | 267, sem falha |
| `teste_correios`, `teste_esteiras`, `teste_correios_rua`* | 178, 108 e 25, sem falha |
| `teste_varejo`, `teste_geek_roupas`, `teste_tecnologia`, `teste_ramos` | 124, 60, 43 e 369, sem falha |
| `teste_filial_viva`, `teste_imperio`, `teste_operacao`, `teste_inicio`, `teste_laboratorio` | 636, 221, 184, 450 e 2053, sem falha |
| `teste_progressao`, `teste_restaurante`, `teste_primeiro_dia`, `teste_casa`, `teste_vida` | 296, 156, 87, 96 e 77, sem falha |
| `teste_tombo`, `teste_toque`, `teste_arremesso`, `teste_embalagem` | 41, 15, 42 e 64, sem falha |
| `teste_obra`*, `teste_sem_voce`, `teste_equipe`*, `teste_colegas`*, `teste_clientes_presos`*, `teste_seguranca`* | 308, 29, 71, 80, 91 e 88, sem falha |
| `teste_drive`*, `teste_mapa`*, `teste_rolagem`*, `teste_patio`*, `teste_moto_chao`*, `teste_grupos`*, `teste_fogos`* e o resto* | sem falha |
| Conteúdo do APK aberto no Linux | menu da 0.18.0, sem erro de script |

- **Instável:** `teste_embalagem` falhou uma vez em "contente" (a nota do freguês), e passou nas oito seguintes. A mensagem agora mostra a avaliação.
- **Achado da rodada:** a carga em levas escondia as cadeiras enquanto a filial sorteava quem já estava sentado. Corrigido (`DESEMPENHO.md`, "Regras").
- **Não testado:** iPhone, Android de verdade e emulador. O FPS não foi medido em celular.

## Rodada anterior (30/12/2026, versão 0.17.0)

| Teste | Resultado |
|---|---|
| `testes` (12 fatias) | 2455/2456, e 31/31 na parte de som depois do conserto (um som com nome errado na pesca) |
| Dia 0 nas três câmeras | 74/74 cada |
| `teste_quiosque` (10 provas, com um dia inteiro tocado só pela equipe) | 198/198 |
| `teste_restaurante` (bebidas, duplos, triplos, ovo, Especial do Dia) | 156/156 |
| `teste_vida`, com quem senta na areia olhando pro mar | 77/77 em quatro de cinco rodadas; numa, dois carros se encostaram na rotatória |
| `teste_laboratorio` (lanchonete, quiosque, correios, geek: todo comando do Mod Menu) | sem falha |
| `teste_filial_viva`, `teste_imperio`, `teste_inicio` | 636/636, 221/221, 384/384 |
| `teste_operacao`, `teste_sem_voce`, `teste_equipe`, `teste_colegas` | 175/175, 29/29, 71/71, 80/80 |
| `teste_clientes_presos` | 91/91 |
| `teste_progressao` | 281/281, depois de dar metas próprias ao quiosque |
| `teste_obra`, `teste_drive`, `teste_mapa`, `teste_rolagem`, `teste_correios` | 308/308, 78/78, 141/141, 423/423, 94/94 |
| `teste_patio` | 118/119: um encostão de dois carros no pátio cheio, que não se repetiu em duas rodadas |
| `teste_oficina` | 586/587: "geek: dá pra atender qualquer um", que não se repetiu (110/110 na geek) |
| Conteúdo exportado, rodado fora do projeto | menu abre, 96/96 no quiosque |

Peso no perfil Desempenho (celular): balcão do quiosque com 110 draw calls e 49 mil triângulos (lanchonete: 154 e 143 mil); vista da areia pra cidade inteira, 254 e 282 mil. A cidade ficou igual à 0.16.0, com 3 MB a mais de vídeo. **FPS não foi medido num celular.**

## Rodada anterior (28/12/2026, versão 0.13.0)

| Teste | Resultado |
|---|---|
| `tests/rodar.sh 8` e Dia 0 nas três câmeras | 2456/2456 e 74/74 cada |
| `teste_ramos` (`montar`, `pronta`, `roupas`, `loja_viva`, `caminho`, `ambiente`; aceita o ramo depois) | sem falha nos cinco ramos |
| `teste_obra`, `teste_inicio`, `teste_varejo` | 308, 384 e 123, sem falha |
| `teste_geek_roupas`, `teste_tecnologia`, `teste_correios`, `teste_casa` | 60, 43, 94 e 96, sem falha |
| `teste_filial_viva`, `teste_laboratorio`, `teste_equipe`, `teste_ajuda`, `teste_pizza` | 654, 1367, 71, 47 e 17, sem falha |
| `teste_primeiro_dia` (`contas`, `telas`) | 18/18, 7/7 |

## Rodada anterior (27/12/2026, versão 0.7.2)

| Teste | Resultado |
|---|---|
| `tests/rodar.sh 4` | 2453/2453 |
| Dia 0 nas três câmeras | 74/74 cada |
| `teste_primeiro_dia` (`contas`, `telas`, `novato` 6 dias, `experiente`; `--fixed-fps 60`) | 12/12, 7/7, 54/54, 8/8 |
| `teste_macaco` lanchonete, semente 1, com os arquivos tirados do APK | sem erro nem queda |
| `teste_macaco`, oito partidas nos cinco ramos, 70 s cada | 23 mil ações, sem erro nem queda |
| `teste_oficina` (esportes, tecnologia, geek, roupas; fácil e mestre; regras) | 542/542 com `--fixed-fps 60` |
| `teste_inicio` (peças e cinco ramos) | 306/306 |
| `teste_filial_viva` | 633/633 |
| `teste_mundo_vivo` (regras) | 4557/4557 |
| `teste_laboratorio` | 722/722 |
| `teste_imperio` | 195/195 |
| `teste_varejo` | 123/123 |
| `teste_geek_roupas` | 54/54 |
| `teste_tecnologia` | 43/43 |
| `teste_rolagem` (obra, computador, varejo, telas, começo) | 372/372 com `--fixed-fps 60` |
| `teste_pizza` | 17/17 |
| `teste_ritmo` | 18/18 |
| `teste_andar_clientes` | 40/40 |
| `teste_equipe` | 70/70 |
| `teste_colegas` | 77/77 |
| `teste_clientes_presos` (`--fixed-fps 26`) | 91/91 |
| `teste_operacao` (`--fixed-fps 60`) | 163/163 |
| `teste_obra`, `teste_obra_sorte` | 308/308, 94189 checagens sem defeito |
| `teste_andares`, `teste_elevador_gente` | 39/39, 71/71 |
| `teste_asfalto`, `teste_cidade_lod`, `teste_grau`, `teste_navegador` | 25/25, 33/33, 24/24, 64/64 |
