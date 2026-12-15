class_name LanchePronto
extends StaticBody3D
## Lanche que o cozinheiro deixa no balcãozinho da janela de entrega, com o número do pedido.
## O jogador pega (mão vazia) e entrega pro cliente no balcão: só aí o cliente paga.

var loja: Node = null
var lanche: Dictionary = {}
var _rotulo: Label3D


func preparar(p_loja: Node, p_lanche: Dictionary) -> void:
	loja = p_loja
	lanche = p_lanche
	collision_layer = 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.42, 0.3, 0.5)
	forma.shape = caixa
	forma.position.y = 0.15
	add_child(forma)
	var v := LancheVisual.criar(lanche.get("ingredientes", []), Jogo.ramo, true)
	v.scale = Vector3.ONE * 0.75
	add_child(v)
	if str(lanche.get("fritas", "")) != "":
		var f := Fritadeira.porcao_visual(str(lanche["fritas"]))
		f.scale = Vector3.ONE * 0.7
		f.position = Vector3(0.16, 0, 0.02)
		add_child(f)
	_atualizar_bebida()
	_atualizar_extra()
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.pixel_size = 0.0018
	_rotulo.font_size = 32
	_rotulo.outline_size = 9
	_rotulo.no_depth_test = true
	_rotulo.modulate = Color("#FFC94A")
	_rotulo.position = Vector3(0, 0.32, 0)
	_rotulo.text = Dados.t("lanche_pronto_rotulo", {"n": int(lanche.get("numero", 0))})
	add_child(_rotulo)
	# chega na janela com um pulinho
	scale = Vector3.ONE * 0.6
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


var _bebida_visual: Node3D


func _atualizar_bebida() -> void:
	if _bebida_visual != null:
		_bebida_visual.queue_free()
		_bebida_visual = null
	if str(lanche.get("bebida", "")) == "":
		return
	_bebida_visual = MaquinaBebida.copo(str(lanche["bebida"]))
	_bebida_visual.scale = Vector3.ONE * 0.7
	_bebida_visual.position = Vector3(-0.16, 0, 0.04)
	add_child(_bebida_visual)


## O cozinheiro não serve bebida: o jogador traz o copo da máquina e põe junto do lanche.
func por_bebida(sabor: String) -> bool:
	if str(lanche.get("bebida", "")) != "":
		return false
	lanche["bebida"] = sabor
	_atualizar_bebida()
	return true


var _extra_visual: Node3D


func _atualizar_extra() -> void:
	if _extra_visual != null:
		_extra_visual.queue_free()
		_extra_visual = null
	if str(lanche.get("extra", "")) == "":
		return
	_extra_visual = Extras.visual(str(lanche["extra"]))
	_extra_visual.position = Vector3(0.17, 0, 0.04)
	add_child(_extra_visual)


## Salgado/doce/sorvete: o jogador pega pronto na estação e põe junto do lanche, igual à bebida.
func por_extra(id: String, info: Dictionary = {}) -> bool:
	if str(lanche.get("extra", "")) != "":
		return false
	lanche["extra"] = id
	if not info.is_empty():
		lanche["extra_info"] = info.duplicate()
	_atualizar_extra()
	return true


func acao(j: Jogador) -> String:
	if j.segura("extra"):
		if str(lanche.get("extra", "")) != "":
			return Dados.t("acao_ja_tem_extra")
		return Dados.t("acao_extra_no_lanche", {"item": Extras.nome(str(j.segurando.get("item", ""))).to_lower()})
	if j.segura("bebida"):
		if str(lanche.get("bebida", "")) != "":
			return Dados.t("acao_ja_tem_bebida")
		return Dados.t("acao_bebida_no_pronto", {"bebida": MaquinaBebida.nome(str(j.segurando.get("sabor", ""))).to_lower(),
			"n": int(lanche.get("numero", 0))})
	if j.mao_vazia() or j.bandeja_com_espaco():
		return Dados.t("acao_pegar_lanche_pronto", {"n": int(lanche.get("numero", 0))})
	return Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if j.segura("extra"):
		if str(lanche.get("extra", "")) == "":
			var item_e := j.esvaziar_mao()
			por_extra(str(item_e.get("item", "")), Extras.info(item_e))
			Visuais.tocar("repor")
		return
	if j.segura("bebida"):
		if str(lanche.get("bebida", "")) == "":
			por_bebida(str(j.esvaziar_mao().get("sabor", "")))
			Visuais.tocar("repor")
		return
	if not j.mao_vazia() and not j.bandeja_com_espaco():
		return
	j.receber_lanche(lanche)
	Visuais.tocar("pegar")
	loja.lanche_pronto_retirado(self)
