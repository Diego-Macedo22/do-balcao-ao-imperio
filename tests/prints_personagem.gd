extends Node
## Prints de um personagem para aprovar estilo: de perto (frente, 3/4, perfil, costas),
## ao lado dos outros, e no meio da loja aberta (fila).
## godot --rendering-method gl_compatibility res://tests/prints_personagem.tscn -- <pasta_saida> <id>

var _saida := "user://prints"
var _id := "cliente_normal"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	if args.size() > 1:
		_id = args[1]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.novo_jogo("mina")
	Jogo.mostrar_desempenho = true
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	loja.ui.visible = false
	var cam := Camera3D.new()
	loja.add_child(cam)
	cam.current = true
	# de perto, girando
	var p := Visuais.modelo("personagem", _id, "", Vector3(0.6, 1.6, 0.6))
	var suporte := Node3D.new()
	loja.add_child(suporte)
	suporte.add_child(p)
	suporte.position = Vector3(0, 0, 3.5)
	cam.fov = 40
	for giro in [["frente", 0.0], ["tres_quartos", 35.0], ["perfil", 90.0], ["costas", 180.0]]:
		suporte.rotation_degrees.y = 180.0 + giro[1]  # Visuais já vira 180° (frente -Z)
		cam.global_position = Vector3(0, 1.1, 6.6)
		cam.look_at(Vector3(0, 0.95, 3.5))
		await _esperar(0.15)
		await _print(_id + "_corpo_" + giro[0])
	suporte.rotation_degrees.y = 200.0
	cam.global_position = Vector3(0, 1.45, 4.6)
	cam.look_at(Vector3(0, 1.38, 3.5))
	await _esperar(0.15)
	await _print(_id + "_rosto")
	suporte.queue_free()
	# ao lado dos outros
	var ids := ["cliente_normal", "cliente_normal_2", "cliente_normal_3", "cliente_apressado", "cliente_exigente", "funcionario_cozinheiro", "seguranca", "vilao"]
	var vitrine := Node3D.new()
	loja.add_child(vitrine)
	for i in ids.size():
		var m := Visuais.modelo("personagem", ids[i], "", Vector3(0.6, 1.6, 0.6))
		vitrine.add_child(m)
		m.position = Vector3(-3.5 + i * 1.0, 0, 1.0)
		m.rotation.y = 0.0  # anula a virada do Visuais: frente pra câmera (+Z)
	cam.fov = 60
	cam.global_position = Vector3(0, 1.5, 5.2)
	cam.look_at(Vector3(0, 0.8, 0.5))
	await _esperar(0.15)
	await _print("todos_lado_a_lado")
	vitrine.queue_free()
	# na loja aberta: personagem na fila do balcão, visto do jogador e de cima
	loja.abrir_loja()
	Engine.time_scale = 6.0
	await _esperar(30.0)
	Engine.time_scale = 1.0
	var na_fila := Visuais.modelo("personagem", _id, "", Vector3(0.6, 1.6, 0.6))
	loja.add_child(na_fila)
	na_fila.global_position = Vector3(-0.6, 0, 1.3)
	cam.queue_free()
	loja.jogador.global_position = Vector3(-1.2, 0.05, -1.2)
	loja.jogador.rotation.y = PI
	loja.ui.visible = true
	await _esperar(0.3)
	await _print(_id + "_na_loja_jogador")
	var cam2 := Camera3D.new()
	loja.add_child(cam2)
	cam2.global_position = Vector3(7.5, 7.5, 11.5)
	cam2.look_at(Vector3(-0.5, 0, 0.5))
	cam2.current = true
	loja.ui.visible = false
	await _esperar(0.2)
	await _print(_id + "_na_loja_de_cima")
	cam2.global_position = Vector3(0, 3.2, 14.5)
	cam2.look_at(Vector3(0, 1.6, 7))
	await _esperar(0.2)
	await _print("fachada")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


func _print(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
	print("print: ", nome)
