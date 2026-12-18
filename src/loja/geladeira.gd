class_name Geladeira
extends ObjetoLoja
## Estoque reserva (caixas compradas no computador). Pega a caixa do que está mais em falta na chapa.
## Com caixa na mão (do caminhão ou sobra da reposição), guarda a pilha toda.


func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		var mais := _mais_uma(j)
		if mais != "":
			return Dados.t("acao_empilhar_caixa", {"ing": Dados.nome_ingrediente(mais).to_lower(),
				"n": j.caixas().size() + 1, "max": Jogador.PILHA_CAIXAS})
		return Dados.t("acao_guardar_caixa")
	if not j.mao_vazia():
		return Dados.t("acao_mao_cheia")
	var ing := Jogo.ingrediente_para_repor()
	if ing != "":
		return Dados.t("acao_pegar_caixa", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	var tem_algo := false
	for k in Jogo.estoque_reserva:
		if int(Jogo.estoque_reserva[k]) > 0:
			tem_algo = true
	return "" if tem_algo else Dados.t("acao_geladeira_vazia")


func interagir(j: Jogador) -> void:
	if j.segura("caixa"):
		var mais := _mais_uma(j)
		if mais != "" and Jogo.tirar_caixa_da_reserva(mais):
			Visuais.tocar("geladeira_abrindo", -6.0)
			j.empilhar_caixa(mais)
			return
		# guarda a pilha toda (o que veio do caminhão ou o que sobrou da reposição)
		for ing in j.esvaziar_mao_caixas():
			Jogo.devolver_caixa_a_reserva(str(ing))
		Visuais.tocar("repor", -6.0)
		return
	var ing := Jogo.ingrediente_para_repor()
	if ing != "" and Jogo.tirar_caixa_da_reserva(ing):
		Visuais.tocar("geladeira_abrindo", -4.0)
		j.segurar({"tipo": "caixa", "ingrediente": ing})


## Caixa pega daqui pra repor: dá pra empilhar mais uma (até 3). A que veio do caminhão só é guardada.
func _mais_uma(j: Jogador) -> String:
	if j.segurando.get("entrega", false) or j.segurando.get("usada", false) or not j.pode_empilhar_caixa():
		return ""
	return Jogo.ingrediente_para_repor(j.caixas())
