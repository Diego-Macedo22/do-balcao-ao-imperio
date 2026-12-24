extends Node
## Conferência de luz: as mesmas vistas em várias horas do dia, numa folha só.
## xvfb-run -a godot --rendering-method gl_compatibility res://tests/luz.tscn -- <pasta> [horas] [vistas]
## (com --resolution 640x360 sai em uns 30 s)  ex.: -- /tmp/x 8,12,17.3,19.5 salao,rua

const VISTAS := {
	"salao": [Vector3(-3.6, 1.65, 6.2), Vector3(1.8, 0.7, 0.0)],
	"cozinha": [Vector3(3.4, 1.7, -2.3), Vector3(-1.5, 0.7, -4.9)],
	"porta": [Vector3(0.6, 1.6, 0.4), Vector3(0.0, 1.3, 8.0)],
	"rua": [Vector3(-6.5, 1.9, 15.5), Vector3(0.5, 2.0, 5.0)],
	"ceu": [Vector3(0, 1.6, 12.0), Vector3(-5.0, 9.0, 30.0)],
	"poente": [Vector3(0, 1.6, 12.0), Vector3(-30.0, 8.0, 24.0)],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0] if args.size() > 0 else "user://luz"
	var horas: PackedStringArray = (args[1] if args.size() > 1 else "8,12,17.3,19.5").split(",")
	var quais: PackedStringArray = (args[2] if args.size() > 2 else "salao,cozinha,rua,ceu").split(",")
	DirAccess.make_dir_recursive_absolute(pasta)
	Jogo.caminho_save = "user://save_luz_%d.json" % OS.get_process_id()
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	if args.has("dia0"):
		Jogo.preparar_dia_zero()
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.8).timeout
	loja.hud.get_parent().visible = false
	if args.has("gente"):
		loja.porta.interagir(loja.jogador)
		for i in 4:
			loja._novo_cliente()
		Engine.time_scale = 6.0
		await get_tree().create_timer(9.0).timeout
		Engine.time_scale = 1.0
	var cam := Camera3D.new()
	cam.fov = 70
	loja.add_child(cam)
	cam.current = true
	var folha := Image.create(640 * horas.size(), 360 * quais.size(), false, Image.FORMAT_RGB8)
	for x in horas.size():
		loja.tempo_dia = (float(horas[x]) - 8.0) / 12.0 * float(Dados.cfg("duracao_dia_segundos", 240))
		for y in quais.size():
			cam.global_position = VISTAS[quais[y]][0]
			cam.look_at(VISTAS[quais[y]][1])
			loja._atualizar_luz()
			loja.ceu._dentro = 1.0 if loja.retangulo_lote().has_point(Vector2(cam.position.x, cam.position.z)) else 0.0
			loja.ceu.definir_hora(loja.hora_atual())  # pula a adaptação do olho: o print sai na hora
			for k in 2:
				await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGB8)
			folha.blit_rect(img, Rect2i(0, 0, 640, 360), Vector2i(640 * x, 360 * y))
	folha.save_png(pasta.path_join("luz.png"))
	get_tree().quit()
