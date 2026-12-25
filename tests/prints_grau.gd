extends Node
## Prints da moto: mãos no guidão e o grau, nos olhos, na inclinada e de cima.
## xvfb-run -a godot --rendering-driver opengl3 res://tests/prints_grau.tscn -- <pasta>

var _saida := "user://grau"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_grau.json"
	Jogo.novo_jogo("masculino" if "masculino" in args else "mina")
	Jogo.tutorial_feito = true
	Jogo.contadores["grau_recorde"] = 43
	var loja := Loja.new()
	add_child(loja)
	await _esperar(1.0)
	var j := loja.jogador
	var m := loja.moto
	j.global_position = m.global_position + Vector3(0.8, 0.1, 0)
	m.interagir(j)
	await _esperar(1.0)
	m.grau.tremido = 0.0
	for vista in ([] if "lado" in args else ["primeira", "inclinada", "cima"]):
		loja.camera_jogo.trocar(vista)
		for g in [0, 28, 50]:
			m._zerar()
			j.global_position = Vector3(-34.0, 0.1, 14.8)
			j.rotation.y = -PI / 2.0
			m.velocidade = 0.0 if g == 0 else 9.0
			await _esperar(0.9 if g == 0 else 0.05)
			var fim := Time.get_ticks_msec() + (100 if g == 0 else 900)
			while Time.get_ticks_msec() < fim:
				if g > 0:
					m.grau.ativo = true
					m.grau.caindo = false
					m.grau._vel = 0.0
					m.grau.angulo = deg_to_rad(g)
				await get_tree().physics_frame
			await _print("%s_%d" % [vista, g])
	# de perto e de lado, com câmera solta
	loja.camera_jogo.trocar("primeira")
	m._zerar()
	await _esperar(0.6)
	var cam := Camera3D.new()
	cam.fov = 40
	cam.near = 0.02
	loja.add_child(cam)
	cam.current = true
	for d in [["mao_de_cima", Vector3(0.10, 1.36, 0.12), Vector3(0.24, 1.0, -0.36)], ["mao_frente", Vector3(0.45, 1.15, -0.95), Vector3(0.24, 1.0, -0.36)],
			["maos_baixo", Vector3(-0.35, 0.75, 0.1), Vector3(-0.24, 1.0, -0.36)]]:
		cam.global_position = m._visual.to_global(d[1])
		cam.look_at(m._visual.to_global(d[2]))
		await _print(d[0])
	loja.camera_jogo.trocar("inclinada")
	await _esperar(0.8)
	for g in [50, 0]:
		m.grau.angulo = deg_to_rad(g)
		m.grau.ativo = g > 0
		for i in 40:
			m.grau._vel = 0.0
			m.grau.angulo = deg_to_rad(g)
			m._empina.rotation.x = m.grau.angulo
			await get_tree().process_frame
		cam.current = true
		cam.fov = 45
		cam.global_position = j.global_transform * Vector3(2.4, 1.2, -0.6)
		cam.look_at(j.global_transform * Vector3(0, 0.85, 0.0))
		m._empina.rotation.x = deg_to_rad(g)
		m.set_physics_process(false)
		loja.camera_jogo.set_process(false)
		loja.camera_jogo._corpo.visible = true
		m.sentar_corpo(loja.camera_jogo._corpo)
		await _esperar(0.7)
		m.grau.angulo = deg_to_rad(g)
		m._empina.rotation.x = deg_to_rad(g)
		j.set_physics_process(false)
		m.sentar_corpo(loja.camera_jogo._corpo)
		await _esperar(0.4)
		await _print("lado_%d" % g)
		j.set_physics_process(true)
		loja.camera_jogo.set_process(true)
	get_tree().quit()


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _print(nome: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
	print("print ", nome)
