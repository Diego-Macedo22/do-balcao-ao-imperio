extends Node
## Print da cara de zangado (boquinha virada + sobrancelhas) ao lado da cara normal, nos 8 personagens.
## godot --rendering-method gl_compatibility res://tests/prints_zangado.tscn -- <pasta_saida>

const IDS := ["cliente_normal", "cliente_normal_2", "cliente_normal_3", "cliente_apressado",
	"cliente_exigente", "funcionario_cozinheiro", "seguranca", "vilao"]


func _ready() -> void:
	var saida := "user://prints"
	if OS.get_cmdline_user_args().size() > 0:
		saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.3).timeout
	loja.ui.visible = false
	var cam := Camera3D.new()
	cam.fov = 50
	loja.add_child(cam)
	cam.current = true
	var modelos: Array[Node3D] = []
	for i in IDS.size():
		var m := Visuais.modelo("personagem", IDS[i], "", Vector3(0.6, 1.6, 0.6))
		loja.add_child(m)
		m.position = Vector3(-3.5 + i * 1.0, 0, 3.0)
		m.rotation.y = 0.0  # Visuais vira 180°; desfazendo, fica de frente pra câmera em +Z
		modelos.append(m)
	cam.global_position = Vector3(0, 1.3, 6.7)
	cam.look_at(Vector3(0, 0.9, 3.0))
	for zangado in [false, true]:
		for m in modelos:
			Cara.zangar(m, zangado)
		await get_tree().create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(saida.path_join("cara_%s.png" % ("zangada" if zangado else "normal")))
	# de perto
	for i in [0, 4]:
		cam.global_position = Vector3(-3.5 + i * 1.0, 1.15, 4.6)
		cam.look_at(Vector3(-3.5 + i * 1.0, 1.0, 3.0))
		await get_tree().create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(saida.path_join("cara_zangada_perto_%s.png" % IDS[i]))
	get_tree().quit()
