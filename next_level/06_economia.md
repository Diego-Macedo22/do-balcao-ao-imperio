# 06 · Economia: 30 dias simulados, problemas, ajustes e faixas seguras

**Marcas.** [O] li no código ou rodei no Godot (cópia isolada) · [H] resultado do modelo, que depende de suposições · sem fonte da web neste arquivo.
**Modelo:** `equipe/economia.py` (lê os `data/*.json` do repo, ~2 s). `--validar`: **1045 de 1045** valores de preço, pagamento, gorjeta, nota, intervalo, meta, nível, charme e delivery batem com o jogo rodando [O].
**O que é hipótese:** os segundos de mão e a taxa de erro de cada perfil (`PERFIS` no arquivo). Refiz com as mãos 30% mais rápidas e 30% mais lentas: os achados 1 a 4 e o pacote A se mantêm. As linhas de código são da árvore de trabalho de hoje, que está sendo editada.

## 0. O que muda decisão
1. **Subir muito o preço sempre compensa** [H]: a 1,6 o iniciante vai de 158 pra 331/dia e o bom de 275 pra 438 (o excelente tem o pico em 1,3: 408 → 518). Baixar nunca compensa. O preço não é escolha, é resposta certa.
2. **"Vem mais gente" não vale nada.** A loja cheia já recusa 8 a 12 clientes por dia, porque o gargalo é a mão do jogador e só cabem 7 (jogo.gd:343). Reputação 3 → 5 vale +3% a +4%; boato de +20% vale −1% a +1% [H].
3. Por isso, na lousa nova, **"Preço de amigo" é armadilha (−17% a −30%)**, **"Almoço pra firma" dá +1% a +3%** e **"Só no capricho" ganha de tudo (+18% a +26%)** [H].
4. **A meta do dia fica impossível a partir do nível 6 ou 7** e o nível 10 não libera nada. 122 dos 132 desbloqueios saem até o nível 5 [O].
5. **O iniciante não quebra jogando normal.** O risco aparece pra quem joga muito mal e ainda dá 10% ou mais dos lanches de graça, gasta tudo e contrata sem guardar reserva, ou baixa o preço pra 0,7 [H].

## 1. Tabela (preço 1,0; média de 40 partidas; R$) [H]
"Custos" = estoque comprado + contas + salários + multas. "Investido" = melhorias somadas. Não inclui fiado/conversas (seção 4) nem recompensas da Obra.

| Dia | Perfil | Clientes | Receita | Custos | Lucro | Em caixa | Investido | Nível | Reput. |
|---|---|---|---|---|---|---|---|---|---|
| 1 | iniciante | 5 | 99 | 55 | +44 | 164 | 0 | 1,2 | 3,5 |
| 1 | bom | 7 | 148 | 55 | +93 | 213 | 0 | 2,0 | 4,1 |
| 1 | excelente | 9 | 194 | 55 | +138 | 245 | 14 | 2,0 | 4,4 |
| 2 | iniciante | 6 | 113 | 60 | +53 | 217 | 0 | 2,0 | 3,8 |
| 2 | bom | 9 | 173 | 79 | +94 | 167 | 140 | 3,0 | 4,6 |
| 2 | excelente | 12 | 243 | 131 | +112 | 171 | 200 | 3,0 | 4,8 |
| 3 | iniciante | 8 | 133 | 135 | **−2** | 215 | 0 | 3,0 | 3,7 |
| 3 | bom | 10 | 218 | 132 | +86 | 159 | 234 | 3,6 | 4,7 |
| 3 | excelente | 13 | 302 | 142 | +160 | 223 | 307 | 4,0 | 5,0 |
| 5 | iniciante | 10 | 173 | 136 | +37 | 215 | 76 | 4,0 | 3,5 |
| 5 | bom | 12 | 284 | 158 | +127 | 178 | 456 | 5,0 | 4,5 |
| 5 | excelente | 15 | 417 | 165 | +252 | 210 | 770 | 5,0 | 5,0 |
| 8 | iniciante | 10 | 205 | 143 | +62 | 200 | 250 | 5,0 | 3,5 |
| 8 | bom | 14 | 392 | 160 | +231 | 204 | 970 | 6,0 | 4,8 |
| 8 | excelente | 18 | 522 | 218 | +304 | 225 | 1626 | 7,0 | 5,0 |
| 12 | iniciante | 10 | 232 | 136 | +95 | 200 | 587 | 6,0 | 3,7 |
| 12 | bom | 15 | 443 | 204 | +239 | 216 | 1875 | 7,0 | 4,9 |
| 12 | excelente | 18 | 531 | 220 | +310 | 241 | 2836 | 8,0 | 5,0 |
| 20 | iniciante | 13 | 373 | 197 | +176 | 203 | 1828 | 8,0 | 4,7 |
| 20 | bom | 15 | 484 | 231 | +252 | 513 | 3515 | 9,0 | 4,9 |
| 20 | excelente | 18 | 751 | 249 | +502 | 342 | 5562 | 10 | 5,0 |
| 30 | iniciante | 13 | 403 | 208 | +195 | 372 | 3463 | 10 | 4,6 |
| 30 | bom | 15 | 602 | 255 | +347 | 315 | 6845 | 10 | 4,9 |
| 30 | excelente | 19 | 759 | 300 | +460 | 638 | 10098 | 10 | 5,0 |

O robô do Agente 2 fez 10/19/24 clientes nos dias 1/6/15 rodando no jogo: ele é o teto, meu "excelente" é humano.

## 2. Problemas
**Dinheiro**
- **Quando vira irrelevante:** as 52 compras úteis somam R$ 17 mil. Acabam no dia 44 (excelente), 59 (bom) e 84 (iniciante) com preço 1,0; com preço 1,6, nos dias 38/42/52 [H]. Dentro dos 30 dias o dinheiro ainda importa. **Não precisa subir aluguel**: testei e só machuca o iniciante (acumulado de 30 dias −20%).
- **Falir/travar:** jogando normal, 0% das partidas no vermelho, até com um iniciante muito ruim. Vai pro vermelho em 100% com esse jogador e preço 0,7, e em 97% se ele contratar e comprar tudo o que dá, sem guardar reserva [H]. Não existe demitir, e as contas descontam sem piso (jogo.gd, `fechar_dia`) [O]: a dívida só cresce. O texto diz "O tio cobriu desta vez", mas o tio não cobre nada.
- **Dia 3 é o aperto:** calma acaba, primeira reposição grande, lucro ~0 pro iniciante.

**Compras que não valem** (perfil bom, loja média; ganho por dia, erro ±3) [H]
| Compra | Custo | Efeito/dia | |
|---|---|---|---|
| Salsicha + fogão · com 3 molhos | 330 · 540 | −5 · **−19** | cachorro (R$ 9–13) ocupa a vaga de lanche melhor |
| 3 recheios de pastel | 310 | **−10** | idem |
| Cubas médias + picles + ketchup + mostarda | 820 | −6 | tudo isso só pro Clássico |
| Mesas extras | 200 cada | 0 | quem não senta come em pé e paga igual |
| 2ª máquina de bebida · 2ª vitrine de extras | 220 · 420+ | −1 · −3 | a chance de pedir não sobe com variedade |
| Spray | 120 | negativo | só depois dele aparecem manchas (loja.gd:2107) [O] |
| Frango (+ fogão + maionese) | 640 | não medido | R$ 640 por **um** lanche, com margem 11,2 (x-bacon: 10,2) |

**Boas demais:** refri (R$ 180, +38/dia, paga em 5 dias; bebida e extras não gastam estoque) e estufa de salgados (R$ 380, +26 a +33). **Boas:** manjericão (60, +18), milho+catupiry+frango desfiado (260, +24), enfeites de ~R$ 500 (+26), jarrinha (150, +12).
**Equipe (bom):** cozinheiro +48/dia já pago o salário; com garçom +63; do 3º em diante não rende mais (os 5: +46). No jogo, treinar o cozinheiro **não aumentou a produção** (11 clientes no nível 1, 5 e 10) [O]: um pedido por vez, preso aos 30 s de chapa.

**Cedo/tarde demais**
- **Pizza tarde:** é a melhor margem do jogo (R$ 21–27 por pedido, contra 5–12 dos lanches), abre no nível 3, mas custa R$ 980: compra no dia 17 (excelente), 23 (bom), depois do 30 (iniciante) [H].
- **Azeitona cedo:** nível 3, mas só serve com champignon (nível 5) ou presunto (9) [O].
- **Buraco no fim:** níveis 6, 7, 8, 9 e 10 liberam 5, 2, 2, 1 e **0** coisas [O]. O nível 10 chega no dia 17/21/27 [H]: dali em diante só resta juntar dinheiro.
- **Meta** `6 + 2×(nível−1)`: batida em 15% dos dias 1–10 pelo bom e **0% depois do 11** por todos [H].

**Exploits**
- Preço 1,6 (acima). Lanche faltando até 2 ingredientes paga o **preço cheio** (pedido.gd:239: só não paga com nota < 1,5) e a reputação que ele perde não custa nada.
- Trocar de candidato é grátis e infinito; "dorme em pé" é 20% mais barato **e** 10% mais rápido que o normal [O].
- Cozinheiro gasta **4** asinhas por balde, o jogador 1 (funcionario.gd:487; asinha não conta como proteína): custo R$ 21 num prato de R$ 24. É bug, ainda aberto [O].
- **Já consertados por alguém da equipe enquanto eu trabalhava** (conferi no código): vender a mobília do Dia 0 (dava ~R$ 1.400), receita pedida sem fogão, estorno virando custo, melhorias e multas fora do lucro. E o **cliente que nunca sentava e não deixava o dia fechar**: rodei as 4 cadeiras com o `navegacao.gd` novo, todas ok (antes, a de (4,15; 3,40) prendia sempre) [O].

## 3. Ajustes recomendados (antigo → novo)
**Pacote A: fazer primeiro** [H]
| O quê | Antigo → novo |
|---|---|
| Intervalo base (config.json; jogo.gd:329) | 13 s fixo → **22 s − 0,6 por nível acima do 1** (nível 10: 16,6 s) |
| `calma_primeiros_dias` (pra dias 1–3 ficarem iguais) | [2,2; 1,6; 1,25] → **[1,3; 0,97; 0,78]** |
| "Achou caro" (novo, na nota do cliente) | nada → preço justo = **0,95 + 0,05 × reputação**; a cada 0,10 acima dele, −0,4 de nota e −20% de gorjeta |
| Meta do dia (progressao.json, jogo.gd:605) | 6 + 2/nível, máx. 30 → **6 + 1/nível, máx. 14** |

Lucro por dia (dias 10–30) conforme o preço, antes → depois:
| Perfil | 0,85 | 1,0 | 1,15 | 1,3 | 1,6 | Acumulado 30 dias (preço 1,0) | Meta batida (dias 1–10 / 11–20 / 21–30) |
|---|---|---|---|---|---|---|---|
| iniciante | 94 → 93 | 158 → 158 | 206 → **200** | 259 → 159 | 331 → 37 | 3833 → 3856 | 8/0/0% → 63/57/12% |
| bom | 188 → 188 | 275 → 264 | 347 → **321** | 402 → 231 | 438 → 50 | 7153 → 6925 | 15/0/0% → 100/99/86% |
| excelente | 318 → 308 | 408 → 388 | 483 → **401** | 518 → 270 | 474 → 57 | 10683 → 10210 | 80/0/0% → 100/99/99% |

O melhor preço vira 1,0 a 1,15. Reputação 3 → 5 passa a valer +5% (iniciante), +11% (bom) e +27% (excelente). Ninguém vai pro vermelho. A meta fica fácil pro bom; se quiser desafio, usar "média dos últimos 3 dias" (batida em 70% a 100% dos dias pelos três).
**Limite:** o pacote A *não* faz boato valer dinheiro (−2% a +5%): a mão continua sendo o gargalo.

**Pacote B: cartas da lousa** (data/bairro.json) [H]
| Carta | Hoje | Novo | Fica |
|---|---|---|---|
| Só no capricho | gorjeta ×1,4 | **×1,1** (exigente ×3 fica) | +9% a +12% |
| Prato do dia | ×1,5 | igual | +6% a +12% |
| Preço de amigo | 0,85, intervalo 0,8 | **0,90 e fritas/bebida/extra ×1,6** ("barato, o povo leva mais coisa") | +2% a +13% |
| Almoço pra firma | gorjeta ×1,2 | **×1,2 e +3 lugares na janela** | bom +3 a +8%, excelente −1 a +5%; iniciante até +32%, com mais trabalho depois de fechar |
| Dia de prosa | intervalo 1,2 | igual (custa 0 a −3%; com o pacote A, até −12% pro excelente) | paga em amizade |

A fama **"Casa do Povo"** tem o mesmo defeito: exige preço ≤ 0,87, e a 0,85 custa 17% a 23% do lucro pra ganhar nada. Dar a ela o mesmo "leva mais coisa".

**Pacote C: compras**
- Kit pizza: forno 700 → **420**, bancada 280 → **170**. Chega no dia 11/15/24 (excelente/bom/iniciante) em vez de 17/23/depois do 30; acumulado +6% a +13% [H].
- Cachorros **+R$ 5** e pastéis **+R$ 4**: de −3 a −28/dia pra +1 a +6/dia [H]. Alternativa sem mexer em preço: deixar **tirar receita do cardápio**.
- Especial da casa: `11 + 1,5/extra` → **`13 + 2/extra`** (4 extras: 17 → 21). Hoje um especial igual ao x-bacon custa R$ 14 contra R$ 19 [O]; valor novo não simulado.
- Cozinheiro que treina deve **render mais**: 35 s → 28 s por pedido no nível alto dá +6% a +7% no acumulado [H].
- **Demitir** (com 1 dia de aviso) e o **tio cobrindo de verdade**: se fechar negativo, o caixa volta a R$ 60 uma vez por semana, sem juros. Não é empréstimo (que está adiado); é o texto que já existe virando regra. Proposta não simulada.
- Níveis 7–10: puxar pra lá parte dos 48 itens do nível 3.

## 4. Faixas seguras pros sistemas novos

**Teto por dia, somando tudo** [H] (saída: até ~¼ do lucro do iniciante; entrada: até ~10–12% do lucro do bom)
| Fase | Lucro/dia inic. / bom / exc. | Pode SAIR | Pior soma de 3 dias | Pode ENTRAR |
|---|---|---|---|---|
| Dias 1–2 (nível 1–2) | 49 / 93 / 125 | R$ 0 | 0 | R$ 5 |
| Dias 3–5 (nível 3–4) | 25 / 109 / 203 | R$ 10 | R$ 60 | R$ 10 |
| Dias 6–15 (nível 5–7) | 88 / 217 / 305 | R$ 20 | R$ 100 | R$ 25 |
| Dias 16–30 (nível 8–10) | 178 / 290 / 447 | R$ 40 | R$ 180 | R$ 35 |

**Por sistema** (efeito no acumulado de 30 dias: iniciante / bom / excelente) [H]
| Sistema | Seguro | Limite: não passar |
|---|---|---|
| Calote + cortesia (lanches não pagos) | 5% dos clientes: −14 / −8 / −7% | 10%: −28 / −19 / −14%; quem joga muito mal quebra em 5% das partidas, e em **48%** com 15% |
| Desconto | 10% pra 20% dos clientes: −6 / −3 / −3% | 20% pra 30%: −16 / −11 / −8% |
| Gorjeta de fiel | +R$ 3 em 15% dos clientes: +7 / +5 / +3% | +R$ 6 em 25%: +22 / +14 / +9% |
| Prato do dia | +15% no valor, 35% dos pedidos: +14 / +10 / +7% | +25% em 50%: +30 / +24 / +17% |
| Boca a boca | qualquer valor até +40% de gente: 0 a +4% | não quebra nada, mas também **não se sente**: dar junto gorjeta, "leva mais coisa" ou preço justo maior |

**Conferindo os números que já entraram** (`data/bairro.json`: fiado desde o dia 3, 3 conversas/dia, teto R$ 60) [H]
| Postura do jogador | Iniciante, dias 3–10 | Iniciante, 11–30 | Pior 3 dias (iniciante / bom) |
|---|---|---|---|
| Sempre "por conta da casa" | −R$ 16/dia (**⅓ do lucro**) | −R$ 28 | R$ 132 / 202 |
| Sempre pendura no caderninho | −15, voltam 7 | −24, voltam 20 | R$ 93 / 122 |

- **Pendurar está ótimo**: quase tudo volta, dá história e custa pouco. **Cortesia toda vez passa raspando**: o iniciante tem ~R$ 200 em caixa.
- Ajuste: condição `caixa` do fiado **60 → 120** até o dia 7, e no máximo **1 cortesia por dia até o nível 5**.
- `gorjeta_degrau` até 1,25 rende só R$ 4 a 9/dia: seguro, dá pra ir a **1,5**.
- É conta por cima: sem as conversas de fama, rival e crítico, o fiado aparece um pouco mais aqui do que no jogo.

## 5. Não verifiquei
- Tempo de mão com gente de verdade. **Um teste cronometrado do Diego (3 dias de jogo) calibra tudo.** O modelo não vê a graça, só o dinheiro.
- Cidade, obra (recompensas de R$ 150 a 500), chapa grande e fritadeira dupla não estão no modelo. O delivery está simplificado.
- 28% (excelente) a 54% (iniciante) dos clientes são servidos **depois** das 240 s [H]; com a equipe no jogo foram 5 de 11 [O]. Mais lugares = dia mais comprido, não mais rápido.
- Os pacotes A, B e C foram simulados separados, e no modelo, não no jogo. Testes: `equipe/economia_testes/`.
