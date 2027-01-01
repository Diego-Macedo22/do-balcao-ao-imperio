class_name GanchoFerramenta
extends Area3D
## Um gancho do painel de ferramentas: a ferramenta pendurada e a área que a mira pega.

var suporte: SuporteVassoura
var id := ""
var _visual: Node3D


func montar() -> void:
	name = "Gancho_" + id
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	_visual = Node3D.new()
	add_child(_visual)
	if id == "bandeja_garcom" and get_parent() is PrateleiraCozinha:
		# na prateleira: a pilha de bandejas vermelhas de praça de alimentação (a do jogador)
		var andares := Bandeja.andares()
		if andares > 1:
			_visual.add_child(Bandeja.de_andares(andares))
		else:
			for k in 3:
				var b := LancheVisual.bandeja()
				b.position = Vector3(0.0, 0.004 + k * (LancheVisual.BANDEJA_TAM.y + 0.004), 0.0)
				b.rotation.y = (k - 1) * 0.03
				_visual.add_child(b)
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(LancheVisual.BANDEJA_TAM.x, 0.12 + (andares - 1) * Bandeja.ANDAR, LancheVisual.BANDEJA_TAM.z)
		forma.shape = caixa
		forma.position.y = caixa.size.y / 2.0
		add_child(forma)
		return
	var altura := float(Ferramentas.MEDIDA.get(id, 0.3))
	var m := Ferramentas.modelo(id)
	match id:
		"balde_esfregao", "spray_limpeza":
			# no chão, de pé (o balde com o pano/esfregão dentro)
			m.position = Vector3.ZERO
			altura = 1.0 if id == "balde_esfregao" else altura
		"taco_beisebol":
			m.rotation.x = -PI / 2.0  # pendurado pelo cabo, o bastão pra baixo
			m.position.y = -altura / 2.0
		"bandeja_garcom":
			m.rotation.x = PI / 2.0  # em pé, de frente
			m.position.y = -altura / 2.0
			altura = 0.36
		"aspirador":
			m.position.y = -altura  # em pé e de lado: cabe entre a vassoura e o balde
			m.rotation.y = -PI / 2.0
			Aspirador.mostrar_po(m, suporte.po_aspirador)
		_:
			m.position.y = -altura
	_visual.add_child(m)
	# acessórios: a pá ao lado da vassoura, o pano ao lado do spray
	if id == "vassoura" and Ferramentas.tem("pa_lixo"):
		var pa := Ferramentas.modelo("pa_lixo")
		pa.position = Vector3(0.09, -0.7, 0.02)
		pa.name = "pa_lixo"
		_visual.add_child(pa)
	elif id == "spray_limpeza":
		var pano := Ferramentas.modelo("pano_limpeza")
		pano.position = Vector3(0.08, -0.26, 0.0)
		_visual.add_child(pano)
	# o pininho que segura (só no bloquinho, pendurado num prego)
	if id != "bloquinho_pedido":
		_colisao(altura)
		return
	var pino := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.01
	c.bottom_radius = 0.01
	c.height = 0.06
	pino.mesh = c
	pino.rotation.x = PI / 2.0
	pino.position.z = -0.03
	pino.material_override = Visuais.material(Color("#7A7A80"))
	add_child(pino)
	_colisao(altura)


func _colisao(altura: float) -> void:
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.2, altura, 0.2)
	forma.shape = caixa
	forma.position.y = altura / 2.0 if id in ["balde_esfregao", "spray_limpeza"] else -altura / 2.0
	add_child(forma)


func mostrar(sim: bool) -> void:
	if id == "aspirador" and is_instance_valid(suporte):
		Aspirador.mostrar_po(_visual, suporte.po_aspirador)
	if _visual.visible == sim:
		return
	_visual.visible = sim
	if sim and id not in ["balde_esfregao", "spray_limpeza"] and not get_parent() is PrateleiraCozinha:
		# volta pro gancho balançando
		_visual.rotation.z = 0.25
		var tw := create_tween()
		tw.tween_property(_visual, "rotation:z", 0.0, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func acao(j: Jogador) -> String:
	if not is_instance_valid(suporte):
		return ""
	if not _visual.visible:
		return suporte.acao(j)
	if j.mao_vazia():
		return Dados.t("acao_pegar_ferramenta", {"nome": SuporteVassoura.nome_ferramenta(id)})
	return suporte.acao(j)


func interagir(j: Jogador) -> void:
	if not is_instance_valid(suporte):
		return
	if _visual.visible and j.mao_vazia():
		suporte.pegar(j, id)
	else:
		suporte.interagir(j)
