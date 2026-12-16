extends Node
## Prints de cada assento do catálogo com um cliente sentado (modelo _sentado da Marin), de lado e de frente.
## xvfb-run godot --rendering-method gl_compatibility res://tests/prints_sentado.tscn -- <pasta_saida>

var _saida := "user://prints_sentado"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_sentado.json"
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.5)
	loja.ui.visible = false
	var ids: Array = []
	for id in Dados.construcao["pecas"]:
		if Dados.peca(id).has("assento") and Dados.peca(id).has("preco"):
			ids.append(id)
	var clientes := ["cliente_normal", "cliente_exigente", "cliente_apressado", "cliente_normal_4"]
	var x := 0.0
	for i in ids.size():
		var cadeira := loja.colocar_peca({"id": ids[i], "pos": [0, 0, 30 + x], "giro": 180})
		var lugar: Vector3 = loja.lugares_de(cadeira)[0]
		var m := Visuais.modelo("personagem_sentado", clientes[i % clientes.size()], "", Vector3(0.6, 1, 0.6))
		var no := Node3D.new()
		add_child(no)
		no.add_child(m)
		no.global_position = Vector3(lugar.x, 0, lugar.z)
		no.rotation.y = cadeira.rotation.y + PI  # de frente pra onde a cadeira olha
		var fundo: float = cadeira.tamanho.z / 2.0 + cadeira.to_local(lugar).z
		m.position = Cliente.posicao_sentado(m, clientes[i % clientes.size()], float(Dados.peca(ids[i])["assento"].get("altura", 0.45)), fundo)
		var r := Label3D.new()
		r.text = str(ids[i])
		r.font_size = 28
		r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		r.position = Vector3(0, 1.6, 30 + x)
		add_child(r)
		x += 3.0
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	for i in ids.size():
		var z := 30.0 + i * 3.0
		cam.size = 1.8
		cam.global_position = Vector3(4.0, 0.7, z)
		cam.look_at(Vector3(0, 0.7, z))
		await _esperar(0.15)
		await _print("lado_%02d_%s" % [i, ids[i]])
		cam.global_position = Vector3(2.5, 0.9, z - 2.5)
		cam.look_at(Vector3(0, 0.6, z))
		await _esperar(0.15)
		await _print("diag_%02d_%s" % [i, ids[i]])
	get_tree().quit()


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


func _print(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
	print("print: ", nome)
