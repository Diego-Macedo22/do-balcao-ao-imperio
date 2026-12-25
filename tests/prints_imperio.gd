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
	Jogo.caminho_save = "user://prints_imperio_%s.json" % quais.left(6)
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
	if "niveis" in quais:
		await _niveis()
	if "palacete" in quais:  # por dentro, como chega na inauguração: três andares e a fonte
		Banco.lancar("aporte", 40000.0)
		var lote: String = Imperio.terrenos().keys().filter(func(i): return Imperio.situacao(i) == "livre")[0]
		Imperio.comprar_terreno(lote)
		Imperio.construir(lote, "palacete")
		for k in 4:
			Imperio.virar_dia({}, rng)
			Jogo.dia += 1
		loja = await Viagem.ir(loja, lote).chegou
		await _esperar(1.2)
		loja.jogador.global_position = Vector3(-0.5, 0.1, 6.5)
		loja.jogador.look_at(Vector3(-4.0, 0.1, 2.0))
		await _esperar(0.5)
		await _print("palacete_dentro")
		loja.camera_jogo.trocar(CameraJogo.INCLINADA)
		await _esperar(1.0)
		await _print("palacete_inclinada")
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


## Níveis 9 a 15: projetos, caminho, palacete na rua, sociedade no trono, cobertura, fonte, estátua e coroa.
func _niveis() -> void:
	Projetos.fazer("central")
	Projetos.fazer("campanha", "matriz")
	loja.cidade.visible = false
	for aba in ["projetos", "caminho"]:
		loja.abrir_computador(aba)
		await _esperar(0.7)
		await _print("nivel_app_" + aba)
		for r: ScrollContainer in loja.find_children("*", "ScrollContainer", true, false):
			if r.is_visible_in_tree():
				r.scroll_vertical = 99999
		await _esperar(0.2)
		await _print("nivel_app_%s_fim" % aba)
		loja.fechar_tela()
	Jogo.chapeu = "coroa"
	loja.camera_jogo.trocar(CameraJogo.INCLINADA)
	for p in [["fonte_salao", Vector3(-3, 0, 5)], ["estatua_ouro", Vector3(3, 0, 5)]]:
		loja.abrir_obra()
		loja.modo_obra.alvo = p[1]
		loja.modo_obra._atualizar_camera()
		loja.modo_obra.comprar(p[0])
		for k in 60:
			loja.modo_obra._arrastar_peca((p[1] as Vector3) + Vector3((k % 10) - 5 if k > 0 else 0, 0, k / 10 - 2 if k > 0 else 0))
			if loja.modo_obra._sel_ok:
				break
		loja.modo_obra._confirmar_peca()
		loja.modo_obra.fechar()
	var vestiario := TelaConquistas.new()
	vestiario.loja = loja
	loja.abrir_tela(vestiario)
	await _esperar(0.6)
	await _print("nivel_coroa")
	loja.fechar_tela()
	loja.jogador.global_position = Vector3(0, 0.1, 5.5)
	await _esperar(1.0)
	await _print("nivel_salao")
	loja.camera_jogo.trocar(CameraJogo.PRIMEIRA)
	await _esperar(0.8)
	for o in loja.pecas:
		if o.id_peca in ["fonte_salao", "estatua_ouro"]:
			loja.jogador.global_position = o.global_position + Vector3(-1.2, 0.1, 1.9)
			loja.jogador.look_at(Vector3(o.global_position.x, loja.jogador.global_position.y, o.global_position.z))
			loja.jogador.camera.rotation.x = -0.12
			await _esperar(0.5)
			await _print("nivel_" + o.id_peca)
	loja.cidade.visible = true
	var lote: String = Imperio.terrenos().keys().filter(func(i): return Imperio.situacao(i) == "livre")[0]
	Banco.lancar("aporte", 40000.0)
	Imperio.comprar_terreno(lote)
	Imperio.construir(lote, "palacete")
	var rng := RandomNumberGenerator.new()
	for k in 4:
		Imperio.virar_dia({}, rng)
		Jogo.dia += 1
	Eventos.imperio_mudou.emit()
	await _olhar_lote("nivel_palacete", lote, 27.0)
	if loja.rival != null:
		var rival := loja.rival as Rival
		loja.jogador.global_position = rival.to_global(Vector3(0, 0.3, Rival.FRENTE + 3.0))
		await _esperar(0.8)
		await rival.entrar(loja.jogador)
		await _esperar(0.6)
		for q in rival.interior.find_children("*", "PontoToque", true, false):
			if (q as PontoToque).texto == Callable(rival.interior, "_texto_sociedade"):
				loja.jogador.global_position = q.global_position + Vector3(0.4, -1.0, 2.6)
				loja.jogador.look_at(Vector3(q.global_position.x, loja.jogador.global_position.y, q.global_position.z))
				await _esperar(0.4)
				await _print("nivel_trono")
				(q as PontoToque).interagir(loja.jogador)
				(q as PontoToque).interagir(loja.jogador)
		loja.jogador.global_position = rival.interior.to_global(Vector3(0.8, 0.1, 3.0))
		loja.jogador.look_at(rival.interior.to_global(Vector3(1.4, 0.1, -3.0)))
		await _esperar(0.4)
		await _print("nivel_socio")
		await rival.sair(loja.jogador)
		loja.jogador.global_position = rival.to_global(Vector3(0, 0.3, Rival.FRENTE + 8.0))
		loja.jogador.look_at(rival.global_position * Vector3(1, 0, 1) + Vector3(0, loja.jogador.global_position.y, 0))
		await _esperar(0.6)
		await _print("nivel_rival_fora")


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
