extends Node
## Print de um cliente fixo chegando no balcão (aviso com retrato, fala dele e anel de corações).
## godot --rendering-method gl_compatibility res://tests/prints_fixos.tscn -- <pasta_saida> [id_do_fixo]


func _ready() -> void:
	var saida := "user://prints"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		saida = args[0]
	var id_fixo := args[1] if args.size() > 1 else "bruno"
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 0
	Jogo.novo_jogo("mina")
	Jogo.xp = Jogo.xp_do_nivel(2)
	Jogo.nivel = 2
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.3).timeout
	# só o fixo escolhido pode ser sorteado
	for f in ClientesFixos.lista():
		if f["id"] != id_fixo:
			Jogo.fixos[f["id"]] = {"dia": Jogo.dia}
	Dados.clientes["fixos"]["chance"] = 1.0
	Jogo.mudar_fase("aberta")
	loja._proximo_cliente = 999.0
	loja._novo_cliente()
	var c: Cliente = loja.clientes[-1]
	var j := loja.jogador
	Engine.time_scale = 4.0
	for i in 80:
		await get_tree().create_timer(0.25).timeout
		if c.estado == "balcao" and c.chegou():
			break
	Engine.time_scale = 1.0
	j.global_position = c.global_position + loja.frente_balcao * -2.2 + Vector3(0.0, 0.05, 0.0)
	j.global_position.y = 0.05
	j.look_at(Vector3(c.global_position.x, j.global_position.y, c.global_position.z))
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(saida.path_join("fixo_%s.png" % id_fixo))
	get_tree().quit()
