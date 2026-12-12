class_name CaixaRegistradora
extends ObjetoLoja


func acao(_j: Jogador) -> String:
	var c: Node = loja.cliente_no_caixa()
	if c != null:
		return Dados.t("acao_cobrar", {"valor": Dados.reais(c.valor_a_pagar())})
	return ""


func interagir(_j: Jogador) -> void:
	loja.cobrar()
