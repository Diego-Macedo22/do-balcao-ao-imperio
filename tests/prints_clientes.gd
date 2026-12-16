extends Node
## Print dos modelos de cliente comum lado a lado (confere roupa, tamanho e altura do anel de corações).
## godot --rendering-method gl_compatibility res://tests/prints_clientes.tscn -- <pasta_saida> <primeiro> <ultimo>


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if args.size() > 0 else "user://prints"
	var de := int(args[1]) if args.size() > 1 else 11
	var ate := int(args[2]) if args.size() > 2 else 20
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 0
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.3).timeout
	var j := loja.jogador
	var frente := -j.global_transform.basis.z
	frente.y = 0
	frente = frente.normalized()
	var lado := frente.cross(Vector3.UP)
	var n := ate - de + 1
	for k in n:
		var i := de + k
		var c := Cliente.new()
		c.fixo = {"modelo": "cliente_normal" if i == 1 else "cliente_normal_%d" % i}
		loja.add_child(c)
		c.preparar(loja, 100 + k, "normal", Pedido.new(), RandomNumberGenerator.new())
		c.set_process(false)
		c.set_physics_process(false)
		c.global_position = j.global_position + frente * 4.6 + lado * (k - (n - 1) / 2.0) * 0.72
		c.global_position.y = 0.0
		c.look_at(Vector3(j.global_position.x, 0.0, j.global_position.z))
		c._anel.mostrar(5, 0.6, false, 1.0)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(saida.path_join("clientes_%d_%d.png" % [de, ate]))
	get_tree().quit()
