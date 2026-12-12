class_name Computador
extends ObjetoLoja


func acao(_j: Jogador) -> String:
	return Dados.t("acao_computador")


func interagir(_j: Jogador) -> void:
	loja.abrir_computador()
