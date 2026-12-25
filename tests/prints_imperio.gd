extends Node
## Prints da rede: apps do computador, placa, obra, filial por fora e por dentro, andares e elevador.
## xvfb-run -a godot --rendering-driver opengl3 --path . res://tests/prints_imperio.tscn -- <pasta> [quais]

var _saida := "user://imperio"
var loja: Loja


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	var quais: String = args[1] if args.size() > 1 else "apps,mundo,filial,andares"
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://prints_imperio_%s.json" % quais.left(4)
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 4:
		Imperio.virar_dia({"atendidos": 20, "vendas": 300.0 + k * 40, "compras": 60.0, "lucro": 90.0 + k * 35}, rng)
		Jogo.dia += 1
	Banco.contratar("giro", 800.0, 10)
	Graficos.definir("desempenho")
	loja = Loja.new()
	loja.name = "Loja"
	add_child(loja)
	await _esperar(1.2)
	if "apps" in quais:
		for aba in args[2].split(",") if args.size() > 2 else ["", "rede", "caminho", "imoveis", "banco", "credito", "investir", "extrato", "equipe", "jogos"]:
			loja.cidade.visible = aba == "imoveis"  # o resto fica atrás do monitor: só atrasa o print
			loja.abrir_computador(aba)
			await _esperar(0.7)
			await _print("app_" + (aba if aba != "" else "desktop"))
			loja.fechar_tela()
	if "mundo" in quais:
		var livre: String = Imperio.terrenos().keys().filter(func(i): return Imperio.situacao(i) == "livre")[0]
		var obra: String = Imperio.terrenos().keys().filter(func(i): return Imperio.situacao(i) == "livre")[3]
		Imperio.comprar_terreno(obra)
		Imperio.construir(obra, "lanchonete")
		await _esperar(0.2)
		for par in [["placa", livre, 15.0], ["obra", obra, 21.0], ["filial", "terreno05", 21.0]]:
			await _olhar_lote(par[0], par[1], par[2])
		TelaTerreno.abrir(loja, livre)
		await _esperar(0.5)
		await _print("tela_terreno")
		loja.fechar_tela()
		loja.jogador.global_position = Vector3(0, 0.1, 10)
	if "filial" in quais:
		var v := Viagem.ir(loja, "terreno05")
		await _esperar(0.45)
		await _print("viagem")
		loja = await v.chegou
		await _esperar(1.2)
		await _print("filial_calcada")
		loja.jogador.global_position = Vector3(0, 0.1, 16)
		await _esperar(0.4)
		await _print("filial_rua")
		loja.jogador.global_position = Vector3(0, 0.1, 5)
		await _esperar(0.4)
		await _print("filial_dentro")
	if "andares" in quais:
		loja.cidade.visible = false
		await _andares()
	get_tree().quit()


func _olhar_lote(nome: String, id: String, longe: float) -> void:
	var m: Dictionary = loja.cidade.marcadores[id]
	var frente := Vector3(sin(float(m["giro"])), 0, cos(float(m["giro"])))
	loja.jogador.global_position = m["pos"] + frente * longe + Vector3(0, 0.1, 0)
	loja.jogador.rotation.y = float(m["giro"])
	loja.jogador.camera.rotation.x = 0.0
	await _esperar(0.9)
	await _print(nome)


func _andares() -> void:
	var a := Loja.ALTURA_ANDAR
	for p in [["elevador", Vector3(0, 0, 2.0), 0], ["escada", Vector3(-6.5, 0, 2.0), 0], ["escada", Vector3(6.5, a, 2.0), 1], ["mesa", Vector3(2, a, 4), 1], ["planta_vaso", Vector3(-3, a, 5), 1], ["planta_vaso", Vector3(3, a * 2, 5), 2]]:
		loja.abrir_obra()
		var m := loja.modo_obra
		while m.andar != int(p[2]):
			m.trocar_andar()
		m.alvo = p[1]
		m._atualizar_camera()
		m.comprar(p[0])
		for k in 60:
			m._arrastar_peca((p[1] as Vector3) + Vector3((k % 10) - 5 if k > 0 else 0, 0, k / 10 - 2 if k > 0 else 0))
			if m._sel_ok:
				break
		m._confirmar_peca()
		if p[0] == "planta_vaso":
			await _esperar(0.3)
			await _print("obra_andar%d" % (int(p[2]) + 1))
		m.fechar()
		await _esperar(0.1)
	var cam := Camera3D.new()
	cam.fov = 65
	add_child(cam)
	cam.current = true
	loja.camera_jogo.set_process(false)
	for v in [["andares_fora", Vector3(12, 9, 19), Vector3(0, 3.5, 2)], ["andares_em_cima", Vector3(7, a + 2.2, 7), Vector3(-3, a + 0.6, 0)], ["andares_terreo", Vector3(4.5, 1.7, 6.0), Vector3(-1.5, 1.2, 0)], ["andares_terraco", Vector3(-6, a * 2 + 2.0, 7), Vector3(3, a * 2, -2)]]:
		cam.global_position = v[1]
		cam.look_at(v[2])
		loja.jogador.global_position = Vector3(3, floorf((v[1] as Vector3).y / a) * a + 0.1 if v[0] != "andares_fora" else 0.1, 3)
		await _esperar(0.4)
		cam.current = true
		await _print(v[0])
	loja.camera_jogo.set_process(true)
	cam.queue_free()
	loja.jogador.camera.current = true
	loja.camera_jogo.alternar()
	for k in 3:
		loja.jogador.global_position = Vector3(3, a * k + 0.1, 3)
		await _esperar(0.8)
		await _print("inclinada_%d" % (k + 1))


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _print(nome: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_saida, nome])
	print("print ", nome)
