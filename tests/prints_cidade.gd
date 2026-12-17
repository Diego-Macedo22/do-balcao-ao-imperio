extends Node
## Prints da cidade 2 em volta da loja: calçada, rua pros dois lados, fachada, de cima e o mapa todo.
## xvfb-run -a godot --rendering-method gl_compatibility --resolution 1600x720 res://tests/prints_cidade.tscn -- <pasta_saida>

var _saida := "user://prints"
var loja: Loja


func _ready() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		_saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 0
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina")
	var t0 := Time.get_ticks_msec()
	loja = Loja.new()
	add_child(loja)
	print("loja+cidade ms: ", Time.get_ticks_msec() - t0, " instancias: ", loja.cidade.instancias if loja.cidade else -1)
	await get_tree().create_timer(0.6).timeout
	var cam := Camera3D.new()
	cam.far = 1200
	add_child(cam)
	cam.current = true
	var vistas := [
		["c0_calcada", Vector3(-3, 1.6, 11), Vector3(8, 1.2, 30)],
		["c1_rua_esq", Vector3(0, 1.6, 12), Vector3(-40, 1.0, 14)],
		["c2_rua_dir", Vector3(0, 1.6, 12), Vector3(40, 1.0, 14)],
		["c3_fachada", Vector3(4, 2.5, 26), Vector3(0, 1.5, 2)],
		["c4_alto", Vector3(30, 60, 70), Vector3(0, 0, 0)],
		["c5_muito_alto", Vector3(0, 300, 250), Vector3(0, 0, -50)],
	]
	var orto := Camera3D.new()
	orto.projection = Camera3D.PROJECTION_ORTHOGONAL
	orto.size = 70
	orto.far = 500
	add_child(orto)
	orto.global_position = Vector3(0, 60, 10)
	orto.look_at(Vector3(0, 0, 10), Vector3(0, 0, -1))
	orto.current = true
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join("c6_de_cima.png"))
	cam.current = true
	for v in vistas:
		cam.global_position = v[1]
		cam.look_at(v[2])
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_saida.path_join(v[0] + ".png"))
	for k in ["casa_jogador", "rival_restaurante_1", "endereco00", "ponto_da_praia"]:
		print(k, " ", loja.cidade.marcadores.get(k, {}).get("pos"))
	get_tree().quit()
