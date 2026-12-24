extends Node3D
## Folha de contato dos modelos, no renderizador do jogo (depois de importar):
## xvfb-run -a godot --rendering-method gl_compatibility res://fontes_blender/estudio/folha.tscn -- <saida.png> <glb> [<glb>...]
## Cada modelo sai de frente, de trás e de perto. Opções: "vistas=f,t,p,c", "lado=512", "bruto" (sem mesclar).
## f = 3/4 de frente, t = 3/4 de trás, p = de perto (olhos do jogador), c = de cima.

const VISTAS := {"f": [28.0, 24.0, 1.0], "t": [205.0, 24.0, 1.0], "p": [-24.0, 38.0, 0.72], "c": [0.0, 62.0, 0.9]}

var _cam: Camera3D


func _ready() -> void:
	var saida := ""
	var modelos: Array[String] = []
	var vistas := ["f", "t", "p"]
	var lado := 480
	var bruto := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("vistas="):
			vistas = Array(a.trim_prefix("vistas=").split(","))
		elif a.begins_with("lado="):
			lado = int(a.trim_prefix("lado="))
		elif a == "bruto":
			bruto = true
		elif saida == "":
			saida = a
		else:
			modelos.append(a)
	get_window().size = Vector2i(lado, lado)
	_cenario()
	var folha := Image.create(lado * vistas.size(), lado * modelos.size(), false, Image.FORMAT_RGB8)
	for i in modelos.size():
		var c := modelos[i] if modelos[i].begins_with("res://") else "res://" + modelos[i]
		var no: Node3D = (load(c) as PackedScene).instantiate() if bruto else Visuais._instanciar(c)
		add_child(no)
		var caixa := AABB()
		var primeiro := true
		var tri := 0
		for mi in no.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			caixa = b if primeiro else caixa.merge(b)
			primeiro = false
			var m := (mi as MeshInstance3D).mesh
			for s in m.get_surface_count():
				tri += (m as ArrayMesh).surface_get_array_index_len(s) / 3
		print("%s: %d triângulos, caixa %s" % [c.get_file(), tri, caixa.size])
		var raio := caixa.size.length() / 2.0
		for v in vistas.size():
			var d: Array = VISTAS[vistas[v]]
			var g := deg_to_rad(d[0])
			var e := deg_to_rad(d[1])
			var dir := Vector3(sin(g) * cos(e), sin(e), cos(g) * cos(e))
			_cam.position = caixa.get_center() + dir * raio / sin(deg_to_rad(_cam.fov / 2.0)) * float(d[2])
			_cam.look_at(caixa.get_center())
			for q in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(lado, lado)
			folha.blit_rect(im, Rect2i(0, 0, lado, lado), Vector2i(v * lado, i * lado))
		no.queue_free()
		await get_tree().process_frame
	folha.save_png(saida)
	get_tree().quit()


func _cenario() -> void:
	_cam = Camera3D.new()
	_cam.fov = 32
	add_child(_cam)
	_cam.current = true
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	var ceu := Sky.new()
	ceu.sky_material = ProceduralSkyMaterial.new()
	env.sky = ceu
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#A89A86")
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FBF0E2")
	env.ambient_light_energy = 0.54
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.10
	amb.environment = env
	add_child(amb)
	for l in [[Vector3(-52, 38, 0), 0.62, Color("#FFF0D2"), true], [Vector3(-25, 200, 0), 0.28, Color("#FFE6C4"), false]]:
		var luz := DirectionalLight3D.new()
		luz.rotation_degrees = l[0]
		luz.light_energy = l[1]
		luz.light_color = l[2]
		luz.shadow_enabled = l[3]
		luz.directional_shadow_max_distance = 20.0
		add_child(luz)
	var chao := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(30, 30)
	chao.mesh = p
	chao.material_override = Visuais.material(Color("#A89A86"))
	add_child(chao)
