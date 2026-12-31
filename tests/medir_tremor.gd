extends Node
## Acha o que pisca: a cena fica parada (ninguém anda) e só o sol ou a câmera se mexe um tiquinho por quadro.
## Pixel que clareia e escurece de novo sem motivo é sombra tremendo ou duas superfícies brigando pelo mesmo lugar.
##   xvfb-run godot --rendering-method gl_compatibility res://tests/medir_tremor.tscn -- quiosque|lanchonete <perfil> <pasta das fotos>

const QUADROS := 14


func _ready() -> void:
	Jogo.caminho_save = "user://save_tremor.json"
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var args := OS.get_cmdline_user_args()
	if "quiosque" in args:
		Jogo.nivel = 12
		Jogo.dinheiro = 50000.0
		Imperio.comprar_terreno("praia00")
		Imperio.trocar("praia00")
	get_window().size = Vector2i(1278, 590)
	for q in Graficos.QUALIDADES:
		if q in args:
			Graficos.definir(q, false)
	Graficos.detalhe.ligado = false
	var loja: Loja = Negocio.nova_loja()
	add_child(loja)
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(2.0).timeout
	var pasta: String = args[-1]
	for c in loja.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var ceu := loja.ceu
	loja.process_mode = Node.PROCESS_MODE_DISABLED
	ceu.process_mode = Node.PROCESS_MODE_ALWAYS
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = loja.jogador.camera.fov
	cam.near = loja.jogador.camera.near
	cam.far = loja.jogador.camera.far
	cam.current = true
	var vistas := {"salao": [Vector3(4.0, 1.6, 6.0), 35.0, -14.0], "calcada": [Vector3(-3.0, 1.6, 15.0), 20.0, -10.0], "rua": [Vector3(-2.0, 1.6, 14.0), 262.0, -4.0]}
	if "quiosque" in args:
		vistas = {"balcao": [Vector3(0.4, 1.6, -1.8), 180.0, -14.0], "areia": [Vector3(3.0, 1.9, 13.0), 12.0, -6.0], "orla": [Vector3(-14.0, 2.1, -12.0), 215.0, -5.0]}
	RenderingServer.render_loop_enabled = true
	for a in args:  # experiências: bias=0.05 nbias=3 semsombra semcontato filtro=2 near=0.1
		var kv := a.split("=")
		match kv[0]:
			"bias": ceu._luz.shadow_bias = float(kv[1])
			"nbias": ceu._luz.shadow_normal_bias = float(kv[1])
			"semsombra": ceu._luz.shadow_enabled = false
			"semcontato": loja.get_node("SombrasDeContato").visible = false
			"filtro": RenderingServer.directional_soft_shadow_filter_set_quality(int(kv[1]))
			"near": cam.near = float(kv[1])
	for v in vistas:
		if "so_" in args[0] and args[0] != "so_" + v:
			continue
		for modo in ["sol", "camera"]:
			cam.position = vistas[v][0]
			cam.rotation_degrees = Vector3(vistas[v][2], vistas[v][1], 0)
			ceu.definir_hora(10.0)
			for k in 3:
				await get_tree().process_frame
			var fotos: Array[Image] = []
			for k in QUADROS:
				if modo == "sol":
					ceu.definir_hora(10.0 + k * 0.016)
				else:
					cam.position = vistas[v][0] + cam.basis.x * 0.004 * k
				await RenderingServer.frame_post_draw
				fotos.append(get_viewport().get_texture().get_image())
			_julgar(fotos, "%s_%s" % [v, modo], pasta)
	get_tree().quit()


func _julgar(fotos: Array[Image], nome: String, pasta: String) -> void:
	var w := fotos[0].get_width()
	var h := fotos[0].get_height()
	var dados: Array[PackedByteArray] = []
	for f in fotos:
		var c := f.duplicate() as Image
		c.convert(Image.FORMAT_L8)
		dados.append(c.get_data())
	fotos[0].save_png("%s/%s_a.png" % [pasta, nome])
	fotos[3].save_png("%s/%s_b.png" % [pasta, nome])
	var mapa := Image.create(w, h, false, Image.FORMAT_L8)
	var ruins := 0
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			var i := y * w + x
			var viradas := 0
			var sentido := 0
			var antes := dados[0][i]
			for k in range(1, dados.size()):
				var d := dados[k][i] - antes
				if absi(d) >= 14:
					var s := signi(d)
					if sentido != 0 and s != sentido:
						viradas += 1
					sentido = s
					antes = dados[k][i]
			if viradas >= 2:
				ruins += 1
				mapa.set_pixel(x, y, Color.WHITE)
			else:
				mapa.set_pixel(x, y, Color(dados[0][i] / 255.0 * 0.45, 0, 0))
	print("TREMOR %-16s %6d pixels (%.2f%%)" % [nome, ruins, 400.0 * ruins / (w * h)])
	mapa.save_png("%s/%s.png" % [pasta, nome])
