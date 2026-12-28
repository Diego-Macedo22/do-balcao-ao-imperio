class_name CaixaRegistradora
extends ObjetoLoja
## Caixa registradora. O jogador traz o dinheiro do balcão na mão e guarda aqui. Ao receber: a gaveta abre (modelo "aberta" da Marin) e fecha rápido,
## com um pulinho ao fechar, coisa de meio segundo.

const TEMPO_ABERTA := 0.28
const PULO := 0.07

var _aberta: Node3D
var _animando := false


func preparar() -> void:
	# o modelo da Marin tem a gaveta pro +Z; aqui o +Z é o lado do cliente, então vira pro operador
	visual.rotation.y = PI
	var t := tamanho
	_aberta = Visuais.modelo("loja", "caixa_registradora_aberta", Jogo.ramo, t, {"cor": Color("#6FC3B2")})
	if _aberta.name == "Placeholder":
		_aberta.free()
		_aberta = null
		return
	_aberta.visible = false
	_aberta.rotation.y = PI
	add_child(_aberta)


func acao(j: Jogador) -> String:
	if j.segura("dinheiro"):
		return Dados.t("acao_guardar_dinheiro", {"valor": Dados.reais(float(j.segurando["valor"]) + float(j.segurando["gorjeta"]))})
	return ""


func interagir(j: Jogador) -> void:
	if not j.segura("dinheiro"):
		return
	var item := j.esvaziar_mao()
	Progressao.ganhar("guardar_dinheiro")
	loja.guardar_dinheiro(float(item["valor"]), float(item["gorjeta"]))


## Abre a gaveta, fecha e dá o pulinho.
func animar_cobranca() -> void:
	if _animando:
		return
	_animando = true
	if _aberta != null:
		visual.visible = false
		_aberta.visible = true
	await get_tree().create_timer(TEMPO_ABERTA).timeout
	if not is_inside_tree():
		return
	if _aberta != null:
		_aberta.visible = false
		visual.visible = true
	var tw := create_tween()
	tw.tween_property(visual, "position:y", PULO, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(visual, "scale", Vector3(0.94, 1.08, 0.94), 0.09)
	tw.tween_property(visual, "position:y", 0.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(visual, "scale", Vector3(1.06, 0.92, 1.06), 0.1)
	tw.tween_property(visual, "scale", Vector3.ONE, 0.08)
	await tw.finished
	_animando = false
