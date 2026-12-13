# Ferramentas e skills pesquisadas (2026-12-12)

Pedido do Diego: pesquisar repositórios e skills confiáveis para maximizar a produção do jogo. Avaliação da Marin, do mais útil ao complementar.

## Já temos e usamos
- **gamedev-skills/awesome-gamedev-agent-skills** (Apache 2.0): 16 skills de Godot baixadas pela Marin; comando enviado ao Claude.
- **SkillDB game-design-skills** (grátis): 30 skills de design; recomendadas balanceamento, economia, sistemas, psicologia, playtest.
- **Kenney Mini Characters** (CC0): NPCs chibi já integrados.
- **Blender 4.2.3 LTS** no computador da Marin, modelagem por script e exportação .glb.

## Vale testar agora
1. **hi-godot/godot-ai** (MIT, ~4 mil estrelas): servidor MCP que conecta Claude Code ao editor Godot ao vivo, 46 ferramentas e 120+ operações para montar cena, editar nó/script, ligar sinais, configurar UI, material, animação e câmera, com conexão local autenticada. É o maior ganho potencial para o Claude: em vez de editar arquivo no escuro, ele enxerga e mexe no editor. Requer Godot 4.7+ e uv.
2. **MCP for Blender** (ahujasid/mcp-for-blender, comunidade; e o servidor oficial do Blender Lab): conecta agente ao Blender aberto, modelar, inspecionar e renderizar com retorno visual. Para a Marin, que já modela por script, o ganho é o ciclo renderizar-olhar-corrigir mais rápido.
3. **Dialogue Manager** (Godot 4, da lista Awesome Godot): diálogos ramificados em texto simples. Serve para falas de cliente, funcionário e vilão sem reinventar sistema.
4. **Beehave** (Godot 4): árvores de comportamento para IA de NPC. Serve quando funcionário, segurança e ladrão ganharem rotinas mais espertas.

## Complementares, para depois
- **Awesome Godot** (godotengine/awesome-godot): lista curada oficial de plugins livres; consultar antes de criar qualquer sistema do zero.
- **Quaternius** (CC0): mais packs de personagens, móveis e cidade no mesmo espírito dos NPCs, se precisarmos de variedade rápida.
- Skills de performance mobile e exportação Android/iOS, quando o jogo for para a loja.

## Cuidados
- Ferramenta nova entra em teste isolado primeiro, nunca direto no projeto principal.
- Licença sempre registrada em `assets/CREDITOS.md` quando asset de terceiro entrar no jogo.
- MCP que executa código roda só local e com o projeto em backup no GitHub.
