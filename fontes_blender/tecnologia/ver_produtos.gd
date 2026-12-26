extends Node3D
## Mosaico dos produtos nas cores do catálogo, no renderizador do jogo (depois de importar):
## xvfb-run -a godot --rendering-method gl_compatibility res://fontes_blender/tecnologia/ver_produtos.tscn -- <saida.png> [lado] [tipo...]

const COLUNAS := 6


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	var lado := int(args[1]) if args.size() > 1 else 260
	get_window().size = Vector2i(lado, lado)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#EADFC8")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF6E8")
	amb.environment.ambient_light_energy = 0.75
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 28
	add_child(cam)
	Jogo.ramo = "tecnologia"
	var d: Dictionary = Dados.varejo["tecnologia"]
	var tipos: Array = Array(args.slice(2)) if args.size() > 2 else (d["tipos"] as Dictionary).keys()
	var folha := Image.create(lado * COLUNAS, lado * ceili(tipos.size() / float(COLUNAS)), false, Image.FORMAT_RGB8)
	for i in tipos.size():
		var id: String = d["produtos"].keys().filter(func(p): return d["produtos"][p]["tipo"] == tipos[i])[0]
		var no := ModeloMercadoria.criar(id, 0)
		add_child(no)
		var b: AABB = (no.get_child(0) as MeshInstance3D).get_aabb()
		cam.position = b.get_center() + Vector3(0.42, 0.42, 1.0).normalized() * b.size.length() / 2.0 / sin(deg_to_rad(cam.fov / 2.0)) * 0.92
		cam.look_at(b.get_center())
		for q in 2:
			await get_tree().process_frame
			RenderingServer.force_draw()
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(lado, lado)
		folha.blit_rect(im, Rect2i(0, 0, lado, lado), Vector2i(i % COLUNAS * lado, i / COLUNAS * lado))
		no.free()
	folha.save_png(args[0])
	get_tree().quit()
