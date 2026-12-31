# Correios: a agência, das esteiras às encomendas especiais

O pacote é um só do balcão até a porta do destinatário. Ele mora em `Correio.estado()["pacotes"]`, vai pro save da unidade, e cada
sistema só muda onde ele está (`onde`, `lugar`) e em que pé está (`etapa`: recebido, pronto, viagem, chegada).

## O caminho de um pacote

1. **Balcão**: pesar e medir. O freguês paga o frete (peso × distância × pressa × `extra` das especiais).
2. **Esteira** (se tiver): puxa do balcão, leva pra mesa, tira da mesa e leva pra gaiola. Sem esteira, é na mão.
3. **Mesa**: os passos saem de `TelaCorreio.passos_de(p)`.
4. **Triagem** (se tiver): arrastar cada pacote pra saída do destino. O desviador automático faz isso pelo carimbo, mas suja e erra.
5. **Gaiola → malote → van**, ou a bolsa do carteiro no bairro.
6. **Despacho**: com 4 ou mais pacotes abre a ficha (rotas, peso, combustível, "Fica") e dá pra arrumar a carga.
7. **Virada do dia** (`Correio.virar_dia`): chega, quebra, derrete ou volta. O que teve fim vai pro livro, que o rastreio consulta.

## O que abre quando

Nível **da agência** (o próprio dela). Fonte: `fontes_dados/niveis.py` (`CORREIO` e `MOVEIS["correios"]`).

| Nível | Abre |
|---|---|
| 2 | conferir etiqueta, escolher o enchimento, rastreio (e o "não tinha ninguém em casa") |
| 2 | esteiras (entrada, reta, curva, saída; junção, desvio e passagem no 3, serpentina no 4) |
| 3 | mesa de triagem, ficha do despacho e carga da van, caracol de corrida |
| 4 | sorvete (gelado), furgão |
| 5 | tapete gigante, carimbeira |
| 6 | rota da ilha |
| 7 | desviador automático (até 2), mala diplomática |
| 10 | rota além-mar |

## Trabalhos de mão

| Passo | Classe | O que faz |
|---|---|---|
| etiqueta | `MiniEtiqueta` | comparar ficha e etiqueta, achar a linha errada, colar a certa. Quem deixa passar só sabe quando volta |
| bolha | `MiniBolha` | escolher plástico-bolha, papel ou flocos. `protege` (0 a 1) define a chance de quebrar; cacto estoura a bolha |
| furos | `MiniFuros` | seis furos sem cutucar o caracol, que passeia lá dentro |
| gelo | `MiniGelo` | quatro barras no isopor antes de o termômetro subir. `gelo` (0 a 1) define a chance de derreter |
| lacre | `MiniLacre` | pingar a cera até o ponto e bater o sinete no meio |
| triagem | `MiniTriagem` | os pacotes de verdade da linha, ao vivo |
| sensor | `MiniSensor` | limpar o leitor do desviador |
| carga | `MiniCarga` | encaixar os pacotes: nada em cima do frágil, primeira parada perto da porta. Sempre tem solução (`_resolver`) |

## Encomendas especiais

Campo `especial` em `data/correios.json` → `conteudos`. Vêm em 14% dos envios, depois que o nível abre.

| Coisa | Tipo | O que muda |
|---|---|---|
| Caracol de corrida | `vivo` | caixa com furos. Aguenta uma noite pronto e nenhuma solto; depois foge e se embala de novo |
| Balde de sorvete | `gelado` | isopor e gelo. Mesma regra da noite, mas derrete: reembolso. Endereço errado também derrete |
| Tapete gigante | `gigante` | sem caixa. Não entra em gaiola nem esteira: direto pra van, no lugar de três (quatro casas na carga) |
| Mala diplomática | `diplomatico` | não se abre nem se confere: lacre e carimbo. Frete × 2,6 |

## Devoluções

`Correio.porque_volta(p)` diz o motivo, e cada um se conserta de um jeito. O pacote volta na calçada com faixa vermelha e o motivo escrito.

- `carimbo`: carimbar de novo. `etiqueta`: conferir e carimbar.
- `rota` (gaiola errada): já está pronto, é só pôr na gaiola certa.
- `ausente` (4%): ninguém em casa. Sem multa; mandar de novo. Acontece uma vez só por pacote.

## Rastreio

8% dos fregueses vêm perguntar por um pacote de verdade: na estrada, parado aqui desde ontem ou entregue há pouco. `TelaRastreio`: achar o
código, ler a história dele e responder. Mentira derruba a nota. Se ele ainda está na loja, fica marcado ("o dono perguntou"): mandar no
mesmo dia sobe a nota do pacote, deixar pra amanhã custa reputação. O computador tem o cartão Rastreio com devolvidos e pacotes na estrada.

## Esteiras

- `MapaEsteiras`: o grafo. Refeito quando a Obra muda, nunca por quadro.
- `RedeEsteiras`: o que corre em cima. Um nó só, pacotes em MultiMesh.
- `PecaEsteira`: o móvel (virar alavanca, triar, pôr e pegar pacote).
- Peças: entrada, reta, curva, junção, desvio, passagem, serpentina, saída, triagem e automático.

## Equipe e agência sem o jogador

`EquipeCorreios`: atendente (recebe, entrega, responde rastreio), separador (embala tudo, inclusive as especiais, tria e leva), carteiro
(malotes, van, bairro). `NegocioCorreios` simula o dia quando o jogador está longe, com as mesmas funções de `Correio`.

## Como mexer

- Dados: `fontes_dados/correios.py`, textos (3 idiomas): `correios_textos.py`, modelos: `correios_modelos.py`, ícones:
  `correios_icones.py`. Os JSON de `data/` são gerados.
- Mod Menu: treinar cada minijogo, encomendas especiais, etiqueta errada, van cheia, freguês do rastreio.
- Testes: `tests/teste_correios`, `tests/teste_esteiras`, `tests/teste_correios_rua`. Fotos: `tests/prints_correios`, `tests/prints_esteiras`.

## Pendente

- Não há primeiros passos nem dica curta ensinando esteira e triagem: hoje quem ensina é a mão fantasma de cada minijogo.
- Na agência sem o jogador, ter esteira ou triagem ainda não acelera o dia (`NegocioCorreios.servir`).
- As fotos de `prints_correios` parte `moveis` não incluem as peças de esteira (estão em `prints_esteiras`).
