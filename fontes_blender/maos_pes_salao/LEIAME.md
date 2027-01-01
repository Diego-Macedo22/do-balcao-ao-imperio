# Mão e pé do salão (manicure e pedicure)

## Arquivos (`assets/modelos/oficina/`)
| arquivo | triângulos | nós |
|---|---|---|
| **mao_chibi** (a que vale no jogo) | 3.819 | iguais aos da mao_delicada |
| **pes_chibi** (o que vale no jogo) | 5.124 (o par) | iguais aos do pes_delicado |
| separador_chibi | 764 | separador de dedos na medida do pes_chibi |
| mao_delicada | 4.617 | pele, unha_1 (mindinho) a unha_5 (polegar), punho |
| mao_gordinha | 4.621 | iguais |
| pes_delicado, pes_gordinho | 5.478 e 5.456 (o par) | pe_e e pe_d, cada um com pele, barra e unha_e1..e5 / unha_d1..d5 (1 = dedão) |
| unhas_formatos | 2.960 (15 malhas) | unha_, esmalte_ e francesinha_ em redonda, quadrada, amendoada, bailarina, stiletto |
| unhas_enfeites | 790 (6 malhas) | coracao, estrela, florzinha, laco, pedrinha, bolinhas |
| pincel_esmalte, lixa_unha, palito_cuticula, alicate_cuticula, separador_dedos, tigela_manicure, almofada_mao, cabine_led, lixa_pe | 136 a 1.120 | peças; `luz` na cabine e `agua` e `petalas` na tigela são nós separados |

## Como usar
- Mesma orientação do boneco_mao e do boneco_pes: dedos em -Z, polegar em +X, origem no chão, metros, Y pra cima.
- Carregar com `{"cru": true}`. Sem isso o Visuais mescla os nós e as unhas deixam de ser separadas.
- Pele: trocar só o `albedo_color` do material `_pintura` (cópia). `Forma.tingir` troca o material inteiro e apaga a textura das dobrinhas.
- Unha: a malha tem 1 de largura e 1 de comprimento, e o tamanho de cada dedo está na escala do nó. Pra mudar o formato, trocar a `mesh` do nó por outra do unhas_formatos.
- Lixar: escala Z do nó encurta a unha a partir da cutícula.
- Pintar: pôr `esmalte_<formato>` com a mesma transformação da unha. Enfeite: filho da unha em (0, 0,285, -0,52), escala 1,1.
- `fontes_dados/unhas_modelos.json`: posição, largura, comprimento e giro de cada unha, pra recalcular as zonas do `pintar`.
- Câmera: uma unha por vez, com botão de próxima e de voltar (pedido do Diego). A conta do enquadramento está no recado do Duet de 01/01/2027 no COMUNICACAO.md. Vista inteira: (0, 0,46, 0,10) olhando pra (0, 0, -0,13), 42 graus.
- Tamanhos: a mão entra com 1,5 e os pés com 1,4. O separador usa a escala e a posição do pe_d (com o pes_chibi, usar o separador_chibi).

## Fontes
Python com bpy, numpy e pillow: `python3 mao.py`, `python3 pe.py`, `python3 formatos.py`, `python3 pecas.py`, `python3 chibi.py`. Gravam direto em `assets/modelos/oficina/`. Prévias com `cena.py`.

## Referências
Fotos do Pexels (licença Pexels): 4256540 (mão, Kristina Paukshtite) e 4963822 (pés). Pinterest: só os resultados de busca visíveis atrás do pedido de login. Usadas para forma e proporção.
Não testado dentro do Godot.
