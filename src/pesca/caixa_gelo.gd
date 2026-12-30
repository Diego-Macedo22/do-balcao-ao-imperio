class_name CaixaGelo
extends ObjetoLoja
## A caixa de gelo do quiosque: guarda mais pescado e mostra o que tem dentro.


func acao(_j: Jogador) -> String:
	return Dados.t("acao_ver_gelo", {"n": Pesca.gelo().size(), "m": Pesca.capacidade()})


func interagir(_j: Jogador) -> void:
	loja.abrir_tela(TelaPesca.nova("", null))
