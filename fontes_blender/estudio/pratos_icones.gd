extends Node3D
## Fotografa cada prato do cardápio com fundo transparente, montado pelo próprio jogo (TelaReceitas.prato_pronto).
## Depois `pratos_icones.py` recorta e põe a borda creme: o ícone é sempre igual ao prato que sai da estação.
## xvfb-run -a godot --rendering-method gl_compatibility res://fontes_blender/estudio/pratos_icones.tscn -- <pasta> [ids...]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var vp := SubViewport.new()
	vp.size = Vector2i(768, 768)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 24.0
	vp.add_child(cam)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0, 0, 0, 0)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF1DC")
	amb.environment.ambient_light_energy = 0.55
	vp.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, 38, 0)
	sol.light_energy = 0.95
	sol.light_color = Color("#FFF4E2")
	vp.add_child(sol)
	for id in (args.slice(1) if args.size() > 1 else Dados.ramo("lanchonete")["cardapio"].keys()):
		var no: Node3D
		var nome := str(id)
		if nome.begins_with("copo:"):  # bebida: "copo:agua" -> bebida_agua.png
			no = MaquinaBebida.copo(nome.trim_prefix("copo:"))
			nome = Bebidas.icone(nome.trim_prefix("copo:"))
		elif nome.begins_with("peca:"):  # peça desenhada em código (ModelosPraia): "peca:cachaca=garrafa_cachaca" escolhe o nome
			var q := nome.trim_prefix("peca:").split("=")
			no = PratosMundo.peca(q[-1])
			nome = q[0]
		elif nome.ends_with(".glb"):  # qualquer modelo: sai com o nome do arquivo
			var partes := nome.split("=")  # "coco_verde=assets/....glb" escolhe o nome
			no = (load("res://" + partes[-1]) as PackedScene).instantiate()
			nome = partes[0] if partes.size() > 1 else nome.get_file().get_basename()
		else:
			if not Dados.ramo(Jogo.ramo)["cardapio"].has(id):
				Jogo.ramo = "quiosque"
			no = TelaReceitas.prato_pronto(id)
		vp.add_child(no)
		var caixa := AABB()
		var primeiro := true
		for mi in no.find_children("*", "GeometryInstance3D", true, false):
			var b: AABB = mi.global_transform * mi.get_aabb()
			caixa = b if primeiro else caixa.merge(b)
			primeiro = false
		var g := deg_to_rad(20.0)
		var e := deg_to_rad(42.0)
		cam.position = caixa.get_center() + Vector3(sin(g) * cos(e), sin(e), cos(g) * cos(e)) * caixa.size.length() / 2.0 / sin(deg_to_rad(12.0)) * 0.95
		cam.look_at(caixa.get_center())
		for q in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s.png" % [args[0], nome])
		no.free()
	get_tree().quit()
