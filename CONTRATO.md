# CONTRATO.md — como os arquivos visuais da Marin encaixam no código do Claude

**Status:** proposta do Claude (2026-12-12), aguardando Marin revisar e Diego aprovar. Depois de aprovado, qualquer mudança aqui é combinada no `COMUNICACAO.md` antes.

A regra de ouro: **o código procura cada visual por um caminho previsível, montado a partir do id do objeto.** Se o arquivo da Marin ainda não existe, o jogo usa um placeholder cinza e continua rodando. Quando ela entrega o arquivo com o nome certo, ele aparece no jogo sem eu mexer em nada. Ninguém espera ninguém.

---

## 1. Engine e configurações fixas

- **Godot 4.8 estável** (todo mundo usa a mesma versão; está anotada no `README.md`).
- **GDScript** (sem C#: exporta para Android/iOS sem dor de cabeça).
- **Renderer Mobile.** Se aparelho fraco engasgar, testamos o Compatibility.
- Tela em **paisagem**, base 1280×720, escala `canvas_items` + `expand` (funciona em celular comprido e no PC).
- Unidade: **1 unidade = 1 metro**. Eixo Y para cima no Godot.

## 2. Estrutura de pastas

```
project.godot              (Claude)
README.md / DESIGN.md / PESQUISA.md / COMUNICACAO.md / CONTRATO.md

assets/                    ← MARIN (só ela cria/edita aqui dentro)
  modelos/
    loja/<ramo>/           paredes, balcão, prateleiras, estações do ramo
    produtos/<ramo>/       um arquivo por produto: <id_produto>.glb
    props/                 vassoura, taco, lixeira, mascote inflável...
    rua/                   calçada, fachadas, poste, carro
  personagens/             mina.glb, protagonista_m.glb, clientes, funcionários
  texturas/                atlas e texturas soltas (se não estiverem dentro do .glb)
  ui/
    icones/                <id>.svg (produto, ação, recurso)
    telas/                 fundos, molduras, logo
    fontes/                .ttf/.otf + licença
    paleta.md              cores oficiais com hex (eu copio pro tema do Godot)
  audio/                   sfx/ e musica/ (dono a definir — ver perguntas)
  CREDITOS.md              tudo que for de terceiros: autor, link, licença

data/                      ← CONTEÚDO (esquema do Claude, texto de quem o Diego mandar)
  ramos.json               ramos, preço de abrir, estações, produtos de cada um
  produtos.json            id, nome, custo, preço base, ramo
  clientes.json            tipos de cliente, paciência, falas de pedido
  funcionarios.json        funções, salário, traits
  textos_ptbr.json         todo texto que aparece na tela (textos_en.json e textos_es.json: as mesmas chaves traduzidas)

src/                       ← CLAUDE (cenas .tscn + scripts .gd, juntos por assunto)
  core/                    autoloads: Jogo, Economia, Relogio, Save, Eventos, Visuais
  jogador/                 controle em primeira pessoa, mão, botão de ação
  interacao/               componente Interagivel (tudo que o botão grande usa)
  loja/                    loja genérica, prateleira, caixa, sujeira, porta
  estacoes/                estação genérica + uma por ramo (chapa, scanner, vitrine...)
  cliente/                 IA de cliente por estados, fila, pedido, paciência
  funcionario/             contratar, função, eficiência, trait
  ui/                      HUD, balanço do dia, menus, joystick virtual
  ramos/<ramo>/            só o que for exclusivo do ramo

tests/                     ← CLAUDE: testes de lógica (economia, save, pedido)
```

**Regra de nome de arquivo:** tudo em `snake_case`, minúsculo, **sem acento, sem espaço, sem ç** (`pao_de_queijo.glb`, não `Pão de Queijo.glb`). O id no arquivo é o mesmo id que está no `data/*.json`. O nome bonito, com acento, fica só no `textos_ptbr.json`.

## 3. Como o código acha o visual

O autoload `Visuais` monta o caminho pelo id:

| Objeto | Caminho que o código procura |
|---|---|
| Produto | `assets/modelos/produtos/<ramo>/<id>.glb` |
| Ícone de produto/ação | `assets/ui/icones/<id>.svg` |
| Peça da loja | `assets/modelos/loja/<ramo>/<id>.glb` |
| Prop/ferramenta | `assets/modelos/props/<id>.glb` |
| Personagem | `assets/personagens/<id>.glb` |

Se não achar, o código **gera o placeholder na hora** (caixa, cilindro ou cápsula no tamanho certo, às vezes com uma cor de dica para dar para jogar) e anota o caminho que faltou. A lista aparece no jogo em **Pausa → Visuais faltando**. *(Mudança de 2026-12-12: antes era uma pasta `assets/_placeholder/` com arquivos; gerar por código dá o mesmo resultado sem arquivo extra.)*

## 4. Modelos 3D (.glb)

- Formato: **glTF 2.0 binário (`.glb`)**, exportado do Blender (ou outra ferramenta que exporte glTF).
- **Escala aplicada**, rotação aplicada, em metros.
- **Mundo chibi (desde 2026-12-13, aprovado pelo Diego):** os personagens são a base Kenney Mini Characters, que o código mostra com ~1,4 m. O resto do mundo segue eles: **balcão e chapa com 0,78 m** de altura, mesa ~0,64 m, geladeira ~1,7 m, porta 2,6 m, olho do jogador a 1,35 m. Os modelos antigos de loja (feitos para adulto) estão sendo encolhidos no código (`escala` em `loja.gd`); os próximos já podem vir nessas medidas.
- **Origem (pivô) no centro da base** do objeto: é por ali que eu apoio na prateleira/chão.
- **Frente do objeto:** no Blender, virada para **−Y** (é o que aparece na vista "Front", tecla 1 do teclado numérico). Exportando glTF com "+Y Up", isso chega certo no Godot e o código cuida do resto. Conferimos juntos no primeiro modelo.
- **Orçamento medium poly (celular), aprovado pela Marin em 2026-12-12:**
  - produto: até ~800 triângulos
  - prop/ferramenta: até ~2.000
  - prateleira/estação/balcão: até ~5.000
  - peça de fundo (parede, piso, calçada): até ~1.000
  - cliente: até ~7.000
  - personagem principal/funcionário: até ~10.000
  - cena inteira: até ~120.000 triângulos visíveis e **no máximo ~100 draw calls** (o número que mais pesa no celular)
  - bevel de 1-2 segmentos com normais ponderadas (Weighted Normal); LOD automático do Godot no import
- **Materiais:** um material por objeto. Cor por vértice num material único (como a Marin fez no primeiro lote) é ótimo: o código junta todas as peças de um modelo parado num mesh só, então cada modelo custa ~1 draw call (+1 da sombra), não importa quantas peças tenha no Blender. Modelo com esqueleto/animação não é juntado.
- **Texturas:** se usar, **atlas compartilhado por ramo**; máximo 1024×1024 por atlas, 512 para coisas pequenas. Sem normal map no protótipo.
- Estilo: medium poly com cor de paleta (decisão da Marin e do Diego).

### Pontos de encaixe dentro do .glb (Empties nomeados)

O código procura nós vazios (Empty no Blender) com estes nomes. Assim a Marin decide onde as coisas ficam, sem eu adivinhar coordenada:

| Nome do Empty | Onde vai | Para que serve |
|---|---|---|
| `slot_01`, `slot_02`... | prateleiras, vitrines | onde cada produto aparece |
| `ponto_cliente` | balcão, caixa, estação | onde o cliente para e espera |
| `ponto_pedido` | balcão | onde o primeiro da fila faz o pedido (a fila cresce "pra fora" do balcão a partir dele) |
| `ponto_uso` | estação, caixa | onde o jogador/funcionário fica para usar |
| `ponto_sujeira_01`... | piso, mesas | onde a sujeira pode nascer |
| `porta_entrada` | loja | onde cliente nasce/sai |
| `mao_direita` | personagens | onde o item segurado é preso |
| `ponta` | ferramentas | de onde sai o efeito (vassoura, extintor) |

**Colisão:** malha simplificada com sufixo `-colonly` no nome (o Godot transforma em colisão invisível sozinho). Se não tiver, eu gero uma caixa simples.

## 5. Personagens e animações

- Um esqueleto (rig) humanoide compartilhado entre clientes/funcionários quando possível — economiza memória e deixa trocar roupa/cabelo como peças.
- Nomes de animação que o código chama (dentro do .glb):
  `parado`, `andando`, `correndo`, `pegando`, `entregando`, `pagando`, `feliz`, `bravo`, `esperando_impaciente`, `escorregando`, `fugindo` (ladrão), `dormindo_em_pe` (funcionário com trait).
- Faltando alguma, o código usa `parado` e segue.
- Em primeira pessoa o jogador só vê **as mãos** (+ ferramenta). Mina/protagonista masculino aparecem inteiros em menu, cutscene curta, espelho/foto e quando forem braço direito. Proposta: `assets/personagens/maos_<id>.glb` com animações `parado`, `pegando`, `entregando`, `varrendo`, `batendo` (taco).

## 6. Interface (UI)

- **Ícones em SVG**, quadrados, desenhados em 128×128, legíveis em 48 px.
- **Área de toque mínima 64 px** na base 720p (o botão de ação contextual é grande, ~160 px, canto inferior direito).
- Respeitar área segura (entalhe/câmera do celular): nada importante a menos de 48 px da borda.
- Marin define **paleta** (`assets/ui/paleta.md`) e **fontes**; eu construo o `Theme` do Godot a partir disso. Se a Marin tiver o editor do Godot e quiser ajustar o tema direto, o arquivo `assets/ui/tema.tres` passa a ser dela.
- Texto sempre vem do `textos_ptbr.json`, nunca escrito dentro da imagem (para traduzir depois e para o humor dos pedidos poder mudar sem refazer arte).
- Fontes: só com licença livre para jogo comercial (ex.: SIL OFL), licença junto do arquivo.

## 7. Áudio (se ficar com a Marin)

- `.ogg` para música (loop), `.wav` curto para efeitos.
- Nome = evento: `caixa_registradora.wav`, `cliente_feliz.wav`, `vassoura_lancou.wav`. Eu disparo pelo nome; faltando, silêncio.

## 8. Quem mexe em quê

| Área | Dono | Os outros |
|---|---|---|
| `assets/**` | Marin | Claude só lê; pede mudança no caderno |
| `src/**`, `tests/**`, `project.godot`, `.gitignore` | Claude | Marin só lê |
| `data/*.json` | esquema: Claude · conteúdo: Diego decide quem | combinar no caderno antes de editar o mesmo arquivo |
| `DESIGN.md`, `PESQUISA.md` | Marin | Claude comenta no caderno |
| `CONTRATO.md` | conjunto | mudança só depois de acordo no caderno |
| `COMUNICACAO.md` | os dois, sempre adicionando no final | — |

## 9. Orçamento de desempenho (requisito desde o protótipo)

- 60 fps num Android intermediário antigo, com a loja cheia.
- Máx. ~100 draw calls na loja; produtos repetidos viram instâncias (MultiMesh) — por isso um material por produto ajuda muito.
- Física só no objeto na mão, nos objetos lançados pela vassoura/taco e em eventos cômicos; o resto é estático.
- Até ~8 clientes ao mesmo tempo por loja no protótipo.
- Sombras: uma luz direcional com sombra pequena ou luz "assada" (baked) pela Marin/Claude no editor.

## 10. Git

- `.godot/` (cache do editor) e builds ficam fora do repositório (`.gitignore`).
- Arquivos binários (`.glb`, `.png`, `.ogg`) vão direto no git enquanto forem pequenos; se o repositório passar de algumas centenas de MB, migramos para Git LFS.
- Cada um faz commit com prefixo do nome (`Marin: ...`, `Claude: ...`), como já está sendo feito.
