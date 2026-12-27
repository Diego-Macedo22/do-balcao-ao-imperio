extends Node
## Prints da casa do personagem.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_casa.tscn -- <pasta> [kitnet|apartamento|casa|mansao|telas|rua ...]

var l: Loja
var pasta := "user://"


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var args := Array(OS.get_cmdline_user_args())
	if not args.is_empty():
		pasta = args.pop_front() + "/"
	Jogo.caminho_save = "user://prints_casa_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://prints_casa_%d.cfg" % OS.get_process_id()
	Dados.definir_idioma("pt", false)
	Dados.config["tutorial"] = false
	Dados.config["cidade"] = {"ligada": args.has("rua") or args.has("chegar"), "perto": 170.0}
	Jogo.novo_jogo("mina", false, "lanchonete", {"preparo": "pronta"})
	Jogo.dia = 3
	Jogo.nivel = 20
	Jogo.dinheiro = 90000.0
	Jogo.tutorial_feito = true
	l = Negocio.nova_loja()
	add_child(l)
	while not l.pronta:
		await get_tree().process_frame
	l._proximo_cliente = 9999.0
	Casa.estado()["conheceu"] = not args.has("rua")
	Casa.estado()["bilhete"] = true
	l.casas.atualizar()
	for a: String in args:
		await call("_" + a)
	for c in [Jogo.caminho_save, Dados.arquivo_opcoes]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
	get_tree().quit()


func quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	await quadros(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta + nome + ".png")
	print("foto ", nome, "  draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	RenderingServer.render_loop_enabled = false


func _entrar() -> void:
	if l.casas.dentro():
		return
	l.jogador.global_position = (l.casas.portas[Casa.atual()] as Node3D).to_global(Vector3(0, 0.3, 1.5))
	await quadros(4)
	l.casas.entrar(l.jogador)
	while not l.casas.dentro() or l.casas._passando:
		await get_tree().process_frame


## Olha do ponto `de` (x, z) pro ponto `para`, em 1ª pessoa.
func _olhar(de: Vector2, para: Vector2, baixo := -0.12) -> void:
	l.jogador.global_position = l.casas.interior.to_global(Vector3(de.x, 0.05, de.y))
	var d := para - de
	l.jogador.rotation.y = atan2(-d.x, -d.y)
	l.jogador.camera.rotation.x = baixo
	await quadros(6)


func _kitnet() -> void:
	await _entrar()
	await _olhar(Vector2(2.4, 1.9), Vector2(-1.2, -1.2))
	await foto("kitnet_1")
	await _olhar(Vector2(-2.3, 1.9), Vector2(1.6, -1.0))
	await foto("kitnet_2")
	await _olhar(Vector2(1.0, -1.7), Vector2(-1.0, 2.5))
	await foto("kitnet_3")
	await _olhar(Vector2(-1.5, -0.95), Vector2(-2.5, -2.0), -0.3)
	await foto("kitnet_banheiro")
	await _olhar(Vector2(0.5, 1.0), Vector2(0, -1))
	for m in ["inclinada", "cima"]:
		l.camera_jogo.trocar(m)
		await quadros(50)
		await foto("kitnet_" + m)
	l.camera_jogo.trocar("primeira")
	await quadros(30)


func _mostruario() -> void:
	await _entrar()
	CmdCasa.dar("mansao")
	Casa.estado()["moveis"] = []
	var ids: Array = Casa.dados()["moveis"].keys()
	var x := -7.6
	var z := -4.6
	for id: String in ids:
		var p := Casa.peca(id)
		var t: Vector3 = p["tamanho"]
		if x + t.x > 8.0:
			x = -7.6
			z += 2.4
		Casa.estado()["moveis"].append({"id": id, "x": x + t.x / 2, "z": z, "y": 0.0 if p["camada"] != "parede" else -0.9, "g": 0})
		x += t.x + 0.45
	Casa.sino.mudou.emit()
	l.casas.interior._cortadas.visible = false
	var cam := Camera3D.new()
	cam.fov = 38
	l.casas.interior.add_child(cam)
	cam.current = true
	for i in 3:
		cam.position = Vector3(-4.2 + i * 4.2, 3.4, 4.6)
		cam.look_at(l.casas.interior.to_global(Vector3(-4.6 + i * 4.4, 0.4, -2.0)))
		l.casas.interior._inteiras.visible = false
		await quadros(3)
		l.casas.interior._inteiras.visible = false
		l.casas.interior._cortadas.visible = false
		await foto("moveis_%d" % i)
	cam.queue_free()


func _apartamento() -> void:
	await _mobiliada("apartamento", [Vector2(4.0, 3.0), Vector2(-3.0, 1.5), Vector2(-4.0, 3.0), Vector2(4.0, 0.0), Vector2(-1.0, -0.2), Vector2(-3.5, -2.8)])


func _casa() -> void:
	await _mobiliada("casa", [Vector2(5.4, 4.0), Vector2(-1.0, 0.5), Vector2(-1.4, 4.0), Vector2(4.0, -1.5), Vector2(1.5, -0.9), Vector2(5.0, -4.0)])


func _mansao() -> void:
	await _mobiliada("mansao", [Vector2(4.0, 5.3), Vector2(-3.0, -1.0), Vector2(-3.0, 5.3), Vector2(8.0, 1.0), Vector2(-8.0, 5.4), Vector2(-4.0, -0.5)])


## Muda, enche de móveis e fotografa de três cantos e de cima.
func _mobiliada(id: String, olhares: Array) -> void:
	CmdCasa.dar(id)
	CmdCasa.encher()
	print(id, " aconchego cheio ", Casa.aconchego(), " estrelas ", Casa.estrelas())
	await _entrar()
	for i in 3:
		await _olhar(olhares[i * 2], olhares[i * 2 + 1])
		await foto("%s_%d" % [id, i + 1])
	l.casas.interior.decorar()
	await quadros(20)
	await foto(id + "_decorar")
	l.fechar_tela()
	await quadros(5)


func _telas() -> void:
	await _entrar()
	Casa.estado()["caixas"].append_array(["casa_poltrona", "planta_flor"])
	Casa.deposito().append_array(["casa_puff", "casa_violao", "casa_tapete_fofo", "cadeira_madeira", "casa_puff"])
	Casa.sino.mudou.emit()
	var i := l.casas.interior
	i.decorar("caixa")
	RenderingServer.render_loop_enabled = true
	await quadros(60)
	RenderingServer.render_loop_enabled = false
	await foto("decorar_levando")
	var t := l._tela_aberta as ModoDecorar
	t.levar(Vector2(-2.4, -2.0))
	await foto("decorar_nao_pode")
	t.desistir()
	t._trocar_aba("parede")
	await foto("decorar_paredes")
	t._trocar_aba("piso")
	await foto("decorar_piso")
	t.terminar()
	await quadros(3)
	await _olhar(Vector2(0.2, 0.0), Vector2(PlantaCasa.entrada().x + 0.3, 2.5), -0.3)
	await foto("kitnet_caixas")
	for a in ["casa", "casa_moveis"]:
		l.abrir_computador(a)
		RenderingServer.render_loop_enabled = true
		await quadros(120)
		await foto("app_" + a)
	l.fechar_tela()
	for id in ["kitnet", "mansao"]:
		l.casas._tocar_porta(l.jogador, "casa" if id == "kitnet" else id)
		await quadros(20)
		await foto("ficha_" + id)
	l.fechar_tela()
	var d := TelaDormir.new()
	d.loja = l
	d.casas = l.casas
	l.abrir_tela(d)
	await quadros(20)
	await foto("dormir")
	l.fechar_tela()
	Casa.estado()["moveis"].append({"id": "casa_rack_tv", "x": 1.0, "z": -1.9, "y": 0.0, "g": 0})
	Acontecimentos.registrar("veiculo_voou", {"o_que": "carro", "com": "pan"})
	i.refazer_moveis()
	await quadros(3)
	i._ver_tv(Casa.estado()["moveis"][-1], i.moveis()[-1])
	await _olhar(Vector2(1.0, -0.3), Vector2(1.0, -1.9), -0.32)
	await foto("tv")


func _rua() -> void:
	for id: String in Casa.dados()["ordem"]:
		var p := l.casas.portas[id] as Node3D
		CmdCasa.porta(l, id)
		l.jogador.global_position = p.to_global(Vector3(1.2, 0.3, 4.2))
		var d := p.global_position - l.jogador.global_position
		l.jogador.rotation.y = atan2(-d.x, -d.z)
		l.jogador.camera.rotation.x = 0.0
		await quadros(80)
		await foto("porta_" + id)
		print(id, " chao ", l.jogador.global_position.y, " no_chao ", l.jogador.is_on_floor(), " alvo ", l.jogador.global_position.distance_to(p.global_position))
	l.camera_jogo.trocar("inclinada")
	CmdCasa.porta(l, "kitnet")
	await quadros(80)
	await foto("porta_kitnet_inclinada")
	l.camera_jogo.trocar("primeira")
	Casa.estado().merge({"conheceu": false, "bilhete": false}, true)
	l.casas.atualizar()
	l.jogador.global_position = l.casas._bilhete.global_position + Vector3(-0.4, 0.3, 2.6)
	l.jogador.rotation.y = -0.15
	l.jogador.camera.rotation.x = -0.35
	await quadros(60)
	await foto("bilhete")
	var m := TelaMapa.new()
	m.loja = l
	l.abrir_tela(m)
	RenderingServer.render_loop_enabled = true
	await quadros(20)
	await foto("mapa")


## Dá pra chegar a pé? Espalha o corpo do jogador (colisão de verdade) a partir da porta até sair 25 m dela.
func _chegar() -> void:
	var forma := CapsuleShape3D.new()
	forma.radius = 0.285
	forma.height = 1.3  # sem o pezinho: meio-fio e degrau ele sobe
	for id: String in Casa.dados()["ordem"]:
		var porta := l.casas.portas[id] as Node3D
		CmdCasa.porta(l, id)
		await quadros(40)
		var esp := l.get_world_3d().direct_space_state
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = forma
		q.collision_mask = 1
		q.exclude = [l.jogador.get_rid()]
		var fila := [Vector2i.ZERO]
		var vistos := {Vector2i.ZERO: porta.to_global(Vector3(0, 0.1, 1.2)).y}
		var longe := 0.0
		while not fila.is_empty() and longe < 25.0:
			var c: Vector2i = fila.pop_front()
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n := c + d
				if vistos.has(n):
					continue
				var p := porta.to_global(Vector3(n.x * 0.4, 0, 1.2 + n.y * 0.4))
				var chao := esp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, vistos[c] + 0.6, p.z), Vector3(p.x, vistos[c] - 0.8, p.z), 1, [l.jogador.get_rid()]))
				if chao.is_empty():
					continue
				q.transform = Transform3D(Basis(), Vector3(p.x, chao["position"].y + 0.36 + 0.65, p.z))
				if not esp.intersect_shape(q, 1).is_empty():
					continue
				vistos[n] = chao["position"].y
				longe = maxf(longe, Vector2(n).length() * 0.4)
				fila.append(n)
		print("chegar ", id, ": ", "sim" if longe >= 25.0 else "NAO", " (%.0f m, %d passos)" % [longe, vistos.size()])
