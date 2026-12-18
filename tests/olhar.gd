extends Node
## Prints rápidos de conferência (Claude): vistas em volta da loja e o mapa.
## xvfb-run godot --rendering-method gl_compatibility res://tests/olhar.tscn -- <pasta> [vistas]

var _saida := "user://olhar"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	var quais: String = args[1] if args.size() > 1 else "fora,mapa"
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_olhar.json"
	Jogo.novo_jogo("mina", "dia0" in quais)
	Jogo.tutorial_feito = true
	var loja := Loja.new()
	add_child(loja)
	await _esperar(1.0)
	var j := loja.jogador
	if "fora" in quais:
		j.global_position = Vector3(0, 0.05, 11.5)
		for d in [["fora_rua", 0.0, -0.05], ["fora_esq", PI / 2, 0.0], ["fora_dir", -PI / 2, 0.0], ["fora_cima", 0.0, 1.2], ["fora_loja", PI, 0.1]]:
			j.rotation.y = d[1]
			_olhar(j, d[2])
			await _print(d[0])
	if "dentro" in quais or "dia0" in quais:
		var cam := Camera3D.new()
		cam.fov = 70
		loja.add_child(cam)
		cam.current = true
		for d in [["dentro_cozinha", Vector3(1.0, 1.7, -2.2), Vector3(-0.5, 0.6, -4.9)], ["dentro_cozinha2", Vector3(-1.5, 1.7, -2.2), Vector3(4.5, 0.6, -4.4)],
				["dentro_salao", Vector3(-4.5, 1.8, 0.8), Vector3(3.0, 0.4, 5.5)], ["dentro_porta", Vector3(0.0, 1.7, 0.6), Vector3(0.0, 1.2, 7.0)]]:
			cam.global_position = d[1]
			cam.look_at(d[2])
			await _print(d[0])
		cam.current = false
		j.camera.current = true
	if "dia0" in quais:
		var dz: DiaZero = loja.dia_zero
		print("DIA0 pend=", dz.pendencias(), " caixas=", loja.entregas.caixas.size())
		dz.acender()
		await _esperar(0.6)
		var cam2 := Camera3D.new()
		loja.add_child(cam2)
		cam2.current = true
		cam2.global_position = Vector3(-1.5, 1.7, -2.2)
		cam2.look_at(Vector3(4.5, 0.6, -4.4))
		await _print("dia0_cozinha_luz")
		# limpa tudo e monta as caixas direto
		for s in loja.sujeiras.duplicate():
			loja.sujeira_limpa(s, j, "pa")
		for a in dz.teias.duplicate() + dz.mofos.duplicate():
			a._sumir(false)
		for cx in loja.entregas.caixas.duplicate():
			loja.entregas.caixas.erase(cx)
			cx.queue_free()
		Jogo.encomendas.clear()
		await _esperar(1.0)
		print("DIA0 pronto=", dz.pronto(), " acao=", dz.acao_porta())
		dz.interagir_porta()
		await _esperar(1.2)
		await _print("transicao")
		var t: TransicaoDia = loja.ui.find_child("TransicaoDia", true, false)
		await _esperar(1.5)
		await _print("transicao2")
		if t != null:
			t._sair()
		await _esperar(1.0)
		print("DIA=", Jogo.dia, " dia_zero=", loja.dia_zero, " transicao=", is_instance_valid(t))
	if "combo" in quais:
		var l := {"ingredientes": ["pao", "carne", "queijo"], "pontos_carne": ["ponto"], "fritas": "ponto", "bebida": "refrigerante", "numero": 3}
		loja.deixar_lanche_pronto(l.duplicate(true))
		j.segurar(l.duplicate(true))
		var cam3 := Camera3D.new()
		loja.add_child(cam3)
		cam3.current = true
		var jan := loja.janela_entrega()
		cam3.global_position = jan.global_position + Vector3(0.0, 1.7, 1.1)
		cam3.look_at(jan.global_position + Vector3(0, 1.0, 0))
		await _esperar(0.5)
		await _print("combo_janela")
		cam3.current = false
		j.camera.current = true
		await _print("combo_mao")
	if "rival" in quais:
		Jogo.dia = 5
		if loja.rival == null:
			loja.rival = Rival.new()
			loja.add_child(loja.rival)
			loja.rival.montar()
		print("RIVAL ", loja.rival.global_position, " filhos ", loja.rival.get_child_count())
		await _esperar(0.5)
		var cr := Camera3D.new()
		loja.add_child(cr)
		cr.current = true
		cr.global_position = Vector3(-2.0, 3.0, 22.0)
		cr.look_at(Vector3(-2.0, 4.5, 36.0))
		await _print("rival")
		var fz := loja.chamar_fiscal()
		await _esperar(0.3)
		if fz != null:
			cr.global_position = fz.global_position + Vector3(0, 1.4, -2.2)
			cr.look_at(fz.global_position + Vector3(0, 0.9, 0))
			await _print("fiscal")
		cr.current = false
		j.camera.current = true
	if "pc" in quais:
		Jogo.receber(42.5, "vendas")
		Jogo.gastar(12.0, "compras")
		loja.abrir_computador()
		await _esperar(0.6)
		await _print("pc_desktop")
		var pc: TelaComputador = loja._tela_aberta
		for app in ["moveis", "feira", "banco", "navegador"]:
			pc.abrir_app(app)
			await _esperar(1.0)
			await _print("pc_" + app)
		pc.fechar()
		await _esperar(0.6)
	if "mapa" in quais:
		var tp := TelaPausa.new()
		tp.loja = loja
		loja.abrir_tela(tp)
		await _esperar(0.5)
		loja.delivery.abrir_mapa()
		await _esperar(1.0)
		await _print("mapa")
		var t = loja._tela_aberta
		t._on_x()
		await _esperar(1.0)
		print("MAPA_FECHOU=", not loja.tem_tela_aberta(), " PAUSADO=", get_tree().paused)
	get_tree().quit()


func _olhar(j: Node3D, pitch: float) -> void:
	j.set("_pitch", pitch)
	(j.get("camera") as Camera3D).rotation.x = pitch


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _print(nome: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
	print("print ", nome)
