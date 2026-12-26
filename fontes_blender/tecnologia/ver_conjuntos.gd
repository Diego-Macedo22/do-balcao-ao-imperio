extends Node3D
## Folha dos conjuntos da bancada montados, vistos de cima como no minijogo: sem a tampa, inteiro e com as peças soltas em volta.
## xvfb-run -a godot --rendering-method gl_compatibility res://fontes_blender/tecnologia/ver_conjuntos.tscn -- <saida.png> [conjunto...]

const L := 560


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	get_window().size = Vector2i(L, L)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#C9A57A")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF3E0")
	amb.environment.ambient_light_energy = 0.7
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-60, -30, 0)
	add_child(sol)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 42
	cam.position = Vector3(0, 0.80, 0.46)
	cam.look_at(Vector3.ZERO)
	var todos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/servicos/pecas_tecnologia.json"))
	todos.erase("_doc")
	var ids: Array = Array(args.slice(1)) if args.size() > 1 else todos.keys()
	var folha := Image.create(L * 3, L * ids.size(), false, Image.FORMAT_RGB8)
	for i in ids.size():
		for modo in 3:
			var r := Node3D.new()
			r.add_child(_peca(todos[ids[i]]["base"]))
			var n := 0
			for d: Dictionary in todos[ids[i]]["pecas"]:
				if modo == 0 and bool(d.get("tampa", false)):
					continue
				var p := _peca(d["id"])
				p.position = Vector3(d["pos"][0], d["pos"][1], d["pos"][2]) if modo < 2 else Vector3((1.0 if n % 2 == 0 else -1.0) * (0.33 + 0.02 * (n / 2 % 2)), 0, -0.13 + 0.115 * (n / 2 % 4))
				r.add_child(p)
				n += 1
			add_child(r)
			for q in 2:
				await get_tree().process_frame
				RenderingServer.force_draw()
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(L, L)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(modo * L, i * L))
			r.queue_free()
			await get_tree().process_frame
	folha.save_png(args[0])
	get_tree().quit()


func _peca(id: String) -> Node3D:
	var n: Node3D = (load("res://assets/modelos/oficina/%s.glb" % id) as PackedScene).instantiate()
	Forma.tingir(n, Color("#F2F3F5"), Color("#7B5BF0"))
	return n
