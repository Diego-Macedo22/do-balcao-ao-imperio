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
	# chapa de perto, com carne e lanche montando
	loja.jogador.global_position = Vector3(-2.6, 0.05, -0.9)
	loja.jogador.rotation.y = 0.0
	await _esperar(0.3)
	await _print("04b_chapa")
	# visão geral de cima, com um cozinheiro contratado
	Jogo.contratar(Jogo.gerar_candidato(RandomNumberGenerator.new()))
	await _esperar(0.3)
	var cam := Camera3D.new()
	loja.add_child(cam)
	cam.global_position = Vector3(7.5, 7.5, 11.5)
	cam.look_at(Vector3(-0.5, 0, 0.5))
	cam.fov = 60
	cam.current = true
	loja.ui.visible = false
	await _esperar(0.3)
	await _print("07_visao_geral")
	cam.global_position = Vector3(0, 3.2, 14.5)
	cam.look_at(Vector3(0, 1.6, 7))
	await _esperar(0.2)
	await _print("08_fachada")
	# vitrine dos personagens
	var vitrine := Node3D.new()
	loja.add_child(vitrine)
	var ids := ["mina", "protagonista_m", "cliente_normal", "cliente_apressado", "cliente_exigente", "funcionario_cozinheiro"]
	for i in ids.size():
		var m := Visuais.modelo("personagem", ids[i], "", Vector3(0.6, 1.6, 0.6))
		vitrine.add_child(m)
		m.position = Vector3(-2.5 + i * 1.0, 0, 3.5)
		m.rotation.y = 0.0  # de frente pra câmera (+Z)
	cam.global_position = Vector3(0, 1.4, 7.6)
	cam.look_at(Vector3(0, 0.95, 3.5))
	await _esperar(0.2)
	await _print("09_personagens")
	vitrine.queue_free()
	cam.queue_free()
	loja.ui.visible = true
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
