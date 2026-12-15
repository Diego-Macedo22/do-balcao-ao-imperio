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
	var altura := float(Ferramentas.MEDIDA.get(id, 0.3))
	var m := Ferramentas.modelo(id) if id != "balde_esfregao" else Ferramentas.esfregao()
	match id:
		"balde_esfregao":
			# o esfregão fica em pé encostado no painel, o balde no chão do lado
			var chao := -position.y if position.y > 0.0 else -1.23
			m.position = Vector3(0, chao, 0.04)
			m.rotation.x = -0.06
			var b := Ferramentas.balde()
			b.position = Vector3(0.05, chao, 0.3)
			_visual.add_child(b)
			altura = 1.0
		"taco_beisebol":
			m.rotation.x = -PI / 2.0  # pendurado pelo cabo, o bastão pra baixo
			m.position.y = -altura / 2.0
		"bandeja_garcom":
			m.rotation.x = PI / 2.0  # em pé, de frente
			m.position.y = -altura / 2.0
			altura = 0.36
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
	# o pininho que segura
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
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.17, altura, 0.16)
	forma.shape = caixa
	forma.position.y = -altura / 2.0
	add_child(forma)


func mostrar(sim: bool) -> void:
	if _visual.visible == sim:
		return
	_visual.visible = sim
	if sim:
		# volta pro gancho balançando
		_visual.rotation.z = 0.25
		var tw := create_tween()
		tw.tween_property(_visual, "rotation:z", 0.0, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func acao(j: Jogador) -> String:
	if not _visual.visible:
		return suporte.acao(j)
	if j.mao_vazia():
		return Dados.t("acao_pegar_ferramenta", {"nome": SuporteVassoura.nome_ferramenta(id)})
	return suporte.acao(j)


func interagir(j: Jogador) -> void:
	if _visual.visible and j.mao_vazia():
		suporte.pegar(j, id)
	else:
		suporte.interagir(j)
