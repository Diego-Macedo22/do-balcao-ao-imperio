extends Node
## Barramento de sinais: quem quer saber de algo escuta aqui, sem depender de quem emite.

signal dinheiro_mudou(valor: float)
signal aviso(texto: String, tipo: String)  # tipo: "info", "bom", "ruim"
signal fase_mudou(fase: String)
signal pedidos_mudaram()
signal mao_mudou()
signal estoque_mudou()
signal reputacao_mudou(valor: float)
signal funcionario_contratado(dados: Dictionary)


func avisar(texto: String, tipo: String = "info") -> void:
	aviso.emit(texto, tipo)
signal xp_mudou(xp: int, nivel: int)
signal nivel_subiu(nivel: int)
signal desbloqueio(tipo: String, id: String)  # tipo: "ingrediente" ou "equipamento"
