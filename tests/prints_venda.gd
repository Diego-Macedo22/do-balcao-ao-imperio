extends Node
## Print da tela de venda no meio de uma negociação.
## godot --rendering-method gl_compatibility res://tests/prints_venda.tscn -- <pasta_saida>


func _ready() -> void:
	var saida := "user://prints"
	if OS.get_cmdline_user_args().size() > 0:
		saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 0
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.3).timeout
	var j := loja.jogador
	j.global_position = Vector3(-4.6, 0.05, -1.5)
	j.rotation.y = 0.0
	var geladeira: ObjetoLoja = null
	for o in loja.pecas:
		if o.id_peca == "geladeira":
			geladeira = o
	loja.layout["pecas"].append({"id": "geladeira", "pos": [-3.2, 0, -3.9]})
	var g2 := loja.colocar_peca(loja.layout["pecas"][-1])
	loja.construcao.levantar(g2, j)
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(saida.path_join("venda_0_na_mao.png"))
	j.vender()
	var tela := loja._tela_aberta as TelaVenda
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(saida.path_join("venda_1_opcoes.png"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	tela._rng = rng
	tela._chamar_comprador()
	tela.propor(tela.negociacao.preco * 0.6)  # pede um pouco acima: ele faz contraproposta
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(saida.path_join("venda_2_negociando.png"))
	get_tree().quit()
