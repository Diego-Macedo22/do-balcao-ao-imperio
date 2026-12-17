extends Node
## Prints dos modelos novos do Duet na cozinha: pia com escorredor, estufa de carnes, trilho de comandas e chapéus.
## xvfb-run -a godot --rendering-method gl_compatibility --resolution 1600x720 res://tests/prints_novidades.tscn -- <pasta_saida>

var _saida := "user://prints"
var loja: Loja


func _ready() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		_saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 0
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina")
	loja = Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.4).timeout
	var cam := Camera3D.new()
	add_child(cam)
	# pia: 3 sujos na cuba e 4 limpos no escorredor
	var pia: Pia = loja.pia
	pia.suja = 3
	pia.limpos = 4
	pia._desenhar()
	var pp := pia.global_position
	await _foto(cam, "novo_0_pia", func():
		cam.global_position = pp + pia.global_basis * Vector3(0.2, 1.5, 1.4)
		cam.look_at(pp + Vector3(0, 0.85, 0)))
	# estufa com 3 carnes
	var est := loja.colocar_peca({"id": "estufa_carnes", "pos": [-4.6, 0, -2.35], "rot": 2}) as Estufa
	await get_tree().create_timer(0.2).timeout
	for i in 3:
		est.itens.append({"ingrediente": "carne", "ponto": "ponto", "t": 0.0})
	est._desenhar()
	var ep := est.global_position
	await _foto(cam, "novo_1_estufa", func():
		cam.global_position = ep + est.global_basis * Vector3(0.3, 1.4, 1.5)
		cam.look_at(ep + Vector3(0, 1.0, 0)))
	# trilho com 2 comandas
	for r in ["x_burger", "x_salada"]:
		var ped := Pedido.new()
		ped.receita = r
		ped.numero = loja.tickets.size() + 1
		loja.tickets.append(ped)
	Eventos.pedidos_mudaram.emit()
	var b := loja.bancada
	var bp := b.global_position
	await _foto(cam, "novo_2_trilho", func():
		cam.global_position = bp + b.global_basis * Vector3(0.1, 1.5, 1.2)
		cam.look_at(bp + Vector3(0, 1.1, 0)))
	# minigame de mira: queijo no ar em cima do lanche, com a sombra e a marquinha do meio
	loja.tickets.clear()
	Eventos.pedidos_mudaram.emit()
	Jogo.fase = "aberta"
	for ing in ["pao", "queijo", "alface", "tomate"]:
		Jogo.estoque_estacao[ing] = 5
	b.adicionar("pao") if not b.precisa_cortar("pao") else b._empilhar("pao")
	b.adicionar_carne("ponto")
	loja.abrir_montagem(b)
	await get_tree().create_timer(0.8).timeout
	var tm := loja._tela_aberta as TelaMontagem
	var m := tm.modo
	for k in m._potes.size():
		if m._potes[k]["ing"] == "queijo":
			m._pegar(k)
	var meio := m._cam.unproject_position(m.to_global(m.centro_mira()))
	Input.warp_mouse(meio + Vector2(22, 10))
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join("novo_4_mira_no_ar.png"))
	m.clicar(meio + Vector2(70, 30))
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join("novo_5_mira_torto.png"))
	tm.fechar()
	await get_tree().create_timer(0.5).timeout
	# retrato com cada chapéu
	for id in ["bone", "chef", "dourado"]:
		var ret := RetratoChef.new()
		ret.custom_minimum_size = Vector2(360, 480)
		var camada := CanvasLayer.new()
		camada.layer = 100
		add_child(camada)
		camada.add_child(ret)
		await get_tree().process_frame
		ret.mostrar(id)
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().get_region(Rect2i(0, 0, 360, 480)).save_png(_saida.path_join("novo_3_chapeu_%s.png" % id))
		camada.queue_free()
	get_tree().quit()


func _foto(camera: Camera3D, nome: String, preparar: Callable) -> void:
	preparar.call()
	camera.current = true
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
