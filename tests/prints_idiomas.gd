extends Node
## Prints pra conferir idioma e acessibilidade: menu, ajuda, opções, tutorial, HUD, computador, bancada, obra e minijogo.
## xvfb-run -a godot --rendering-method gl_compatibility res://tests/prints_idiomas.tscn -- <pasta> [pt|en|es]
##   [texto=0..2] [contraste] [cores] [calma] [legendas] [botoes] [celular] [tela=1024x768] [so=menu,ajuda]

var _saida := "user://prints_idiomas"
var _so: PackedStringArray = []
var loja: Loja


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	Dados.arquivo_opcoes = "user://opcoes_prints.cfg"
	Dados.definir_idioma("pt", false)
	for k in Acesso.PADRAO:
		Acesso.definir(k, Acesso.PADRAO[k], false)
	Jogo.controles_toque = 0
	for i in args.size():
		var a := args[i]
		if i == 0:
			_saida = a
		elif Dados.IDIOMAS.has(a):
			Dados.definir_idioma(a, false)
		elif a.begins_with("texto="):
			Acesso.definir("texto", int(a.get_slice("=", 1)), false)
		elif a == "botoes":
			Acesso.definir("botoes", 1, false)
		elif a == "celular":
			get_tree().root.size = Vector2i(1600, 720)
			Jogo.controles_toque = 1
		elif a.begins_with("tela="):
			var t := a.get_slice("=", 1)
			get_tree().root.size = Vector2i(int(t.get_slice("x", 0)), int(t.get_slice("x", 1)))
		elif a.begins_with("so="):
			_so = a.get_slice("=", 1).split(",")
		elif Acesso.PADRAO.has(a):
			Acesso.definir(a, true, false)
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_idiomas.json"
	if _quer("menu"):
		var main: Node = load("res://src/main.gd").new()
		add_child(main)
		await _esperar(0.3 if Acesso.calma else 2.2)
		await _foto("menu")
		main.queue_free()
		await _esperar(0.2)
	Dados.config["tutorial"] = _quer("tutorial")
	Dados.config["cartao_receita_nova"] = false
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	loja = Loja.new()
	add_child(loja)
	await _esperar(0.8)
	loja._proximo_cliente = 9999.0
	if _quer("tutorial"):
		for p in [0, 2, 4, 5, 9, 10]:
			loja.tutorial.passo = p
			loja.tutorial._mostrar()
			loja.tutorial.set_process(false)
			await _esperar(0.4)
			await _foto("tutorial_%02d" % p)
		loja.tutorial.pular_tutorial()
	Jogo.fase = "aberta"
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	for r in ["x_burger", "x_tudo", "pizza_calabresa"]:
		ModoTeste.pedir(loja, r).interagir(loja.jogador)
	loja.jogador.global_position = Vector3(0.4, 0.05, -2.2)
	loja.jogador.rotation.y = 0.6
	for id in ["estacao", "louca", "ajuda"]:
		if _quer("dica"):
			loja.dicas.set_process(false)
			loja.dicas._abrir(id, "info")
			await _esperar(0.5)
			LegendaSom.ouvir("moto_chegando", loja.jogador.global_position + Vector3(9, 0, 0))
			LegendaSom.ouvir("apito_pronto", loja.jogador.global_position + Vector3(-9, 0, 0))
			await get_tree().process_frame
			await _foto("dica_" + id)
			loja.dicas._fechar(99.0)
	for t in [["pausa", loja.abrir_pausa], ["receitas", loja.abrir_receitas], ["opcoes", func(): loja.abrir_tela(_opcoes())],
			["mapa", func(): loja.delivery.abrir_mapa()], ["conquistas", func(): loja.abrir_tela(TelaConquistas.new())]]:
		if _quer(t[0]):
			(t[1] as Callable).call()
			await _fechar_com_foto(t[0])
	if _quer("ajuda"):
		for a in TelaAjuda.ASSUNTOS:
			TelaAjuda._ultimo = a[0]
			loja.abrir_ajuda()
			await _fechar_com_foto("ajuda_" + a[0])
	if _quer("computador"):
		for aba in ["", "estoque", "melhorias", "moveis", "equipe", "cardapio", "banco", "reforma"]:
			loja.abrir_computador(aba)
			await _esperar(0.8)
			await _fechar_com_foto("pc_" + (aba if aba != "" else "mesa"))
	if _quer("montagem"):
		loja.bancada.adicionar_carne("ponto")
		loja.abrir_montagem(loja.bancada)
		await _esperar(0.6)
		await _fechar_com_foto("montagem")
	if _quer("mini"):
		loja.estacao_chef.comecar("sopa_legumes")
		loja.abrir_chef(loja.estacao_chef)
		await _esperar(0.8)
		await _fechar_com_foto("minijogo")
	if _quer("obra"):
		loja.abrir_obra()
		await _esperar(1.0)
		await _foto("obra")
		loja.modo_obra.fechar()
		await _esperar(0.4)
	if _quer("balanco"):
		loja._terminar_dia()
		await _esperar(1.2)
		await _foto("balanco")
	get_tree().paused = false
	get_tree().quit()


func _opcoes() -> TelaOpcoes:
	var t := TelaOpcoes.new()
	t.loja = loja
	return t


func _quer(nome: String) -> bool:
	return _so.is_empty() or _so.has(nome)


func _fechar_com_foto(nome: String) -> void:
	await _esperar(0.7)
	await _foto(nome)
	loja.fechar_tela()
	get_tree().paused = false
	await _esperar(0.4)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_saida, nome])
	print("print: ", nome)
