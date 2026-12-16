extends Node
## Prints da grade em cima da mesa, do balcão mais baixo e do cliente comendo na mesa.
## xvfb-run godot --rendering-method gl_compatibility res://tests/prints_mesa.tscn -- <pasta_saida>

var _saida := "user://prints_mesa"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_mesa.json"
	Dados.config["tempo_comer_segundos"] = 60.0
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.5)
	var j := loja.jogador
	# enfeites em cima da mesa e do balcão
	loja.colocar_peca({"id": "vaso_seco", "pos": [3.9, 0.76, 5.6], "giro": 0})
	loja.colocar_peca({"id": "porta_guardanapo", "pos": [3.6, 0.76, 5.3], "giro": 0})
	loja.colocar_peca({"id": "maquina_espresso", "pos": [-3.1, Loja.ALTURA_BALCAO, 0.0], "giro": 0})
	# clientes: abre e espera chegarem e sentarem
	loja.abrir_loja()
	Engine.time_scale = 6.0
	for i in 120:
		await _esperar(0.25)
		var c: Cliente = loja.cliente_aguardando_anotacao()
		if c != null:
			loja.anotar_pedido(c, "jogador")
		var sentados := 0
		for cl in loja.clientes:
			if (cl as Cliente).sentado:
				sentados += 1
		if sentados >= 3:
			break
	Engine.time_scale = 1.0
	# serve dois deles
	var servidos := 0
	for cl in loja.esperando.duplicate():
		var c := cl as Cliente
		if c.sentado and servidos < 2:
			var lanche := {"tipo": "lanche", "ingredientes": c.pedido.esperado(Dados.ramo("lanchonete")), "fritas": "ponto", "bebida": "cola"}
			c.receber_lanche(lanche, 1.0)
			servidos += 1
	await _esperar(1.0)
	# um prato já sujo, pra ver a louça
	for p in loja.pratos_na_mesa:
		(p as PratoNaMesa).comer(0.6)
	if loja.pratos_na_mesa.size() > 1:
		(loja.pratos_na_mesa[1] as PratoNaMesa).sujar()
	j.global_position = Vector3(1.6, 0.05, 2.2)
	_mirar(j, Vector3(3.9, 0.5, 4.3))
	await _esperar(0.3)
	await _print("01_clientes_na_mesa")
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = Vector3(1.2, 2.2, 1.4)
	cam.look_at(Vector3(3.9, 0.6, 4.4))
	cam.fov = 60
	cam.current = true
	await _esperar(0.3)
	await _print("01b_mesas_de_cima")
	cam.global_position = Vector3(3.9, 1.3, 1.6)
	cam.look_at(Vector3(3.9, 0.6, 3.4))
	await _esperar(0.3)
	await _print("01c_mesa_de_frente")
	# de lado: clientes no modelo sentado da Marin (comendo ou esperando)
	var n := 0
	for cl in loja.clientes:
		var c := cl as Cliente
		if not c.sentado or n >= 2:
			continue
		var lado := c.global_transform.basis.x
		var centro := Vector3(0, 0, 3)
		if (c.global_position - lado * 1.4).distance_to(centro) < (c.global_position + lado * 1.4).distance_to(centro):
			lado = -lado  # câmera do lado de dentro do salão, longe da parede
		cam.global_position = c.global_position + lado * 1.4 + Vector3(0, 0.8, 0)
		cam.look_at(c.global_position + Vector3(0, 0.6, 0))
		await _esperar(0.3)
		await _print("01d_sentado_de_lado_%d_%s" % [n, c.estado])
		n += 1
	cam.current = false
	j.camera.current = true
	j.global_position = Vector3(3.9, 0.05, 4.5)
	_mirar(j, Vector3(3.9, 0.75, 3.4))
	await _esperar(0.3)
	await _print("02_prato_de_perto")
	# balcão mais baixo, visto de dentro (com cliente na fila, se tiver)
	j.global_position = Vector3(-1.0, 0.05, -1.6)
	_mirar(j, Vector3(-1.0, 0.9, 2.0))
	await _esperar(0.3)
	await _print("03_balcao_baixo")
	# pondo um enfeite: a grade aparece no tampo
	j.global_position = Vector3(3.9, 0.05, 2.0)
	loja.construcao.pegar_novo("saleiro_pimenteiro", j)
	_mirar(j, Vector3(3.75, 0.76, 3.25))
	for i in 6:
		await get_tree().physics_frame
	await _esperar(0.3)
	await _print("04_grade_na_mesa")
	j.soltar_item()
	# estações novas
	var x := -2.5
	for id in ["estufa_salgados", "vitrine_doces", "freezer_sorvete"]:
		loja.colocar_peca({"id": id, "pos": [x, 0, 2.0], "giro": 180})
		x += 1.4
	j.global_position = Vector3(-1.1, 0.05, 0.6)
	_mirar(j, Vector3(-1.1, 0.7, 2.0))
	await _esperar(0.4)
	await _print("05_estacoes")
	get_tree().quit()


func _mirar(j: Jogador, alvo: Vector3) -> void:
	var d := alvo - j.camera.global_position
	j.rotation.y = atan2(-d.x, -d.z)
	j._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	j.camera.rotation.x = j._pitch


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


func _print(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
	print("print: ", nome)
