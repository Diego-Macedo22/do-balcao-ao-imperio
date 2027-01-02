# Roupa dos personagens

Cada peça do corpo tem o material dela: pano é pano, couro é couro, metal é metal, pele é pele. Vale pra clientes, funcionários, avental e o guarda-roupa do jogador.

## Como funciona

| Parte | Onde |
|---|---|
| Separa as peças, arredonda o pano, mede a distância até a beirada | `src/core/roupa.gd` |
| Trama, dobras, costura, brilho do couro e do metal | `src/core/roupa.gdshader` |
| Avental e o que é costurado nele | `src/funcionario/avental.gd` (`Roupa.completar`) |
| Peças do guarda-roupa do jogador | `src/jogador/figurino_pecas.gd` (`DE_QUE`) |

1. `Visuais.modelo("personagem", ...)` chama `Roupa.vestir`. Ninguém mais precisa chamar, só quem repinta o corpo (`Aparencia`, `Escola`).
2. `Roupa.pecas` acha os pedaços soltos da malha. `Roupa._o_que_e` diz o que é cada um **pela forma e pelo lugar**, nunca só pela cor: cinto marrom e pele morena usam o mesmo quadrado da paleta.
3. Só pano e sapato ganham volume (cada triângulo vira quatro, curvado). Cinto, fivela, suspensório, bolsa e pele ficam firmes.
4. O vértice guarda a posição de descanso em `CUSTOM0`. Assim a trama não escorrega quando o corpo anda, e o shader compara o tamanho de descanso com o de agora: onde sobra pano, a ruga escurece.
5. Barra, punho e saia do avental são soltos: `Visuais.animar` avisa `Roupa.mexer`, e o shader balança no ritmo do passo.

## Materiais

`PELE`, `ALGODAO`, `JEANS`, `LA`, `MALHA`, `COURO`, `BORRACHA` (sola), `METAL` (fivela, botão, distintivo) e `LISO` (só a cor).

## Peso

- Um material só por paleta. Todo `.glb` trazia a própria cópia da paleta de 512 × 512: agora dividem uma.
- De longe a malha volta pros triângulos do modelo (nível de detalhe na própria superfície, sem pulo de cor).
- As malhas prontas vão assadas no jogo exportado (`tests/assar_modelos.tscn`, chave `roupa|`), porque montar no aparelho travaria a entrada do freguês.
- No gráfico **Baixa** fica o modelo original, sem nada disso. A troca vale na hora.

## Conferir

- `godot --headless res://tests/teste_roupa.tscn`: todos os corpos.
- `tests/prints_gente.tscn`: fotos de perto. `MATERIA=1` pinta cada peça pelo que o jogo acha que ela é; `+terno_marinho` mostra o jogador com uma peça do guarda-roupa; `TEMPO=1` compara o custo com e sem.

## Limites

- Não é simulação de pano: dobra e balanço são calculados no shader, a saia não colide com a perna.
- Cabeça, cabelo e rosto continuam como eram, a pedido do Diego (a textura é da roupa).
- Não foi medido em celular.

## Personalização de Mina e Marco

A criação, o retrato e a partida usam `Aparencia.boneco`. A paleta de origem dos seis modelos vem de `funcionario_cozinheiro_colormap.png`, com importação sem compressão de GPU. Ao adicionar outro corpo, confira a paleta e as ilhas UV antes de incluir o mapeamento em `Aparencia.PARTES`.

- A primeira linha da paleta reserva as casas 0 a 3 para olhos, calçados, calça e sola. `_preparar` identifica peças pela geometria do modelo em repouso, copia o degradê e desloca os UVs. O shader ainda recebe a classificação do tecido original.
- A exportação grava uma malha detalhada por corpo em `jogador|<caminho>`. Essa malha não contém material. A pintura parte do material original e atualiza uma textura própria por malha visível. O perfil de desempenho usa os mesmos UVs na malha simples.
- A roupa básica continua em `Jogo.aparencia`. A chave opcional `tintas` guarda as alterações por identificador de peça. A escolha explícita do conjunto tem prioridade sobre as cores do catálogo e não muda a roupa básica. Acessórios com `feitio` usam a primeira cor do desenho. Os chapéus de modelo pronto mantêm os acabamentos de fábrica.
- Para validar a exportação, execute `godot --headless res://tests/assar_modelos.tscn` e depois `godot --rendering-method gl_compatibility res://tests/teste_paleta.tscn -- assados fotos` com um display. A segunda cena compara o quadro do palco 3D após cada ação e grava capturas em `user://`. Para câmera e veículo, use `godot --headless --fixed-fps 60 res://tests/teste_moto_chao.tscn -- _aparencia semente=41`.
