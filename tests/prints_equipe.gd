extends Node
## Conferência do app de equipe. xvfb-run -a godot --rendering-driver opengl3 res://tests/prints_equipe.tscn -- <pasta>

var _saida := "user://prints_equipe"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	get_tree().root.size = Vector2i(1600, 900)
	Jogo.caminho_save = "user://save_prints_equipe.json"
	Dados.config["tutorial"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.dia = 6
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	Jogo.nivel = 5
	Jogo.dinheiro = 3000.0
	for f in ["cozinheiro", "atendente", "garcom", "zelador", "gerente"]:
		var c := Jogo.gerar_candidato(rng, f)
		Jogo.contratar(c)
		for dia in rng.randi_range(1, 9):
			Carreira.trabalhar(c, rng.randi_range(6, 14), rng)
			Carreira.fim_do_dia([c], 2.0)
	Carreira.treinar(Jogo.funcionarios[3], "limpeza", "intensivo")
	if args.has("colegas"):  # loja ampliada com dois de alguns cargos: a equipe, o cargo com lugar e o cheio
		Jogo.layout["ampliacao"] = 1
		for f in ["cozinheiro", "atendente"]:
			Jogo.contratar(Jogo.gerar_candidato(rng, f))
		var tc := TelaComputador.new()
		tc.loja = loja
		tc.aba_inicial = "equipe"
		AppEquipe.aba = "time"
		loja.abrir_tela(tc)
		await _esperar(2.0)
		await _foto("colegas_time")
		for r in tc.find_children("*", "ScrollContainer", true, false):
			(r as ScrollContainer).scroll_vertical = 9999
		await _esperar(0.5)
		await _foto("colegas_time_fim")
		for f in ["cozinheiro", "atendente"]:
			AppEquipe.abrir_vagas(tc, f)
			await _esperar(1.0)
			await _foto("colegas_vagas_" + f)
		get_tree().quit()
		return
	Jogo.funcionarios[0]["salario"] = 20.0
	var so := "" if args.size() < 2 else args[1]
	for lingua in ["pt", "en", "es"]:
		if so != "" and so != lingua:
			continue
		Dados.definir_idioma(lingua, false)
		var t := TelaComputador.new()
		t.loja = loja
		t.aba_inicial = "equipe"
		AppEquipe.aba = "time"
		loja.abrir_tela(t)
		await _esperar(2.0)
		await _foto("equipe_%s" % lingua)
		AppEquipe.abrir_ficha(t, str(Jogo.funcionarios[0]["id"]))
		await _esperar(0.4)
		await _foto("ficha_%s" % lingua)
		AppEquipe.curso_de = "preparo"
		AppEquipe._refazer(t)
		await _esperar(0.4)
		await _foto("curso_%s" % lingua)
		if lingua == "pt":
			AppEquipe.curso_de = ""
			AppEquipe.demitindo = true
			AppEquipe._refazer(t)
			await _esperar(0.4)
			await _foto("demitir_pt")
		var sai: Dictionary = Jogo.funcionarios[2]
		Jogo.funcionarios.erase(sai)
		AppEquipe.abrir_vagas(t, "garcom")
		await _esperar(1.6)
		await _foto("vagas_%s" % lingua)
		Jogo.funcionarios.insert(2, sai)
		loja.fechar_tela()
		await _esperar(0.6)
	# o gerente na loja, com caixa e sem
	var g: Ajudante = null
	for n in loja.funcionarios_nos:
		if (n as Funcionario).dados["funcao"] == "gerente":
			g = n
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40.0
	cam.make_current()
	for f in ["queijo", "alface"]:
		Jogo.estoque_reserva[f] = 3
	for k in ["gerente", "gerente_caixa"]:
		if k == "gerente_caixa":
			Jogo.estoque_estacao["queijo"] = 0
			var t0 := Time.get_ticks_msec()
			while g._caixas.is_empty() and Time.get_ticks_msec() - t0 < 25000:
				await get_tree().process_frame
			await _esperar(0.4)
		var pro_meio := ((loja.ponto_pedido + loja.frente_balcao * 2.0 - g.global_position) * Vector3(1, 0, 1)).normalized()
		cam.global_position = g.global_position + pro_meio.rotated(Vector3.UP, 0.4) * 2.3 + Vector3(0, 1.7, 0)
		if k == "gerente_caixa":
			cam.global_position = g.to_global(Vector3(0.7, 1.5, -2.2))
		if k == "gerente":
			g.look_at(g.global_position + pro_meio)
		cam.look_at(g.global_position + Vector3(0, 0.8, 0))
		await _foto(k)
	get_tree().quit()


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _foto(nome: String) -> void:
	await _esperar(0.15)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_saida, nome])
	print("print: ", nome)
