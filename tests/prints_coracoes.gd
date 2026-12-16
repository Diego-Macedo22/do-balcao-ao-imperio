extends Node
## Print do anel de corações da paciência: cheio, gastando, quase no fim e já perdendo nota.
## godot --rendering-method gl_compatibility res://tests/prints_coracoes.tscn -- <pasta_saida>


func _ready() -> void:
	var saida := "user://prints"
	if OS.get_cmdline_user_args().size() > 0:
		saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.3).timeout
	loja.ui.visible = false
	var cam := Camera3D.new()
	cam.fov = 50
	loja.add_child(cam)
	cam.current = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	# frações de paciência; negativo = já acabou (nota de espera que resta)
	var estados := [1.0, 0.75, 0.47, 0.13, -0.3, -0.8]
	var cs: Array = []
	for i in estados.size():
		var p := Pedido.gerar(Dados.ramo(Jogo.ramo), rng, Dados.clientes, false, Jogo.receitas_disponiveis(), [], [])
		var c := Cliente.new()
		loja.add_child(c)
		c.preparar(loja, 100 + i, "normal", p, rng)
		c.set_process(false)
		c.set_physics_process(false)
		c.global_position = Vector3(-2.5 + i * 1.0, 0, 3.0)
		c.rotation.y = PI
		c.estado = "fila"
		var f: float = estados[i]
		c.paciencia = c.paciencia_max * f if f >= 0.0 else c.queda * f
		if f < 0.0:
			Cara.zangar(c._corpo, true)
		c._atualizar_textos(0.0)
		cs.append(c)
	cam.global_position = Vector3(0, 1.6, -1.2)
	cam.look_at(Vector3(0, 1.25, 3.0))
	await _foto(saida, "coracoes_0_todos.png")
	cam.global_position = Vector3(-1.0, 1.8, 1.4)
	cam.look_at(Vector3(-1.0, 1.6, 3.0))
	await _foto(saida, "coracoes_1_perto.png")
	cam.global_position = Vector3(2.0, 1.8, 1.4)
	cam.look_at(Vector3(2.0, 1.6, 3.0))
	await _foto(saida, "coracoes_2_perdendo.png")
	get_tree().quit()


func _foto(saida: String, nome: String) -> void:
	await get_tree().create_timer(0.15).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(saida.path_join(nome))
