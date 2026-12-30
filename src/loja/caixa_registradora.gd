class_name CaixaRegistradora
extends ObjetoLoja
## Caixa registradora. O jogador traz o dinheiro do balcão na mão e guarda aqui. Ao receber: a gaveta abre (modelo "aberta" da Marin) e fecha rápido,
## com um pulinho ao fechar, coisa de meio segundo.

const TEMPO_ABERTA := 0.28
const PULO := 0.07

var _aberta: Node3D
var _animando := false
var visor: VisorCaixa  # os números de cima (só no modelo da lanchonete, feito pra eles)


func preparar() -> void:
	# o modelo da Marin tem a gaveta pro +Z; aqui o +Z é o lado do cliente, então vira pro operador
	visual.rotation.y = PI
	var t := tamanho
	QuadroEspecial.por_no_balcao(self)
	if Visuais.caminho("loja", "caixa_registradora", Jogo.ramo).contains("/lanchonete/"):
		visor = VisorCaixa.new()
		visor.loja = loja
		_por_visor(visual)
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


## O visor mora dentro do modelo que está aparecendo (pula e estica junto com ele).
func _por_visor(em: Node3D) -> void:
	if visor == null:
		return
	var malhas := em.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m != visor)
	if malhas.is_empty():
		return
	if visor.get_parent() != null:
		visor.get_parent().remove_child(visor)
	malhas[0].add_child(visor)


## Abre a gaveta, fecha e dá o pulinho.
func animar_cobranca() -> void:
	if _animando:
		return
	_animando = true
	if _aberta != null:
		visual.visible = false
		_aberta.visible = true
		_por_visor(_aberta)
	await get_tree().create_timer(TEMPO_ABERTA).timeout
	if not is_inside_tree():
		return
	if _aberta != null:
		_aberta.visible = false
		visual.visible = true
		_por_visor(visual)
	var tw := create_tween()
	tw.tween_property(visual, "position:y", PULO, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(visual, "scale", Vector3(0.94, 1.08, 0.94), 0.09)
	tw.tween_property(visual, "position:y", 0.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(visual, "scale", Vector3(1.06, 0.92, 1.06), 0.1)
	tw.tween_property(visual, "scale", Vector3.ONE, 0.08)
	await tw.finished
	_animando = false
