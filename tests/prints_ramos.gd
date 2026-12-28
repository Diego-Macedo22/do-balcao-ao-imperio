extends Node
## Prints da experiência dos ramos: porta sua, placa, janelas, pisos, roupa. Uma cena por chamada.
## xvfb-run godot --rendering-method gl_compatibility res://tests/prints_ramos.tscn -- <pasta> <cena> [ramo]

var pasta := ""
var ramo := "roupas"
var loja: Loja
var cam: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	RenderingServer.render_loop_enabled = false  # só desenha na hora da foto (rodar com --fixed-fps 60)
	if a.size() > 2:
		ramo = a[2]
	DirAccess.make_dir_recursive_absolute(pasta)
	Jogo.caminho_save = "user://prints_ramos_%d.json" % OS.get_process_id()
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	await call(a[1])
	get_tree().quit()


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [pasta, ramo, nome])
	RenderingServer.render_loop_enabled = false


func esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func olhar(de: Vector3, para: Vector3) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 65
		add_child(cam)
	cam.look_at_from_position(de, para)
	cam.make_current()


func montar(jeito := "pronta") -> void:
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina", false, ramo, {"preparo": jeito})
	Jogo.dinheiro = 9999
	loja = Negocio.atual().criar_loja()
	add_child(loja)
	await esperar(1.0)


func janelas() -> void:
	await montar()
	var r := loja.retangulo_lote()
	var z := r.position.y - 0.1
	var x := r.position.x + 1.0
	for id in ["janela_simples", "janela_alta", "janela_madeira", "janela_floreira"]:
		var t := float(Dados.peca(id)["tamanho"][0])
		x += t / 2.0
		_por(id, Vector3(x, 0, z), 0.0)
		x += t / 2.0 + 0.4
	var zz := r.position.y + 1.6
	for id in ["janela_moderna", "janela_grande", "vitrine_loja"]:
		_por(id, Vector3(r.position.x - 0.1, 0, zz), PI / 2.0)
		zz += 2.7
	_por("vitrine_toldo", Vector3(r.end.x + 0.1, 0, r.position.y + 3.0), PI / 2.0)
	loja.layout_mudou()
	await esperar(0.4)
	var c := r.get_center()
	olhar(Vector3(c.x + 1.5, 2.0, c.y + 1.0), Vector3(r.position.x + 1, 1.3, r.position.y))
	await foto("janelas_dentro")
	olhar(Vector3(r.position.x - 5, 2.4, r.position.y - 4), Vector3(c.x - 1.5, 1.2, c.y - 1))
	await foto("janelas_fora")
	olhar(Vector3(c.x, 2.0, r.end.y + 9), Vector3(c.x, 1.6, r.end.y))
	await foto("frente")


func _por(id: String, p: Vector3, giro: float) -> ObjetoLoja:
	var d := {"id": id, "pos": [p.x, 0, p.z], "giro": rad_to_deg(giro)}
	(loja.layout["pecas"] as Array).append(d)
	return loja.colocar_peca(d)


## A frente de dentro e de fora: a sua porta e a placa.
func frente() -> void:
	await montar(OS.get_cmdline_user_args()[3] if OS.get_cmdline_user_args().size() > 3 else "pronta")
	var r := loja.retangulo_lote()
	var c := r.get_center()
	olhar(Vector3(c.x, 2.0, r.end.y + 7), Vector3(c.x, 1.5, r.end.y))
	await foto("frente_rua")
	olhar(Vector3(c.x, 1.9, r.end.y - 5.5), Vector3(c.x, 1.3, r.end.y))
	await foto("frente_dentro")
	Jogo.mudar_fase("aberta")
	await esperar(1.2)
	for o in loja.pecas:
		if o is PlacaFuncionamento:
			olhar(o.position + Vector3(0.4, 1.7, -1.6), o.position + Vector3(0, 1.6, 0))
			await foto("placa_aberta")
	for o in loja.pecas:
		if o is PortaParede and Paredes.casca_da(o) != "":
			loja.jogador.global_position = o.position + Vector3(0, 0, 0.6)
			olhar(o.position + Vector3(1.2, 1.7, 3.4), o.position + Vector3(0, 1.2, 0))
			await esperar(1.0)
			await foto("porta_sua")


## Piso por quadradinhos: três materiais e uma escolha ainda na prévia.
func pisos() -> void:
	await montar()
	loja.abrir_obra()
	var m := loja.modo_obra
	m.escolher("piso")
	var r := loja.retangulo_lote()
	m.piso = "espinha_peixe"
	m.pincel.jeito = "comodo"
	m.pincel.tocar(Vector3(0, 0, r.end.y - 1), m.piso)
	m.confirmar()
	m.pincel.jeito = "area"
	m.piso = "porcelanato_grafite"
	m.pincel.arrastar(Vector3(r.position.x + 0.1, 0, r.position.y + 0.1), Vector3(r.end.x - 0.1, 0, r.position.y + 1.9), m.piso)
	m.confirmar()
	m.piso = "hidraulico"
	m.pincel.arrastar(Vector3(-1.4, 0, r.end.y - 2.2), Vector3(1.4, 0, r.end.y - 0.1), m.piso)
	m.pincel.soltar()
	m.pincel.tocar(Vector3(-2.2, 0, r.end.y - 0.7), m.piso)
	m._mostrar_piso()
	await esperar(0.8)
	await foto("pisos_obra")
	m.confirmar()
	m.fechar()
	await esperar(0.5)
	olhar(Vector3(1.5, 2.2, r.end.y - 0.6), Vector3(-1.0, 0.0, r.position.y + 2.0))
	await foto("pisos_dentro")
	print("areas ", (loja.layout["pisos_area"] as Array).size())


## Os seis corpos vestidos com `roupa` (4º argumento), em fila, de frente e de lado.
func corpos() -> void:
	var a := OS.get_cmdline_user_args()
	var roupas: Array = a[3].split(",") if a.size() > 3 else [""]
	olhar(Vector3(0, 0.9, 6.2), Vector3(0, 0.7, 0))
	cam.fov = 38
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.7, 0.5, 0)
	add_child(sol)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#B9D7E8")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFE9D2")
	amb.environment.ambient_light_energy = 0.8
	add_child(amb)
	for i in 6:
		for lado in 2:
			var r: String = roupas[(i + lado * 6) % roupas.size()]
			var ap := {"corpo": i % 3, "avental_fora": true}
			for kv in r.split("+", false):
				ap[kv.get_slice(":", 0)] = kv.get_slice(":", 1)
			var b := Aparencia.boneco("mina" if i < 3 else "masculino", ap)
			add_child(b)
			b.position = Vector3(-2.75 + i * 1.1, 0.95 - lado * 1.25, 0)
			b.rotation.y += PI + (0.0 if roupas.size() > 6 else lado * 0.9)
			if ap.has("chapeu"):
				Acessorios.por_chapeu(b, str(ap["chapeu"]))
			if roupas.size() == 1 and lado == 0:
				var mi := b.find_child("body-mesh", true, false) as MeshInstance3D
				var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var s := ""
				for y in [0.25, 0.35, 0.45, 0.55, 0.6]:
					var zf := -9.0
					var xl := 0.0
					for p in v:
						if absf(p.y - y) < 0.06:
							if absf(p.x) < 0.08:
								zf = maxf(zf, p.z)
							if p.z > 0.05:
								xl = maxf(xl, absf(p.x))
					s += " y%.2f z%.3f x%.3f" % [y, zf, xl]
				print(i, s, " ", mi.get_aabb())
	await foto("corpos")


func guarda_roupa() -> void:
	await montar()
	Jogo.nivel = 14
	Jogo.dia = 9
	Jogo.contadores["metas"] = 4
	GuardaRoupa.usar("avental", "")
	GuardaRoupa.usar("roupa", "colete")
	GuardaRoupa.usar("chapeu", "boina")
	loja.abrir_guarda_roupa()
	var t: TelaGuardaRoupa = loja._tela_aberta
	RenderingServer.render_loop_enabled = true
	for a in ["roupa", "chapeu", "extra", "cores"]:
		t.mostrar(a)
		for i in 30:
			await get_tree().process_frame
		await foto("roupa_" + a)
		RenderingServer.render_loop_enabled = true


## Os primeiros passos montando do zero: a visita, os móveis, a compra, a vitrine e a despedida.
func passos() -> void:
	Dados.config["tutorial"] = true
	Jogo.novo_jogo("mina", false, ramo, {"preparo": "montar"})
	if OS.get_cmdline_user_args().has("toque"):
		Jogo.controles_toque = 1
	loja = Negocio.atual().criar_loja()
	add_child(loja)
	loja.camera_jogo.trocar(CameraJogo.INCLINADA)
	var t := loja.tutorial as TutorialVarejo
	RenderingServer.render_loop_enabled = true
	for i in 30:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	await esperar(2.0)
	await foto("p1_ver")
	t.passo = t.passos.find("v_moveis")
	t._mostrar()
	await esperar(1.0)
	await foto("p2_moveis")
	t.arrumar_pra_mim("v_moveis")
	await esperar(2.5)
	t.arrumar_pra_mim("v_comprar")
	await esperar(2.5)
	await foto("p3_encher")
	t.passo = t.passos.size() - 1
	t._mostrar()
	await esperar(1.0)
	await foto("p4_fim")


## As TVs no lugar, cada uma do seu jeito, e o painel do ambiente no computador.
func tvs() -> void:
	await montar("montar")
	var r := loja.retangulo_lote()
	var x := r.position.x + 0.05
	var z := r.end.y - 1.6
	for id in ["tv_parede_grande", "tv_parede_pequena", "tv_painel"]:
		_por(id, Vector3(x, 0, z), PI / 2.0)
		z -= 1.5
	for id in ["tv_movel", "tv_tubo"]:
		var o := _por(id, Vector3(x + 1.0, 0, r.end.y - (2.2 if id == "tv_movel" else 3.4)), PI / 2.0)
		if o != null:
			o.position.y = 0.45
	await esperar(0.5)
	loja.jogador.process_mode = Node.PROCESS_MODE_DISABLED
	loja.hud.visible = false
	olhar(Vector3(x + 4.4, 1.9, r.end.y - 2.9), Vector3(x, 1.2, r.end.y - 2.9))
	await foto("tvs")
	loja.hud.visible = true
	loja.jogador.process_mode = Node.PROCESS_MODE_INHERIT
	loja.abrir_computador()
	await esperar(0.5)
	var t := loja.find_children("*", "TelaComputador", true, false)
	if not t.is_empty():
		t[0]._mostrar_aba("reforma")
	await esperar(0.4)
	await foto("ambiente")


## A banqueta da bancada com gente sentada, e o provador visto por trás e pela rua.
func bancada() -> void:
	await montar()
	Jogo.funcionarios.clear()
	loja.abrir_loja()
	var b: BancadaServico = loja.call("bancada_servico")
	await esperar(0.5)
	loja.hud.visible = false
	loja.jogador.global_position = b.to_global(Vector3(3, 0.05, 3))
	olhar(b.to_global(Vector3(1.9, 1.7, 2.6)), b.to_global(Vector3(0, 0.6, 0.3)))
	await foto("banqueta_vazia")
	loja.jogador.process_mode = Node.PROCESS_MODE_DISABLED
	var ids := Servicos.do_ramo(ramo).keys().filter(func(i): return Servicos.servico(i)["quem"] == "cliente")
	for k in 2:
		CmdOficina.chamar(loja, str(ids[k]))
		loja.clientes[-1].paciencia = 9999.0
	await esperar(14.0)
	print("tv_ ", loja.clientes.map(func(c): return [c._modelo_id, c.sentado]))
	cam.make_current()
	await foto("banqueta_gente")
	olhar(b.to_global(Vector3(1.7, 1.5, -0.2)), b.to_global(Vector3(-0.1, 0.8, 0.8)))
	await foto("banqueta_rosto")
	olhar(b.to_global(Vector3(-2.4, 1.1, 1.0)), b.to_global(Vector3(0, 0.6, 0.6)))
	await foto("banqueta_lado")
	b.interagir(loja.jogador)
	await esperar(1.0)
	var t: Control = loja._tela_aberta
	var ok := t.find_child("Aceitar", true, false) as Button if t != null else null
	if ok != null:
		ok.pressed.emit()
	await esperar(1.5)
	loja.hud.visible = true
	await foto("banqueta_servico")
	loja.fechar_tela()
	var p := _por("provador", b.to_global(Vector3(-1.0, 0, 3.6)), 0.0)
	Acabamentos.aplicar(p.visual, b.get_meta("dados").get("acabamento", {}))
	loja.hud.visible = false
	olhar(p.to_global(Vector3(1.3, 1.6, -2.2)), p.to_global(Vector3(0, 1.0, 0)))
	await foto("provador_fundo")
	olhar(p.to_global(Vector3(-1.2, 1.6, 2.2)), p.to_global(Vector3(0, 1.0, 0)))
	await foto("provador_frente")


## Drive-thru: de cima, da rua, a janela por fora e por dentro, a comanda e o cartão do computador. `-- <pasta> drive <ramo> [ampliação] [terreno]`
func drive() -> void:
	var a := OS.get_cmdline_user_args()
	Dados.config["cidade"] = {"ligada": true, "perto": 170.0}
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Jogo.novo_jogo("mina", false, ramo, {"preparo": "pronta"})
	Jogo.dinheiro = 99999
	Jogo.xp = Jogo.xp_do_nivel(12)
	Jogo.nivel = 12
	Jogo.dia = 6
	Jogo.funcionarios.clear()
	if a.size() > 3 and int(a[3]) > 0:
		Jogo.layout = Jogo.layout_ampliado(int(a[3]))
	if a.size() > 4:
		Cidade.definir_origem(a[4])
	loja = Negocio.atual().criar_loja()
	add_child(loja)
	await esperar(2.5)
	print("instala: ", loja.drive.instalar(), " ", loja.drive.motivo_instalar(), " ", loja.drive.janela.position if loja.drive.tem() else "")
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	loja.hud.visible = false
	var d := loja.drive
	var j := d.janela
	var f := j.pra_fora()
	loja.jogador.global_position = j.ponto_dentro() - f * 0.4 + Vector3(0, 0.05, 0)
	loja.jogador.rotation.y = atan2(-f.x, -f.z)
	d.chegar()
	await esperar(16.0)
	d.chegar()
	d._proximo = 9999.0
	olhar(j.global_position + f * 5.5 + Vector3(0, 2.4, 0) - d.pista.direcao(d.s_janela) * 6.0, j.global_position + Vector3(0, 0.9, 0) - d.pista.direcao(d.s_janela) * 2.0)
	await foto("drive_totem" + str(a.slice(3)))
	if a.size() > 3:
		olhar(Vector3(0, 30, 8), Vector3(0, 0, 3))
		await foto("drive_cima" + str(a.slice(3)))
		return
	print([d.carros.map(func(c): return [c.estado, c.s]), d.s_totem, d.s_janela])
	loja.jogador.visible = false
	loja.hud.visible = true
	cam.global_position = loja.jogador.global_position + Vector3(0, 1.55, 0) - f * 0.7
	cam.look_at(j.global_position + Vector3(0, 1.45, 0))
	cam.make_current()
	await foto("drive_interfone")
	d.anotar(d.no_totem(), "jogador")
	await esperar(8.0)
	await foto("drive_dentro")
	loja.hud.visible = false
	olhar(j.global_position + f * 4.2 + Vector3(0, 1.7, 0) + d.pista.direcao(d.s_janela) * 2.6, j.global_position + Vector3(0, 1.0, 0))
	await foto("drive_janela")
	olhar(j.global_position + f * 0.1 + Vector3(0, 1.75, 0), j.global_position + f * 2.0 + Vector3(0, 0.85, 0))
	await foto("drive_motorista")
	olhar(j.global_position - f * 1.8 + Vector3(0, 1.8, 0), j.global_position + Vector3(0, 1.8, 0))
	await foto("drive_interfone2")
	olhar(Vector3(0, 30, 8), Vector3(0, 0, 3))
	await foto("drive_cima")
	olhar(Vector3(16, 4, 24), Vector3(8, 0.5, 8))
	await foto("drive_rua")
	olhar(Vector3(-13, 5, -13), Vector3(0, 0.5, -3))
	await foto("drive_fundo")
	loja.hud.visible = true
	loja.abrir_computador("reforma")
	await esperar(0.8)
	await foto("drive_pc_tem")
	loja.fechar_tela()
	loja.remover_objeto(j) if loja.has_method("remover_objeto") else j.queue_free()
	loja.pecas.erase(j)
	d.atualizar()
	loja.abrir_computador("reforma")
	await esperar(0.8)
	await foto("drive_pc")
