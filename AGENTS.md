# Do Balcão ao Império

Diego dirige o projeto. Comunique resultados em português. Preserve o que já funciona e confirme no código o que consta nos registros de Marin, Claude e Duet. Não atribua mudanças ou decisões sem evidência.

## Antes de mexer

1. Leia o pedido atual, `git status -sb`, `git log -10 --oneline`, `README.md`, o fim de `COMUNICACAO.md`, `PROGRESSO.md` e a especificação do sistema afetado. Verifique a diferença para `origin/main` e trabalhos locais. A versão do preset pode ficar atrás das mudanças no código.
2. A integração autorizada é somente em `main`. Não crie branches no GitHub. Uma branch local imposta pelo ambiente não é permissão para publicá-la. Informe antes de publicar caso seja exigida revisão intermediária. Respeite a autorização da tarefa para commit, push, Actions e releases.
3. Em auditorias faça importações, regeneração e testes em cópia descartável com diretórios de usuário isolados. Nunca limpe o checkout do usuário nem grave na carreira real. Verifique o diff ao terminar.
4. Para decisões importantes em tarefas de implementação, acrescente ao final de `COMUNICACAO.md` uma entrada datada, assinada como Codex. Preserve as mensagens anteriores. Atualize o documento do ramo e os testes.

## Arquitetura

- Godot **4.8 estável padrão**, GDScript, sem .NET. Confira `godot --version` antes de importar. A instalação padrão da máquina pode ser outra. Entrada em `src/main.tscn`, autoloads em `project.godot`, cenas montadas em código. Preserve PC, Android em paisagem e Web sem threads.
- Use `Negocio.de` e os motores de ramo em `src/negocios` e `src/quiosque`. Loja viva em `src/loja`, filial simulada em `Imperio`, `DiaUnidade` e `servir`. Avalie as duas. Reutilize `Jogo.receber/gastar`, `Mercadoria`, `Progressao.ganhar`, `Carreira`, `Eventos`, `Servicos`, `Delivery`, `MotoJogador` e `CaminhaoJogador`.
- Defina o dono de cada estado. `Imperio.CAMPOS` troca dados locais como estoque e XP. `Jogo.extra` é global. Para dados por filial use o identificador estável da unidade, como em `Higiene.estado`. Preserve valores antigos em `Jogo.de_dict`, cópia de segurança e migrações. Teste ida e volta, fechamento, cancelamento, save antigo e carregamento após ação parcial. Não credite dinheiro ou estoque duas vezes.
- Dados gerados têm fontes em `fontes_dados`. Descubra o gerador pelo cabeçalho e pelo histórico, regenere só o necessário e confira diferenças. Não rode `restaurar_assets.py --tudo` como preparação. Não versionar caches, modelos assados, credenciais ou APK.
- Visual e som seguem `CONTRATO.md`, `DIRECAO_ARTE.md`, `REFERENCIAS_VISUAIS.md`, `AUDIO.md` e `DESEMPENHO.md`. Preserve nomes dos nós, ossos, materiais, escalas e licenças. Prefira desenhos originais e o personagem real. Teste gesto, teclado e toque, texto ampliado, contraste e menos movimento. Use `Dados.t`, `Tema`, `Acesso.calma`, `LegendaSom` e os três idiomas. Em 3D preserve LOD, cache e perfis de celular.
- Consulte `CORREIOS.md` e `NEGOCIOS_NOVOS.md` para logística, `ESTILO.md`, `ROUPAS.md` e `OFICIOS.md` para o provador e eventos, `SALAO.md` para unhas e higiene, `ROBOTICA.md` para tecnologia e `IMPERIO.md` e `PROGRESSAO_XP.md` para a rede.

## Verificação

Na raiz, com o executável correto no PATH e saves isolados, use conforme a tarefa

```bash
godot --version
godot --headless --import
godot --headless res://tests/compila.tscn
python3 fontes_dados/conferir_idiomas.py
godot --headless --fixed-fps 60 res://tests/teste_frete.tscn
bash tests/rodar.sh 2
```

Ajuste o número de processos à memória disponível. O script também lança três cenas de Dia 0. A suíte base não inclui os testes dedicados. Selecione `teste_volumes`, `teste_estilo`, `teste_encontro`, `teste_oficios`, `teste_salao`, `teste_higiene`, `teste_unhas`, `teste_robotica`, `teste_equipamentos` e testes de filiais conforme o diff. Confira código de saída, contagem positiva, `FALHOU`, `SCRIPT ERROR` e avisos de recursos no encerramento. Registre a semente. Não suprima falha diminuindo a exigência. Testes sem tela não validam aparência, ergonomia ou FPS real.

## APK em tarefas de implementação

Siga `.github/workflows/apk-teste.yml`. Verifique JDK 17, SDK 36, Build Tools 36.1.0, platform-tools e template de debug 4.8. Use a chave histórica pelo mecanismo de segredos autorizado, sem registrá-la em arquivo versionado ou log. Nunca substitua essa chave. O workflow atual publica e substitui o release. Só o acione se a publicação estiver autorizada.

Após importar, rode `godot --headless res://tests/assar_modelos.tscn` e exija `ASSAR pronto`. Exporte o preset Android com `--export-debug`, confira tamanho, manifesto e certificado SHA-256 com `apksigner` frente ao histórico. Teste em ARM64 com `adb install -r`, inicialização, logcat, save preservado e fluxo alterado. Não desinstale para contornar incompatibilidade. Informe caminho, versão, SHA do código, resultado, dispositivo e lacunas. Se bloqueado, registre a falha exata e o que ficou sem validar.

Para uma prévia local sem a chave histórica, exporte em cópia descartável com pacote distinto (`org.dobalcao.imperio.preview`) e nome visível de prévia. Não altere o preset oficial para isso. Informe que a prévia usa armazenamento separado e que não atualiza o pacote histórico. Confira também os JSON e as cenas importadas no APK e teste a partida do conteúdo pelo Godot quando não houver aparelho.
