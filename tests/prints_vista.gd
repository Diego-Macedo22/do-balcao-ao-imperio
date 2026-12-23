extends Node
## Prints da vista de cima: cozinha, balcão com fila, salão, calçada, 2º andar, de noite e no celular.
## godot --rendering-method gl_compatibility res://tests/prints_vista.tscn -- <pasta_saida> [demo]

var _saida := "user://prints"
var loja: Loja


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	var demo := "demo" in args
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_vista_%d.json" % OS.get_process_id()
	Jogo.controles_toque = 1 if demo else 0
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.chapeu = "chef"
	Jogo.vista = "cima"
	if demo:
		Jogo.aplicar_demo()
		Jogo.tutorial_feito = true
	loja = Loja.new()
	add_child(loja)
	var j := loja.jogador
	await get_tree().create_timer(0.6).timeout
	loja.abrir_loja()
	for i in 3:
		loja._novo_cliente()
	Engine.time_scale = 3.0
	await get_tree().create_timer(7.0).timeout
	Engine.time_scale = 1.0
	for i in 3:
		loja.chapa.colocar_carne()
	loja.chapa.carnes[0]["lados"] = [loja.chapa.tempo_lado() + 0.5, 0.0]
	await _em("1_chapa", loja.chapa.global_position + Vector3(0.1, 0.05, 1.05), 0.0)
	j.segurar({"tipo": "caixa", "ingrediente": "pao"})
	await _em("2_bancada_caixa", loja.bancada.global_position + Vector3(0.0, 0.05, 1.1), 0.0)
	j.esvaziar_mao()
	await _em("3_balcao", Vector3(-2.6, 0.05, -0.4), PI)
	j.segurar({"tipo": "vassoura"})
	await _em("4_salao_vassoura", Vector3(2.0, 0.05, 3.6), 0.4)
	j.esvaziar_mao()
	j.segurar({"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo"], "pontos_carne": ["ponto"], "numero": 1})
	await _em("4b_salao_lanche", Vector3(0.0, 0.05, 2.6), 0.0)
	j.esvaziar_mao()
	loja.construcao.pegar_novo("mesa", j)
	await _em("4c_mesa_nova", Vector3(-1.0, 0.05, 4.5), 0.0)
	loja.construcao.cancelar()
	j.esvaziar_mao()
	loja.vista.distancia = VistaCima.ZOOM_MAX
	await _em("5_longe", Vector3(0.0, 0.05, 1.8), 0.0)
	loja.vista.distancia = 12.0
	await _em("6_calcada", Vector3(-3.5, 0.05, 11.5), 0.0)
	if demo:
		await _em("7_rua_sul", Vector3(-3.5, 0.05, 32.0), 0.0)
		await _em("8_andar2", Vector3(0.0, Loja.ALTURA_ANDAR + 0.05, 2.0), 0.0)
	loja.tempo_dia = float(Dados.cfg("duracao_dia_segundos", 240)) * 0.97
	await _em("9_noite", Vector3(1.0, 0.05, 1.6), 0.0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _em(nome: String, pos: Vector3, giro: float) -> void:
	var j := loja.jogador
	j.global_position = pos
	j.rotation.y = giro
	loja.vista._centro = pos
	loja.vista._conferir_em = 0.0
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
	print(nome, " alvo=", loja.jogador.alvo, " acao=", loja.jogador.acao_atual, " mover=", loja.jogador.acao_mover)
