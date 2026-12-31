class_name Pancada
extends RefCounted
## Alguém levou alguma coisa na cabeça (ou uma vassourada). Aqui mora a reação: cambaleia, fala, fica sujo de comida. Quem não
## fez nada fica chateado, e quem apanha de novo vai embora. Ninguém se machuca: é desenho animado. Pancada forte (vassoura, taco,
## caixa na testa) manda a pessoa longe: quem cuida do voo e de pôr todo mundo de volta é o Tombo.
## Ladrão, arruaceiro e o Seu Bigode têm reação própria em `levar_pancada(item, de, forca, quem)`.

const VOA := 1.0  # daqui pra cima a pessoa sai do chão
const CORES_COMIDA := [Color("#D9482B"), Color("#E9B44C"), Color("#6FA04A"), Color("#8A4B2A")]


## Todo mundo que pode levar uma coisada agora.
static func todos(loja: Node) -> Array:
	var r: Array = loja.get_tree().get_nodes_in_group(Arremessaveis.GENTE)
	r.append_array(loja.clientes)
	r.append_array(loja.funcionarios_nos)
	return r.filter(func(n): return is_instance_valid(n) and n.is_inside_tree() and n.is_visible_in_tree())


static func em(loja: Node, no: Node3D, item: Dictionary, de: Vector3, forca: float, quem: Node = null) -> void:
	if no.get("crianca") == true:  # criança é mais rápida que a vassoura: pula, ri e vai embora
		if no is Cliente:
			no.falar(Dados.t("arr_fala_crianca"), 2.2, "feliz")
			Efeitos.pulinho(no.get("_corpo"), 0.35)
		return
	Efeitos.rajada(loja, no.global_position + Vector3(0, 1.45, 0), Color("#FFD94A"), 8, 0.09, 1.8, -2.0, 0.6)
	if forca >= VOA:
		Tombo.letreiro(loja, no.global_position + Vector3(0, 1.75, 0), Dados.t("arr_pof_%d" % (1 + randi() % 5)), Color("#FFD94A"))
		Visuais.tocar_em("pancada_oca", no.global_position + Vector3.UP, 0.0, randf_range(0.9, 1.1))
		Tombo.derrubar(loja, no, de, forca)
	if no.has_method("levar_pancada"):
		no.levar_pancada(item, de, forca, quem)
		return
	var corpo := no.get("_corpo") as Node3D
	if corpo != null:
		cambalear(corpo, no.global_transform.basis.inverse() * de, forca)
	if bool(Arremessaveis.do_item(item).get("suja_gente", false)):
		lambuzar(no)
	if no is Cliente:
		_cliente(loja, no, forca, quem)
	elif no is Funcionario:
		no.call("susto", forca)


static func cambalear(corpo: Node3D, de_local: Vector3, forca: float) -> void:
	if corpo.get_parent() != null and corpo.get_parent().has_meta(Tombo.META):
		return  # já está voando
	var d := (de_local * Vector3(1, 0, 1)).normalized()
	var a := clampf(0.22 * forca, 0.12, 0.6) * (0.5 if Acesso.calma else 1.0)
	var tw := corpo.create_tween()
	tw.tween_property(corpo, "rotation", Vector3(d.z * a, corpo.rotation.y, -d.x * a), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(corpo, "rotation", Vector3(0, corpo.rotation.y, 0), 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Fica com comida grudada por uns segundos.
static func lambuzar(no: Node3D) -> void:
	var raiz := Node3D.new()
	raiz.name = "Lambuzado"
	no.add_child(raiz)
	for i in 6:
		var mi := MeshInstance3D.new()
		var e := SphereMesh.new()
		e.radius = randf_range(0.03, 0.06)
		e.height = e.radius * 1.2
		e.radial_segments = 8
		e.rings = 4
		mi.mesh = e
		mi.material_override = Visuais.material(CORES_COMIDA[i % CORES_COMIDA.size()])
		var a := randf_range(-1.1, 1.1)
		mi.position = Vector3(sin(a) * 0.24, randf_range(0.85, 1.35), -cos(a) * 0.24)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
		var tw := mi.create_tween()
		tw.tween_interval(4.0 + i * 0.5)
		tw.tween_property(mi, "position:y", 0.05, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(mi.queue_free)
	raiz.create_tween().tween_callback(raiz.queue_free).set_delay(9.0)


static func _cliente(loja: Node, c: Cliente, forca: float, quem: Node) -> void:
	c.resmungar("surpreso")
	if c.fixo.has("familia"):
		c.falar(Dados.t("arr_fala_familia"), 2.5, "feliz")
		return
	var total := float(c.get_meta("pancadas", 0.0)) + forca
	c.set_meta("pancadas", total)
	if not quem is Jogador:
		c.falar(Dados.t("arr_fala_susto_%d" % (1 + randi() % 3)), 2.5, "surpreso")
		return
	Jogo.penalizar_reputacao(Arremessaveis.num("reputacao_por_inocente"))
	Acontecimentos.registrar("pancada_inocente", {"quem": str(c.fixo.get("nome", "")), "n": c.numero}, Acontecimentos.testemunhas(loja, c.global_position))
	if total >= Arremessaveis.num("susto_vai_embora") and c.estado in ["fila", "balcao", "esperando"] and not c is ClienteVarejo:
		loja.cliente_desistiu(c)
		c.falar(Dados.t("arr_fala_embora"), 3.0, "bravo")
		return
	c.paciencia -= 6.0 * forca
	Cara.zangar(c._corpo, true)
	c.falar(Dados.t("arr_fala_bravo_%d" % (1 + randi() % 4)), 2.6, "bravo")
	c.get_tree().create_timer(5.0).timeout.connect(func():
		if is_instance_valid(c) and c.paciencia > 0.0:
			Cara.zangar(c._corpo, false))


static func sujar(loja: Node, onde: Vector3, tipo: String) -> void:
	if loja.sujeiras.size() >= int(Dados.cfg("max_sujeiras", 8)) + 4:
		return
	var s := Sujeira.new()
	s.name = "Sujeira"
	loja.add_child(s)
	s.preparar(loja, tipo)
	s.global_position = Vector3(onde.x, loja.chao_em(onde), onde.z)
	loja.sujeiras.append(s)
