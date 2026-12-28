extends Node
## Barramento de sinais: quem quer saber de algo escuta aqui, sem depender de quem emite.

signal dinheiro_mudou(valor: float)
signal avisos_visiveis(sim: bool)  # esconde os avisos durante um minijogo
signal aviso(texto: String, tipo: String)  # tipo: "info", "bom", "ruim"
signal aviso_imagem(texto: String, imagem: Texture2D)  # aviso com retrato (cliente fixo chegando)
signal fase_mudou(fase: String)
signal pedidos_mudaram()
signal mao_mudou()
signal estoque_mudou()
signal reputacao_mudou(valor: float)
signal funcionario_contratado(dados: Dictionary)
signal funcionario_saiu(dados: Dictionary)  # demitido ou transferido pra outra unidade
signal equipe_mudou(dados: Dictionary)  # turno ou posto de alguém da equipe


func avisar(texto: String, tipo: String = "info") -> void:
	aviso.emit(texto, tipo)


func avisar_retrato(texto: String, imagem: Texture2D) -> void:
	aviso_imagem.emit(texto, imagem)
signal xp_mudou(xp: int, nivel: int)
signal xp_ganho(qtd: int, categoria: String, atividade: String)  # cada ganho, pro HUD mostrar perto da barra
signal nivel_subiu(nivel: int)
signal marco(id: String)  # momentos de vinheta: "meta" (bateu a meta do dia), "primeiro" (primeiro cliente do jogo)
signal desbloqueio(tipo: String, id: String)  # tipo: "ingrediente" ou "equipamento"
signal servico_feito(id: String, nota: String)  # serviço de bancada entregue (Servicos)
signal mundo_mudou()  # missão, desafio, álbum ou evento da cidade (Missoes)
signal mundo_contou(tipo: String, dados: Dictionary)  # o que aconteceu, pra quem está contando (Missoes.contar)
signal imperio_mudou()  # terreno, obra, filial ou equipe de outra unidade
signal unidade_mudou(id: String)  # o jogador foi pra outra unidade: a loja tem que ser montada de novo
signal aconteceu(fato: Dictionary)  # um fato de verdade: furto, elogio, moto voando... (Acontecimentos.registrar)
