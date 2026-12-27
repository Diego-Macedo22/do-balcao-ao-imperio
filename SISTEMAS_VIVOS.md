# Sistemas vivos: segurança, arremesso, bairro, casa, rede, viagem e correios

O que entrou na expansão de gameplay (dezembro de 2026), como cada parte funciona, como testar na hora e o que ficou de fora.
Regra que vale pra tudo: **o acontecimento acontece no mundo**. O ladrão anda pela loja, a pizza dobra dentro da caixa, a moto sai voando. O aviso escrito só reforça.

## O que liga tudo: Acontecimentos

`src/core/acontecimentos.gd` guarda os últimos fatos da vizinhança, e `Eventos.aconteceu` conta na hora pra quem quiser ouvir. Quem causa o fato não conhece quem escuta: tirar um sistema não quebra os outros.

| Quem registra | Fatos |
|---|---|
| Segurança | `furto_desistiu`, `furto_evitado`, `ladrao_derrubado`, `ladrao_pego`, `roubo`, `ladrao_devolveu`, `bagunca`, `bagunca_fim` |
| Seu Bigode | `bigode_desmascarado`, `bigode_pego`, `bigode_recusado`, `bigode_proposta`, `bigode_boato`, `receita_copiada`, `sabotagem`, `copia_estragada` |
| Arremesso | `pancada_inocente`, `coisa_voou`, `veiculo_voou`, `arremesso_longo` |
| Bairro | `fiado_dado`, `fiado_pago`, `fiado_calote`, `apelido`, `boato`, `amizade` |
| Casa | `casa_nova`, `casa_decorada` |
| Viagem | `embalagem_dobrada`, `embalagem_nota10` |
| Correios | `pacote_entregue`, `pacote_perdido`, `correio_elogio` |

A rede social e as notícias leem essa lista.

## Arremesso (`src/arremesso`, `data/arremesso.json`)

- Segure o botão de arremessar com algo na mão: aparece a curva e o alvo acende. Solte e voa.
- **Encaixe:** carne cai na chapa ou no fogão, comida na bancada, caixa na estação que falta, louça na pia, pizza no forno ou na caixa aberta, lanche na mão de quem pediu.
- **Gente:** quem leva a pancada reage. Ladrão carregado larga o que pegou. Freguês inocente fica bravo e a loja perde um pouco de fama.
- **Vassoura e taco:** golpe de verdade. A vassoura arremessa longe, até veículo; o veículo dá a volta no ar, cai e retoma a rota.
- **Alvo novo:** entre no grupo `Arremessaveis.ALVO` e tenha `aceita_arremesso`, `ponto_de_encaixe` e `receber_arremesso`.

## Ladrões e segurança (`src/seguranca`, `data/seguranca.json`)

- Quatro ladrões com jeito próprio (Mão Leve, Dona Sacola, Larica, Zé Fininho) e os arruaceiros. Eles entram, olham produto, disfarçam, pegam quando ninguém está vendo e correm.
- **Dá pra impedir:** perguntar "Posso ajudar?", segurar, jogar algo, dar um susto com o taco. O que cai no chão volta a ser seu.
- **Equipamento:** câmera, alarme, antena da porta, espelho e cofre. Compra no computador, coloca onde quiser. Câmera, alarme e antena pifam com o tempo e se consertam na mão.
- **Vigia:** cargo novo. Faz ronda, repara em quem disfarça, corre atrás e põe arruaceiro pra fora.
- **Dosagem:** nada antes do dia 4 e do nível 3 nem durante as aulas; depois de um furto vem folga. Movimento, valor do estoque e nível aumentam o risco; proteção diminui. Em **Opções → Ladrões e confusão** dá pra escolher normal, pouca ou nenhuma.
- **Fecho do dia:** o balanço mostra o que foi levado.

## Seu Bigode em pessoa (`src/seguranca/bigode.gd`, `data/bigode.json`)

- O rival visita a loja disfarçado (turista, vovó, fiscal, planta, caixa de papelão), sempre com algo que entrega: o bigode aparece.
- **Planos:** copiar receita, sabotar, tirar funcionário, espalhar boato. Ele escolhe conforme o momento e lembra do que deu errado.
- **Consequência:** receita copiada vai pro restaurante dele, no pedestal e na placa, e tira freguesia. Dá pra ir lá e estragar a cópia.
- Descoberto, ele foge pela rua e dá pra correr atrás.

## Bairro, fiado e apelidos (`src/bairro`, `data/bairro.json`)

- **Fiado:** o freguês com vínculo pede pra pendurar. Você anota, dá por conta da casa ou recusa. Ele volta e paga no balcão, traz desculpa ou some; o sumido pode passar de fininho na calçada e ser cobrado ali.
- **Apelidos:** um anônimo contente volta com o mesmo rosto e o mesmo pedido, e você escolhe o nome.
- **Também:** "o de sempre", amizade que vira agrado, boatos, fama da casa e o caderninho ao lado da caixa.
- **Limites:** nada antes do dia 3, no máximo um pedido de fiado a cada 2 dias e 4 contas abertas.

### O que veio da branch `practical-ptolemy`

| | |
|---|---|
| **Adaptado** | vínculo, palavra (confiança), fiado, apelidos, boatos, fama e as falas, reescritos sobre os sistemas da `main` e em três línguas |
| **Novo aqui** | o devedor que passa de fininho na calçada |
| **Ficou lá** | lousa, turmas, histórias longas dos fixos, presentes em forma de móvel, mural e cafezinho |

Nada foi fundido automaticamente e a branch continua intacta.

## Casa do personagem (`src/casa`, `data/casa.json`)

- Kitnet, apartamento, casa com quintal e mansão, com porta na cidade. A mudança leva os móveis junto.
- Decorar é pegar, girar, guardar e pintar. O depósito passa móveis da loja pra casa e de volta.
- **Atividades opcionais:** cochilo, folga, café, banho, TV com fatos reais do jogo, música, livro, planta e horta. Sem fome, sono ou obrigação.

## Pra viagem e caixas de pizza (`src/embalagem`, `data/embalagens.json`)

- Só começa quando você monta o **Balcão de Embalagem** (computador, Cozinha, nível 4). Sem ele a loja funciona como sempre.
- **Pizza P, M ou G:** o freguês diz o tamanho e você escolhe a massa. Abrir, molhar, cortar e assar acompanham o tamanho.
- **Passo a passo:** mirar na pilha abre a caixa e põe a comida dentro, depois fechar e levar. Pizza maior que a caixa só entra **dobrada**, e o freguês repara. Caixa grande demais: a pizza escorrega.
- **Outras comidas:** caixinha (só o lanche), saco (lanche com acompanhamento), pote (pratos do Chef).
- **Quem pede pra viagem** não ocupa mesa e sai com o pacote nas mãos. A moto passa a levar tudo embalado. A equipe embala o que ela mesma faz.
- **Nota:** sem embalagem −1; aberta −0,6; dobrada −1,6; tamanho menor −1 por tamanho. Certinho rende gorjeta maior e a taxa da embalagem.

