extends Node3D
## Grade de conferência: vários .glb numa imagem só, lidos direto do disco (sem importar), já com as cores do produto.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility res://fontes_blender/geek/grade.tscn -- <saida.png>
##   [cols=6] [lado=256] [giro=28] [alto=18] <arquivo.glb[;#cor;#cor]>... ou montagem;<pecas.json>;<conjunto>

var _cam := Camera3D.new()


func _ready() -> void:
	var saida := ""
	var itens: Array[String] = []
	var cols := 6
	var lado := 256
	var g := 28.0
	var e := 18.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("cols="): cols = int(a.trim_prefix("cols="))
		elif a.begins_with("lado="): lado = int(a.trim_prefix("lado="))
		elif a.begins_with("giro="): g = float(a.trim_prefix("giro="))
		elif a.begins_with("alto="): e = float(a.trim_prefix("alto="))
		elif saida == "": saida = a
		else: itens.append(a)
	get_window().size = Vector2i(lado, lado)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#d9d2c6")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#fff4e6")
	amb.environment.ambient_light_energy = 0.75
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 32, 0)
	sol.light_energy = 0.9
	add_child(sol)
	_cam.fov = 26
	add_child(_cam)
	_cam.make_current()
	var folha := Image.create(lado * cols, lado * ceili(itens.size() / float(cols)), false, Image.FORMAT_RGB8)
	for i in itens.size():
		var p := itens[i].split(";")
		var no := _montagem(p[1], p[2]) if p[0] == "montagem" else _ler(p[0], Color(p[1]) if p.size() > 1 else Color.WHITE, Color(p[2]) if p.size() > 2 else Color.WHITE)
		add_child(no)
		var caixa := AABB()
		var primeiro := true
		for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
			var b := mi.global_transform * mi.get_aabb()
			caixa = b if primeiro else caixa.merge(b)
			primeiro = false
		var dir := Vector3(sin(deg_to_rad(g)) * cos(deg_to_rad(e)), sin(deg_to_rad(e)), cos(deg_to_rad(g)) * cos(deg_to_rad(e)))
		_cam.position = caixa.get_center() + dir * caixa.size.length() * 0.5 / sin(deg_to_rad(_cam.fov / 2.0)) * 0.92
		_cam.near = 0.01
		_cam.look_at(caixa.get_center())
		for q in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(lado, lado)
		folha.blit_rect(im, Rect2i(0, 0, lado, lado), Vector2i(lado * (i % cols), lado * (i / cols)))
		no.free()
	folha.save_png(saida)
	get_tree().quit()


func _ler(arq: String, c1: Color, c2: Color) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(arq if arq.begins_with("/") else ProjectSettings.globalize_path("res://" + arq), st)
	var no: Node3D = doc.generate_scene(st)
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if m == null:
				continue
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = false
			if m.resource_name.ends_with("_pintura") and c1 != Color.WHITE:
				m.albedo_color = c1
			elif m.resource_name.ends_with("_detalhe") and c2 != Color.WHITE:
				m.albedo_color = c2
	return no


func _montagem(arq: String, conjunto: String) -> Node3D:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://" + arq))[conjunto]
	var r := Node3D.new()
	r.add_child(_ler("assets/modelos/oficina/%s.glb" % d["base"], Color.WHITE, Color.WHITE))
	for p: Dictionary in d["pecas"]:
		var no := _ler("assets/modelos/oficina/%s.glb" % p["id"], Color.WHITE, Color.WHITE)
		no.position = Vector3(p["pos"][0], p["pos"][1], p["pos"][2])
		no.rotation_degrees.y = p["giro"]
		r.add_child(no)
	return r
