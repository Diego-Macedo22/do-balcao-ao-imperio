extends Node
## Prints das estações de extras (estufa, vitrine de doces, freezer), do caminhão novo e do cozinheiro homem.
## godot --rendering-method gl_compatibility res://tests/prints_veiculos_extras.tscn -- <pasta_saida>

var _saida := "user://prints"
var loja: Loja


func _ready() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		_saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 0
	Jogo.novo_jogo("mina")
	loja = Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.3).timeout
	loja.ui.visible = false
	var cam := Camera3D.new()
	cam.fov = 60
	add_child(cam)
	for p in [["estufa_salgados", -1.4], ["vitrine_doces", 0.0], ["freezer_sorvete", 1.3]]:
		loja.colocar_peca({"id": p[0], "pos": [p[1], 0, 1.5]})
	await _foto(cam, "extras_frente", func():
		cam.global_position = Vector3(0, 1.3, 4.0)
		cam.look_at(Vector3(0, 0.8, 1.5)))
	await _foto(cam, "extras_cima", func():
		cam.global_position = Vector3(-1.0, 1.25, 2.6)
		cam.look_at(Vector3(-1.4, 0.75, 1.5)))
	var coz := Visuais.modelo("personagem", "funcionario_cozinheiro_m", "", Vector3.ONE)
	add_child(coz)
	coz.global_position = Vector3(3.0, 0, 1.8)
	await _foto(cam, "cozinheiro_m", func():
		cam.global_position = Vector3(3.0, 1.0, 3.6)
		cam.look_at(Vector3(3.0, 0.7, 1.8)))
	coz.queue_free()
	Jogo.dinheiro = 900.0
	loja.entregas.encomendar("mesa")
	loja.entregas.a_caminho[0]["t"] = 0.05
	await get_tree().create_timer(3.0).timeout
	var cn: Node3D = loja.entregas.caminhoes[0]["no"]
	loja.entregas.set_process(false)  # parado pras fotos
	loja.entregas.set_physics_process(false)
	await _foto(cam, "caminhao_calcada", func():
		cam.global_position = cn.global_position + Vector3(1.0, 1.6, -5.5)
		cam.look_at(cn.global_position + Vector3(0, 1.0, 0)))
	await _foto(cam, "caminhao_frente", func():
		cam.global_position = cn.global_position + Vector3(6.5, 2.0, -3.0)
		cam.look_at(cn.global_position + Vector3(0, 1.0, 0)))
	await _foto(cam, "caminhao_cabine", func():
		cam.global_position = cn.global_position + Vector3(1.3, 1.75, -2.6)
		cam.look_at(cn.global_position + Vector3(1.3, 1.2, 0.4)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _foto(camera: Camera3D, nome: String, preparar: Callable) -> void:
	preparar.call()
	camera.current = true
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
	print("print: ", nome)
