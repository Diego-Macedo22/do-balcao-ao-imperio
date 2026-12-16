extends Node
## Prints do tutorial: primeiro passo, setinha na porta e setinha no cliente.
## godot --rendering-method gl_compatibility res://tests/prints_tutorial.tscn -- <pasta_saida>


func _ready() -> void:
	var saida := "user://prints"
	if OS.get_cmdline_user_args().size() > 0:
		saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 0
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.5).timeout
	await _foto(saida, "tutorial_0_andar.png")
	var j := loja.jogador
	j.global_position = Vector3(0.0, 0.05, 3.5)
	j.rotation.y = 0.0
	j.look_at(Vector3(loja.porta.global_position.x, 1.4, loja.porta.global_position.z))
	await get_tree().create_timer(0.3).timeout
	await _foto(saida, "tutorial_1_porta.png")
	loja.porta.interagir(j)
	Engine.time_scale = 6.0
	for i in 60:
		await get_tree().create_timer(0.25).timeout
		if loja.cliente_aguardando_anotacao() != null:
			break
	Engine.time_scale = 1.0
	j.global_position = Vector3(-1.5, 0.05, -1.0)
	j.rotation.y = PI
	await get_tree().create_timer(0.4).timeout
	await _foto(saida, "tutorial_2_anotar.png")
	get_tree().quit()


func _foto(saida: String, nome: String) -> void:
	await get_tree().create_timer(0.15).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(saida.path_join(nome))
