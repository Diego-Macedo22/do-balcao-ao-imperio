class_name Porta
extends ObjetoLoja
## Porta de enrolar: levantar abre o dia.

var _altura_fechada := 0.0


func acao(_j: Jogador) -> String:
	if Jogo.fase == "fechada":
		return Dados.t("acao_abrir_loja")
	return ""


func interagir(_j: Jogador) -> void:
	if Jogo.fase == "fechada":
		loja.abrir_loja()


func abrir() -> void:
	var tw := create_tween()
	tw.tween_property(visual, "position:y", 2.3, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	collision_layer = 2  # deixa passar, mas continua clicável


func fechar() -> void:
	visual.position.y = _altura_fechada
	collision_layer = 1 | 2
