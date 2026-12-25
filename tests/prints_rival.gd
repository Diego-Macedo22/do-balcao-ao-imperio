extends Node
## Prints da filial do Bigode: fachada, porta e o interior (entra e sai de verdade).
## xvfb-run -a godot --rendering-driver opengl3 res://tests/prints_rival.tscn -- <pasta>

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0] if args.size() > 0 else "user://prints_rival"
	DirAccess.make_dir_recursive_absolute(pasta)
	Dados.config["tutorial"] = false
	Graficos.definir("normal", false)
	Jogo.caminho_save = "user://save_prints_rival.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.rival = {"aberto": 1, "vitorias": 0, "jogada": "normal"}
	Jogo.evento_dia = {"mostrado": true}
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.5)
	var cam := Camera3D.new()
	cam.fov = 70
	cam.far = 2000
	loja.add_child(cam)
	cam.current = true
	var r := loja.rival
	for v: Array in [["fachada", Vector3(0, 2.5, 22), Vector3(0, 4, 0)], ["porta", Vector3(0.6, 1.6, 11.5), Vector3(0, 1.5, 5.9)]]:
		cam.global_position = r.to_global(v[1])
		cam.look_at(r.to_global(v[2]))
		await _foto(pasta, v[0])
	if not r.has_method("entrar"):
		get_tree().quit()
		return
	var j := loja.jogador
	j.global_position = r.to_global(Vector3(0, 0.2, 9))
	await _esperar(0.4)
	await r.call("entrar", j)
	var i: Node3D = r.get("interior")
	for v: Array in [["dentro_entrada", Vector3(0, 1.6, 4.6), Vector3(0, 1.4, -4)], ["dentro_trono", Vector3(-1.5, 1.6, 1.0), Vector3(-5, 1.4, -2.5)],
			["dentro_trofeus", Vector3(1.0, 1.6, 0.5), Vector3(6, 1.5, -2.0)], ["dentro_saida", Vector3(0, 1.7, -2.2), Vector3(0, 1.3, 5)]]:
		cam.global_position = i.to_global(v[1])
		cam.look_at(i.to_global(v[2]))
		cam.current = true
		await _foto(pasta, v[0])
	await r.call("sair", j)
	print("voltou pra ", j.global_position)
	get_tree().quit()


func _foto(pasta: String, nome: String) -> void:
	await _esperar(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/rival_%s.png" % [pasta, nome])
	print("print ", nome)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout
