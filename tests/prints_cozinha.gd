extends Node
## Prints do teto e da cozinha: de dentro (primeira pessoa), da calçada e de cima (teto some).
## godot --rendering-method gl_compatibility res://tests/prints_cozinha.tscn -- <pasta_saida>

var _saida := "user://prints"
var loja: Loja


func _ready() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		_saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 0
	Jogo.novo_jogo("mina")
	loja = Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.3).timeout
	var j := loja.jogador
	var cam := Camera3D.new()
	add_child(cam)
	# primeira pessoa no salão olhando pro balcão
	await _foto(j.camera, "teto_0_salao", func():
		j.global_position = Vector3(2.5, 0.05, 6.0)
		j.rotation.y = 0.35
		j.camera.rotation.x = 0.05)
	# atrás do balcão, olhando a parede da cozinha (porta vai-e-vem e janelinha)
	await _foto(j.camera, "teto_1_parede_cozinha", func():
		j.global_position = Vector3(2.6, 0.05, 2.6)
		j.rotation.y = 0.2
		j.camera.rotation.x = -0.05)
	# dentro da cozinha: estações em linha
	await _foto(j.camera, "cozinha_0_estacoes", func():
		j.global_position = Vector3(3.2, 0.05, -2.6)
		j.rotation.y = PI / 2.0 + 0.35
		j.camera.rotation.x = -0.2)
	# chapa com carnes em vários estados
	var ch := loja.chapa
	for i in 4:
		ch.colocar_carne()
	var lado := ch.tempo_lado()
	ch.carnes[0]["lados"] = [6.0, 0.0]
	ch.carnes[1]["lados"] = [lado + 1.0, 0.0]
	ch.carnes[2]["lados"] = [lado + 2.0, lado + 1.0]
	ch.carnes[2]["baixo"] = 1
	ch.carnes[3]["lados"] = [lado + 3.0, lado + ch.margem() + 1.0]
	ch.carnes[3]["baixo"] = 1
	await _foto(j.camera, "cozinha_1_chapa", func():
		j.global_position = ch.global_position + Vector3(0.2, 0.05, 1.35)
		j.rotation.y = 0.0
		j.camera.rotation.x = -0.55)
	# virando a carne no meio do pulo
	ch.virar(ch.carnes[1])
	await get_tree().create_timer(Chapa.TEMPO_VIRADA * 0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join("cozinha_2_virando.png"))
	await get_tree().create_timer(1.0).timeout
	# lanche montado na bancada (pão de baixo, carne, queijo, alface, tomate, bacon)
	var b := loja.bancada
	for ing in ["pao", "carne", "queijo", "alface", "tomate", "bacon"]:
		Jogo.estoque_estacao[ing] = 5
		if ing == "carne":
			b.adicionar_carne("ponto")
		else:
			b.adicionar(ing)
	await _foto(j.camera, "lanche_0_bancada", func():
		j.global_position = b.global_position + Vector3(-0.2, 0.05, 1.1)
		j.rotation.y = 0.0
		j.camera.rotation.x = -0.6)
	j.segurar(b.embrulhar())
	await _foto(j.camera, "lanche_1_na_mao", func():
		j.camera.rotation.x = -0.2)
	j.esvaziar_mao()
	# caixa registradora no balcão, abrindo
	var pc := loja.caixa.global_position
	await _foto(cam, "caixa_0_fechada", func():
		cam.global_position = pc + Vector3(1.1, 0.8, -0.9)
		cam.look_at(pc + Vector3(0, 0.3, 0)))
	loja.caixa.animar_cobranca()
	await get_tree().create_timer(0.1).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join("caixa_1_aberta.png"))
	await get_tree().create_timer(0.6).timeout
	# calçada
	await _foto(cam, "teto_2_fora", func():
		cam.global_position = Vector3(-7.5, 2.2, 14.0)
		cam.look_at(Vector3(0, 1.8, 3.0)))
	# de cima: teto some sozinho
	await _foto(cam, "teto_3_cima", func():
		cam.global_position = Vector3(0, 13.0, 8.0)
		cam.look_at(Vector3(0, 0, 0.5)))
	get_tree().quit()


func _foto(camera: Camera3D, nome: String, preparar: Callable) -> void:
	preparar.call()
	camera.current = true
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
