extends Node
## Prints dos efeitos: poeira e pulinho de móvel montado, corações, moedas, brilho e confete.
## godot --rendering-method gl_compatibility res://tests/prints_efeitos.tscn -- <pasta_saida>


func _ready() -> void:
	var saida := "user://prints"
	if OS.get_cmdline_user_args().size() > 0:
		saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 0
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.4).timeout
	var j := loja.jogador
	j.global_position = Vector3(1.5, 0.05, 5.5)
	j.look_at(Vector3(1.5, 0.9, 2.0))
	var planta := loja.colocar_peca({"id": "planta_vaso", "pos": [1.5, 0, 3.0]})
	Efeitos.poeira(loja, planta.global_position)
	Efeitos.pulinho(planta.visual, 0.1)
	Efeitos.coracoes(loja, Vector3(0.4, 1.6, 3.0))
	Efeitos.moedas(loja, Vector3(2.6, 1.0, 3.0))
	Efeitos.brilho(loja, Vector3(1.5, 1.7, 2.4))
	Efeitos.confete_tela(loja.hud)
	await get_tree().create_timer(0.18).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(saida.path_join("efeitos.png"))
	get_tree().quit()
