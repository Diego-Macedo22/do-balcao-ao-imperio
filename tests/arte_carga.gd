extends Node
## Fotografa cada ramo por dentro, cheio de gente, pra arte da tela de carregamento (assets/ui/carga/<ramo>.jpg).
## xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-method gl_compatibility --resolution 1600x900 res://tests/arte_carga.tscn -- <pasta> <ramo> <porte> [vista]

var loja: Loja


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	Jogo.caminho_save = "user://arte_carga_%s.json" % args[1]
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Jogo.novo_jogo("mina")
	Jogo.dia = 12
	Jogo.nivel = 15
	Jogo.xp = Jogo.xp_do_nivel(15)
	Jogo.dinheiro = 50000.0
	Jogo.iniciar_dia()
	var id: String = Imperio.terrenos().keys()[0]
	Imperio.meus_terrenos()[id] = {"dia": Jogo.dia, "preco": 1000.0, "obra": {"porte": args[2], "comecou": Jogo.dia, "pronto": Jogo.dia}}
	Imperio.inaugurar(id)
	Imperio.trocar(id)
	Jogo.mercadoria["verba_inicial"] = 16000.0
	if Negocio.atual().eh_varejo():
		Jogo.mercadoria["setores"] = (Mercadoria.dados()["setores"] as Dictionary).keys()
	for c in (["vendedor", "vendedor", "caixa"] if Negocio.atual().eh_varejo() else ["cozinheiro", "cozinheiro", "garcom", "garcom", "atendente"]):
		Jogo.funcionarios.append(Jogo.gerar_candidato(RandomNumberGenerator.new(), c))
	loja = Negocio.nova_loja()
	add_child(loja)
	await _rodar(0.3)
	loja.abrir_loja()
	loja.jogador.global_position = Vector3(0, 0.05, 16)
	for i in 9:
		loja._novo_cliente()
		await _rodar(1.2)
	await _rodar(6.0)
	for n in find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 52
	add_child(cam)
	cam.make_current()
	var r := loja.retangulo_lote()
	var c := r.get_center()
	var vistas := {"canto": [Vector3(r.position.x + 0.6, 3.0, r.end.y - 0.6), Vector3(c.x + 0.6, -0.9, c.y)],
		"canto2": [Vector3(r.end.x - 0.6, 3.0, r.end.y - 0.6), Vector3(c.x - 0.6, -0.9, c.y)],
		"meio": [Vector3(c.x, 3.0, r.end.y - 0.5), Vector3(c.x, -0.9, c.y - 0.5)]}
	for n in find_children("*", "Label3D", true, false) + find_children("*", "Sprite3D", true, false):
		(n as Node3D).visible = false
	for v: String in vistas:
		cam.global_position = vistas[v][0]
		cam.look_at(vistas[v][1])
		for p: Node3D in loja.clientes:
			p.visible = Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(cam.global_position.x, cam.global_position.z)) > 3.2
		for i in 2:
			await get_tree().process_frame
			RenderingServer.force_draw()
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [args[0], args[1], v])
	get_tree().quit()


func _rodar(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().process_frame
