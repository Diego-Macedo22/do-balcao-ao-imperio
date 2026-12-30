extends Node
## Uma fila de bonecos, de frente e de costas. ... res://tests/prints_elenco.tscn -- <arquivo.png> <id> <id>... (sufixo _sentado vale)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#CFE8EC")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFFFFF")
	amb.environment.ambient_light_energy = 0.7
	add_child(amb)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-40, 25, 0)
	add_child(luz)
	var ids := args.slice(1)
	for i in ids.size():
		for lado in 2:
			var sentado := str(ids[i]).ends_with("_sentado")
			var m := Visuais.modelo("personagem_sentado" if sentado else "personagem", str(ids[i]).trim_suffix("_sentado"), "", Vector3(0.6, 1.6, 0.6))
			var s := Node3D.new()
			add_child(s)
			s.add_child(m)
			s.position = Vector3((i - (ids.size() - 1) / 2.0) * 1.35, -1.75 * lado, 0)
			s.rotation.y = PI * (1 - lado) + 0.25
			Visuais.animar(m, "parado")
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.7
	cam.position = Vector3(0, -0.05, 6)
	add_child(cam)
	get_window().size = Vector2i(int(1.35 * ids.size() / 3.7 * 720.0), 720)
	await get_tree().create_timer(0.5).timeout
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
