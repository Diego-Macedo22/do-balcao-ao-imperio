# 08 — Técnico: como encaixar sistemas novos e o que está quebrado

Marcas: **[O-RODEI]** provei rodando na minha cópia · **[O-LI]** só li no código · **[H]** hipótese. Linhas = commit 9cbbbbf.
Provas: `/tmp/claude-0/s/177784691625/scratchpad/equipe/tec/jogo/tests/prova_08.gd` (rodar com `/tmp/claude-0/s/177784691625/scratchpad/equipe/tec/roda.sh b7 log`).

## 0. O que muda decisão
1. **Consertar o save antes de criar memória, fiado e promessa.** Hoje dá pra salvar no meio do dia e recarregar às 8h com o dinheiro (bug 3). Um fiado pago seria recebido duas vezes.
2. **Cliente com escolha no balcão: funciona, já testei.** Protótipo pequeno, passou com atendente e cozinheiro na equipe (seção 2a).
3. **O dia pode ficar sem saída** (bug 2). Uma escolha "acabou, desculpa" resolve o bug e já é a primeira situação do sistema novo.
4. Processador não é o aperto. O peso é desenho na tela: 217 a 264 chamadas no perfil mais leve. Sistema novo = dados e telas, não modelos novos.

## 1. Mapa
**Dia** (`fase` em jogo.gd:31: fechada → aberta → fechando → balanco)
- Manhã: `Loja._ready` (loja.gd:88) ou virada → `_preparar_dia` (1182): zera flags, monta rival, agenda o popup do dia, limpa clientes, `tempo_dia = 0`.
- Porta → `abrir_loja` (1252). `_process` (1274): conta 240 s, chama `_eventos_do_dia` (1142: crítico, rush, fiscal) e `_novo_cliente` (1373).
- 240 s → "fechando" (1296). Sem cliente e sem delivery (1298) → `_terminar_dia` (1343) ou hora da limpeza → `TelaBalanco`.
- "Próximo dia" → `proximo_dia` (1360): `TransicaoDia` → `Carreira.fim_do_dia` → `Jogo.fechar_dia` (jogo.gd:654: contas, XP, placar do rival, `dia += 1`, `DiaEspecial.sortear` 672, `iniciar_dia`, `salvar`) → `_preparar_dia`.

**Cliente**, tudo em `_novo_cliente`: tipo 1375–1385 · fixo 1390 · pedido 1392–1401 · festival 1402–1407 · crítico 1408–1411 · paciência 1422–1426 · entra na fila 1428–1430. **Delivery não passa por aqui** (delivery.gd:125).

**Pedido:** `Cliente.interagir` (cliente.gd:531) → `anotar_pedido` (loja.gd:1517) → `receber_lanche` (cliente.gd:556: nota, gorjeta 564–570, `registrar_atendimento`, fixo 585–587) → `lanche_entregue` (1538) → dinheiro no balcão ou mesa → `guardar_dinheiro` (1640). O dinheiro só entra ao recolher.

**Save:** `para_dict` jogo.gd:681, `de_dict` 697. Campo novo = `var` + zerar em `novo_jogo` (50) + `para_dict` + `d.get("x", padrão)`. Save antigo abre sem migração. `versao` é gravada e **nunca lida**. JSON devolve inteiro como decimal: sempre `int()`. `salvar()` também é chamado no meio do dia: loja.gd:1077, entregas.gd:106, modo_obra.gd:758/814, tela_computador.gd:736/743, obra.gd:84, especial_da_casa.gd:44.

## 2. Onde encaixar
### (a) Situação no balcão com 2–3 escolhas — [O-RODEI] protótipo pronto
Diff que aplica limpo no repo: `/tmp/claude-0/s/177784691625/scratchpad/equipe/tec/prototipo_situacao.diff` (117 linhas; faltam textos e conteúdo). Com ele, 5 testes existentes passaram (68/68 checagens).
- `Cliente.situacao = {}`: **marca, não estado novo**. `_atualizar_filas` (1433) reescreve `estado` de quem está na fila.
- Definir em `_novo_cliente` depois do pedido pronto. O pedido normal continua guardado atrás da situação.
- `Cliente.acao/interagir` no ramo "balcao" → `loja.abrir_situacao(c)` → `TelaSituacao extends TelaBase`.
- `cliente_aguardando_anotacao` (1455) precisa ignorar quem tem situação. **Sem isso o funcionário atende sozinho:** 0,8 s (atendente) e 1,8 s (cozinheiro sem atendente) depois de chegar [O-RODEI].
- Paciência para enquanto a tela está aberta (`_atualizar_paciencia`, cliente.gd:407). As telas **não** pausam o jogo; o resto da loja segue.
- Ir embora sem punir: `fila_pedido.erase`, `c.sair()`, `_atualizar_filas()`. Não usar `cliente_desistiu`: ela baixa a reputação.

Armadilhas:
- O jogador pode estar de moto: a fila trava atrás da situação. Dar um limite (ex.: 25 s) e o atendente resolve com a opção neutra.
- Pular com `tutorial` ativo, `Jogo.dia == 0`, crítico, ou outra tela aberta. No máximo 1 pendente por vez.
- Mudou a receita? Limpar `pedido.sem` e refazer a fala, como o festival faz (1405–1407).
- `_receita_nova` (2062) abre o livro logo depois de anotar: não abrir tela no mesmo instante.
- Fixo já chama `registrar_fixo` ao entrar: "veio hoje" vale mesmo se você recusar.

### (b) Memória por morador
- `Jogo.fixos[id]` já é salvo e zerado (hoje `{visitas, dia, ultima_nota}`). Somar `relacao`, `favorito`, `deve`, `promessa: {dia, tipo}` com `.get(chave, padrão)`.
- Ganchos: `registrar_fixo` (jogo.gd:286, chegada e nota) e `situacao_resolvida` (nova).
- Quem lê: `ClientesFixos.sortear` (peso; quem tem promessa pra hoje entra garantido), `.fala` e `.pedido`.
- Só existem 6 fixos, com 15% de chance por cliente a partir do nível 2. Promessa com data **não pode depender desse sorteio**: usar a agenda (c).
- Cliente comum não tem identidade (modelo sorteado). Pra lembrar dele, dar um id e virar fixo na hora.

### (c) Eventos marcados pra dias futuros
- `Jogo.agenda = [{dia, tipo, quem, dados}]`. Em `fechar_dia`, **depois** de `DiaEspecial.sortear` (ele troca `evento_dia` inteiro, dia_especial.gd:36), mover os de hoje pra `evento_dia["agenda"]`, junto de onde entra `placar_rival` (673).
- Hora do dia: `_eventos_do_dia` (1142), com `hora` 0–1 e `feito`, no molde do fiscal.
- Usar `dia <= hoje`, não `==`, pra não perder evento. Se a visita não coube (loja cheia), voltar pra agenda.
- Não usar `evento_dia["tipo"]`: ele só guarda um evento por dia.

### (d) Modificadores do dia
Uma função só, `DiaEspecial.mult(chave)`: multiplica o que existe pelas entradas de `evento_dia["mods"] = [{chave, valor, origem}]`, **com teto** (sugestão [H]: 0,6 a 1,6). Pontos que já existem:

| Efeito | Onde |
|---|---|
| Demanda | loja.gd:1284 |
| Paciência | loja.gd:1425 |
| Gorjeta no salão | cliente.gd:566 |
| Frequência do delivery | delivery.gd:102 |
| Gorjeta do delivery | delivery.gd:340, **hoje ignora evento e charme** |

`origem` serve pra tela dizer o motivo. Já multiplicam a gorjeta: tipo, funcionário, equipamento, combo, bloquinho, charme, cantinho e evento. Mais um sem teto dispara.

### (e) Objeto que fica na loja
- **Foto/presente:** peça em `data/construcao.json` com `na_parede`; o extra (`"foto": "bia"`) vai na entrada do layout e se salva sozinho. Modelo pronto: `DecoracaoViva` guarda o canal da TV assim (decoracao_viva.gd:60). Guardar o id, nunca a imagem.
- Entrega: `Jogo.encomendas.append(id)` + `entregas.criar_caixa`; o jogador coloca onde quiser e o modo Obra já entende.
- Bloquear a venda nos **dois** lugares: construcao.gd:187 e modo_obra.gd:532. Pôr `charme` no catálogo (sem preço vale 0).
- Se a `versao` do layout inicial subir, a loja salva é trocada pela nova e **some tudo** (loja.gd:214). Não mexer nessa versão.
- Vista de cima: na parede da frente (que abaixa) o quadro some. Sugerir fundo ou lados.
- **Bicho:** nó próprio fora de `pecas`, sem colisão com o corpo, criado em `_preparar_dia`, escondido com `modo_obra != null`, andando por `loja.nav`. Na vista de cima a mira pega o mais perto (vista_cima.gd `_buscar`): `acao()` devolve "" com cliente no balcão, senão ele rouba o botão. Só no térreo.

### (f) Previsão de amanhã
- Hoje o sorteio só acontece depois do balanço. Separar `sortear` em duas: `sortear_evento(n) -> Dictionary` (não mexe em `Jogo`) e a parte do rival, que depende do placar e fica na virada.
- Guardar `Jogo.amanha`; em `fechar_dia`: `evento_dia = amanha`, depois `amanha = sortear_evento(dia + 1)`. Save sem `amanha`: sortear na hora.
- Manter `sortear(n, rng, lista)` como atalho: `_teste_dia_especial` chama direto.
- Festival: conferir de novo na virada se a loja ainda faz a receita. O fiscal não deve aparecer na previsão (ou só como boato).
- Mostrar no balanço e na folhinha do `TransicaoDia`, não em mais um popup (bug 5).

### Teste novo
Função `_teste_x` + linha no `_ready` de tests/testes.gd. O `_ready` desliga mesa, tutorial, cidade e cartão de receita: religar no teste se precisar.

## 3. Bugs
### Alta
1. **Novo jogo e Demo apagam o save sem perguntar** [O-RODEI]. main.gd:68 → 191 → `novo_jogo` salva (jogo.gd:86). Save do dia 30 com R$ 9.999 virou dia 0 com R$ 120 ao tocar no personagem. Conserto: confirmar se há save; Demo em arquivo separado.
2. **Dia sem saída** [O-RODEI]. O cliente nunca desiste (decisão do Diego) e o dia só fecha com a loja vazia. Sem estoque e sem dinheiro: 20 min depois de fechar, 2 clientes parados e "fechando". `cliente_desistiu` (1683) não tem quem chame; "perdidos" é sempre 0. Frequência no jogo real: [H]. Conserto: opção "acabou, desculpa".
3. **Save no meio do dia repete o dia com o dinheiro** [O-RODEI]. Mover um móvel aos 200 s salva; ao recarregar: 8h, R$ 620 mantidos, vendas do dia 0, e o crítico marcado como já visto não volta.
4. **Fechar o app perde o dia** [O-LI]. Ir pro fundo só abre a pausa (loja.gd:2107), e no balanço nada foi salvo ainda.
   - Conserto de 3 e 4 juntos [H, não testei]: salvar `registro`, `tempo_dia` e `fase`; ao carregar, continuar da mesma hora sem os clientes; salvar em `APPLICATION_PAUSED` e ao abrir o balanço.

### Média
5. **O popup do dia abre por cima da folhinha "Dia N"** e, quando ela sai, o jogador fica solto com o popup aberto [O-RODEI]. transicao_dia.gd:225 libera sem olhar se há tela. Todo dia do 2 ao 61 teve popup no sorteio. Conserto: texto dentro da folhinha, ou abrir no `depois`.
6. **Receitas impossíveis entram no pedido** [O-RODEI]. `receitas_possiveis` (2019) só filtra pizza. Na demo, 19% dos pedidos são cachorro-quente e não há fogão; ele custa R$ 450 e o jogo não avisa. Conserto: filtrar por `Proteina.ONDE`.
7. **Festival de receita que a loja não faz** [O-RODEI]: massa liberada sem forno, 197 de 458 festivais foram de pizza. jogo.gd:672 usa `receitas_disponiveis`.
8. **Save cortado no meio some** [O-RODEI]. `salvar` escreve direto no arquivo; com metade dele, `carregar()` dá falso e o "Continuar" desaparece. Conserto: gravar em `.tmp`, renomear, guardar `.bak`.
9. **Balanço errado** [O-RODEI]. Devolução conta como compra em dobro: gastou 15, recebeu 15, aparece 30 (modo_obra.gd:583, 755, 811). Melhoria de R$ 300 não entra no lucro. Multa também não, e prêmio de obra entra como venda (obra.gd:81) [O-LI].
10. **No Dia 0 dá pra vender a cozinha** [O-RODEI]. construcao.gd:191 libera todo móvel ainda na caixa. Vendi 6 peças: R$ 120 → R$ 1.200, abri o Dia 1 sem chapa, e contratar cozinheiro dá erro de script (loja.gd:1057).

### Baixa
11. Vender o fogão ou a pia principal tendo outro: `loja.fogao`/`loja.pia` fica vazio até recarregar [O-RODEI].
12. Caixa de ingrediente no chão na virada volta ao estoque depois do save: 4 na memória, 1 no arquivo [O-RODEI].
13. Especial da casa aparece como "receita_especial_casa" no balanço (tela_balanco.gd:104; usar `Dados.nome_receita`) [O-RODEI a chave].
14. Relógio para em "fechando": entrega feita depois de fechar não atrasa [O-RODEI o relógio].
15. Com a fila vazia, o cliente já nasce "balcao" a 10 m: perde paciência cheia andando e nunca comenta o charme [O-RODEI o estado].
16. O crítico pode não vir se a loja estiver cheia ou se sair um fixo no sorteio [O-LI].

## 4. Desempenho
Medido neste PC, 7 clientes, máquina dividida com a equipe. **Não medi em celular.**

| Todo quadro | µs | | Por evento | ms |
|---|---|---|---|---|
| 7 clientes | 83–113 | | `receitas_disponiveis` | 1,9–3,3 |
| `loja._process` | 18–29 | | `reconstruir_navegacao` | 2,4 |
| `hud._process` | 20–26 | | `Jogo.salvar` | 0,5 |
| jogador (física) | 18 | | `charme_estrelas` | 0,06 |

- **Maior ganho fácil:** `receitas_disponiveis` recalcula os ingredientes pra cada receita e roda 1 a 2 vezes por cliente. Calculando uma vez só: 3,3 → 0,19 ms, mesma lista [O-RODEI]. No celular pode ser um tranco a cada chegada [H].
- Todo quadro sem precisar [O-LI]: textos do HUD (hud.gd:166), `pedido.resumo()` por cliente (13 µs), `quantidade_sujeira()` por cliente, caminho do som (loja.gd:1316) e céu com a loja fechada. Pouco ganho: fazer só se mexer ali.
- Desenho (7 clientes, `medir_desempenho`): ultra 348–510 chamadas, normal 337–365, desempenho 217–264; 580 a 870 mil triângulos no mais leve; 80 MB de textura.
- Peças com malha demais: bancada de montagem 70, moto 45, lixeira 26. Juntar malhas paga o bicho e as fotos.
- **Orçamento sugerido [H]:** nada de `_process` em sistema novo, só na virada, na chegada ou na escolha. Até +10 chamadas de desenho (1 bicho + 3 fotos), +1 personagem no máximo, foto até 256 px, agenda até ~50 itens.

## 5. Ordem que eu faria
1. Save (1, 3, 4, 8) → 2. recusar pedido e receitas possíveis (2, 6, 7) → 3. popup na folhinha (5) → 4. agenda, memória e previsão → 5. situação no balcão → 6. foto e bicho. Os bugs 9 e 10 cabem em qualquer etapa.

## 6. Não verifiquei
Celular de verdade e FPS; sair do app no Android; a suíte completa com o protótipo (rodei 5 testes); a situação com moto, delivery e vista de cima ao mesmo tempo; quantas vezes o jogador real cai no bug 2.
