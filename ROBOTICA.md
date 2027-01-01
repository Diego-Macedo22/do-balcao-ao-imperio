# Oficina de robôs (loja de tecnologia)

Estação `est_robotica` (nível 10 da loja, R$ 1.150). Sem freguês esperando, tocar nela abre a oficina; com freguês, atende o serviço dele.

## Como se joga
1. **Peças** (12 tipos, 43 modelos, 9 raros, 7 lugares obrigatórios + sensor e ferramenta): kit do primeiro dia, usadas do dia, novas pelo preço
   cheio, caixa de descarte, montes de sucata na rua (leva 2 de 4), desmontar usados da bancada e sobras de conserto. As raras só saem de sucata
   e do clube. Cada peça tem conservação: gasta com o uso, dá pra reformar até 92%.
2. **Montar**: cada troca mostra o que ganha e o que perde. Os atributos são números de verdade (kg, N, m/s, segundos) e é com eles que o robô
   anda nas provas; não há sorteio de resultado.
3. **Testar**: pista, casa, entrega, corrida (e sumô na liga). Teclado, mouse ou dedo. Mexeu no robô, testa de novo.
4. **Vender**: encomendas com função, requisitos, prazo e cor, ou um anúncio pra quem passa na loja. A marca tem nome e fama: marca conhecida
   atrai pedido mais exigente e mais caro.
5. **Liga do bairro**: rivais em sumô, corrida e entrega. A primeira vitória paga inteiro e dá uma peça; repetir paga um terço, uma vez por dia.
6. **Clube do Curto-Circuito** (secreto): com marca falada e vitórias na liga chega um convite com uma pista; a porta de aço com o raio fica num
   beco da cidade. Seis donos de robô em escada, peças raras e, depois, revanches diárias.

O serviço `robo_brinquedo` (freguês com robô quebrado) usa os minijogos da bancada.

## Onde está
| O quê | Arquivo |
|---|---|
| Números, preços, rivais, clube, estação | `fontes_dados/robotica.py` → `data/robotica.json` |
| Textos (3 idiomas) | `fontes_dados/robotica_textos.py` → `data/textos/robotica_*.json` |
| Regras e save (`Jogo.extra("robotica")`) | `src/robotica/robotica.gd` |
| Física do robô e regras das provas, sem tela | `sim_robo.gd`, `prova_robo.gd` |
| Cena das provas | `palco_robo.gd` |
| Desenho do robô e das peças | `modelo_robo.gd`, `foto_peca.gd` (`Vitrine`, prefixo `rob:`) |
| Tela da oficina | `tela_robotica.gd` |
| Sucata e porta do clube na cidade | `sucatas.gd`, `tela_sucata.gd` |
| Mod Menu | `src/laboratorio/cmd_robotica.gd` |

`estacoes.py` reescreve `data/servicos/tecnologia.json`; o serviço daqui leva `"de": "robotica"` pra não ser apagado.

## Testes
`godot --headless --fixed-fps 60 res://tests/teste_robotica.tscn` · fotos: `tests/prints_robotica.tscn -- <pasta> _fotos [jogo|toque|...]`
