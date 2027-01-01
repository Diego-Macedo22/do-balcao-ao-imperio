extends "res://tests/teste_equipamentos.gd"
## Fotos das bandejas de andares, do aspirador e das motos melhoradas.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_equipamentos.tscn -- <pasta> [prova]

var pasta := "/tmp"
var cam: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	Jogo.caminho_save = "user://prints_eq_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://prints_eq_%d.cfg" % OS.get_process_id()
	Dados.definir_idioma("pt", false)
	Dados.config["tutorial"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	VidaCidade.semente = 7
	RenderingServer.render_loop_enabled = false
	for f: Callable in [_f_bandejas, _f_aspirador, _f_motos]:
		if a.size() < 2 or str(f.get_method()) in a:
			await f.call()
	get_tree().quit()


func _foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true  # só desenha na hora da foto: aqui é por software
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false


func _de_fora(nome: String, de: Vector3, pra: Vector3) -> void:
	var antes := get_viewport().get_camera_3d()
	cam = Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.look_at_from_position(de, pra)
	cam.make_current()
	await _foto(nome)
	if is_instance_valid(antes):
		antes.make_current()
	cam.queue_free()


func _f_bandejas() -> void:
	var loja := await nova_loja("lanchonete", 12)
	var j := loja.jogador
	Jogo.equipamentos.append_array(["bandeja_dupla", "bandeja_tripla"])
	loja.suporte_vassoura._on_desbloqueio("equipamento", "bandeja_tripla")
	j.global_position = loja.ponto_pedido + loja.frente_balcao * 2.5
	j.look_at(loja.ponto_pedido * Vector3(1, 0, 1) + Vector3(0, j.global_position.y, 0))
	await esperar(0.3)
	var g: Node3D = loja.suporte_vassoura._ganchos["bandeja_garcom"]
	await _de_fora("bandeja_prateleira", g.global_position + Vector3(0.9, 0.5, 1.6), g.global_position + Vector3(0, 0.1, 0))
	loja.suporte_vassoura.pegar(j, "bandeja_garcom")
	for i in 9:
		j.receber_lanche({"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo", "alface", "tomate"], "pontos_carne": ["ponto"], "numero": i + 1, "fritas": "ponto" if i % 3 == 0 else "", "bebida": "guarana" if i % 2 == 0 else ""})
		if i in [2, 5, 8]:
			await esperar(0.5)
			await _foto("bandeja_mao_%d" % (i + 1))
	j.soltar_item()
	await esperar(0.5)
	for s in loja.get_children():
		if s is ItemSolto:
			await _de_fora("bandeja_largada", s.global_position + Vector3(0.9, 0.9, 1.3), s.global_position + Vector3(0, 0.2, 0))
	var cand := Jogo.gerar_candidato(RandomNumberGenerator.new(), "garcom")
	Jogo.contratar(cand)
	await esperar(0.3)
	var gar: Ajudante = loja.funcionarios_nos[0]
	var l := {"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo", "alface", "tomate"], "pontos_carne": ["ponto"], "numero": 77}
	gar._lanche = l
	gar._mais = [l.duplicate(), l.duplicate()]
	gar._mostrar_na_mao()
	gar.set_process(false)
	gar.global_position = loja.ponto_pedido + loja.frente_balcao * 2.0
	await esperar(0.5)
	await _de_fora("bandeja_garcom", gar.global_position + gar.global_basis * Vector3(0.8, 1.6, -3.0), gar.global_position + Vector3(0, 0.9, 0))
	loja.queue_free()
	await esperar(0.2)


func _f_aspirador() -> void:
	var loja := await nova_loja("lanchonete", 12)
	var j := loja.jogador
	Jogo.equipamentos.append("aspirador")
	loja.suporte_vassoura._on_desbloqueio("equipamento", "aspirador")
	await esperar(1.3)
	var sv := loja.suporte_vassoura
	print("canto ", sv.global_position, " gancho ", sv._ganchos["aspirador"].global_position, " vassoura ", sv._ganchos["vassoura"].global_position, " frente ", sv._frente.global_basis.z)
	await _de_fora("asp_canto", sv.global_position + sv._frente.global_basis.z * -1.7 + Vector3(-1.0, 1.3, 0), sv.global_position + Vector3(0, 0.6, 0))
	j.global_position = loja.ponto_pedido + loja.frente_balcao * 1.2
	j.look_at(j.global_position + loja.frente_balcao)
	j.camera.rotation.x = -0.55
	loja.suporte_vassoura.po_aspirador = 3
	loja.suporte_vassoura.pegar(j, "aspirador")
	var a := Aspirador.do_jogador(j)
	for x in [-0.5, 0.0, 0.6]:
		_suja(loja, "sujeira", a.boca() + j.global_basis.x * x - j.global_basis.z * 1.1)
	await esperar(0.5)
	await _foto("asp_mao")
	j.camera.rotation.x = -0.1
	await _foto("asp_mao_reto")
	j.camera.rotation.x = -0.55
	a.ligar(true)
	Input.action_press("mover_frente")
	await esperar(0.45)
	Input.action_release("mover_frente")
	await _foto("asp_puxando")
	var v := Ferramentas.modelo("aspirador")
	Aspirador.mostrar_po(v, 4)
	loja.add_child(v)
	v.global_position = loja.ponto_pedido + loja.frente_balcao * 1.5
	v.rotation.y = PI
	await _de_fora("asp_modelo", v.global_position + Vector3(0.9, 1.0, -1.3) , v.global_position + Vector3(0, 0.55, 0))
	v.queue_free()
	var cand := Jogo.gerar_candidato(RandomNumberGenerator.new(), "zelador")
	Jogo.contratar(cand)
	loja.suporte_vassoura.interagir(j)
	await esperar(0.3)
	var z: Ajudante = loja.funcionarios_nos[0]
	z.global_position = loja.ponto_pedido + loja.frente_balcao * 2.0
	_suja(loja, "sujeira", z.global_position + Vector3(0.9, 0, 0))
	await _ate_s(func(): return z.estado == "varrendo", 20.0)
	await esperar(0.35)
	await _de_fora("asp_zelador", z.global_position + loja.frente_balcao * 2.2 + Vector3(-1.0, 1.4, 0), z.global_position + Vector3(0, 0.6, 0))
	loja.queue_free()
	await esperar(0.2)


func _f_motos() -> void:
	var loja := await nova_loja("lanchonete", 12)
	Jogo.contratar(Jogo.gerar_candidato(RandomNumberGenerator.new(), "entregador"))
	await esperar(0.3)
	var m: Motoboy = loja.delivery.motoboys[0]
	for passo in [[], ["moto_bau", "moto_gps", "moto_motor"], ["moto_bau_grande"]]:
		Jogo.equipamentos.append_array(passo)
		Eventos.desbloqueio.emit("equipamento", "moto_bau")
		await esperar(0.1)
		var n := Jogo.equipamentos.size()
		var p := m.moto.global_position
		await _de_fora("moto_parada_%d" % n, p + Vector3(1.6, 1.3, 1.9), p + Vector3(0, 0.6, 0))
		m._na_rua(true)
		await _de_fora("moto_rua_%d" % n, p + Vector3(1.6, 1.3, 1.9), p + Vector3(0, 0.8, 0))
		m._na_rua(false)
	if loja.moto != null:
		var q: Vector3 = loja.moto.global_position
		await _de_fora("moto_sua", q + loja.moto.global_basis * Vector3(1.5, 1.3, 1.7), q + Vector3(0, 0.6, 0))
		loja.moto.subir(loja.jogador)
		await esperar(1.5)
		await _foto("moto_olhos")
