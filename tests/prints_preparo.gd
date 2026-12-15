extends Node
## Prints do preparo de perto: montagem do lanche na bancada e pizza no forno.
## godot --rendering-method gl_compatibility res://tests/prints_preparo.tscn -- <pasta_saida>

var _saida := "user://prints"


func _ready() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		_saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_preparo.json"
	Jogo.controles_toque = 0
	Jogo.novo_jogo("mina", "italiana")
	Jogo.encomendas = []
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.3).timeout
	for ing in Jogo.ingredientes_em_uso():
		Jogo.estoque_estacao[ing] = 5
	# 1) lanche de perto
	var b := loja.bancada
	loja.jogador.global_position = b.global_position + b.global_transform.basis.z * 1.0
	b.adicionar("pao", Vector2.ZERO, false)
	b.adicionar("queijo", Vector2(0.008, 0.0), false)
	loja.chapa.colocar_carne(null)
	loja.chapa.carnes[0]["lados"] = [loja.chapa.tempo_lado(), loja.chapa.tempo_lado()]
	loja.abrir_montagem(b)
	var tela := loja._tela_aberta as TelaMontagem
	await get_tree().create_timer(0.6).timeout
	tela._on_ingrediente("alface")
	await get_tree().create_timer(0.5).timeout
	await _salvar("preparo_1_lanche")
	await tela.soltar()
	await get_tree().create_timer(0.1).timeout
	await _salvar("preparo_2_lanche_caiu")
	loja.fechar_tela()
	# 2) pizza
	var forno := loja.colocar_peca({"id": "forno_pizza", "pos": [0.0, 0, 1.5]}) as EstacaoPreparo
	loja.jogador.global_position = Vector3(0.0, 0.05, 2.8)
	await get_tree().create_timer(0.2).timeout
	loja.abrir_preparo(forno)
	var tp := loja._tela_aberta as TelaPreparo
	await get_tree().create_timer(0.5).timeout
	await _salvar("preparo_3_escolher")
	tp._on_prato("pizza_calabresa")
	for c in ["molho_tomate", "mussarela"]:
		tp._on_componente(c)
		await get_tree().create_timer(0.15).timeout
		await tp.soltar()
		await get_tree().create_timer(0.4).timeout
	tp._on_componente("calabresa")
	await get_tree().create_timer(0.3).timeout
	await _salvar("preparo_4_pizza")
	await tp.soltar()
	tp._on_componente("cebola_rodela")
	await tp.soltar()
	await get_tree().create_timer(0.4).timeout
	tp._on_pronto()
	forno.colocar_auto("lasanha", null)
	forno._process(20.0)
	await get_tree().create_timer(0.5).timeout
	await _salvar("preparo_5_forno")
	get_tree().quit()


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
