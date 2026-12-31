extends "res://tests/caso.gd"
## Quadros da vassourada em sequência, numa folha só. xvfb-run -a godot --rendering-method gl_compatibility res://tests/prints_tombo.tscn -- <pasta>

func _ready() -> void:
	Jogo.caminho_save = "user://prints_tombo.json"
	Dados.arquivo_opcoes = "user://prints_tombo.cfg"
	Dados.config["tutorial"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	var pasta: String = OS.get_cmdline_user_args()[0]
	get_window().size = Vector2i(640, 400)
	var loja := await nova_loja()
	var j := loja.jogador
	var cs := []
	for i in 2:
		var c := freguesa(loja)
		c.fixo = {}
		c.crianca = false
		c.global_position = Vector3(-1.2 + 1.7 * i, 0, 3.2)
		c.estado = "esperando"
		cs.append(c)
	var no := Bigode.entrar(loja, "sabotar", "turista")
	no.global_position = Vector3(2.2, 0, 3.2)
	j.global_position = Vector3(-2.6, 0.05, 3.2)
	var cam := Camera3D.new()
	loja.add_child(cam)
	cam.global_position = Vector3(0.6, 2.4, 7.4)
	cam.look_at(Vector3(0.6, 0.7, 3.0))
	cam.fov = 55
	loja.ui.visible = false
	await esperar(1.0)
	cam.make_current()
	j.segurar({"tipo": "vassoura"})
	Pancada.em(loja, cs[0], {"tipo": "vassoura"}, Vector3(6, 0, 0), 1.0, j)
	var folha := Image.create(640 * 4, 400 * 4, false, Image.FORMAT_RGB8)
	for q in 16:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		folha.blit_rect(img, Rect2i(0, 0, 640, 400), Vector2i((q % 4) * 640, (q / 4) * 400))
		await esperar([0.08, 0.1, 0.1, 0.12, 0.12, 0.15, 0.2, 0.25, 0.3, 0.3, 0.3, 0.25, 0.3, 0.4, 0.5, 0.5][q])
	folha.save_png(pasta + "/tombo.png")
	get_tree().quit()
