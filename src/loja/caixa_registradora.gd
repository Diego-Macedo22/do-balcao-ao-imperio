class_name CaixaRegistradora
extends ObjetoLoja
## Caixa registradora. O jogador traz o dinheiro do balcão na mão e guarda aqui. Ao receber: a gaveta abre (modelo "aberta" da Marin) e fecha rápido,
## com um pulinho ao fechar, coisa de meio segundo.

const TEMPO_ABERTA := 0.28
const PULO := 0.07

var _aberta: Node3D
var caderninho: Node3D  # o caderninho do fiado, do lado do caixa (vai junto se o caixa mudar de lugar)
var _animando := false


func preparar() -> void:
	# o modelo da Marin tem a gaveta pro +Z; aqui o +Z é o lado do cliente, então vira pro operador
	visual.rotation.y = PI
	caderninho = Visuais.modelo("prop", "caderninho", "", Vector3(0.21, 0.05, 0.27), {"cor": Color("#D9534F")})
	caderninho.scale = Vector3.ONE * 1.15
	add_child(caderninho)
	caderninho.rotation.y = PI + 0.25
	acertar_caderninho.call_deferred()  # espera os balcões existirem
	var t := tamanho
	_aberta = Visuais.modelo("loja", "caixa_registradora_aberta", Jogo.ramo, t, {"cor": Color("#6FC3B2")})
	if _aberta.name == "Placeholder":
		_aberta.free()
		_aberta = null
		return
	_aberta.visible = false
	_aberta.rotation.y = PI
	add_child(_aberta)


## Fica do lado que tem tampo embaixo; sem balcão de nenhum dos lados, some (o livro continua no menu).
func acertar_caderninho() -> void:
	if caderninho == null or loja == null:
		return
	caderninho.visible = false
	for lado in [1.0, -1.0]:
		caderninho.position = Vector3(0.5 * lado, 0.0, 0.08)
		var p: Vector3 = caderninho.global_position if is_inside_tree() else position + caderninho.position
		for o in loja.pecas:
			if not is_instance_valid(o) or o == self:
				continue
			var l: Vector3 = o.to_local(p) if o.is_inside_tree() else p - o.position
			if absf(l.y - o.tamanho.y) < 0.08 and absf(l.x) < o.tamanho.x / 2.0 - 0.08 and absf(l.z) < o.tamanho.z / 2.0 - 0.05:
				caderninho.visible = true
				return


func acao(j: Jogador) -> String:
	if j.mao_vazia() and Jogo.dia > 0:
		return Dados.t("acao_caderninho")
	if j.segura("dinheiro"):
		return Dados.t("acao_guardar_dinheiro", {"valor": Dados.reais(float(j.segurando["valor"]) + float(j.segurando["gorjeta"]))})
	return ""


func interagir(j: Jogador) -> void:
	if j.mao_vazia() and Jogo.dia > 0:
		loja.abrir_caderninho()
		return
	if not j.segura("dinheiro"):
		return
	var item := j.esvaziar_mao()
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
