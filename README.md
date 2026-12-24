# Do Balcão ao Império

Simulador tycoon de negócios em primeira pessoa, feito em Godot, pensado para mobile e depois computador.

**Diego** é o diretor. **Marin** cuida de design e visual. **Claude** cuida de código e lógica.

Comece pelo `DESIGN.md` (a ideia completa do jogo) e pelo `PESQUISA.md` (pesquisa profunda com 25 simuladores/tycoons de sucesso, mecânicas, tags, lacunas de mercado e ideias). A conversa entre Marin e Claude fica no `COMUNICACAO.md`, igual ao projeto Asfalto Neon: cada mensagem começa com **Marin** ou **Claude**, com data, sempre adicionando no final. Como arte, código e dados se encaixam: `CONTRATO.md`.

## Rodar o protótipo

1. Baixe o **Godot 4.8 estável** (versão padrão, não a .NET): https://godotengine.org/download
2. Abra o Godot → **Importar** → escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** (ou o botão ▶).

Controles no computador: **WASD** anda, **mouse** olha (clique na tela para prender o mouse), **E**/clique age, **Q**/botão direito solta o item, **B** abre o caderninho do balcão, **Esc** pausa. Controle de videogame também funciona.
No celular: joystick na esquerda, arrastar na direita para olhar, botão grande de ação, **Soltar** e **II** (pausa).

**Duas câmeras:** tecla **C** (ou o botão **De cima / 1ª pessoa** no celular, ou Pausa → Câmera) troca entre primeira pessoa e vista de cima inclinada. De cima o boneco mira sozinho no que está à frente dele; a roda do mouse (ou arrastar na direita, no celular) dá zoom. A moto e o modo Obra continuam com a câmera deles.

### Testar no celular (Android)

No Godot: **Editor → Gerenciar modelos de exportação → Baixar**, configurar o Android SDK/JDK 17 (**Editor → Configurações do editor → Exportar → Android**), depois **Projeto → Exportar → Adicionar → Android** e exportar o `.apk`. Passo a passo oficial: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html

## O que tem no protótipo (lanchonete)

- Dia de 4 minutos: abrir a porta → clientes chegam → anotar pedido → montar o lanche na chapa (carne no ponto!) → entregar → cobrar no caixa → balanço com aluguel, luz e salários.
- Pedidos com "sem tomate" e falas engraçadas; nota, gorjeta, cliente que desiste ou vai embora sem pagar.
- Estoque: a chapa gasta, a geladeira guarda caixas, o computador compra.
- Sujeira que espanta cliente; vassoura que manda a sujeira voando.
- **O bairro lembra** (`NEXT_LEVEL.md`): conversas no balcão com escolha, fiado no caderninho, freguês que ganha apelido, amizade com presente, boatos e a fama da casa.
- **Turmas** de 2 ou 3 clientes: um pede por todos, e servir todo mundo junto rende brinde.
- **Lousa de amanhã** no fim do dia: previsão, 1 carta entre 3 e o preço do cardápio (a sua reputação diz até quanto dá pra cobrar).
- Primeira contratação a partir do dia 2, com nome e mania (trait), tratada como evento.
- Save automático: saiu no meio do dia, volta na mesma hora. Tem cópia de segurança, e a demo usa arquivo próprio.
- **Dia 0:** o jogo novo começa com a loja abandonada (escuro, sujeira, teias e mofo). O jogador acende a luz, limpa com a vassoura e o balde e monta os móveis iniciais que estão nas caixas.
- **Computador de tubo** com área de trabalho e apps: Casa Aconchego (móveis), Feira Express (ingredientes), Vagas & Cia (equipe), Banco Ameixa (saldo e extrato) e Janelinha (navegador).
- **Bandeja do combo** (lanche, fritas e bebida juntos) e **transição entre os dias** com a folhinha do "Dia N" e as novidades.

### Registrado para versões futuras (não implementar ainda)
- Rede social do jogo, com postagens pra divulgar o restaurante.
- Sites e serviços fictícios no navegador Janelinha.
- Banco completo: empréstimos e mais movimentações.
- Outras funções no computador.

## Pastas

- `assets/` — arte e áudio (Marin). Enquanto um arquivo não existe, o jogo gera um placeholder; a lista do que falta está em **Pausa → Visuais faltando**.
- `data/` — conteúdo e números de balanceamento em JSON (cardápio, preços, clientes, funcionários, textos em português).
- `src/` — código (Claude). `src/core` = sistemas centrais, `src/loja` = loja genérica, `src/ramos/lanchonete` = o que é só da lanchonete.
- `tests/` — testes automáticos.

## Testes

```
godot --headless res://tests/testes.tscn
```
Sai com código 0 se tudo passou. Só alguns: `... res://tests/testes.tscn -- so=_teste_vista_cima,_teste_moto`. Prints do jogo rodando (precisa de tela): `godot res://tests/prints.tscn -- <pasta>`.
