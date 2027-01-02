# Operação Performance — ponto de partida 99e5f9b

Godot 4.8 6b1d9928d, Linux x86-64, cgroup 2 CPUs, 8 GiB, áudio Dummy. Importação + 496 modelos assados (19,7 MB em 6,9 s). Antes de editar, reproduzidos no OpenGL Compatibility Mesa llvmpipe, Xvfb 640×360, sem VSync, e no headless em processos separados.

1. Crítico, renderização. medir_desempenho -- cheia, Alta, balcão, 307 chamadas, 295.548 primitivas, 567 objetos, vídeo 143 MB, memória do motor 440 MB. Há passes de sombra, MSAA, luzes e pós-processamento. O contador inclui outros passes e interface. Não isola GPU, overdraw nem triângulos únicos. Tempo de carga inicial de 23,2 s sob concorrência e compilação a frio, sem extrapolação para aparelhos.
2. Crítico, cadência. Graficos._por_ritmo aplica 30 no Baixa e 60 nos demais. A obra sobrescreve 30. Web móvel inicia no Médio. Não há outro limitador JS no projeto. VSync, rAF e energia do Safari não foram medidos. Física já independente. DetalheAdaptativo já ajusta resolução e distância com histerese.
3. Alta, CPU. medir_engasgos -- lanchonete maxima quem, fixed-fps 60, 2399 quadros, atribuição manual de _process. VidaCidade 399 µs, AnimadorCliente 140, Cliente 87, Loja 78, Funcionario 76, HUD 42. Pico de 5 ms no ajudante. Não somar o total do modo quem, que exclui chamadas manuais. A rua já distribui AI por distância, mas Multidao percorre inclusive lotes vazios e cria dois arrays por quadro. A cidade já usa setores, portal e instâncias. Evitar segundo gerenciador.
4. Alta, ciclo de vida. Toque e pátio reproduziram captura liberada, inclusive o teste de pátio na espera da ré. RID ao sair não prova vazamento. Sem telemetria de GC individual.
5. Média, materiais e Web. 19/19 imports de pisos sem mipmaps. Carga observa só mutações futuras do aviso. Sem WebGL o aviso pode preceder a montagem. Shader e custo real de transferência precisam de dispositivo.

## Checkpoint de entrega — jogo d514858f

A correção de personalização de 99e5f9b permanece na história. Sem alterações de esquema dos saves. Ver [comparativo controlado](PERF_RENDER.md) para metodologia e todas as vistas. Vídeo de capturas estáticas, sem comparação de FPS.

| Mesma partida congelada, perfil médio móvel | Chamadas sem → com oclusão solar | Primitivas sem → com |
|---|---:|---:|
| Balcão | 219 → 180 | 161.592 → 105.260 |
| Salão | 300 → 281 | 271.398 → 235.304 |
| Fundo | 356 → 315 | 283.661 → 220.960 |
| Cima | 276 → 276 | 218.301 → 218.301 |

O balcão manteve RGB idêntico. A queda ali é de 17,8% em chamadas e 34,9% em primitivas. Vídeo reportado de 169 MiB em ambas as passagens. As cenas iniciais de loja equipada não são o controle dessa tabela. O segundo perfil de scripts sob carga concorrente marcou 568 µs na rua e 192 µs no animador contra 399 e 140 µs iniciais. Houve picos de 33 ms durante concorrência. Nenhum ganho global de CPU demonstrado. Evitar usar esses tempos para prever FPS móvel.

### Implementado

- Sombras de contato por eventos, projeção solar sob o forro, filas recicladas dos lotes visíveis da rua, reaproveitamento de distâncias e grupo dos nós ajustáveis no lugar de percorrer toda a árvore ao mudar qualidade.
- Menu inicial ou pausa → Idioma e acessibilidade → Vídeo. Seis escolhas sobre quatro perfis internos compatíveis, limite automático do perfil ou 30/60 explícito, escala 3D, filtro anisotrópico, alcance da cidade, sombra, luminárias, partículas, LOD, MSAA e densidade ambiente. Automático usa o perfil da plataforma mirando 60. A adaptação de escala e distância pré-existente permanece, inclusive sobre a escala escolhida. O controle de textura ajusta filtragem, sem trocar resolução do arquivo.
- Demo e Testes → Lanchonete → Pausa → Mostrar desempenho. Janela de 300 intervalos reais, texto duas vezes por segundo. FPS médio por tempo total, mínimo do pior intervalo e 1% low pelo tempo médio da cauda mais lenta. NPCs da loja, descartes e slots da rua em separado. RAM é alocação estática do motor. N/D para contadores sem fonte confiável. Process e física são monitores do motor e a rua usa média móvel. Não somar essas medições.
- Emissores 3D reutilizam material e gradiente e guardam até quatro ociosos por pai. Cache de fotos limitado a 192 entradas. Mipmaps nos 19 pisos. As quatro peças procedurais compartilham o desenho com a loja. Golpe usa referência fraca. Observadores de teste também evitam capturar cliente destruído. Carga Web mostra o aviso original e o botão de recarregar sem limpar dados.

### Validação durante a rodada

Godot 4.8 Linux headless, salvo indicação. Os testes ocorreram ao longo dos commits, sem rerodar a suíte inteira após cada alteração.

- Suíte-base em duas fatias a passo fixo 60, 1.254/1.256 e 1.200/1.201. Três falhas de áudio/legenda. Repetição de _teste_som e _teste_acessibilidade no relógio padrão, 51/51. Dia Zero, 74/74 em cada uma das três câmeras.
- Toque 15/15, pátio 119/119, vida 77/77, elevador com gente 71/71 sem erros de captura na repetição. Andares 39/39, LOD da cidade 36/36, laboratório 2.112/2.112 incluindo proteção do save, rede 221/221.
- tests/teste_video.tscn com XDG_DATA_HOME temporário percorreu botões desde o menu, alterou opções, confirmou 30 na obra e 60 com física a 30, restaurou os padrões, abriu o Demo e o medidor. Mipmaps confirmados em 19 pisos. node tests/teste_carga.cjs, 6/6 com DOM simulado, aviso prévio e tardio em três idiomas.
- tests/teste_recursos.tscn verificou 1.628 prévias em oito ramos, sem Placeholder. As 23 corrigidas têm malhas sem corpos interativos. O renderizador Dummy emitiu 16 erros de material nulo ao liberar prévias. Cache com 300 inserções ficou em 192. Em 20 ciclos sintéticos de emissão e devolução explícita, 37 nós e 468.375.153 bytes nas amostras 5/10/15/20. Não constitui teste prolongado. Persistem avisos de RID/ObjectDB na saída de alguns testes.
- Prévia 0.21.0-preview, código 39, org.dobalcao.imperio.preview, arm64-v8a, API mínima 24, alvo 36, 352.906.841 bytes. SHA-256 999cb0f55d62de0d2082ffc9980d487fb5eb961cf42fca7c4a739a580e3f8c95. Keystore isolado local. ANDROID_DEBUG_KEYSTORE_BASE64 original não acessível localmente. Não substitui a instalação anterior. Verificados assinatura v2/v3, alinhamento 16 KiB, integridade ZIP, launcher, 218 JSON e 497 arquivos assados. AAPT2 indicou ícone temático opcional ausente. Inicialização e entrada pelo Demo com bytecode e recursos extraídos no Linux, sem Android instalado.

### Retomada

Primeiro validar a prévia em Android e medir Safari WebGL2 no iPhone, incluindo energia, temperatura, sessões longas, interiores e exteriores, sol rasante e obra. Não há evidência de 60 FPS reais nem de 50–100 chamadas sustentadas. Comparar CPU sem concorrência. Investigar os materiais Dummy, os avisos de saída e o custo de fachadas antes de outros lotes. Pendentes auditoria fina de assets e idiomas, contagens globais de culling, materiais, vértices e texturas, GPU por passe e atribuição automática dos gargalos. Sem migração geral de NPCs econômicos para pool ou novo streaming do mundo neste checkpoint.
