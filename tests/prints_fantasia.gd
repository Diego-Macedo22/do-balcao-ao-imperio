extends Node3D
## Uma foto com todas as fantasias dos dias especiais, em pé e sentadas.
## xvfb-run -a godot --path . --rendering-method gl_compatibility res://tests/prints_fantasia.tscn -- <arquivo.png>


func _ready() -> void:
	var todas: Array = []
	for d: Array in Fantasia.DO_DIA.values():
		for x: String in d:
			if not todas.has(x) and not x in ["cartola", "coco"]:
				todas.append(x)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-42, 28, 0)
	add_child(luz)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#CFE3E0")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color.WHITE
	amb.environment.ambient_light_energy = 0.55
	add_child(amb)
	for i in todas.size():
		var sentado: bool = i % 5 == 4
		var c := Visuais.modelo("personagem_sentado" if sentado else "personagem", "cliente_normal" if i == 0 else "cliente_normal_%d" % (i + 1), "", Vector3(0.6, 1.6, 0.6))
		var cores: Array = Fantasia.CORES["cosplay"]
		RoupaGrupo.vestir(c, {"fantasia": todas[i], "cor": cores[i % cores.size()] if todas[i] != "toalha" else "#F4EFE6"})
		c.position = Vector3((i % 9 - 4) * 1.15, -(i / 9) * 2.3, 0)
		c.rotation.y = deg_to_rad(20 if i % 2 else -20) if todas[i] != "heroi" else deg_to_rad(-25)
		add_child(c)
	var cam := Camera3D.new()
	cam.fov = 32
	cam.position = Vector3(0, 0.3, 10.2)
	cam.look_at_from_position(cam.position, Vector3(0, -0.35, 0))
	add_child(cam)
	for k in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	print(todas)
	get_tree().quit()
