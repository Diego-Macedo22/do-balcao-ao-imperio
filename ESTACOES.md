# Estações de serviço

O caminho é sempre o mesmo: **compra o equipamento no computador → ele chega e é posto na loja (Obra) → o nível e a estação
destravam serviços → o freguês pede → minijogo → ele avalia → dinheiro, XP, prática e reputação.**
Sem a estação o freguês não pede aquilo. A dica `v_estacao` avisa quando dá pra ter uma nova e a ficha do móvel no computador
diz o que ela traz.

<!-- tabela -->
| Ramo | Estação | Abre no nível | Preço | Serviços que ela traz |
|---|---|---|---|---|
| Loja de tecnologia | Estação de robótica | 1 | R$ ? | Robô de brinquedo; Calibrar braço mecânico |
| Loja de tecnologia | Estação de diagnóstico | 7 | R$ 460 | Computador lento; Ligar tudo no lugar; Recuperar arquivos |
| Loja de tecnologia | Estação de limpeza | 7 | R$ 380 | Faxina no notebook; Trocar pasta térmica; Limpar consoles da vitrine |
| Loja de tecnologia | Palco da vitrine | 7 | R$ 390 | Vitrine da semana |
| Loja de tecnologia | Bancada de montagem | 8 | R$ 680 | PC sob medida; Turbinar computador |
| Loja de tecnologia | Microbancada de celulares | 9 | R$ 820 | Aplicar película; Tela colada; Trocar conector de carga |
| Loja de tecnologia | Computador de testes | 11 | R$ 980 | Formatar e configurar; Configurar rede da vizinhança; Comprar computador usado |
| Artigos esportivos | Prensa de estampas | 6 | R$ 540 | Nome e número na camisa; Uniforme do time de várzea |
| Artigos esportivos | Bancada de ajustes | 7 | R$ 430 | Personalizar capacete; Consertar barraca; Achar os pares das luvas |
| Artigos esportivos | Palco da vitrine | 7 | R$ 390 | Vitrine da semana |
| Artigos esportivos | Oficina de bicicletas | 8 | R$ 720 | Centrar a roda; Remendar pneu; Revisão completa da bike |
| Artigos esportivos | Laboratório da pisada | 9 | R$ 890 | Teste de pisada; Kit por modalidade |
| Loja de roupas | Prensa de estampas | 6 | R$ 540 | Estampar camiseta |
| Loja de roupas | Máquina de costura | 7 | R$ 520 | Ajustar a cintura; Remendo com estilo; Jaqueta personalizada; Botão que caiu; Rasgo no joelho; Bainha de jeans; Vestido na medida; Zíper quebrado; Blusa de dança; Vestido do zero |
| Loja de roupas | Palco da vitrine | 7 | R$ 390 | Vitrine da semana |
| Loja de roupas | Mesa de dobrar | 9 | R$ 360 | Juntar os pares de meia; Arrumar a mesa de dobrados; Mala de viagem |
| Loja de roupas | Camarim de looks | 10 | R$ 760 | Consultoria de estilo; Look completo, passado e embrulhado |
| Loja de roupas | Balcão da joalheria | 15 | R$ 1480 | Avaliar uma joia; Joia à venda; Polir pro casamento |
| Loja geek | Prensa de estampas | 6 | R$ 540 | Camiseta de fã |
| Loja geek | Máquina de costura | 7 | R$ 520 | Costurar capa de cosplay |
| Loja geek | Palco da vitrine | 7 | R$ 390 | Vitrine da semana |
| Loja geek | Mesa de pintura | 7 | R$ 440 | Pintar miniatura; Diorama da vitrine; Capacete de herói |
| Loja geek | Mesa de avaliação | 8 | R$ 480 | Avaliar e encapsular carta; Achar as repetidas; Montar baralho |
| Loja geek | Provador de cosplay | 8 | R$ 640 | Montar um cosplay; Cosplay de palco |
| Loja geek | Arena de campeonato | 10 | R$ 940 | Partida do campeonato; Narrar uma aventura |
| Salão de beleza | Balcão de piercing | 1 | R$ ? | Piercing |
| Salão de beleza | Laboratório da cor | 1 | R$ ? | Coloração; Mechas de fantasia |
| Salão de beleza | Cabine de estética | 1 | R$ ? | Limpeza de pele; Máscara de argila |
| Salão de beleza | Penteadeira de corte | 1 | R$ ? | Corte de cabelo; Corte na máquina; Escova e penteado; Escova com volume; Tranças; Babyliss; Corte completo; Me surpreenda!; Penteado de festa; Corte ousado; Cabelo de volta; Transformação total |
| Salão de beleza | Estação de esterilização | 1 | R$ ? | Esterilizar os kits |
| Salão de beleza | Estúdio de tatuagem | 1 | R$ ? | Tatuagem; Tatuagem colorida |
| Salão de beleza | Lavatório | 1 | R$ ? | Lavar o cabelo; Hidratação |
| Salão de beleza | Maca de massagem | 1 | R$ ? | Massagem relaxante; Pedras quentes |
| Salão de beleza | Mesa de manicure | 1 | R$ ? | Manicure; Francesinha; Unhas decoradas; Unha de gel; Alongamento de unha; Unha de noiva |
| Salão de beleza | Ofurô do spa | 1 | R$ ? | Dia de spa |
| Salão de beleza | Secadores de capacete | 1 | R$ ? | Cachos de capacete |
| Salão de beleza | Tronos de pedicure | 1 | R$ ? | Pedicure; Escalda-pés |
<!-- fim da tabela -->

## Onde fica cada coisa

| O quê | Onde |
|---|---|
| Tudo o que se escreve à mão: móveis, serviços, escolhas, dias especiais e textos nos três idiomas | `fontes_dados/estacoes.py` (e `fontes_dados/salao.py`) |
| O que ele gera (**não editar**) | `data/estacoes.json`, `data/servicos/*.json`, `data/textos/estacoes_*.json`, `assets/modelos/loja/*/est_*.glb` (com o argumento `modelos`) |
| Quais serviços a loja oferece agora | `src/oficina/servicos.gd` (`lista`, `estacoes`, `estacoes_pra_comprar`) |
| Cena do minijogo | `src/oficina/tela_oficina.gd` e `src/oficina/mini/` |
| Dias especiais e setor em alta | `src/oficina/eventos_ramo.gd` |

**Estação nova:** uma linha em `E`, os serviços com `sv(...)`, rodar `python3 fontes_dados/estacoes.py modelos`, importar
(`godot --headless --import`) e rodar `tests/teste_oficina.tscn -- <ramo>`: o robô joga cada serviço do começo ao fim.

## Dias especiais e setor em alta

- A cada três dias o ramo tem um dia especial (campeonato de cartas, corrida de rua, desfile, mutirão do computador lento...).
  O setor dele chama 1,8 vez mais gente e o serviço da estação paga mais. Só aparece se a loja já tem a estação.
- No dia especial a loja se enfeita sozinha: bandeirinhas na testeira (`varal.gd`) e seis em cada dez fregueses a caráter
  (`src/cliente/fantasia.gd`): orelhas de gato, chapéu de mago e capa de herói no encontro de cosplay, capacete na pedalada, véu no
  sábado das noivas. Dia especial novo precisa de uma linha em `DO_DIA` e outra em `CORES`; o teste cobra.
- A cada quatro dias um setor entra na moda (1,5 vez). Na loja de esportes é a **modalidade da vez**, com cartão no app do
  campeonato: serve pra loja não viver só de camisa de futebol.
- **Vitrine da semana** (`src/oficina/vitrine_tema.gd`, minijogo `mini_palco.gd`): no palco da vitrine você escolhe um setor aberto e
  arruma cinco produtos (os maiores atrás, o mais caro na luz). Fica 2, 3 ou 4 dias em cartaz e o setor chama 1,12, 1,3 ou 1,45 vez
  mais gente, conforme a nota. Os produtos aparecem no palco. Uma por unidade.
- Todo serviço paga pela nota (torto, bom, perfeito) e pela prática (0 a 4 estrelas, 12% cada), nunca pela demora.
- O **especialista** contratado atende as estações sozinho; os outros cargos não.

## O que ainda não existe

- Peça ou material gasto por serviço nas estações (tinta, papel, filamento): o preço já desconta o custo.
