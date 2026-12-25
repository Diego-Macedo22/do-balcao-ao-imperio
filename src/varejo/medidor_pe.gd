class_name MedidorPe
extends ObjetoLoja
## O medidor de pé: quem não sabe o número pisa aqui. Com ele na loja, dá pra medir na tela de atendimento.


func acao(_j: Jogador) -> String:
	return "!" + Dados.t("vj_acao_medidor")
