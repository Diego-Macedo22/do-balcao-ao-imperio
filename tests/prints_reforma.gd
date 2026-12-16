extends Node
## Prints da reforma: loja de fábrica, aba Reforma no computador e a loja pintada com piso novo.
## godot --rendering-method gl_compatibility res://tests/prints_reforma.tscn -- <pasta_saida>


func _ready() -> void:
	var saida := "user://prints"
	if OS.get_cmdline_user_args().size() > 0:
		saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 0
	Jogo.novo_jogo("mina")
	Jogo.dinheiro = 3000.0
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.3).timeout
	var j := loja.jogador
	j.global_position = Vector3(4.5, 0.05, 6.0)
	j.rotation.y = deg_to_rad(35.0)
	await _foto(saida, "reforma_0_fabrica.png")
	var pc := TelaComputador.new()
	pc.loja = loja
	pc.aba_inicial = "reforma"
	loja.abrir_tela(pc)
	await get_tree().create_timer(0.3).timeout
	await _foto(saida, "reforma_1_aba.png")
	loja.reformar("pintura", "menta")
	loja.reformar("piso", "terracota")
	pc._atualizar_reforma()
	await _foto(saida, "reforma_2_aba_depois.png")
	pc.fechar()
	await get_tree().create_timer(0.3).timeout
	await _foto(saida, "reforma_3_menta_terracota.png")
	loja.reformar("pintura", "rosa_pastel")
	loja.reformar("piso", "xadrez_suave")
	await get_tree().create_timer(0.3).timeout
	await _foto(saida, "reforma_4_rosa_xadrez.png")
	get_tree().quit()


func _foto(saida: String, nome: String) -> void:
	await get_tree().create_timer(0.15).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(saida.path_join(nome))
