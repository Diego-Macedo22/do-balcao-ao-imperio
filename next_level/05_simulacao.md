# 05 · Operação do restaurante e comportamento dos clientes

**Marcação.** [V] verificado com link (não usei web, então não há nenhum). [O] visto no código ou medido por mim numa cópia do jogo. [H] hipótese.
**Todo número de regra nova é [H]**: ponto de partida pra calibrar. Linhas citadas = commit `9cbbbbf`. O repo está mudando agora (`bairro.gd`, `lousa.gd`, `tela_conversa.gd`...), então procure pela função, não pela linha.

## O que decide

1. **ERRO GRAVE: na loja inicial, um cliente nunca senta e o dia não termina.** O lugar (4.15, 3.40) manda o cliente parar a 1,46 m da cadeira; ele só senta a menos de 1,4 m (`cliente.gd:203`). Fica "comendo" em pé pra sempre, a loja nunca esvazia e a porta não encerra o dia (`loja.gd:1298`, `porta.gd`). [O] Os **6 de 6** dias simulados sem o conserto não terminaram; nos 2 em que imprimi os clientes, era esse lugar. O trecho segue igual no repo agora. Conserto testado abaixo.
2. **Cobrar caro é a jogada certa pra quem trabalha sozinho.** Com 25 s por lanche, 5 dias simulados em cada preço (tabela abaixo): 150% vende o mesmo que 100%, com 4 clientes a menos, mais gorjeta e nota maior. [O] Preço não é estratégia, é "menos trabalho pelo mesmo dinheiro".
3. **O jogo promete e não cumpre.** No commit base, "Volto amanhã!" e "Nunca mais piso aqui!" não mudam nada: com nota 4,6 ou 2,0, os fixos fazem as mesmas 2,66 visitas por dia. [O, 600 dias simulados] O `bairro.gd` em andamento já ataca isso.
4. **Quase tudo no fundo da loja é tarefa, não decisão** (tabela mais abaixo). O que falta é aposta: preparar antes sem saber se vende.
5. **Princípio pras regras novas: gesto de carinho só o dono faz.** Funcionário frita, lava e cobra; café de cortesia, conversa e fiado são do jogador. Assim, contratar libera tempo pra gente, e evita o "fim vazio" que o DESIGN.md teme.

## Consertos pequenos antes das regras

| # | Problema [O] | Conserto |
|---|---|---|
| A | Cliente não senta (item 1) | `navegacao.gd:145 _mais_perto_livre`: hoje devolve a **primeira** célula livre do anel; devolver a **mais perto**. Na minha cópia: as 4 cadeiras funcionam, o dia fecha, 59/59 nos testes que rodei (mesa, layout, clientes, fixos, equipe; **não** rodei a suíte toda). Versão pronta: `equipe/sim5/navegacao_consertada.gd` |
| B | Mesmo com A, um lugar ruim numa planta do jogador pode travar o dia [H] | Rede de segurança: 10 s "comendo" sem sentar, sem rota → senta à força |
| C | Louça na mesa à noite é lavada de graça (`loja.gd:1223`); na pia, tira reputação (`:1349`). Compensa não recolher | Contar `pratos_na_mesa` sujos junto com `pia.suja` em `_terminar_dia` |
| D | 52,6% dos clientes comuns tinham o rosto de um fixo | Já em andamento no `_sortear_modelo`. Só conferir que o crítico também ganhou rosto próprio |
| E | "Ontem..." era verdade só 45% das vezes | Já existe `h["antes"]` no `jogo.gd` novo: usar pra escolher a fala |
| F | No commit base ninguém vai embora: `cliente_desistiu` (`loja.gd:1683`) só é chamado em teste, e "perdidos" fica sempre 0 | O `dispensar()` novo já conta perdidos. Apagar o `cliente_desistiu` antigo; não trazer a desistência de volta: o tom é calmo |

## Mapa da operação [O]

| Etapa | O que varia | O que o jogador controla | O que é sempre igual |
|---|---|---|---|
| Chegada | ritmo por reputação, preço e evento | preço; agora a lousa | sempre **um por um**, nunca em grupo |
| Fila | tamanho (3 a 7 clientes) | velocidade | paciência cai a 25%; ninguém desiste nem conversa |
| Pedido | receita, "sem X", fritas, bebida | bloquinho | ticket mostra tudo; nada pra lembrar |
| Preparo | ponto, montagem, ordem | quase tudo: **a melhor parte, não mexer** | pré-corte de manhã é grátis e sem relógio: sempre vale |
| Entrega | mesa ou em pé | ordem de entrega | sem gesto extra possível |
| Pagamento | gorjeta até 25% | caixa manual | dinheiro esquecido no balcão nunca se perde |
| Mesa/limpeza | sujeira a cada ~25 s | quando limpar | custo igual todo dia |
| Avaliação | 75% lanche + 25% espera | qualidade | vira um número só, que esquece rápido: 3 notas 1 derrubam 4,6→3,45; 14 bons clientes trazem 4,4 |

**Medição do preço** (robô servindo a 25 s por lanche, reputação 3, loja inicial, conserto A aplicado, 5 dias cada) [O]:

| Preço | Clientes | Vendas | Gorjetas | Espera | Nota | Fechou aos |
|---|---|---|---|---|---|---|
| 100% | 15 | R$ 227 | R$ 60 | 113 s | 4,8 | 390 s |
| 150% | 11 | R$ 236 | R$ 74 | 44 s | 5,0 | 303 s |

O robô é uma simplificação: monta sempre certo e gasta tempo fixo. O tempo real de uma pessoa eu não medi.

## Decisão ou tarefa? [O]

| Sistema | Hoje | Regra pequena que vira estratégia |
|---|---|---|
| Estoque / fornecedor | tarefa: repor antes de acabar; nada estraga | porções da véspera (regra 2) |
| Cardápio | tarefa: ligar tudo que liberou | tradição do dia da semana (regra 5) |
| Preço | decisão fraca (acima) | fala de quem acha caro + fama "Casa do Povo", já em andamento |
| Funcionário | decisão boa na contratação, depois só assistir | gesto só do dono (regra 1) |
| Limpeza | tarefa com custo fixo | bota de pedreiro (regra 4) |
| Manutenção | não existe | **não criar**: quebrar coisa é castigo, não graça |

## Regras novas, por diversão ÷ esforço

Fiado, "o de sempre", apelidos, indicação, boatos, fama e lousa **já estão sendo escritos** no `bairro.gd`/`lousa.gd`. Não repito; as regras abaixo se apoiam neles.

### 1. Cafezinho da casa — esforço P
- **Gatilho:** café na mão + cliente na fila ou esperando → ação "Oferecer um cafezinho".
- **Números:** custa R$ 1,50; 1 por pessoa por dia; precisa da máquina de café (R$ 220, nível 2).
- **Na hora:** +2 corações de paciência e uma fala. Se for conhecido, +1 de vínculo.
- **Dias depois:** desconhecido tem 60% de chance de voltar no dia seguinte (`Bairro.agendar`); devedor paga melhor (+10 na palavra). **A graça:** 3 visitas seguidas com café e a pessoa fica mimada; sem ele, −1 coração.
- **Falas:** "Opa, por conta da casa? Agora eu sou obrigado a gostar." / "Ué... cadê o meu cafezinho?"
- **Onde:** `cliente.gd acao()/interagir()` (hoje "esperando" só aceita o lanche); contador em `Bairro.pessoa(id)`.

### 2. Porções da véspera — esforço P/M
- **Gatilho:** escolheu a carta "Prato do dia" na lousa → aparece "Deixar pronto: 0 / 3 / 6 / 9".
- **Números:** o prato leva 35% dos pedidos (regra do festival, `loja.gd:1402`). Chance de vender tudo [O, conta]:

| Clientes no dia | 3 porções | 6 | 9 |
|---|---|---|---|
| 15 | 94% | 44% | 4% |
| 20 | 99% | 75% | 24% |
| 26 | 100% | 94% | 59% |

- **Na hora:** porção pronta = salada já cortada e carne que frita na metade do tempo. Os ingredientes saem do estoque na véspera.
- **Dia seguinte:** sobrou, perdeu. Uma linha no balanço: "Sobraram 3 X-Bacon. A equipe jantou bem."
- **Falas:** "Já tava pronto? Você lê pensamento?" / acabou: "Acabou o prato do dia? Então era bom mesmo."
- **Onde:** `tela_lousa.gd montar()`, `Jogo.amanha`, `jogo.gd fechar_dia` (onde o `precortado` zera), `chapa.gd _process`.

### 3. Dois que se conhecem — esforço P/M
- **Gatilho:** dois `amigos` (já no `bairro.json`) na loja ao mesmo tempo. Enzo e Bia se cruzavam em ~16% dos dias e nada acontecia. [O]
- **Números:** o segundo prefere a cadeira livre na mesa do primeiro; a paciência dos dois cai pela metade; ficam +10 s; 40% pedem mais uma bebida.
- **Dias depois:** 3 encontros → chegam juntos (um puxa o outro em até 10 s). O café da regra 1 segura a pessoa e ajuda o encontro: dá pra bancar o cupido.
- **Falas:** "Bia?! Senta aqui, tem lugar!" / "A gente se conheceu nessa mesa. Pode botar plaquinha."
- **Onde:** `loja.gd reservar_assento`, `terminou_de_comer`; contador em `Bairro.estado()`.

### 4. Turma — esforço M (o maior ganho visual)
Pedido do Diego, segundo a Marin: os 20 modelos extras vieram "pra possibilitar grupos de clientes" (`COMUNICACAO.md:1055`) e não existe código de grupo. [O]
- **Obra na rua:** a partir do dia 5, 10% por noite, dura 4 a 6 dias. Dois pedreiros chegam juntos perto do meio-dia (~80 s de jogo); 70% de chance de pedido igual. Média ≥4 → vem mais um no dia seguinte (até 4). Média <3 → 2 dias no Bigode. Deixam o dobro de sujeira. No fim da obra, dão tinta que sobrou pro modo Obra.
- **Turma da escola:** ~17h, com os modelos baixinhos (12, 16, 20, 24, 28). "A gente tem R$ 28 pros quatro, dá?" → **Dá / Faço três e divido / Hoje não.** Aceitou 3 vezes → encomenda de aniversário 3 dias depois.
- **Falas:** "Três iguais, chefe! E rápido, que o cimento seca." / "Tio, se a gente lavar o prato, vem com batata?"
- **Cuidado:** a loja começa com 4 cadeiras e até 7 clientes; a turma conta no limite, não soma.
- **Onde:** `loja.gd _novo_cliente` com um id `turma`, `reservar_assento`; escolha pela `tela_conversa.gd`.

### 5. Tradição da casa — esforço P (depois da 2)
- **Gatilho:** mesmo prato do dia, no mesmo dia da semana, 2 semanas seguidas.
- **Números:** +20% de gente nesse dia da semana; repetir o prato em dias seguidos perde força (35% → 25% → 15% dos pedidos).
- **Dias depois:** vira linha na previsão ("Quinta é dia de X-Bacon"). Quebrou a tradição: conhecidos reclamam, −1 coração, e ela só cai se quebrar 2 vezes.
- **Fala:** "Hoje não é dia de X-Bacon? Eu almocei pouco de propósito!"
- **Onde:** `lousa.gd virar()/previsao()`, `bairro.gd mult_intervalo()`. Falta definir a semana no jogo. Pra casar com a regra 6, sugiro semana de 5 dias (segunda a sexta), com pagamento na sexta.

### 6. Quinto dia útil — esforço P (dá ritmo ao fiado)
- **Gatilho:** todo dia 5, 10, 15... é dia de pagamento, com marca na previsão da lousa.
- **Números:** no dia: +25% de gente, mais combo, e os fiados vencem. Nos 2 dias antes: pedido de fiado sobe de 3% pra 12% por conhecido.
- **Simulação [O, com números H]:** ~2,4 pedidos por semana de 5 dias, ~R$ 53 na rua, 19% de perda (~R$ 10). Com o cafezinho da regra 1, a perda cai pra 10%. Simulei com teto de R$ 100 aberto e 24 conhecidos; o `bairro.json` hoje usa teto 60 e 4 abertos, mais apertado.
- **Falas:** véspera: "Amanhã cai o meu. Hoje eu sou só promessa." / no dia: "Caiu! Hoje eu quero com TUDO."
- **Onde:** `bairro.gd pendurar()` (trocar "2 a 4 dias" por "próximo pagamento"), `mult_intervalo()`, `lousa.gd previsao()`.

### 7. Abrigo da chuva — esforço M
Hoje "chuva" é só número: menos gente, nenhum visual em `src`. [O]
- **Gatilho:** dia de chuva, 2 a 3 vezes: alguém entra só pra não se molhar e fica perto da porta, sem entrar na fila.
- **Números:** fica 40 s. Sozinho, 15% pedem algo; com cafezinho, 60%, e entram pra memória do bairro. Pode esbarrar num amigo (regra 3).
- **Fala:** "Não vou pedir nada, tá? É só a chuva. ...Que cheiro é esse?"
- **Onde:** `loja.gd _novo_cliente` + estado novo "abrigado" em `cliente.gd`. Fazer só se a chuva ganhar som ou imagem.

**Juntas:** véspera de pagamento, chuva, 6 X-Bacon prontos. O pedreiro pede fiado, a Bia entra pra se abrigar, você gasta o café nela ou no pedreiro impaciente? É escolha com gente na frente, sem pressa de Overcooked.

## Reserva (uma linha cada)
- **Dia de jogo:** a TV de R$ 480 já tem canal de futebol e não faz nada; no dia de jogo, ela enche a loja.
- **Folga do funcionário:** ele pede uma tarde; aceitar rende felicidade e um favor depois.
- **Feira de rua na quinta:** verdura mais barata, caminhão atrasado.
- **Validade só pra folha:** murcha depois de 2 noites. Deixei fora porque cobra atenção sem dar graça.

## O que não verifiquei
- Efeito das regras no dinheiro de longo prazo (alinhar com quem cuida da economia) e no desempenho do celular.
- O travamento do item 1 em lojas remontadas pelo jogador, e se arrastar a cadeira solta o cliente. Medi só a planta inicial.
- As simulações usaram o jogo **antes** do `bairro.gd`/`lousa.gd`; repetir a do preço depois, porque fama e lousa mexem nele.
- Se café de cortesia todo dia vira obrigação chata: precisa de teste com gente.
