extends Node
## Prints do fliperama Asfalto Neon. xvfb-run -a godot --rendering-driver opengl3 res://tests/prints_asfalto.tscn -- <pasta>

var _saida := "user://asfalto"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_asfalto.json"
	Jogo.novo_jogo("mina")
	Jogo.contadores["asfalto_recorde"] = 18450
	var raiz := Control.new()
	raiz.theme = Tema.criar()
	raiz.size = get_viewport().get_visible_rect().size
	add_child(raiz)
	var area := VBoxContainer.new()
	area.size = raiz.size
	raiz.add_child(area)
	AppJogos.montar(null, area)
	await _print("capa")
	(area.find_child("BotaoJogar", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var j := area.find_child("AsfaltoNeon", true, false) as AsfaltoNeon
	j.piloto_teste = true
	j._rng.seed = 4
	await _print("contagem")
	for i in 190:
		j.andar(Vector3.ZERO, 1.0 / 60.0)
	for q in [["corrida", 9.0, false], ["curva", 12.0, false], ["nitro", 9.0, true]]:
		var t := 0.0
		while t < q[1] and j.estado == "correndo":
			j.andar(Vector3(clampf(-j.x * 0.6, -1, 1), 0, 1.0 if q[2] and t > float(q[1]) - 1.5 else 0.0), 1.0 / 60.0)
			t += 1.0 / 60.0
		if q[2]:
			j._usando = true
		if q[0] == "curva":
			j.policia = {"z": -7.0, "x": j.x - 1.0, "tempo": 3.0}
			j.perseguido = 1.4
			j.combo = 4
			j._avisar(Dados.t("asfalto_raspou", {"n": 4, "carro": "Aurora S9"}))
		await _print(q[0])
	j.pontos = 21340.0
	j.andou = 3000.0
	j._terminar(false)
	await _print("fim")
	var t0 := Time.get_ticks_usec()
	print("fim ", t0)
	get_tree().quit()


func _print(nome: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
	print("print ", nome)
