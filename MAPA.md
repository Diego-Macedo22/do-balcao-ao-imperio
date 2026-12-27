# Mapa e navegação

O mapa não é um desenho à parte: sai dos mesmos arquivos que montam a cidade. Mudou a cidade, rode o gerador de novo.

## De onde vem

`python3 fontes_dados/mapa_cidade.py` (uns 25 s) lê o `.glb`, o layout, os colisores e o mobiliário, e grava:

| Arquivo | O que é |
|---|---|
| `assets/ui/mapa/cidade.png` | a cidade vista de cima, 3 px por metro |
| `assets/ui/mapa/passagem.png` | um pixel por metro: parede, rua, calçada ou livre |
| `data/cidade2/mapa.json` | malha das ruas com nome, bairros, letreiros, lugares e os marcadores |

Depois: `godot --headless --import`. Os ícones são de `fontes_dados/mapa_icones.py`; nomes e textos, `data/textos/mapa_*.json`.

## Quem faz o quê (`src/mapa/`)

- **`MapaCidade`**: a conta mundo ↔ mapa. O mapa fica no espaço do `.glb`; `encaixe()` põe esse espaço em volta da unidade onde se está. É a única conversão que existe: ninguém faz outra.
- **`RuasCidade`**: rota pela malha de ruas, e a pé pela grade até a porta. Os lotes construídos no jogo entram como parede (`Guia.lotes_no_mapa`).
- **`LugaresMapa`**: tudo que aparece no mapa, cada um com uma `ref` (`casa:kitnet`, `terreno:terreno05`, `poi:shopping_1`, `missao:...`, `ponto:x,z`). A chegada é a porta ou a frente de verdade.
- **`Guia`** (`loja.guia`): o destino, a rota, a próxima esquina, as setas no asfalto e o facho de luz. Fica no save (`Jogo.extra("mapa")`).
- **`Minimapa`**: na rua, a pé ou de moto. **`TelaMapa`** e **`VistaMapa`**: o mapa grande.

**Pra mandar o jogador a algum lugar:** `loja.guia.definir("casa:kitnet")`. Sem escolha dele, o guia segue sozinho a missão seguida, o pacote mais perto e a porta da casa nova, nessa ordem.

## Controles

| | Computador | Celular | Controle |
|---|---|---|---|
| Mapa grande | M | toque no mapinha | direcional pra cima |
| Zoom do mapinha | roda, + e −, Z | botões + e − | direcional pros lados, baixo |
| Mapa grande: andar | arrastar, WASD | um dedo | analógico |
| Mapa grande: zoom | roda no ponto da seta, + e − | pinça ou botões | direcional pros lados |

## Testes

- `tests/teste_mapa.tscn` (`-- _nome` roda uma prova): contas, chão do mapa contra a física, portas, rotas sem atravessar parede, bairros, filial, minimapa, mapa grande, toque de verdade, save.
- **A chave da kitnet:** `-- _kitnet`, `-- _robo_a_pe` e `-- _robo_de_moto`. No jogo: Demo & Testes → Mods → casa → **Bilhete da kitnet** põe o bilhete na calçada com o jogador na frente.
- Fotos: `tests/prints_mapa.tscn -- pasta rua,bilhete,mapa,mapa_rota,moto lanchonete [toque]`.

## Regra nova

`draw_texture_rect` não segura a textura: quem carrega com `load()` dentro do desenho precisa guardar numa variável, senão ela sai branca.
