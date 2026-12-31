extends "res://tests/caso.gd"
## Prints do Seu Bigode: as aparições, o que ele deixa em cada ramo, a conversa e os três golpes.
## xvfb-run godot --rendering-method gl_compatibility --resolution 1280x720 res://tests/prints_bigode.tscn -- <pasta> [pontas|estragos|golpes|telas|cabeca]

var _saida := "user://prints_bigode"
var _cam: Camera3D


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	if not args.is_empty():
		_saida = args.pop_front()
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_big.json"
	Dados.definir_idioma("pt", false)
	Dados.config["tutorial"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	for g in ["cabeca", "pontas", "estragos", "golpes", "telas"]:
		if args.is_empty() or args.has(g):
			await call("_" + g)
	get_tree().quit()


func _abrir(ramo := "lanchonete") -> Loja:
	for l in get_children().filter(func(n): return n is Loja):
		l.queue_free()
	await get_tree().process_frame
	Jogo.extras.erase("bigode")
	var loja := await nova_loja(ramo)
	Jogo.dia = 10
	Jogo.rival = {"jogada": "normal"}
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	Seguranca.aqui()["dia"] = Jogo.dia
	Seguranca.aqui()["plano"] = []
	Bigode.memoria()["hoje"] = {"dia": Jogo.dia, "cenas": []}
	_cam = Camera3D.new()
	_cam.fov = 55
	loja.add_child(_cam)
	loja.jogador.global_position = loja.nascer + Vector3(0, 0.05, 16)
	return loja


func _foto(de: Vector3, pra: Vector3, nome: String, com_tela := false) -> void:
	for c in find_children("*", "CanvasLayer", true, false):
		c.visible = com_tela
	_cam.global_position = de
	_cam.look_at(pra)
	_cam.current = true
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_saida + "/" + nome + ".jpg", 0.88)


func _parar(b: Intruso, p: Vector3, giro := PI) -> void:
	b.global_position = p
	b.rotation.y = giro
	b._rota.clear()
	b.set_process(false)


## As tralhas de mão e de cabeça, em fila.
func _cabeca() -> void:
	var loja := await _abrir()
	var ids: Array = (Bigode.cfg()["pontas"] as Dictionary).keys().filter(func(p): return Bigode.cfg()["pontas"][p].has("coisa"))
	for parte in 3:
		var x := -2.6
		for id in ids.slice(parte * 6, parte * 6 + 6):
			var b := loja.seguranca.chamar_ponta(id)
			_parar(b, Vector3(x, 0, 3.2), PI + 0.25)
			x += 1.05
		await _foto(Vector3(0, 1.3, 7.0), Vector3(0, 0.75, 3.2), "coisas_%d" % parte)
		loja.seguranca.limpar()
		await get_tree().process_frame
	var t := loja.seguranca.chamar_ponta("provoca")
	_parar(t, Vector3(-0.6, 0, 3.6))
	JeitoBigode.torto(t._corpo)
	t.falar(Dados.t("bg_ai_1"), 9.0)
	Bigode.memoria()["apanhou"] = Jogo.dia - 1
	var c := loja.seguranca.chamar_ponta("provoca")
	_parar(c, Vector3(0.6, 0, 3.6))
	await _foto(Vector3(0, 1.4, 5.9), Vector3(0, 1.0, 3.6), "bigode_torto")


func _pontas() -> void:
	var loja := await _abrir()
	for id in ["binoculo", "medir", "placa", "freguesia"]:
		var b := loja.seguranca.chamar_ponta(id)
		b.global_position = b._lugar()
		b._rota.clear()
		await esperar(2.2)
		var de := loja.porta_entrada + Vector3(0.6, 1.8, 7.0) if id != "freguesia" else loja.ponto_pedido + Vector3(0.5, 1.7, 5.5)
		await _foto(de, b.global_position + Vector3(0, 1.0, 0), "ponta_" + id)
		loja.seguranca.limpar()
		await get_tree().process_frame


func _estragos() -> void:
	for ramo in ["lanchonete", "esportes", "tecnologia", "geek", "roupas", "correios", "quiosque"]:
		var loja := await _abrir(ramo)
		for e: String in Bigode.cfg()["por_ramo"][ramo] + (["placa_fechado", "seta", "rato", "panfletos", "papel", "tintas"] if ramo == "lanchonete" else []):
			var x := EstragoBigode.por(loja, e)
			await esperar(0.6)
			x.set_process(false)
			var f := x.global_basis.z
			if e == "almofada":  # a cadeira pode estar virada pra parede
				f = ((loja.ponto_pedido + loja.frente_balcao * 2.5 - x.global_position) * Vector3(1, 0, 1)).normalized()
			var perto := 1.1 if str(x._ficha["onde"]) == "balcao" else 2.0
			await _foto(x.global_position + f * perto + Vector3(0.4, perto * 0.75, 0), x.global_position + Vector3(0, 0.2, 0), "estrago_%s_%s" % [ramo, e])
			x.desfazer()
			loja.seguranca.estragos.clear()


func _golpes() -> void:
	for ramo in ["lanchonete", "quiosque"]:
		var loja := await _abrir(ramo)
		for g in ["toupeira", "barraca", "caixas"]:
			var x := loja.seguranca.chamar_golpe(g)
			x.prevenido = true
			await ate(func(): return x._passo == "fora" or g != "toupeira", 6.0)
			await esperar(1.4 if g != "toupeira" else 0.8)
			var de: Vector3 = loja.ponto_pedido + loja.frente_balcao * (4.4 if ramo == "lanchonete" else 5.4) + Vector3(0.2, 2.1, 0)
			if g == "barraca":
				de = loja.porta_entrada + Vector3(-0.6, 1.9, 6.6)
			elif g == "toupeira":
				de = x._ele.global_position + Vector3(0.6, 1.6, 3.0)
			await _foto(de, x._ele.global_position + Vector3(0, 0.7, 0) if g != "caixas" else loja.ponto_pedido + Vector3(0, 0.2, 0), "golpe_%s_%s" % [ramo, g])
			loja.seguranca.limpar()
			await get_tree().process_frame


func _telas() -> void:
	var loja := await _abrir()
	var b := loja.seguranca.chamar_ponta("provoca")
	b.global_position = loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * 2.5)
	b._rota.clear()
	loja.jogador.global_position = b.global_position + Vector3(0, 0.05, 1.6)
	b.olhar_pra(loja.jogador.global_position)
	b.interagir(loja.jogador)
	process_mode = Node.PROCESS_MODE_ALWAYS
	await esperar(0.6)
	var olho := b.global_position + Vector3(0, 1.5, 2.6)
	await _foto(olho, b.global_position + Vector3(0, 0.9, 0), "tela_conversa", true)
	loja.fechar_tela()
	Bigode.memoria()["golpe"] = {"id": "toupeira", "dia": 12, "prevenido": false}
	AgendaBigode.achou_a_pista(loja)
	await esperar(0.6)
	await _foto(olho, b.global_position + Vector3(0, 0.9, 0), "tela_carta", true)
	loja.fechar_tela()
	var g := loja.seguranca.chamar_golpe("barraca")
	g._duelo()
	await esperar(0.6)
	await _foto(g._ele.global_position + Vector3(0.5, 1.6, -3.0), g._ele.global_position + Vector3(0, 1.0, 0), "tela_duelo", true)
	loja.fechar_tela()
