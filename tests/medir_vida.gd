extends "res://tests/medir_cidade.gd"
## O que a cidade viva acrescenta, por densidade: draw calls, triângulos, quadro, memória, quantos carros/pessoas/bichos e o
## tempo de conta por quadro (µs) — nos mesmos pontos do medir_cidade.
## xvfb-run -a godot --rendering-driver opengl3 res://tests/medir_vida.tscn -- perfil densidade   (densidade "sem": cidade parada)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	Dados.config["cidade"] = {"ligada": true, "perto": 1000.0}
	Dados.config["tutorial"] = false
	Jogo.caminho_save = "user://save_medir_vida_%d.json" % OS.get_process_id()
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(1.0).timeout
	for ui in loja.find_children("*", "CanvasLayer", true, false):
		(ui as CanvasLayer).visible = false
	while loja.vida == null or not loja.vida.montada():
		await get_tree().process_frame
	var cam := Camera3D.new()
	cam.fov = 70
	cam.far = 2000
	loja.add_child(cam)
	cam.current = true
	Graficos.get("detalhe").set("ligado", false)
	Graficos.definir(args[0], false)
	Engine.max_fps = 0
	var vida: VidaCidade = loja.vida
	vida.set_process(false)
	if args[1] == "sem":
		vida.visible = false
	else:
		Graficos.definir_vida(args[1], false)
	RenderingServer.render_loop_enabled = false
	for v: Array in _vistas(loja.cidade):
		cam.global_position = v[1]
		cam.look_at(v[2])
		var us := 0.0
		if args[1] != "sem":
			vida.olho = Vector2(vida.no_mapa(v[1]).x, vida.no_mapa(v[1]).y)
			vida.recomecar()
			for k in 240:  # a conta, sem desenhar
				var t := Time.get_ticks_usec()
				vida.passo(1.0 / 30.0)
				vida.desenhar()
				if k >= 120:
					us += (Time.get_ticks_usec() - t) / 120.0
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await RenderingServer.frame_post_draw
		var ini := Time.get_ticks_usec()
		for i in QUADROS:
			await RenderingServer.frame_post_draw
		var ms := (Time.get_ticks_usec() - ini) / 1000.0 / QUADROS
		print("MEDIDA %s/%s %s dc=%d tri=%d quadro_ms=%.0f video_MB=%.0f conta_us=%.0f %s" % [args[0], args[1], v[0],
			_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), _info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), ms,
			_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, us, vida.contas() if args[1] != "sem" else {}])
		RenderingServer.render_loop_enabled = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()
