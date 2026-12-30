extends Node


func _ready() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	Jogo.caminho_save = "user://prints_campanha_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://prints_campanha_%d.cfg" % OS.get_process_id()
	Jogo.controles_toque = 1
	var t := TelaInicio.new()
	add_child(t)
	t.ramo = "quiosque"
	for n in [1, 2, 3]:
		t.mostrar(n)
		await _foto(pasta + "/%d.png" % n, 1.6)
	Jogo.novo_jogo("mina", false, "quiosque", {"loja": "Pé na Areia"})
	t.free()
	var l: Loja = Negocio.nova_loja()
	add_child(l)
	while not l.pronta:
		await get_tree().process_frame
	await _foto(pasta + "/4.png", 3.0)
	get_tree().quit()


func _foto(nome: String, s: float) -> void:
	await get_tree().create_timer(s).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(nome)
