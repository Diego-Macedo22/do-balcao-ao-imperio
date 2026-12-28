extends "res://tests/caso.gd"
## Prints das embalagens: o balcão, cada pacote aberto e fechado, na mão e com o freguês.
## xvfb-run godot --rendering-method gl_compatibility --resolution 1280x720 res://tests/prints_embalagem.tscn -- <pasta> [1|2]   (1 = pacotes, 2 = pote e freguês; sem nada, tudo)

var _saida := "user://prints_embalagem"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_emb.json"
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	var loja := await nova_loja()
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	var est := CmdEmbalagem.balcao(loja)
	await esperar(2.0)
	var j := loja.jogador
	j.global_position = est.to_global(Vector3(0, 0.05, 1.15))
	j.rotation.y = est.rotation.y
	j.camera.rotation.x = -0.55
	j._pitch = -0.55
	if args.size() < 2 or args[1] == "1":
		await _foto("jogador_vazio")
		CmdEmbalagem.na_mao(loja, CmdEmbalagem.pizza("g"))
		await _foto("jogador_pizza_g")
		est._na_pilha(j, "caixa_g")
		await esperar(0.1)
		get_tree().paused = true  # no meio da dobra
		await _foto("caixa_g_dobrando")
		get_tree().paused = false
		await _foto("caixa_g_aberta")
		est.interagir(j)
		await _foto("caixa_g_fechada")
		est.interagir(j)
		await _foto("na_mao")
		j.esvaziar_mao()
		CmdEmbalagem.na_mao(loja, CmdEmbalagem.pizza("g"))
		est._na_pilha(j, "caixa_p")
		await _foto("dobrada")
		est._limpar()
		CmdEmbalagem.na_mao(loja, CmdEmbalagem.pizza("p"))
		est._na_pilha(j, "caixa_g")
		await _foto("sobra")
		est._limpar()
		CmdEmbalagem.na_mao(loja, CmdEmbalagem.sanduiche(true))
		est._na_pilha(j, "saco")
		await _foto("saco_aberto")
		est.fechar()
		await _foto("saco_fechado")
		est._limpar()
		CmdEmbalagem.na_mao(loja, CmdEmbalagem.sanduiche())
		est._na_pilha(j, "caixinha")
		await _foto("caixinha_aberta")
		est.fechar()
		await _foto("caixinha_fechada")
	if args.size() > 1 and args[1] == "1":
		get_tree().quit()
		return
	est._limpar()
	CmdEmbalagem.na_mao(loja, {"tipo": "lanche", "chef": true, "receita": "canja", "prato": "sopa", "ingredientes": Dados.ramo(Jogo.ramo)["cardapio"]["canja"]["ingredientes"]})
	est._na_pilha(j, "pote")
	await _foto("pote_aberto")
	est._limpar()
	var c := CmdEmbalagem.cliente(loja, "pizza_calabresa")
	await ate(func(): return c.estado == "balcao" and c.chegou(), 20.0)
	loja.anotar_pedido(c, "jogador")
	await _foto("quadro_de_pedidos")
	var l := CmdEmbalagem.pizza(c.pedido.tamanho)
	Embalagens.por(l, "caixa_" + c.pedido.tamanho)
	l["embalagem"]["fechada"] = true
	c.receber_lanche(l, 1.0)
	c.set_process(false)
	c.set_physics_process(false)
	loja.ui.visible = false
	var cam := Camera3D.new()
	cam.fov = 50
	loja.add_child(cam)
	cam.current = true
	cam.global_position = c.global_position + Vector3(-sin(c.rotation.y), 0, -cos(c.rotation.y)) * 2.0 + Vector3(0.7, 1.3, 0)
	cam.look_at(c.global_position + Vector3(0, 0.8, 0))
	await _foto("fregues_leva")
	get_tree().quit()


func _foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = false  # só desenha na hora da foto
	await esperar(0.55)
	RenderingServer.render_loop_enabled = true
	for k in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida + "/" + nome + ".png")
