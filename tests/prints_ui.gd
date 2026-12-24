extends Node
## Conferência da interface: HUD com comandas, painel de receita (lanche, pizza, recolhido, pedido grande) e telas
## com ícones. xvfb-run -a godot --rendering-method gl_compatibility res://tests/prints_ui.tscn -- <pasta> [celular] [telas]

var _saida := "user://prints_ui"
var loja: Loja


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_ui.json"
	if args.has("celular"):
		get_tree().root.size = Vector2i(1600, 720)
		Jogo.controles_toque = 1
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.dia = 3
	Jogo.reputacao = 3.6
	Jogo.fase = "aberta"
	loja = Loja.new()
	add_child(loja)
	await _esperar(0.6)
	_pedido(1, "x_burger", [], true, "refrigerante", "")
	_pedido(2, "x_tudo", ["tomate"], false, "suco", "coxinha")
	_pedido(3, "pizza_calabresa", [], false, "", "")
	Eventos.pedidos_mudaram.emit()
	for ing in ["queijo", "alface", "bacon", "tomate", "cebola"]:
		Jogo.estoque_estacao[ing] = 9
	loja.jogador.global_position = Vector3(0.4, 0.05, -2.2)
	loja.jogador.rotation.y = 0.6
	if args.has("telas"):
		await _telas()
		return
	await _foto("hud")
	var b := loja.bancada
	for t in [4.0, 15.0, 17.0]:
		loja.chapa.colocar_carne()
	for i in loja.chapa.carnes.size():
		var c: Dictionary = loja.chapa.carnes[i]
		c["lados"][c["baixo"]] = [6.0, loja.chapa.tempo_lado() + 3.0, loja.chapa.tempo_lado() + 1.0][i]
		if i == 2:
			c["lados"][1 - int(c["baixo"])] = loja.chapa.tempo_lado() + 1.0
	loja.jogador.global_position = loja.chapa.global_position + Vector3(0.15, 0.05, 1.05)
	loja.jogador.rotation.y = 0.0
	loja.jogador._pitch = -0.75
	loja.jogador.camera.rotation.x = -0.75
	await _foto("chapa")
	b.adicionar_carne("ponto")
	b.escolher("queijo")
	PainelReceita.definir_aberto(true)
	loja.abrir_montagem(b)
	await _esperar(0.8)
	await _foto("montagem")
	var tm := loja._tela_aberta as TelaMontagem
	tm._indice_ticket = 1
	b.escolher("tomate")
	await _foto("montagem_x_tudo")
	PainelReceita.definir_aberto(false)
	await _foto("montagem_recolhida")
	PainelReceita.definir_aberto(true)
	loja.fechar_tela()
	await _esperar(0.5)
	if loja.bancada_pizza != null:
		var bp := loja.bancada_pizza
		for ing in ["massa", "molho_tomate"]:
			bp.escolher(ing)
			await _esperar(1.0)
		loja.abrir_pizza(bp)
		await _esperar(0.8)
		await _foto("pizza")
		loja.fechar_tela()
		await _esperar(0.4)
	get_tree().quit()


func _telas() -> void:
	for t in [["pausa", loja.abrir_pausa], ["receitas", loja.abrir_receitas]]:
		(t[1] as Callable).call()
		await _esperar(0.7)
		await _foto(t[0])
		loja.fechar_tela()
		get_tree().paused = false
		await _esperar(0.3)
	get_tree().quit()


func _pedido(n: int, receita: String, sem: Array, fritas: bool, bebida: String, extra: String) -> void:
	var p := Pedido.new()
	p.numero = n
	p.receita = receita
	p.sem = sem
	p.fritas = fritas
	p.bebida = bebida
	p.extra = extra
	loja.tickets.append(p)
	var c := Cliente.new()
	c.pedido = p
	c.paciencia_max = 60.0
	c.paciencia = [52.0, 25.0, 8.0][n - 1]
	loja.clientes.append(c)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _foto(nome: String) -> void:
	await _esperar(0.15)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_saida, nome])
	print("print: ", nome)
