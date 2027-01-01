extends Node
## As cenas de sempre, com câmera, hora e sorteio fixos: foto e medida pra comparar antes e depois de mexer no visual.
## xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --fixed-fps 30 res://tests/comparar.tscn -- <pasta> <cena> <perfil> [celular] [hora=17.5]
## Cenas: lanchonete, quiosque, cidade, tecnologia, esportes, geek, roupas, salao, correios.
## (Placa por software: valem draw calls, triângulos, memória e a proporção do tempo; não o FPS do celular.)

const PIXELS := Vector2i(1280, 720)
var pasta := ""
var cena := ""
var perfil := "ultra"
var hora := 11.0
var loja: Loja
var cam: Camera3D


func _ready() -> void:
	await _montar()
	DirAccess.make_dir_recursive_absolute(pasta)
	_congelar()
	var so := ""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("vista="):
			so = x.trim_prefix("vista=")
	for v: Array in _vistas():
		if so == "" or v[0] in so.split(","):
			await _foto(v[0], v[1], v[2])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


## A loja da cena pedida, aberta, com fregueses e equipe já no lugar. (O perfil.gd usa o mesmo começo.)
func _montar() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	cena = a[1]
	perfil = a[2]
	for x in a:
		if x.begins_with("hora="):
			hora = float(x.trim_prefix("hora="))
	seed(2027)
	Jogo.caminho_save = "user://comparar_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	get_window().size = PIXELS
	if "celular" in a:
		Graficos.fingir_celular(true)
	Graficos.detalhe.ligado = false
	Graficos.definir(perfil, false)
	RenderingServer.render_loop_enabled = false
	var t := Time.get_ticks_msec()
	if cena in ["lanchonete", "quiosque", "cidade"]:
		Jogo.novo_jogo("mina")
		Jogo.aplicar_demo()
		Jogo.nivel = 12
		if cena == "quiosque":
			Jogo.dinheiro = 50000.0
			Imperio.comprar_terreno("praia00")
			Imperio.trocar("praia00")
			for c: String in ["cozinheiro", "bartender", "garcom"]:
				Jogo.funcionarios.append(Jogo.gerar_candidato(RandomNumberGenerator.new(), c))
		loja = Negocio.nova_loja()
	else:
		Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
		Jogo.novo_jogo("mina", false, cena, {"preparo": "pronta"})
		Jogo.nivel = 12
		loja = Negocio.atual().criar_loja()
	add_child(loja)
	await get_tree().create_timer(1.0).timeout
	print("MEDIDA cena=%s montar_ms=%d" % [cena, Time.get_ticks_msec() - t])
	if loja.porta != null and not "fechada" in a:
		loja.porta.interagir(loja.jogador)
	for i in 6:
		loja._novo_cliente()
	Engine.time_scale = 3.0
	await get_tree().create_timer(14.0).timeout
	Engine.time_scale = 1.0


## Para tudo e põe a câmera das fotos: a mesma imagem toda vez.
func _congelar() -> void:
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	loja.ceu.set_process(true)
	loja.process_mode = Node.PROCESS_MODE_DISABLED
	loja.ceu.process_mode = Node.PROCESS_MODE_ALWAYS
	loja.ceu.definir_hora(hora)
	for par in loja._luzes_teto:
		(par[0] as OmniLight3D).light_energy = Loja.ENERGIA_LAMPADA * loja.ceu.lampadas
	cam = Camera3D.new()
	cam.fov = 68
	cam.near = loja.jogador.camera.near
	cam.far = loja.jogador.camera.far
	add_child(cam)
	cam.make_current()


func _vistas() -> Array:
	var r := loja.retangulo_lote()
	var c := r.get_center()
	if cena == "quiosque":
		return [["deck", Vector3(-5.5, 2.3, 9.5), Vector3(1.0, 0.9, 0.0)], ["mar", Vector3(0.0, 1.9, 2.5), Vector3(1.0, 0.9, 20.0)], ["areia", Vector3(4.0, 1.5, 13.0), Vector3(-9.0, 0.3, 27.0)],
			["dentro", Vector3(c.x + 1.6, 1.7, c.y + 1.4), Vector3(c.x - 1.5, 0.9, c.y - 2.0)], ["cima", Vector3(0, 11, 13), Vector3(0, 0, 3)]]
	if cena == "cidade":
		return [["rua", Vector3(5.0, 1.7, r.end.y + 4.0), Vector3(40.0, 2.5, r.end.y + 9.0)], ["frente", Vector3(-6.0, 2.2, r.end.y + 11.0), Vector3(0.5, 1.6, r.end.y)],
			["alto", Vector3(30.0, 26.0, 60.0), Vector3(-10.0, 0.0, 0.0)], ["cima", Vector3(0, 24, 22), Vector3(0, 0, 8)]]
	return [["salao", Vector3(r.end.x - 0.8, 1.75, r.end.y - 0.7), Vector3(c.x - 1.2, 0.75, c.y - 0.8)], ["balcao", Vector3(c.x - 1.8, 1.6, c.y + 2.4), Vector3(c.x + 0.6, 0.85, c.y - 1.6)],
		["fundo", Vector3(r.position.x + 0.9, 1.7, r.position.y + 0.8), Vector3(c.x + 0.8, 0.7, c.y + 0.3)], ["cima", Vector3(c.x, 8.0, r.end.y + 2.0), Vector3(c.x, 0, c.y + 0.3)],
		["perto", Vector3(c.x + 0.6, 1.25, c.y + 1.9), Vector3(c.x - 0.6, 0.72, c.y + 0.6)]]


func _foto(nome: String, de: Vector3, para: Vector3) -> void:
	cam.look_at_from_position(de, para)
	loja.ceu.olho = de
	if loja.teto != null:
		loja.teto.visible = not nome in ["cima", "alto"] or cena == "cidade"
	loja.ceu._dentro = 1.0 if loja.ceu.area_dentro.has_point(Vector2(de.x, de.z)) else 0.0
	loja.ceu.definir_hora(hora)
	RenderingServer.render_loop_enabled = true
	for i in 2 if "rapido" in OS.get_cmdline_user_args() else 4:
		await RenderingServer.frame_post_draw
	var t := Time.get_ticks_usec()
	var quantos := 1 if "rapido" in OS.get_cmdline_user_args() else 6  # "rapido": só a foto, o tempo não vale
	for i in quantos:
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec() - t) / 1000.0 / quantos
	print("MEDIDA cena=%s perfil=%s vista=%s quadro_ms=%.0f desenhos=%d triangulos=%d video_MB=%.0f" % [cena, perfil, nome, ms,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	get_viewport().get_texture().get_image().save_png("%s/%s_%s_%s.png" % [pasta, cena, nome, perfil])
	RenderingServer.render_loop_enabled = false
