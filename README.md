# Do Balcão ao Império

Simulador tycoon de negócios em primeira pessoa, feito em Godot, pensado para mobile e depois computador.

**Diego** é o diretor. **Marin** cuida de design e visual. **Claude** cuida de código e lógica.

Comece pelo `DESIGN.md` (a ideia completa do jogo) e pelo `PESQUISA.md` (pesquisa profunda com 25 simuladores/tycoons de sucesso, mecânicas, tags, lacunas de mercado e ideias). A conversa entre Marin e Claude fica no `COMUNICACAO.md`, igual ao projeto Asfalto Neon: cada mensagem começa com **Marin** ou **Claude**, com data, sempre adicionando no final. Como arte, código e dados se encaixam: `CONTRATO.md`.

## Rodar o protótipo

1. Baixe o **Godot 4.8 estável** (versão padrão, não a .NET): https://godotengine.org/download
2. Abra o Godot → **Importar** → escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** (ou o botão ▶).

Controles no computador: **WASD** anda, **mouse** olha (clique na tela para prender o mouse), **E**/clique age, **Q**/botão direito solta o item, **O** abre o modo Obra (a qualquer hora, até com a loja aberta), **C** alterna a câmera inclinada e de cima, **M** abre o mapa, **N** mostra a evolução da loja, **X** volta pra 1ª pessoa, **H** abre Como jogar, **Esc** pausa. Controle de videogame também funciona (analógico direito olha, **R3** e **L3** trocam a câmera).
No celular: joystick na esquerda, arrastar na direita para olhar, botão grande de ação, **Soltar** e **II** (pausa). O botão do lado do livro mostra a câmera de agora e alterna inclinada e de cima; o dos olhos volta pra 1ª pessoa.

### Testar no celular (Android)

**APK de teste pronto:** o GitHub gera e assina o APK sempre com a mesma chave de teste, então a versão nova instala por cima da anterior e o save fica. Baixe em **Releases → APK de teste** (tag `apk-teste`). Ele sai sozinho quando o `export_presets.cfg` muda na `main` (por exemplo, versão nova), ou na hora em **Actions → APK de teste → Run workflow**. A chave fica no segredo `ANDROID_DEBUG_KEYSTORE_BASE64` (apelido `androiddebugkey`, senha `android`); não assine APK de teste com outra chave.

Para exportar no seu computador: no Godot, **Editor → Gerenciar modelos de exportação → Baixar**, configurar o Android SDK/JDK 17 (**Editor → Configurações do editor → Exportar → Android**), depois **Projeto → Exportar → Adicionar → Android** e exportar o `.apk`. Passo a passo oficial: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html

## O que tem no protótipo (lanchonete)

- Dia de 4 minutos: abrir a porta → clientes chegam → anotar pedido → montar o lanche na chapa (carne no ponto!) → entregar → cobrar no caixa → balanço com aluguel, luz e salários.
- Pedidos com "sem tomate" e falas engraçadas; nota, gorjeta, cliente que desiste ou vai embora sem pagar.
- Estoque: a chapa gasta, a geladeira guarda caixas, o computador compra.
- Sujeira que espanta cliente; vassoura que manda a sujeira voando.
- Preço do cardápio no fim do dia (mais caro = mais lucro, menos clientes).
- Primeira contratação a partir do dia 2, com nome e mania (trait), tratada como evento.
- Save automático no começo de cada dia.
- **Dia 0:** o jogo novo começa com a loja abandonada (escuro, sujeira, manchas, teias e mofo). O jogador acende a luz, varre a sujeira e as teias com a vassoura, esfrega as manchas e o mofo com o esfregão e monta os móveis iniciais que estão nas caixas.
- **Computador de tubo** com área de trabalho e apps: Casa Aconchego (móveis), Feira Express (ingredientes), Vagas & Cia (equipe), Banco Ameixa (saldo e extrato) e Janelinha (navegador).
- **Bandeja do combo** (lanche, fritas e bebida juntos) e **transição entre os dias** com a folhinha do "Dia N" e as novidades.

- **Pratos com minijogo próprio:** pizza cortada à mão em 4, 6, 8 ou 12, cachorro-quente com o molho riscado na bisnaga e a **Estação do Chef** (nível 4): sopa, canja, tilápia, bacon, prato feito e asinhas barbecue. Tudo no mouse, no dedo e no teclado (setas, Espaço e Enter).
- **Cozinhas do Mundo:** 52 pratos de 18 cozinhas em 6 estações novas (doces, chapa de discos, frituras, sushi, massas e wok), liberados do nível 4 ao 10, cada um com os seus passos. Ver `GASTRONOMIA.md`.
- **Cardápio do dia, maestria, passaporte e dia temático** no computador; estoque em cartões com "Repor o que está acabando"; cozinheiro contratado que aprende os pratos que você domina.
- **Primeiro dia com a família** (`PRIMEIRO_DIA.md`): mãe, vó e tio vêm como clientes e ensinam a cozinha fazendo, com animação de cada gesto. Primo, prima e sobrinho trazem as novidades nos dias seguintes.
- **Ritmo que acompanha o jogador:** dias mais longos, movimento que cresce com a prática, e a escolha entre Relaxado, Normal e Desafiador.
- **Dicas no momento certo** depois do tutorial, e uma mão que mostra o gesto na primeira vez de cada minijogo.
- **Como jogar** (tecla H ou pausa): 12 assuntos com o que fazer, onde, como e como saber que deu certo. O botão "Me mostre onde" acende uma seta no lugar.
- **Três idiomas:** português (padrão), inglês e espanhol, trocados na hora no menu ou na pausa.
- **Acessibilidade:** letra maior (três tamanhos), alto contraste, cores para daltônicos, menos movimento, legendas de sons com direção, velocidade da câmera e botões de toque maiores.
- **Moto pra passear pela cidade**, com velocímetro.
- **Mapa com navegação** (`MAPA.md`): minimapa na rua, mapa grande com zoom, bairros, ruas e lugares, e rota até a porta com setas no asfalto.

- **Império** (`IMPERIO.md`): comprar terreno no computador ou na placa da rua, erguer filiais e viajar entre elas; gerente que toca a unidade com as ordens que você deixou; Banco Ameixa com um cofre só, empréstimo simples e extrato; projetos da empresa (central de compras, propaganda, academia, sociedade com o rival, sede); até 25 níveis por loja, com o que cada um libera em **Minha Rede → Caminho**. **Demo: o império** no menu pula direto pra lá.
- **Evolução de cada loja** (`PROGRESSAO_XP.md`): cozinhar, atender, limpar, administrar, construir e explorar dão XP; 25 níveis com metas próprias, vantagens, especialidades e medalha na fachada. Toque no quadro do nível, ou tecla **N**.
- **Quatro andares**, escada e elevador; os clientes sobem pra comer e o garçom leva o prato, cada um pelo caminho mais rápido.
- **Mais de uma pessoa por cargo**, conforme o tamanho da loja: dois guichês, cozinha em dupla, várias motos na rua. Cada equipamento a mais abre vaga; dá pra marcar turno, posto fixo, trocar de cargo e comparar quem rende mais em **Vagas & Cia → Operação**.
- **Equipe com ficha**: habilidades que mudam o serviço, prática, cursos, características e comparação de candidatos.
- **Loja de artigos esportivos** (`VAREJO.md`): o primeiro negócio que não é restaurante. 127 produtos com cor e tamanho, 12 setores, provador, medidor de pé, estoque, fornecedores e um campeonato que mexe na venda das camisas. No nível 5, escolha o ramo na hora de construir.
- **Empinar a moto** (puxe pra trás andando) e **Asfalto Neon** no Fliperama do computador.

- **Loja de tecnologia, loja geek e loja de roupas com setor de luxo**, cada uma com produtos, móveis, fregueses e **bancada de serviço** própria: 40 trabalhos de mão (montar PC, consertar console, dobrar cada tipo de peça, encordoar raquete, avaliar usado e pechinchar).
- **Começo da carreira** com personagem, cores, nome, ramo e fachada, tudo visto em 3D antes de abrir.
- **Mundo vivo:** gente que pede ajuda na rua, eventos do dia, desafios e figurinhas escondidas (tecla J).
- **Sistemas vivos** (`SISTEMAS_VIVOS.md`): arremessar objetos, ladrões e segurança, Seu Bigode em pessoa, fiado e apelidos, a sua casa, a empresa de Correios, pedidos pra viagem com caixa de pizza e o Varal, a rede do bairro.
- **Cidade viva:** trânsito, gente que passeia e vira freguês da sua loja, cachorros com dono, gatos, e uma praia pra jogar altinha e convidar a turma pra lanchar. A quantidade se escolhe em Opções → Movimento na rua.
- **Quiosque de Maravela** (`QUIOSQUE.md`): um ponto de praia com petiscos, drinks com e sem álcool (o álcool desliga nas Opções), pesca e covo de caranguejo, equipe de roupa de praia e fregueses que comem olhando pro mar.
- **Pesca:** compre o peixe pronto ou vá buscar na beira, no trapiche ou no costão, com dez varas. Peixe fresco dá gorjeta melhor.
- **Bebidas, duplos, triplos e Especial do Dia** (`BEBIDAS.md`): copos e sabores com estoque próprio, carne e ovo a mais no lanche, e um especial inventado por você no quadro do balcão.
- **O terreno é seu** (Obra → Pátio): desenhe o estacionamento, com corredores e vagas que os fregueses usam de verdade, e a faixa do drive-thru, com totem digital, painel, postes e jardineiras.
- **Conversas no balcão:** todo dia alguém para pra falar com você antes de pedir, e a resposta que você escolhe muda o pedido, a amizade, o que a rua comenta e quem volta dias depois.
- **Turmas, lousa de amanhã e preço justo:** gente que chega junta e brinda, um tipo de dia escolhido por você toda noite, e um balanço que diz por que a reputação mexeu.
- **Estações de serviço** (`ESTACOES.md`): equipamentos que se compram e se põem na loja, cada um com serviços e minijogos novos: montar e diagnosticar PC, microconserto de celular, oficina de bicicleta, teste de pisada, prensa de estampas, costura, looks, pintura de miniaturas, cartas e campeonato.
- **Vitrine da semana**: um palquinho em cada loja de prateleira. Você escolhe o setor, arruma cinco produtos e a rua vem atrás dele por alguns dias.
- **Provador de cosplay e camarim de moda** (`ESTILO.md`): o freguês descreve quem quer ser ou aonde vai, e você veste a pessoa em 3D com um acervo de 219 peças. 57 personagens originais e 57 ocasiões.
- **Costura, joias, pechincha e campeonatos geek** (`OFICIOS.md`): da bainha na máquina ao laudo da aliança, e encontros com mesas, torcida e pódio dentro da loja.
- **Oficina de robôs** (`ROBOTICA.md`): monte com peças achadas, compradas ou desmontadas, teste, venda e dispute a liga. Existe um clube que ninguém comenta.
- **Encomendas grandes** (`NEGOCIOS_NOVOS.md`): dezesseis tipos, do sofá ao cavalo de carrossel, com caminhão que se dirige.
- **Salão de beleza** (`SALAO.md`): corte, cor, unhas com cabine UV/LED, escalda-pés, esterilização, massagem, spa, e tatuagem e piercing de faz de conta.
- **Seu Bigode** volta quase todo dia, com pontas, trapaças e golpes, em qualquer negócio.
- **Demo & Testes** no menu, com o **Mod Menu**. Grava num arquivo separado da carreira.

O estado de cada sistema e o que falta: `PROGRESSO.md`. Desempenho e como medir: `DESEMPENHO.md`. Como escolher o próximo minijogo: `MINIJOGOS.md`.

## Pastas

- `assets/` — arte e áudio (Marin). Enquanto um arquivo não existe, o jogo gera um placeholder; a lista do que falta está em **Pausa → Visuais faltando** (só aparece rodando pelo editor).
- `data/` — conteúdo e números de balanceamento em JSON (cardápio, preços, clientes, funcionários, textos nos três idiomas).
- `src/` — código (Claude). `src/core` = sistemas centrais, `src/loja` = loja genérica, `src/ramos/lanchonete` = o que é só da lanchonete, `src/negocios` = os ramos, `src/varejo` = loja de prateleira.
- `tests/` — testes automáticos.

## Padrões do jogo

- `DIRECAO_ARTE.md` — forma, materiais, cor, luz, ícones e som. Leia antes de fazer qualquer modelo, tela ou som novo.
- `REFERENCIAS_VISUAIS.md` — fichas e referências de cada móvel e equipamento. `AUDIO.md` — cada som, o que faz e como foi medido.
- `fontes_blender/estudio/` — gera modelos, texturas e ícones. `fontes_audio/gerar.py` — gera os sons.

## Textos e idiomas

- Todo texto da tela sai de `Dados.t("chave")`. O português (`data/textos_ptbr.json`) é a referência; `textos_en.json` e `textos_es.json` têm as mesmas chaves. Falas de clientes, cores, materiais e ruas ficam em `conteudo_en.json` e `conteudo_es.json`.
- Texto novo ou mudado: escreva nos três arquivos e rode `python3 fontes_dados/conferir_idiomas.py` (chaves, `{marcadores}`, quebras de linha e português esquecido; `--longos` lista o que cresceu e pode não caber).
- Chave que falta num idioma aparece em português. Ids internos nunca se traduzem.
- Tamanho de letra sempre por `Tema.rotulo`, `Tema.botao` ou `Tema.letra`: quem usa número direto não obedece a opção de letra maior.
- Efeito que treme, pisca ou balança confere `Acesso.calma`. Aviso só por som precisa de uma linha em `LegendaSom.SONS`.
- Prints por idioma, opção e tela: `tests/prints_idiomas.tscn -- <pasta> es texto=2 contraste celular`.

## Testes

```
tests/rodar.sh                               # a suíte em 8 processos ao mesmo tempo (~5 min)
godot --headless res://tests/testes.tscn     # num processo só (`-- _teste_camera` roda um só)
godot --headless res://tests/dia_zero.tscn   # joga o Dia 0 inteiro (`-- cima` ou `-- inclinada`: na outra câmera)
godot --headless res://tests/testes_cidade.tscn  # prédios no chão, colisores justos, calçadas (~70 s, fora do rodar.sh)
godot --headless res://tests/teste_imperio.tscn  # rede, terrenos, banco, gerente (e teste_andares, teste_andar_clientes,
                                             # teste_equipe, teste_grau, teste_asfalto, teste_navegador, teste_cidade_lod)
godot --headless --fixed-fps 60 res://tests/teste_obra.tscn  # modo Obra com os gestos: paredes, portas, desfazer e refazer, save e as 12 aulas
godot --headless --fixed-fps 60 res://tests/teste_obra_sorte.tscn -- 1 5 150  # Obra com gestos sorteados (semente, quantas, gestos)
godot --headless --fixed-fps 60 res://tests/teste_filial_viva.tscn  # chegar e sair no meio do dia (`-- equipe` roda só uma parte)
godot --headless --fixed-fps 26 res://tests/teste_clientes_presos.tscn  # todo freguês servido senta, come e vai embora, com qualquer arrumação
godot --headless res://tests/teste_ritmo.tscn    # o que foi guardado ou adiantado pra não travar continua certo
godot -- --cozinha-teste                     # joga com a cozinha de teste (só na versão de depuração)
```
**Cozinha de teste** (`src/core/modo_teste.gd`): tudo liberado, estoque cheio e todos os equipamentos. **F7/F8** escolhe o prato, **F9** traz um cliente pedindo ele, **F10** repõe o estoque, **F11** põe os equipamentos que faltam. Não existe no jogo exportado.
Sai com código 0 se tudo passou. Peso na tela: `godot res://tests/medir_desempenho.tscn` (`-- cheia`: com todas as estações). Luz em várias horas: `res://tests/luz.tscn`.
Interface: `res://tests/prints_ui.tscn`. Cores dos móveis: `res://tests/prints_cores.tscn`. Proporções nas três câmeras: `res://tests/prints_camera.tscn -- <pasta> [vistas] [gente|moto]`. Prints do jogo rodando (precisa de tela): `godot res://tests/prints.tscn -- <pasta>`.
