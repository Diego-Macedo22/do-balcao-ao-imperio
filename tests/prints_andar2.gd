extends Node
## Prints do 2º andar: escada no térreo, vista de cima do andar e o jogador lá em cima.
## xvfb-run godot --rendering-method gl_compatibility res://tests/prints_andar2.tscn -- <pasta>

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if args.size() > 0 else "user://prints_andar2"
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints_andar2.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.dinheiro = 9999
	Jogo.obra = {"feitas": ["maos_a_obra", "patio", "laje"], "liberados": ["comodo", "patio", "andar2"]}
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(1.0).timeout
	loja.abrir_obra()
	var m := loja.modo_obra
	m.alvo = Vector3(-3.0, 0, 3.0)
	m._atualizar_camera()
	print("comprou: ", m.comprar("escada"), " ok=", m._sel_ok, " info=", m._info.text, " pos=", m._sel.global_position if m._sel else null, " lote=", loja.retangulo_lote())
	m._soltar_selecao(false)
	loja.layout_mudou()
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(saida + "/andar_1_terreo.png")
	m.trocar_andar()
	m.alvo = Vector3(0, Loja.ALTURA_ANDAR, 1)
	m._atualizar_camera()
	m.comprar("planta_vaso")
	m._soltar_selecao(false)
	m._construir(m._linha(Vector3(1, 0, -1), Vector3(4, 0, -1)), false)
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png(saida + "/andar_2_cima.png")
	m.fechar()
	var esc: ObjetoLoja = loja.escadas()[0]
	var j := loja.jogador
	j.global_position = esc.global_position + esc.global_transform.basis.z * 3.4 + Vector3(0, 0.1, 0)
	j.rotation.y = esc.rotation.y
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(saida + "/andar_3_pe_da_escada.png")
	j.mover_toque = Vector2(0, -1)
	await get_tree().create_timer(2.2).timeout
	j.mover_toque = Vector2.ZERO
	j.rotation.y += PI * 0.6
	await get_tree().create_timer(0.5).timeout
	print("y do jogador: ", j.global_position.y)
	get_viewport().get_texture().get_image().save_png(saida + "/andar_4_la_em_cima.png")
	get_tree().quit()
