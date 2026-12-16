extends Node
## Prints dos móveis do Duet (modelos de restaurantes) montados na loja, pra conferir medida e acabamento.
## xvfb-run godot --rendering-method gl_compatibility res://tests/prints_duet.tscn -- <pasta_saida>

var _saida := "user://prints_duet"
var _loja: Loja


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_duet.json"
	Jogo.novo_jogo("mina")
	_loja = Loja.new()
	add_child(_loja)
	await _esperar(0.5)
	_loja.ui.visible = false
	var cam := Camera3D.new()
	_loja.add_child(cam)
	cam.current = true
	cam.fov = 55
	# cantinho diner na parede da esquerda: lambri, booth, mesa xadrez, pendente, neon e pôster
	_por("parede_lambri", -5.89, 4.6, 90)
	_por("booth_vermelho", -5.73, 4.6, 90)
	_por("mesa_xadrez", -4.85, 4.6, 90)
	_por("pendente_diner", -4.85, 4.6, 0)
	_por("letreiro_neon", -5.97, 2.8, 90)
	_por("quadro_poster", -5.98, 6.3, 90)
	# cantinho café na parede da direita: ripado, mesa redonda, cadeiras, luminária de anel
	_por("painel_ripado", 5.87, 1.9, -90)
	_por("mesa_redonda", 2.0, 4.6, 0)
	_por("cadeira_madeira_cafe", 1.3, 4.6, 90)
	_por("cadeira_madeira_cafe", 2.7, 4.6, -90)
	_por("luminaria_anel_cafe", 2.0, 4.6, 0)
	_por("vaso_suspenso", 5.4, 3.2, 0)
	_por("cadeira_rattan", 4.9, 1.6, -90)
	_por("mesa_lateral", 4.9, 2.3, 0)
	await _esperar(0.5)
	cam.global_position = Vector3(0, 1.7, 0.9)
	cam.look_at(Vector3(0, 1.0, 5.0))
	cam.fov = 75
	await _esperar(0.2)
	await _print("01_salao_diner_cafe")
	cam.fov = 55
	cam.global_position = Vector3(-2.2, 1.35, 3.2)
	cam.look_at(Vector3(-5.2, 0.9, 4.6))
	await _esperar(0.2)
	await _print("02_diner_de_perto")
	cam.global_position = Vector3(1.0, 1.35, 1.2)
	cam.look_at(Vector3(3.5, 0.9, 3.4))
	await _esperar(0.2)
	await _print("03_cafe_de_perto")
	# vitrine: todo o lote do Duet em fileiras, na rua, com a Mina de régua
	var pecas: Dictionary = Dados.construcao["pecas"]
	var grupos := {"chao": [], "parede": [], "teto": []}
	for id in pecas:
		var p: Dictionary = pecas[id]
		if p.get("categoria") != "restaurantes":
			continue
		grupos["parede" if p.get("na_parede", false) else ("teto" if p.get("livre", false) else "chao")].append(id)
	var z := 30.0
	for g in ["chao", "parede", "teto"]:
		var x := 0.0
		var fila := Node3D.new()
		add_child(fila)
		var mina := Visuais.modelo("personagem", "mina", "", Vector3(0.6, 1.6, 0.6))
		fila.add_child(mina)
		mina.position = Vector3(-0.6, 0, 0)
		mina.rotation.y = 0.0
		for id in grupos[g]:
			var t: Array = pecas[id]["tamanho"]
			var v := _visual(id)
			fila.add_child(v)
			v.position = Vector3(x + float(t[0]) / 2.0, v.position.y, 0)
			x += float(t[0]) + 0.25
		fila.position = Vector3(-x / 2.0, 0, z)
		var chao := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(x + 4.0, 6.0)
		chao.mesh = pm
		chao.material_override = Visuais.material(Color("#E9E2D6"))
		add_child(chao)
		chao.position = Vector3(0, 0.001, z)
		var largura := x + 1.5
		var dist := largura / (2.0 * tan(deg_to_rad(cam.fov * 0.5 * 1.6)))
		var altura := 3.4 if g == "teto" else 1.4
		cam.global_position = Vector3(0, altura, z + maxf(dist, 3.0))
		cam.look_at(Vector3(0, altura * 0.6, z))
		await _esperar(0.3)
		await _print("04_lote_" + g)
		fila.visible = false
		chao.visible = false
	get_tree().quit()


func _por(id: String, x: float, z: float, giro: float) -> void:
	_loja.colocar_peca({"id": id, "pos": [x, 0, z], "giro": giro})


func _visual(id: String) -> Node3D:
	var cat: Dictionary = Dados.peca(id)
	var t: Array = cat["tamanho"]
	var opcoes := _loja.opcoes_peca(cat)
	var v := Visuais.modelo("restaurantes", str(cat["modelo"]), "", Vector3(t[0], t[1], t[2]), opcoes)
	if opcoes.has("escala"):
		v.scale = opcoes["escala"]
	v.position.y = float(opcoes.get("elevar", 0.0))
	return v


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


func _print(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
	print("print: ", nome)
