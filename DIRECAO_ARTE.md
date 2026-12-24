# Direção de arte — Do Balcão ao Império

Fonte única de verdade para modelo, material, cor, luz, ícone e som. Vale acima do `DESIGN_COZY.md` quando
houver conflito. Decisões do diretor (Claude), dezembro/2026, a partir do pedido do Diego.

## A ideia em uma frase
**"Lanchonete de bairro de brinquedo caro":** objetos reais e reconhecíveis, com a silhueta um pouco mais
gordinha e as quinas macias, como uma miniatura de madeira, esmalte e inox bem-feita. Nem caixas empilhadas,
nem foto-realismo.

## 1. Modelagem
- **Silhueta primeiro:** a 4 m, em cinza, tem que dar pra dizer o que é.
- **Toda aresta visível tem chanfro** (4 a 12 mm em objeto de mão/tampo, 10 a 25 mm em corpo de móvel), 2 segmentos, normais suaves com `weighted normal`.
- **Construção que faz sentido:** tampo tem espessura e balanço, pé encosta em alguma coisa, porta tem vão, puxador tem base, equipamento tem pezinho. É isso que separa "chapa" de "caixa cinza".
- **Três escalas de detalhe:** forma grande, forma média (painel, gaveta, borda), detalhe pequeno (parafuso, botão, etiqueta). Nunca só a primeira, nunca detalhe pequeno em excesso.
- **Proporção:** ~10% mais grosso que o real em pernas, bordas e puxadores.
- **Orçamento (celular):** móvel 800 a 3.500 triângulos; equipamento-herói até 5.000; objeto de mão até 1.200.
- **Contrato que não muda:** mesmo id, mesmo caminho, mesmo tamanho externo (`data/construcao.json`), origem no centro da base, frente em +Z no Godot, mesmos Empties.

## 2. Materiais e personalização
Um material por **componente**, chamado `<id>_<componente>`. O sufixo diz o que o jogador pode trocar:

| sufixo | o que é | famílias de acabamento |
|---|---|---|
| `_tampo` | tampo de mesa/balcão | madeira, pedra, cerâmica, cimento, plástico, metal |
| `_estrutura`, `_pes` | armação, pés, coluna | madeira, metal |
| `_assento`, `_encosto` | cadeira | madeira, estofado, plástico, metal |
| `_madeira` | qualquer madeira | madeira |
| `_metal`, `_puxador` | inox, cromado, ferragem | metal |
| `_pintura`, `_detalhe` | corpo pintado e 2ª cor | cor livre (tinta) |
| `_atlas` | o que não muda (comida, borracha, etiqueta) | — |

(`_pintura`, `_detalhe`, `_puxador`, `_madeira`, `_metal`, `_atlas` são os sufixos combinados com o Duet em 23/12.)
- **Base neutra:** a textura sai clara (cinza/creme quase branco, só veio e relevo); a cor vem do `albedo_color`. Nunca cor específica pintada na geometria de um componente personalizável.
- **UV em metros** (projeção em caixa, 1 unidade de UV = 1 m, veio correndo no comprimento da peça): qualquer textura de acabamento encaixa em qualquer móvel.
- **Sombra de contato** em cor de vértice (cinza, multiplica o albedo), não na textura.
- **Madeira não é só cor:** cada acabamento tem desenho de veio próprio (fino, médio, largo, com nós, espinha), tom, contraste e brilho.
- `vidro*` continua sendo vidro.

## 3. Cor
Matiz-base na madeira/mel (~32°). Complementar dividida: **sálvia** (~150°) e **azul-petróleo** (~195°) esfriam; **tomate** (~12°) e **mostarda** (~42°) chamam.
Proporção 60/30/10: 60% neutros claros, 30% madeira e sálvia, 10% tomate/mostarda. O defeito antigo era tudo no mesmo bege e na mesma luminosidade: **parede, piso e móvel precisam de valores diferentes** (parede clara, piso médio, móvel com contraste).

| papel | cor | uso |
|---|---|---|
| creme claro | `#FFF6E8` | painel de UI, paredes claras |
| creme | `#F3E2C7` | botão neutro, fundo de cartão |
| café | `#4A3428` | texto, contorno; nunca preto puro |
| madeira mel | `#C98E5B` | madeira padrão |
| nogueira | `#7A4B2E` | madeira escura, contraste |
| **tomate** | `#E4572E` | ação principal, marca, 1 ponto por cena |
| **mostarda** | `#F2B33D` | destaque, recompensa, estrela |
| **sálvia** | `#7FA287` | calma, sucesso, móvel pintado, planta |
| **petróleo** | `#2F6F7E` | informação, frio, noite |
| alerta | `#C8413B` | erro, queimou |
| inox | `#C9CED1` | equipamento |

Regra de interação: tomate = "faça isto"; mostarda = "ganhou/atenção"; sálvia = "certo/pronto"; petróleo = "informação".

## 4. Luz
- Dia: sol quente com sombra de verdade e ambiente levemente frio vindo do céu (é o contraste quente/frio que dá volume). Fim de tarde dourado. Noite azulada lá fora e lâmpadas quentes dentro.
- Nunca branco estourado, nunca cinza-bege chapado. Noite legível.

## 5. Ícones
Render do próprio modelo 3D do jogo, mesma câmera (3/4, 35° de cima), mesma luz, contorno creme de adesivo, fundo transparente, 256 px, ocupando ~88% do quadro. Sem emoji, sem caractere, sem forma de código. Legível a 40 px.

## 6. Som
- Referência: cozinha pequena, perto, seca. Nada de "bipe" de sintetizador para ação física.
- Pico máximo **−3 dBFS**; efeito curto entre **−20 e −16 LUFS**; ambiente em loop em torno de **−30 LUFS**. Mono, 44,1 kHz (ou 22 kHz se não houver agudo).
- Ação repetida (passo, corte, ingrediente, mordida) tem **3 ou mais variações** e tom sorteado em ±5%.
- Loop sem emenda audível e sem modulação periódica perceptível.
- Quatro canais: Efeitos, Ambiente, Interface, Vozes.

## 7. Animação dos clientes
- **Gesto é código por cima do modelo:** `AnimadorCliente` decide o que fazer, `PoseCliente` leva cabeça, tronco, braços e pé até o alvo com uma mola. Gesto novo é um alvo novo, nunca um corte seco entre duas animações.
- **Comer:** olhar o prato, pegar, levar, morder (a cabeça vem ao encontro), mastigar, pausar. O lanche encolhe a cada mordida e o som sai do sinal `mordeu`/`bebeu`, no quadro certo.
- **Reação** depois da primeira mordida: nota 4 ou mais aprova, de 2,5 a 4 estranha, menos de 2,5 reprova.
- **Espera** muda com a paciência e nunca repete o mesmo gesto em seguida.
- Mão nunca passa por dentro do tampo nem do rosto. Conferir sempre de frente e de lado: `res://tests/prints_comendo.tscn` (aceita cliente, nota, prato, mesa e cadeira).
