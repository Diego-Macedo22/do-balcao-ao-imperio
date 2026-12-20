extends Node
## Print do modo obra (vista de cima, grade, sem teto).
## xvfb-run godot --rendering-method gl_compatibility res://tests/prints_obra.tscn -- <pasta>

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if args.size() > 0 else "user://prints_obra"
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints_obra.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.dinheiro = 9999
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(1.0).timeout
	loja.abrir_obra()
	var m := loja.modo_obra
	m._construir(m._linha(Vector3(-3, 0, 3), Vector3(0, 0, 3)), false)
	m._construir(m._linha(Vector3(0, 0, 3), Vector3(0, 0, 6)), false)
	var tintas: Array = Dados.construcao["reforma"]["pinturas"].keys()
	for o in loja.pecas.slice(loja.pecas.size() - 6):
		loja.pintar_lado(o, "frente", str(tintas[1]))
		loja.pintar_lado(o, "tras", str(tintas[3]))
	var pisos: Array = Dados.construcao["reforma"]["pisos"].keys()
	loja.pintar_piso(Rect2(-3, 3, 3, 3), str(pisos[2]))
	m.escolher("tinta")
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(saida + "/obra_1.png")
	m._girar_vista(PI * 0.75)
	m.distancia *= 0.7
	m._atualizar_camera()
	m.escolher("mover")
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png(saida + "/obra_2.png")
	get_tree().quit()
