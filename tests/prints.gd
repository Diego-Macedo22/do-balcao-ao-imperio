extends Node
## Tira prints do jogo rodando (precisa de tela; no servidor usar xvfb-run).
## godot --rendering-method gl_compatibility res://tests/prints.tscn -- <pasta_saida>

var _saida := "user://prints"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 1
	Jogo.novo_jogo("mina")
	Jogo.controles_toque = 1
	Jogo.mostrar_desempenho = true
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.5)
	print("hud: ", loja.hud.size, " anchors ", loja.hud.anchor_right, " toque ", loja.hud._toque.size, " ", loja.hud._toque.anchor_right, " mira ", loja.hud._mira.get_global_rect())
	await _print("01_loja_fechada")
	loja.abrir_loja()
	Engine.time_scale = 6.0
	await _esperar(30.0)
	Engine.time_scale = 1.0
	loja.jogador.global_position = Vector3(-1.5, 0.05, -1.0)
	loja.jogador.rotation.y = PI
	await _esperar(0.3)
	await _print("02_clientes_no_balcao")
	var c: Cliente = loja.cliente_aguardando_anotacao()
	if c != null:
		loja.anotar_pedido(c, "jogador")
	loja.chapa.colocar_carne()
	loja.chapa.tempo_carne = 5.0
	loja.chapa.adicionar("pao")
	loja.chapa.adicionar("queijo")
	loja.abrir_montagem(loja.chapa)
	await _esperar(0.3)
	await _print("03_montagem")
	loja.fechar_tela()
	loja.jogador.segurar({"tipo": "vassoura"})
	loja.criar_sujeira()
	loja.jogador.global_position = Vector3(4.5, 0.05, -0.5)
	loja.jogador.rotation.y = PI * 0.15
	await _esperar(0.3)
	await _print("04_vassoura")
	loja.abrir_computador()
	await _esperar(0.3)
	await _print("05_computador")
	loja.fechar_tela()
	Jogo.registro["vendas"] = 96.0
	Jogo.registro["gorjetas"] = 7.5
	loja._terminar_dia()
	await _esperar(0.3)
	await _print("06_balanco")
	var faltando: Array = Visuais.faltando.keys()
	faltando.sort()
	print("FALTANDO\n" + "\n".join(faltando))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


func _print(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_saida.path_join(nome + ".png"))
	print("print: ", nome)
