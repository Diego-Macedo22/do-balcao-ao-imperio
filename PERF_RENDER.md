# Renderização da loja e sombras

## Diagnóstico e método

A lanchonete em `99e5f9b0` mostrou 302 chamadas e 270.687 primitivas no salão, 218 e 161.436 no balcão, 348 e 279.483 no fundo, 276 e 215.726 de cima. Godot 4.8, Linux, Mesa llvmpipe, Compatibility, 1280 × 720, perfil médio com parâmetros móveis, 11 h, modelos assados. O total do RenderingServer inclui passadas auxiliares. Não representa uma contagem de triângulos únicos nem mede FPS em aparelho.

A cidade já usa atlas, MultiMesh, HLOD por células e oclusão pelo vão. O forro já era uma malha agregada e opaca que barra o sol dos dois lados. Ainda havia duas despesas evitáveis.

1. **Passe solar.** Mesmo totalmente atrás do forro, os móveis entravam no mapa de sombras. A primeira versão só considerou lojas térreas e não melhorou a Demo, que já libera o segundo andar. Agora o próprio forro considera os vãos de escadas e elevadores. Projeta a caixa da malha estática em direção à luz e dispensa apenas a projeção de sombra coberta por inteiro. A margem de 20 cm cobre a atualização em passos de inclinação. Restaura o passe em obra, sem forro visível, sem sombra do sol ou na saída. Não muda a geometria visível, as lâmpadas, os personagens ou o save.
2. **CPU das sombras de contato.** A prancha buscava o grupo inteiro e calculava transformações mesmo com a loja parada. Cada sombra agora ocupa uma posição no buffer só enquanto visível. Mover atualiza sua posição, ocultar ou remover traz a última para a vaga. Ao crescer, a prancha dobra a capacidade e repõe os dados imediatamente. Continua uma MultiMesh.

## Comparação controlada

Clientes e posições variam entre partidas. Para isolar o efeito solar, a cena fica congelada e o teste remove o controlador, restaurando o passe completo na mesma partida. As outras mudanças permanecem nos dois lados. A ordem executada foi com oclusão e depois sem. Cada vista interna dispensou 37 malhas candidatas. As chamadas efetivamente evitadas dependem do enquadramento e do número de superfícies. Memória de vídeo reportada de 169 MiB nos dois casos.

| Vista | Chamadas sem → com | Primitivas sem → com | Pixels com diferença RGB > 4/255 |
|---|---:|---:|---:|
| Salão | 300 → 281 | 271.398 → 235.304 | 1 |
| Balcão | 219 → 180 | 161.592 → 105.260 | 0 |
| Fundo | 356 → 315 | 283.661 → 220.960 | 0 |
| Cima, teto oculto | 276 → 276 | 218.301 → 218.301 | 151 |

A vista de cima é o controle negativo. A oclusão fica desativada nos dois lados. A captura não congela o relógio de todos os shaders. Comparação dos PNG originais por maior diferença absoluta entre canais RGB. O vídeo põe as capturas estáticas lado a lado. O modo rápido não fornece tempos confiáveis.

No microteste headless de 250 sombras e 800 iterações com 10 transformações forçadas por iteração, a média observada caiu de 349 para 7 µs. Outra rodada final registrou 9,65 µs. Com todas em movimento os tempos variaram bastante (441 µs antes, 204 a 545 µs depois). São custos do trecho isolado em ambiente compartilhado. O teste de ciclo de vida terminou sem falhas em 20 saídas e retornos do grupo, incluindo remoção, ocultação do pai e recriação da prancha.

## Repetição

```sh
godot --headless --import
godot --headless res://tests/assar_modelos.tscn
godot --headless --script res://tests/teste_sombras_ativas.gd
godot --rendering-method gl_compatibility --rendering-driver opengl3 --fixed-fps 30 res://tests/comparar_sombra.tscn -- /tmp/prova lanchonete normal celular rapido
```

O último comando exige display com OpenGL. O passo fixo controla o relógio do teste. Não há confirmação física de 60 FPS, energia, aquecimento ou GPU móvel. A meta de 100 chamadas ainda está pendente. Próximos testes devem abranger fachadas e ruas, sol rasante, janelas personalizadas, interiores com diferentes vãos, visita longa e troca de perfil em aparelho real.
