extends "res://tests/caso.gd"
## Prints da segurança, dos ladrões e do Seu Bigode disfarçado.
## xvfb-run godot --rendering-method gl_compatibility --resolution 1280x720 res://tests/prints_seguranca.tscn -- <pasta>

var _saida := "user://prints_seguranca"


func provas() -> Array:
	return []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_seg.json"
	Dados.config["tutorial"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	var loja := await nova_loja()
	Jogo.rival = {"jogada": "normal"}
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	CmdSeguranca.kit(loja)
	await esperar(3.5)
	get_tree().call_group("hud", "hide")
	for c in find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var cam := Camera3D.new()
	cam.fov = 55
	loja.add_child(cam)
	cam.current = true
	loja.jogador.global_position = Vector3(0, 0.05, -2)
	# equipamentos lado a lado
	var x := -2.6
	var mostra: Array = []
	for id in PecaSeguranca.IDS:
		var d := PecaSeguranca.desenho(id)
		loja.add_child(d)
		mostra.append(d)
		d.position = Vector3(x, 0.4, 3.0)
		x += 1.25
	await _foto(cam, Vector3(0, 1.4, 6.6), Vector3(0, 0.8, 3.0), "equipamentos")
	for d in mostra:
		d.queue_free()
	var a := loja.pecas.filter(func(o): return o is PecaSeguranca)
	await _foto(cam, a[0].global_position + Vector3(2.4, 1.9, 0.6), a[0].global_position + Vector3(0, 1.8, 0), "camera_na_parede")
	await _foto(cam, a[2].global_position + Vector3(1.5, 1.6, -3.0), a[2].global_position + Vector3(0, 0.7, 0), "antena_na_porta")
	# ladrões e arruaceiros
	x = -2.4
	var fila: Array = []
	for p in Seguranca.cfg()["ladroes"]:
		fila.append(loja.seguranca.chamar_ladrao(p))
	fila.append(loja.seguranca.chamar_arruaceiro("barulho"))
	for l in fila:
		l.set_process(false)
		l.global_position = Vector3(x, 0, 3.0)
		l.rotation.y = PI
		x += 1.1
	await _foto(cam, Vector3(-0.2, 1.5, 6.6), Vector3(-0.2, 0.8, 3.0), "ladroes")
	fila[0]._por_estrelas()
	fila[0].saque = {"tipo": "dinheiro", "v": 10.0, "g": 0.0, "nome": "x"}
	var v := Saque.visual(fila[1].saque if not fila[1].saque.is_empty() else {"tipo": "caixa"})
	v.position = Vector3(0, 0.62, -0.3)
	v.scale = Vector3.ONE * 0.7
	fila[1].add_child(v)
	fila[1].falar("Não é o que parece!")
	await _foto(cam, Vector3(-1.8, 1.5, 5.4), Vector3(-1.8, 0.9, 3.0), "tonto_e_saque")
	loja.seguranca.limpar()
	await get_tree().process_frame
	# o mestre dos disfarces
	x = -2.4
	for d in Bigode.cfg()["disfarces"]:
		var b := loja.seguranca.chamar_bigode("receita", d)
		b.set_process(false)
		b.global_position = Vector3(x, 0, 3.0)
		b.rotation.y = PI
		x += 1.2
	await _foto(cam, Vector3(0, 1.5, 6.6), Vector3(0, 0.8, 3.0), "bigodes")
	loja.seguranca.limpar()
	var b := loja.seguranca.chamar_bigode("boato", "turista")
	b.set_process(false)
	b.global_position = Vector3(0, 0, 3.0)
	b.rotation.y = PI - 0.5
	b._por_megafone()
	b.falar(Dados.t("big_boato_2"))
	await get_tree().process_frame
	await _foto(cam, Vector3(0.4, 1.4, 5.6), Vector3(0, 1.1, 3.0), "megafone")
	b.desfazer()
	CmdSeguranca.contratar(loja)
	for f in loja.funcionarios_nos:
		if f is Vigia:
			f.set_process(false)
			f.visible = true
			f.global_position = Vector3(0, 0, 3.0)
			f.rotation.y = PI
	await _foto(cam, Vector3(0.4, 1.4, 5.2), Vector3(0, 1.0, 3.0), "vigia")
	get_tree().quit()


func _foto(cam: Camera3D, de: Vector3, pra: Vector3, nome: String) -> void:
	cam.global_position = de
	cam.look_at(pra)
	await esperar(0.35)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_saida, nome], 0.85)
