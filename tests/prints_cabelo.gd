extends Node3D
## Os penteados do salão lado a lado, de frente e de costas, num fundo liso:
## xvfb-run -a godot --resolution 1600x1240 --rendering-method gl_compatibility res://tests/prints_cabelo.tscn -- <foto.png> <1,2,14 (fregueses)> [corte|textura ...]
## "-" é o cabelo com que o freguês chega. Sem lista, sai um de cada corte.

var COLUNAS := 8
const PASSO := 1.75


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if OS.has_environment("COLUNAS"):  # menos colunas = mais de perto
		COLUNAS = int(OS.get_environment("COLUNAS"))
	if OS.has_environment("GRAFICO"):  # desempenho, normal, ultra: o cabelo de cada opção de gráficos (e quanto ele pesa)
		Graficos.qualidade = OS.get_environment("GRAFICO")
	var estilos: Array = a.slice(2) if a.size() > 2 else ["-"] + Penteado.CORTES.keys().map(func(c): return c + "|" + str({"black": "crespo", "black_degrade": "crespo", "blackinho": "crespo", "topo_degrade": "cachos", "surfista": "ondas", "nago": "trancado", "sereia": "ondas"}.get(c, "liso")))
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#B9CBD3")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color.WHITE
	amb.environment.ambient_light_energy = 0.55
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 0.5, 0)
	add_child(sol)
	var i := 0
	for k: String in a[1].split(","):
		for e: String in estilos:
			for lado in 2:
				var c := Visuais.modelo("personagem", "cliente_normal" + ("" if k == "1" else "_" + k), "", Vector3(0.6, 1.6, 0.6))
				add_child(c)
				if e != "-":
					var cores := Penteado.cores_de(c)
					if cores.is_empty() or CabeloVivo.de_estilo(e, cores[0], cores[1]).vestir(c, true) == null:
						print("não vestiu: ", k, " ", e)
				c.position = Vector3(i % COLUNAS, -int(i / COLUNAS) * PASSO, 0)
				c.rotation.y = 0.5 if lado == 0 else PI + 0.6
				i += 1
	var linhas := ceili(i / float(COLUNAS))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(linhas * PASSO, COLUNAS * 1.05 * 0.78)
	cam.position = Vector3((COLUNAS - 1) / 2.0, -(linhas - 1) * PASSO / 2.0 + 0.75, 10)
	add_child(cam)
	cam.make_current()
	for n in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	if OS.has_environment("PESO"):
		var t := Time.get_ticks_usec()
		for n in 40:
			await RenderingServer.frame_post_draw
		print("PESO %s: %d cabeças, %d triângulos na tela, %.1f ms/quadro (sem placa de vídeo)" % [Graficos.qualidade, i, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), (Time.get_ticks_usec() - t) / 40000.0])
	get_tree().quit()
