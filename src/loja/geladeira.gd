class_name Geladeira
extends ObjetoLoja
## Estoque reserva (caixas compradas no computador). Pega a caixa do que está mais em falta na chapa.


func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		return Dados.t("acao_soltar")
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
		j.soltar_item()
		return
	var ing := Jogo.ingrediente_para_repor()
	if ing != "" and Jogo.tirar_caixa_da_reserva(ing):
		Visuais.tocar("geladeira_abrindo", -4.0)
		j.segurar({"tipo": "caixa", "ingrediente": ing})
