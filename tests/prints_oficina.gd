extends Node
## Uma foto de cada minijogo novo da oficina no meio do trabalho, e uma de cada estação montada.
## godot --path . res://tests/prints_oficina.tscn -- <pasta> <ramo> [so <serviço>...] (precisa de vídeo: xvfb-run)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	Laboratorio.save = "user://prints_oficina_lab.json"
	Laboratorio.comecar(a[1])
	var l := Negocio.nova_loja() as LojaVarejo
	add_child(l)
	var robo := RoboOficina.new()
	add_child(robo)
	await robo.q(20)
	l.process_mode = Node.PROCESS_MODE_DISABLED
	var balcao := l.bancada_servico()
	var vistos := {}
	for id: String in Servicos.do_ramo().keys():
		var est := Servicos.estacao_de(id)
		if est == "bancada_servico" or (a.size() > 2 and not a.slice(2).has(id)):
			continue
		var b := l.colocar_peca({"id": est, "pos": [balcao.position.x, 0, balcao.position.z], "giro": 0}) as BancadaServico
		balcao.visible = false
		b.process_mode = Node.PROCESS_MODE_ALWAYS
		if not vistos.has(est):
			vistos[est] = true
			var cam := Camera3D.new()
			cam.fov = 40
			b.add_child(cam)
			cam.position = Vector3(1.1, 1.9, 2.6)
			cam.look_at(b.to_global(Vector3(0, 0.8, 0)))
			cam.current = true
			await robo.q(12)
			await _foto(a[0], "est_" + est.trim_prefix("est_") + "_" + a[1])
			cam.free()
		var t := Servicos.criar(id, 0.5)
		for i in t["passos"].size():
			var u: Dictionary = t.duplicate(true)
			u["passos"] = [t["passos"][i]]
			robo.tela = b.abrir(null, u)
			robo.tela.process_mode = Node.PROCESS_MODE_ALWAYS
			await robo.espera(0.9)
			await _foto(a[0], "%s_%d" % [id, i])
			if id == VitrineTema.SERVICO:  # escolhe o setor, põe dois no palco, termina e mostra na loja
				robo.tela.palco.mini.escolher(0)
				await robo.espera(0.8)
				await _foto(a[0], id + "_mesa")
				await robo.jogar()
				await robo.espera(0.4)
				l.fechar_tela()
				VitrineTema.montar(str(u["passos"][0][1]["setor"]), u["passos"][0][1]["itens"], "perfeito")
				Jogo.layout["pecas"].append({"id": VitrineTema.ESTACAO, "pos": [0, 0, 0], "giro": 0})
				b.livre(false)
				b._mostrar_vitrine()
				var c2 := Camera3D.new()
				c2.fov = 40
				b.add_child(c2)
				c2.position = Vector3(0.7, 1.7, 2.4)
				c2.look_at(b.to_global(Vector3(0, 0.95, 0)))
				c2.current = true
				await robo.q(12)
				await _foto(a[0], id + "_pronta")
				c2.free()
			l.fechar_tela()
			await robo.q(3)
		b.get_parent().remove_child(b)
		b.free()
	get_tree().quit()


func _foto(pasta: String, nome: String) -> void:
	RenderingServer.render_loop_enabled = true  # fora das fotos nada é desenhado (precisa de --fixed-fps); tirar se o jogo ganhar partículas de GPU
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false
