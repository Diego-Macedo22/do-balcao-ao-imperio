extends Node
## Mede a cidade em pontos fixos (tirados dos marcadores) em cada perfil gráfico: draw calls, triângulos,
## memória de vídeo, tempo de quadro e tempo de montagem. Serve pra comparar antes e depois de mexer no LOD.
## xvfb-run -a godot --rendering-driver opengl3 res://tests/medir_cidade.tscn -- [pasta dos prints] [perfil,perfil]
## (Renderização por software: vale draw call, triângulo e a proporção do tempo, não o FPS.)

const QUADROS := 12


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0] if args.size() > 0 else ""
	if pasta != "":
		DirAccess.make_dir_recursive_absolute(pasta)
	Dados.config["cidade"] = {"ligada": true, "perto": 1000.0}
	Dados.config["tutorial"] = false
	Jogo.caminho_save = "user://save_medir_cidade.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.rival = {"aberto": 1, "vitorias": 0, "jogada": "promocao"}
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(1.0).timeout
	for ui in loja.find_children("*", "CanvasLayer", true, false):
		(ui as CanvasLayer).visible = false  # só o mundo
	var t := Time.get_ticks_usec()
	var avulsa := Cidade.new()
	add_child(avulsa)
	avulsa.montar()
	print("MEDIDA montagem_ms=%.0f" % ((Time.get_ticks_usec() - t) / 1000.0))
	avulsa.free()
	var cam := Camera3D.new()
	cam.fov = 70
	cam.far = 2000
	loja.add_child(cam)
	cam.current = true
	var controle: Object = Graficos.get("detalhe") if "detalhe" in Graficos else null
	if controle != null:
		controle.set("ligado", false)  # o fator fica em 1: mede o perfil, não a adaptação
	var perfis: Array = Array(args[1].split(",")) if args.size() > 1 else Graficos.QUALIDADES
	for q: String in perfis:
		Graficos.definir(q, false)
		Engine.max_fps = 0
		for v: Array in _vistas(loja.cidade):
			cam.global_position = v[1]
			cam.look_at(v[2])
			for i in 4:
				await RenderingServer.frame_post_draw
			var ini := Time.get_ticks_usec()
			for i in QUADROS:
				await RenderingServer.frame_post_draw
			var ms := (Time.get_ticks_usec() - ini) / 1000.0 / QUADROS
			print("MEDIDA perfil=%s vista=%s draw_calls=%d triangulos=%d objetos=%d quadro_ms=%.0f video_MB=%.0f textura_MB=%.0f" % [q, v[0],
				_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), _info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), ms,
				_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, _info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
			if pasta != "":
				get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [pasta, q, v[0]])
	get_tree().quit()


func _info(qual: int) -> int:
	return RenderingServer.get_rendering_info(qual)


## [nome, olho, alvo], tudo a partir dos marcadores (a cidade pode estar deslocada em relação à loja).
static func _vistas(c: Cidade) -> Array:
	var loja := _m(c, "loja")
	var orla := _m(c, "ponto_da_praia")
	var frente: Vector3 = c.global_basis * Vector3(0, 0, 1)
	return [
		["porta", loja[0] + loja[1] * 1.0 + Vector3.UP * 1.65, loja[0] + loja[1] * 30.0 + loja[1].cross(Vector3.UP) * 22.0 + Vector3.UP * 3.0],
		["centro", _m(c, "bairro_centro")[0] + Vector3.UP * 1.7, loja[0] + Vector3.UP * 4.0],
		["orla", orla[0] + Vector3.UP * 1.7, orla[0] + frente * 120.0 + Vector3.UP * 8.0],
		["estadio", _perto_de(c, "estadio", 75.0), _perto_de(c, "estadio", 0.0) + Vector3.UP * 4.0],
		["europeu", _m(c, "bairro_europeu")[0] + Vector3.UP * 1.7, _m(c, "bairro_europeu")[0] + Vector3(60, 4, 25)],
		["alta", loja[0] + loja[1] * 20.0 + Vector3.UP * 60.0, _m(c, "bairro_europeu")[0]],
	]


static func _m(c: Cidade, nome: String) -> Array:
	var m: Dictionary = c.marcadores.get(nome, {"pos": Vector3.ZERO, "giro": 0.0})
	return [m["pos"], Vector3(sin(m["giro"]), 0, cos(m["giro"]))]


## A `dist` metros do primeiro item desse tipo, na altura do olho, do lado do centro da cidade.
static func _perto_de(c: Cidade, tipo: String, dist: float) -> Vector3:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Cidade.DADOS))
	for id in dados["pedacos"]:
		for it in dados["pedacos"][id]["itens"]:
			if str(it["tipo"]) == tipo:
				var p: Vector3 = c.global_transform * Cidade.lugar_do_item(it).origin
				var pra_ca: Vector3 = _m(c, "loja")[0] - p
				pra_ca.y = 0.0
				return p + pra_ca.normalized() * dist + Vector3.UP * 1.7
	return Vector3.ZERO
